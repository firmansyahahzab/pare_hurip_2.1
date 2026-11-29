-- PEMULIHAN DATA NAMA PELAPOR setelah rollback.
-- Jalankan migrations/003_nama_pelapor.sql terlebih dahulu agar kolom/RPC tersedia.
-- Jalankan juga migrations/004_import_nama_pelapor.sql untuk mengaktifkan impor aplikasi.
-- Hanya mengisi kolom yang NULL; nama baru yang sudah diisi tidak ditimpa.
-- Tidak membuat ulang baris luas tanam yang sudah dihapus.
BEGIN;

DO $$ BEGIN
 IF NOT EXISTS (
  SELECT 1 FROM information_schema.columns
  WHERE table_schema='public' AND table_name='luas_lahan_tanam' AND column_name='nama_pelapor'
 ) OR to_regprocedure('public.ph_lahan_save_reporter(uuid,jsonb)') IS NULL THEN
  RAISE EXCEPTION 'Jalankan migrations/003_nama_pelapor.sql sebelum memulihkan nama pelapor.';
 END IF;
 IF to_regclass('parehurip_backup.migration_003_nama_pelapor') IS NULL THEN
  RAISE EXCEPTION 'Cadangan migrasi 003 tidak ditemukan. Jalankan skrip ini hanya setelah rollback.';
 END IF;
END $$;

LOCK TABLE public.luas_lahan_tanam IN ACCESS EXCLUSIVE MODE;
UPDATE public.luas_lahan_tanam AS target
SET nama_pelapor=backup.nama_pelapor
FROM parehurip_backup.migration_003_nama_pelapor AS backup
WHERE target.id=backup.id AND target.nama_pelapor IS NULL;

-- Cadangan tetap disimpan, sehingga pemulihan dapat diperiksa dan diulang.
NOTIFY pgrst,'reload schema';
COMMIT;
