-- PEMBATALAN MIGRASI 003: jalankan manual di SQL Editor Supabase hanya jika diperlukan.
-- Nama pelapor disalin ke schema privat sebelum kolom dihapus.
-- Tidak membatalkan migrasi 001/002 atau menghapus baris luas tanam.
-- Aplikasi saat ini memakai ph_lahan_save_reporter. Kembalikan form/API ke versi
-- tanpa nama pelapor sebelum melanjutkan input manual/impor setelah rollback.
-- Skrip sengaja ditempatkan di luar folder migrations agar tidak otomatis dijalankan.
BEGIN;

CREATE SCHEMA IF NOT EXISTS parehurip_backup;
REVOKE ALL ON SCHEMA parehurip_backup FROM PUBLIC, anon, authenticated;
CREATE TABLE IF NOT EXISTS parehurip_backup.migration_003_nama_pelapor (
 id uuid PRIMARY KEY,
 nama_pelapor varchar(100) NOT NULL,
 backed_up_at timestamptz NOT NULL DEFAULT now()
);
REVOKE ALL ON TABLE parehurip_backup.migration_003_nama_pelapor FROM PUBLIC, anon, authenticated;
ALTER TABLE parehurip_backup.migration_003_nama_pelapor ENABLE ROW LEVEL SECURITY;

-- Hindari perubahan data di antara pencadangan dan penghapusan kolom.
LOCK TABLE public.luas_lahan_tanam IN ACCESS EXCLUSIVE MODE;
DO $$ BEGIN
 IF EXISTS (
  SELECT 1 FROM information_schema.columns
  WHERE table_schema='public' AND table_name='luas_lahan_tanam' AND column_name='nama_pelapor'
 ) THEN
  EXECUTE $backup$
   INSERT INTO parehurip_backup.migration_003_nama_pelapor(id,nama_pelapor,backed_up_at)
   SELECT id,nama_pelapor,now() FROM public.luas_lahan_tanam WHERE nama_pelapor IS NOT NULL
   ON CONFLICT(id) DO UPDATE
    SET nama_pelapor=EXCLUDED.nama_pelapor, backed_up_at=EXCLUDED.backed_up_at
  $backup$;
 END IF;
END $$;

-- Tanpa CASCADE: dependensi tambahan akan menghentikan transaksi, bukan ikut dihapus.
-- Fungsi impor dari migrasi 004 juga bergantung pada kolom nama pelapor.
DROP FUNCTION IF EXISTS public.ph_lahan_import_reporter(uuid,jsonb);
DROP FUNCTION IF EXISTS public.ph_lahan_save_reporter(uuid,jsonb);
ALTER TABLE public.luas_lahan_tanam DROP CONSTRAINT IF EXISTS ph_nama_pelapor_valid;
ALTER TABLE public.luas_lahan_tanam DROP COLUMN IF EXISTS nama_pelapor;

NOTIFY pgrst,'reload schema';
COMMIT;

-- Untuk mengaktifkan kembali:
-- 1. Jalankan migrations/003_nama_pelapor.sql.
-- 2. Jalankan migrations/004_import_nama_pelapor.sql untuk fungsi impor.
-- 3. Jalankan restore_003_nama_pelapor.sql untuk mengembalikan nama dari cadangan.
