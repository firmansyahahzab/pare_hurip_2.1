-- Jalankan setelah 001_luas_tanam.sql dan 002_luas_tanam_public.sql.
-- Data lama/impor tetap boleh NULL. Nama pelapor wajib pada form manual baru.
BEGIN;
ALTER TABLE public.luas_lahan_tanam ADD COLUMN IF NOT EXISTS nama_pelapor varchar(100);
DO $$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid='public.luas_lahan_tanam'::regclass AND conname='ph_nama_pelapor_valid') THEN
  ALTER TABLE public.luas_lahan_tanam ADD CONSTRAINT ph_nama_pelapor_valid
   CHECK (nama_pelapor IS NULL OR length(trim(nama_pelapor)) BETWEEN 1 AND 100);
 END IF;
END $$;

-- RPC baru mencegah aplikasi lama diam-diam mengabaikan nama pelapor.
-- Penyimpanan data, nama pelapor, dan log berada dalam satu transaksi.
CREATE OR REPLACE FUNCTION public.ph_lahan_save_reporter(p_id uuid,p_data jsonb)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_id uuid; v_reporter text := trim(coalesce(p_data->>'nama_pelapor',''));
BEGIN
 PERFORM public.ph_assert_admin();
 IF length(v_reporter) NOT BETWEEN 1 AND 100 THEN
  RAISE EXCEPTION 'Nama pelapor wajib diisi, maksimum 100 karakter.' USING ERRCODE='22023';
 END IF;
 IF coalesce(p_data->>'periode','') ~ '^[0-9]{4}-(0[1-9]|1[0-2])-01$'
 AND (p_data->>'periode')::date > date_trunc('month', current_timestamp AT TIME ZONE 'Asia/Jakarta')::date THEN
  RAISE EXCEPTION 'Periode tidak boleh melewati bulan berjalan (WIB).' USING ERRCODE='22023';
 END IF;
 v_id := public.ph_lahan_save(p_id,p_data);
 UPDATE public.luas_lahan_tanam SET nama_pelapor=v_reporter WHERE id=v_id;
 RETURN v_id;
END $$;
REVOKE ALL ON FUNCTION public.ph_lahan_save_reporter(uuid,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.ph_lahan_save_reporter(uuid,jsonb) TO authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
