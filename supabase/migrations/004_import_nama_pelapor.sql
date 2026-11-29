-- Jalankan setelah 003_nama_pelapor.sql. Tidak menambah kolom/tabel baru.
-- RPC khusus memastikan nama pelapor Excel tidak diabaikan oleh fungsi impor lama.
BEGIN;
DO $$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='luas_lahan_tanam' AND column_name='nama_pelapor') THEN
  RAISE EXCEPTION 'Jalankan 003_nama_pelapor.sql sebelum migrasi 004.';
 END IF;
END $$;
CREATE OR REPLACE FUNCTION public.ph_lahan_import_reporter(p_request uuid,p_rows jsonb) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE a uuid:=public.ph_assert_admin(); oldlog public.activity_log; r jsonb; v_date date; v_area numeric; v_id uuid;
 v_name text; v_reporter text; v_region_id uuid; v_status text; v_reason text; n int:=0; skipped int:=0; failed int:=0; results jsonb:='[]'; saved_records jsonb:='[]'; result jsonb; fingerprint text;
BEGIN
 IF p_request IS NULL OR jsonb_typeof(p_rows) IS DISTINCT FROM 'array' OR jsonb_array_length(p_rows) NOT BETWEEN 1 AND 5000 THEN RAISE EXCEPTION 'Permintaan impor tidak valid (1–5.000 baris).' USING ERRCODE='22023'; END IF;
 fingerprint:=md5(p_rows::text);
 PERFORM pg_advisory_xact_lock(hashtextextended(p_request::text,0));
 SELECT * INTO oldlog FROM public.activity_log WHERE request_key=p_request;
 IF FOUND THEN
  IF oldlog.actor_id IS DISTINCT FROM a OR (oldlog.details->>'fingerprint') IS DISTINCT FROM fingerprint THEN RAISE EXCEPTION 'ID proses impor sudah digunakan untuk permintaan berbeda.' USING ERRCODE='22023'; END IF;
  RETURN oldlog.details->'result';
 END IF;
 FOR r IN SELECT value FROM jsonb_array_elements(p_rows) LOOP
  v_status:='saved'; v_reason:=NULL; v_id:=NULL;
  BEGIN
   SELECT nama_kecamatan,id INTO v_name,v_region_id FROM public.kecamatan WHERE kode_wilayah=r->>'kode_wilayah' FOR KEY SHARE;
   IF NOT FOUND THEN RAISE EXCEPTION 'Kode kecamatan belum terdaftar.' USING ERRCODE='22023'; END IF;
   v_reporter := nullif(trim(coalesce(r->>'nama_pelapor','')),'');
   IF length(v_reporter)>100 THEN RAISE EXCEPTION 'Nama pelapor maksimum 100 karakter.' USING ERRCODE='22023'; END IF;
   IF coalesce(r->>'periode','') !~ '^[0-9]{4}-(0[1-9]|1[0-2])-01$' OR substring(r->>'periode',1,4)::int NOT BETWEEN 1900 AND 9999 THEN RAISE EXCEPTION 'Periode tidak valid.' USING ERRCODE='22023'; END IF;
   IF coalesce(r->>'luas_ha','') !~ '^[0-9]+(\.[0-9]{1,2})?$' THEN RAISE EXCEPTION 'Luas harus nonnegatif dan maksimum dua desimal.' USING ERRCODE='22023'; END IF;
   v_date:=(r->>'periode')::date; v_area:=(r->>'luas_ha')::numeric;
   IF v_date>date_trunc('month',current_timestamp AT TIME ZONE 'Asia/Jakarta')::date THEN RAISE EXCEPTION 'Periode tidak boleh melewati bulan berjalan (WIB).' USING ERRCODE='22023'; END IF;
   IF v_area>9999999999.99 OR length(coalesce(r->>'keterangan',''))>500 THEN RAISE EXCEPTION 'Luas/keterangan melebihi batas.' USING ERRCODE='22023'; END IF;
   INSERT INTO public.luas_lahan_tanam(kode_wilayah,periode,luas_ha,keterangan,created_by,nama_pelapor)
    VALUES(r->>'kode_wilayah',v_date,v_area,nullif(trim(r->>'keterangan'),''),a,v_reporter)
    ON CONFLICT(kode_wilayah,periode) DO NOTHING RETURNING id INTO v_id;
   IF v_id IS NULL THEN v_status:='skipped';v_reason:='Duplikat kecamatan dan periode.'; skipped:=skipped+1;
   ELSE n:=n+1;saved_records:=saved_records||jsonb_build_array(jsonb_build_object('kode_wilayah',r->>'kode_wilayah','kecamatan_id',v_region_id,'periode',v_date)); END IF;
  EXCEPTION
   WHEN invalid_parameter_value OR invalid_text_representation OR datetime_field_overflow OR invalid_datetime_format OR numeric_value_out_of_range OR check_violation OR foreign_key_violation THEN
    v_status:='skipped';v_reason:=SQLERRM;skipped:=skipped+1;
   WHEN OTHERS THEN v_status:='failed';v_reason:='Gagal menyimpan baris; hubungi pengelola.';failed:=failed+1;
  END;
  results:=results||jsonb_build_array(jsonb_build_object('row_number',r->'row_number','status',v_status,'reason',v_reason));
 END LOOP;
 result:=jsonb_build_object('saved',n,'skipped',skipped,'failed',failed,'total',jsonb_array_length(p_rows),'rows',results);
 PERFORM public.ph_log(CASE WHEN failed>0 THEN 'import_partial' WHEN n>0 THEN 'import_success' ELSE 'import_empty' END,
  'Impor: '||n||' tersimpan, '||skipped||' dilewati, '||failed||' gagal.',
  jsonb_build_object('fingerprint',fingerprint,'result',result,'records',saved_records),p_request);
 RETURN result;
END $$;
REVOKE ALL ON FUNCTION public.ph_lahan_import_reporter(uuid,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.ph_lahan_import_reporter(uuid,jsonb) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
