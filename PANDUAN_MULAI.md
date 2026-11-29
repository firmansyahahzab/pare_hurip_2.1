# Pare Hurip 3.0 — Panduan mulai

Paket ini mengembangkan proyek Next.js Pare Hurip lama. Fitur publik, KSA, dan endpoint prediksi ML tetap tersedia. Modul baru mengelola luas lahan tanam, menggunakan tabel `kecamatan` yang terpisah dari `districts` milik KSA.

## 1. Persiapan

1. Ekstrak ZIP hasil ke folder, misalnya `D:\proyek\pare-hurip-3.0`.
2. Pasang Node.js 24 LTS dan editor VS Code. Buka terminal pada folder yang berisi `package.json`.
3. Pasang package manager sesuai proyek:

   ```sh
   npm install -g pnpm@11.25.0
   pnpm install --frozen-lockfile
   ```

4. Salin `.env.example` menjadi `.env.local`. Pada PowerShell:

   ```powershell
   Copy-Item .env.example .env.local
   ```

   Pada macOS/Linux: `cp .env.example .env.local`.

5. Isi tiga nilai Supabase dari proyek percobaan Anda:

   ```dotenv
   NEXT_PUBLIC_SUPABASE_URL=https://ID-PROYEK.supabase.co
   NEXT_PUBLIC_SUPABASE_ANON_KEY=ISI_ANON_KEY_PROYEK
   SUPABASE_SERVICE_ROLE_KEY=ISI_SERVICE_ROLE_KEY_PROYEK
   ML_API_URL=http://localhost:8000
   ```

   URL dan kunci proyek tersedia melalui menu Connect/Project Settings/API Keys di dashboard Supabase. Gunakan kunci `anon` pada variabel public dan `service_role` hanya pada variabel server. Jangan mengunggah `.env.local` ke Git atau membagikannya.

## 2. Siapkan database percobaan

Buka proyek percobaan di [Supabase Dashboard](https://supabase.com/dashboard), lalu SQL Editor. Skrip **tidak dijalankan otomatis oleh aplikasi**.

| Kondisi | Urutan yang dijalankan |
|---|---|
| Database kosong | `supabase/000_schema_awal_database_kosong.sql`, lalu `supabase/migrations/001_luas_tanam.sql` |
| SQL delapan tabel yang Anda kirim sudah dijalankan | Hanya `supabase/migrations/001_luas_tanam.sql` |
| Database lama berisi data | Cadangkan lebih dahulu, periksa kesesuaian nama tabel/kolom, lalu jalankan `001_luas_tanam.sql` pada salinan percobaan |

Skrip `000` adalah salinan SQL Anda dan **hanya untuk database kosong**. Jangan menjalankannya ulang untuk mengatasi error fungsi/tabel sudah ada. Skrip `001` dapat dijalankan ulang, tidak menghapus baris, dan menambahkan tabel baru jika belum ada. Jika ada lebih dari satu superadmin atau duplikat identitas KSA (`segment_id`, `subsegment`, `periode`), migrasi berhenti. Tinjau data konflik secara manual; paket tidak menghapus/deduplikasi data lama.

Migrasi mengaktifkan akses baca yang diperlukan, membatasi penulisan data baru melalui fungsi yang memeriksa akun, mencatat aktivitas dalam transaksi, menjaga satu superadmin, serta menyinkronkan profil dengan Auth. Fitur publik lama tetap dapat membaca tabel KSA dan harga beras. Migrasi ini ditujukan untuk skema yang Anda berikan; periksa trigger/policy tambahan bila database Anda telah dimodifikasi di luar skema tersebut.

## 3. Buat superadmin pertama

1. Buka Supabase **Authentication → Users**. Buat user dengan email Anda dan password kuat. Konfirmasikan email melalui fasilitas dashboard.
2. Buka `supabase/002_bootstrap_superadmin.sql`.
3. Ganti `GANTI_EMAIL_SUPERADMIN` dan `GANTI_NAMA_SUPERADMIN`, lalu jalankan di SQL Editor.
4. Akun admin berikutnya dibuat dari menu **Pengguna Admin** setelah login sebagai superadmin. Akun yang dibuat melalui menu ini selalu berperan admin.

User Auth yang dibuat langsung dari dashboard tidak otomatis menjadi admin. Profil admin dibuat oleh alur backend aplikasi, atau melalui langkah bootstrap yang dijalankan pemilik proyek. Peran tidak berasal dari metadata yang dapat diedit pengguna sendiri.

## 4. Jalankan web

```sh
pnpm dev
```

Buka [http://localhost:3000/admin/login](http://localhost:3000/admin/login), lalu login menggunakan akun superadmin. Halaman publik tetap di [http://localhost:3000](http://localhost:3000).

Mulai dari **Referensi Wilayah → Tambah Kecamatan**, lalu isi **Data Luas Lahan Tanam**. Tidak ada kecamatan atau angka contoh yang dimasukkan otomatis. Dropdown yang kosong berarti referensi belum diisi atau akses database belum benar.

Setelah mengubah `.env.local`, hentikan server dengan `Ctrl+C`, lalu jalankan `pnpm dev` kembali.

Untuk memeriksa proyek dan menjalankan hasil produksi secara lokal:

```sh
pnpm typecheck
pnpm lint
pnpm test
pnpm build
pnpm start
```

## 5. Modul dan aturan akses

| Bagian | Admin | Superadmin |
|---|---|---|
| Dashboard, luas tanam, impor/ekspor | Bisa | Bisa |
| Referensi kecamatan luas tanam | Bisa | Bisa |
| Pengguna Admin | Ditolak pada UI dan API | Bisa |
| Mengubah peran melalui form/API pengguna | Tidak tersedia | Tidak tersedia |
| Menghapus superadmin | Ditolak | Ditolak |

Empat menu utama modul baru: Dashboard, Data Luas Lahan Tanam, Referensi Wilayah, Pengguna Admin (superadmin). Menu dan route Pengaturan dihapus. Tautan **Modul KSA** di header atau menu profil membuka fitur lama, dengan navigasinya sendiri. Tema gelap/terang dan logout tetap tersedia.

Route lama KSA data/impor tetap `/admin/ksa-data` dan `/admin/ksa-import`. Dashboard KSA dipindahkan ke `/admin/ksa-dashboard`; referensi `districts` ke `/admin/ksa-region-reference`. Route `/admin/dashboard` dan `/admin/region-reference` sekarang menampilkan modul luas tanam.

## 6. Pengisian dan Excel

- Periode input manual, edit, dan impor maksimal bulan berjalan menurut WIB. Contoh: pada 29 November 2026, November 2026 diperbolehkan; Desember 2026 dan tahun 2027 ditolak. Data disimpan per bulan, bukan per hari. Batas dihitung otomatis dari tanggal saat permintaan diproses. File impor yang berisi periode mendatang ditolak dengan nomor baris untuk diperbaiki, termasuk saat mengirim langsung ke API penyimpanan.
- Satu data untuk satu kecamatan pada satu bulan. Periode disimpan sebagai tanggal pertama bulan, misalnya `2026-10-01`, dan ditampilkan sebagai Oktober 2026.
- Luas dalam hektare, 0–9.999.999.999,99, maksimum dua desimal. Nol adalah data valid; tidak ada data ditampilkan terpisah.
- Keterangan opsional, maksimum 500 karakter.
- Edit menggunakan ID baris. Duplikasi kecamatan/bulan ditolak database, termasuk saat dua pengguna menyimpan bersamaan.
- Edit kode kecamatan memperbarui relasi data melalui cascade. Hapus kecamatan yang masih digunakan akan ditolak.
- Admin yang masih menjadi penginput data KSA/luas tanam tidak dapat dihapus. Riwayat aktivitas tetap disimpan saat akun tanpa keterkaitan data dihapus.

Unduh template dari halaman Data Luas Lahan Tanam. Isi sheet **Data Luas Tanam** dengan Kode Kecamatan, Tahun, Bulan, Luas Tanam (ha), Nama Pelapor, dan Keterangan. Nama kecamatan diisi otomatis dari kode pada preview dan penyimpanan. Gunakan sheet **Referensi Kecamatan** dan **Petunjuk** sebagai bantuan; kolom nama pada sheet referensi hanya sebagai panduan pemilihan kode.

| Kolom Excel | Aturan |
|---|---|
| Kode Kecamatan | Teks, sama persis dengan referensi. Pertahankan nol di depan. |
| Tahun | Mulai 1900 sampai tahun berjalan; bulan pada tahun berjalan tidak boleh melewati bulan saat ini (WIB). |
| Bulan | 1–12 atau nama lengkap bulan Indonesia |
| Luas Tanam (ha) | Contoh: `25,5`, `25.5`, atau `1.234,56`. `1.234` tidak dianggap 1234. |
| Nama Pelapor | Opsional, maksimum 100 karakter; dapat berbeda dari akun admin penginput. |
| Keterangan | Opsional, maksimum 500 karakter |

Dukungan: `.xlsx` dan `.xls`, maksimum **10 MB / 5.000 baris per file**. Pecah file yang melebihi batas.

Alur: pilih file → preview → Lanjut ke Simpan → Selesai. Preview tidak menyimpan data. Saat penyimpanan, semua baris divalidasi kembali. Baris invalid/duplikat dilewati; hasil akhir menunjukkan jumlah benar-benar tersimpan, dilewati, dan gagal. Permintaan ulang dengan ID proses yang sama tidak menggandakan data maupun jumlah proses impor. ID ini dipertahankan selama halaman impor masih terbuka; setelah memuat ulang, constraint unik tetap melindungi data, tetapi proses menjadi permintaan baru.

File Excel dan template tidak disimpan di database. Tabel luas tanam tidak memiliki `sumber_input` atau `nama_file`. Log menyimpan ringkasan hasil impor dan referensi baris untuk audit, tanpa menyimpan file Excel.

Export Data mengikuti filter **yang sudah diterapkan** dan pencarian aktif, mencakup semua hasil, bukan hanya halaman tabel. Batas 100.000 baris per ekspor; jika lebih, aplikasi meminta filter dipersempit, bukan memotong hasil diam-diam. Ekspor memakai snapshot database yang sama sepanjang pengambilan data.

Tampilan luas tanam dan hasil ekspor menggunakan titik desimal tanpa pemisah ribuan, misalnya 2.5 atau 1234.56. Input 2,5 maupun 2.5 tetap diterima. Kolom luas pada ekspor XLSX disimpan sebagai teks bertitik agar tampil konsisten; jika akan dihitung dengan rumus Excel, konversikan kolom teks tersebut ke angka menggunakan titik sebagai pemisah desimal. Nilai di database tetap numerik. File ekspor dapat diimpor kembali tanpa mengubah nilainya.

## 7. Membaca dashboard

- Tahun memengaruhi grafik tren dan perbandingan.
- Bulan memengaruhi perbandingan dan ringkasan; tren tetap satu tahun penuh.
- Kecamatan membatasi data yang ditampilkan.
- Total Data = jumlah baris sesuai filter; Kecamatan dengan data = jumlah kecamatan unik dalam hasil.
- Periode Aktif = rentang periode yang memiliki data pada hasil filter.
- Import Berhasil = jumlah proses dengan setidaknya satu baris tersimpan dan tanpa kegagalan teknis. Baris invalid/duplikat yang dilewati tidak menggagalkan proses. Satu proses dihitung sekali bila memiliki data tersimpan yang sesuai filter.
- Impor yang seluruh barisnya dilewati tidak menambah jumlah impor berhasil. Impor dengan kegagalan teknis sebagian dicatat terpisah.
- Aktivitas Terbaru selalu memuat 10 aktivitas terakhir modul luas tanam dari semua periode; tidak ikut filter grafik.
- Ekspor dan unduh template menghasilkan file, tanpa pop-up berhasil tambahan. Impor memakai halaman Selesai. Tambah/edit/hapus memakai modal berhasil setelah konfirmasi backend.

## 8. Backend machine learning lama

Modul luas tanam tidak memerlukan perubahan model ML. Paket `ml-pare-hurip-main(2).zip` yang Anda berikan tetap digunakan terpisah untuk endpoint prediksi lama. Jalankan backend sesuai README paket tersebut dan sesuaikan `ML_API_URL` dengan URL backend, misalnya `http://localhost:8000`. Halaman prediksi membutuhkan data/model dan layanan ML yang tersedia; modul administrasi luas tanam hanya membutuhkan Next.js dan Supabase.

## 9. Jika muncul masalah

| Gejala | Pemeriksaan |
|---|---|
| Koneksi Supabase belum diatur | Isi `.env.local`, lalu restart Next.js. |
| Login berhasil di Auth tetapi akses admin tidak muncul | Pastikan ada baris `profiles` dengan ID Auth yang sama dan role admin/superadmin; jalankan migrasi RLS. |
| Struktur database belum siap | Jalankan `001_luas_tanam.sql`, lalu muat ulang halaman. |
| Gagal menambah akun / sinkronisasi profil | Periksa service-role key pada server dan trigger `ph_sync_auth_profile` pada `auth.users`. Jangan hapus trigger untuk memaksa operasi berhasil. |
| Duplikat kecamatan dan periode | Edit data yang sudah ada atau pilih periode/kecamatan lain. |
| Tidak dapat menghapus kecamatan/akun | Masih ada data terkait. Pesan aplikasi menjelaskan hubungan yang menghalangi. |
| API prediksi tidak merespons | Jalankan backend ML lama dan periksa `ML_API_URL`. |
| `CREATE ... already exists` saat menjalankan SQL awal | Skrip `000` hanya untuk database kosong. Pada skema yang sudah ada, jalankan migrasi `001`. |

## 10. Status pemeriksaan

Lihat `docs/HASIL_PENGUJIAN.md` untuk perintah, hasil, dan batas verifikasi. Pengujian database menggunakan PostgreSQL lokal melalui PGlite dengan skema Auth minimal khusus tes. Ini bukan koneksi ke akun Supabase Anda. Tidak ada migrasi yang dijalankan pada database produksi, tidak ada akun nyata yang dibuat, dan tidak ada perubahan pada backend ML.

Referensi teknis: [Supabase user management](https://supabase.com/docs/guides/auth/managing-user-data), [Admin updateUserById](https://supabase.com/docs/reference/javascript/auth-admin-updateuserbyid).

## 11. Pembaruan template kode kecamatan dan nama pelapor

Jalankan **supabase/migrations/003_nama_pelapor.sql** di SQL Editor Supabase setelah migrasi 001 dan 002. Skrip menambahkan kolom nullable **nama_pelapor** dan RPC penyimpanan manual; dapat dijalankan ulang tanpa menghapus data lama. Source aplikasi tidak menjalankan migrasi otomatis. Sebelum migrasi, simpan manual menampilkan pesan agar migrasi dijalankan, sehingga nama pelapor tidak hilang diam-diam.

Form tambah/edit meminta Nama Pelapor (1–100 karakter) yang boleh berbeda dari admin. Identitas admin tetap tersimpan terpisah pada **created_by**. Nama pelapor tampil di tabel admin dan ekspor admin; tidak ditambahkan ke halaman publik. Data lama/impor boleh kosong dan ditampilkan sebagai tanda —. Saat data tersebut diedit melalui form manual, isi nama pelapor sebelum menyimpan.

Unduh ulang template. Sheet input tidak memiliki kolom Kecamatan; kolom Nama Pelapor tersedia dan ikut disimpan saat impor. Nama kecamatan selalu ditentukan berdasarkan Kode Kecamatan dari referensi database, termasuk saat penyimpanan ulang setelah preview. File lama yang masih memiliki kolom Kecamatan tetap dapat dibaca; nilai nama dari file tidak menjadi acuan. Kode tidak terdaftar ditandai invalid dan dilewati oleh database. Nol di awal kode harus dipertahankan sebagai teks.

## 12. Pembatalan dan pemulihan migrasi 003

Skrip ini disiapkan untuk antisipasi, bukan dijalankan otomatis. Skrip berada di folder supabase, di luar migrations.

- Pembatalan: jalankan seluruh isi **supabase/rollback_003_nama_pelapor.sql** melalui SQL Editor Supabase dengan akun pemilik proyek. Nama pelapor dicadangkan ke tabel privat **parehurip_backup.migration_003_nama_pelapor**, lalu fungsi ph_lahan_save_reporter dan ph_lahan_import_reporter (migrasi 004), constraint ph_nama_pelapor_valid, dan kolom nama_pelapor dihapus. Baris luas tanam, akun penginput, referensi, dan log tetap dipertahankan. Skrip menggunakan transaksi dan dapat diulang.
- Setelah pembatalan, aplikasi versi sekarang akan menolak simpan manual/impor karena RPC nama pelapor telah dihapus. Kembalikan kode form/API ke versi sebelum fitur Nama Pelapor, atau aktifkan kembali migrasi 003. Skrip ini hanya membatalkan perubahan database, tidak mengubah source aplikasi. Template tetap dapat diunduh, tetapi penyimpanan impor versi sekarang membutuhkan migrasi 003 dan 004.
- Mengaktifkan kembali: jalankan **supabase/migrations/003_nama_pelapor.sql**, lalu **supabase/migrations/004_import_nama_pelapor.sql**, kemudian **supabase/restore_003_nama_pelapor.sql**. Pemulihan hanya mengisi nama pada baris yang masih ada dan kolomnya NULL; tidak menimpa nama baru atau menghidupkan kembali baris yang dihapus.
- Cadangan tidak dibuka untuk pengguna anonim/admin aplikasi dan tetap disimpan setelah pemulihan. Rollback berikutnya memperbarui cadangan nama yang terisi; nilai NULL tidak menghapus cadangan sebelumnya.
- Skrip sengaja tidak memakai CASCADE. Jika Anda menambahkan dependensi lain pada kolom/fungsi ini, rollback dapat ditolak; transaksi tidak diterapkan sebagian. Jika SQL Editor menyisakan transaksi gagal, jalankan ROLLBACK; sebelum mencoba lagi.

Migrasi/rollback/pemulihan diuji menggunakan PostgreSQL lokal melalui PGlite, bukan dijalankan pada proyek Supabase Anda.

## 13. Nama Pelapor pada template dan impor Excel

Jalankan **supabase/migrations/004_import_nama_pelapor.sql** setelah migrasi 003. Jika 003 sudah terpasang, cukup jalankan 004; jangan menjalankan schema awal atau rollback untuk pembaruan ini. Migrasi 004 menambahkan RPC impor yang menyimpan nama pelapor dalam transaksi yang sama dengan data dan log, tanpa mengubah data lama.

Unduh ulang template untuk memperoleh kolom Nama Pelapor sebelum Keterangan. Nilai ditampilkan pada preview, tabel admin, dan ekspor. Nama bersifat opsional saat impor, maksimal 100 karakter; spasi tepi dibuang. Baris dengan nama terlalu panjang ditandai invalid/dilewati. File lama tanpa kolom ini tetap diterima dengan nilai NULL. Data duplikat tidak menimpa nama pelapor yang sudah tersimpan. Nama kecamatan tetap diambil otomatis dari kode. Akun admin penginput tetap dicatat terpisah.

Skrip rollback_003 terbaru juga menghapus RPC impor dari migrasi 004 sebelum menghapus kolom nama pelapor; cadangannya mencakup nama dari input manual maupun Excel. Gunakan skrip rollback versi terbaru bila diperlukan.

## 14. Rekap publik memakai kondisi bulan terbaru

Pada halaman publik, pilihan Semua Bulan menampilkan tren bulanan sepanjang tahun, tetapi ringkasan, perbandingan kecamatan, tabel, insight, dan CSV memakai bulan terakhir yang memiliki data pada tahun/kecamatan pilihan. Contoh: jika Januari 100 ha dan Desember 101 ha, rekap Desember adalah 101 ha, bukan 201 ha. Jika bulan dipilih langsung, rekap memakai bulan pilihan meski belum ada laporan.

Kecamatan tanpa laporan pada bulan rekap tidak diberi nilai dari bulan sebelumnya. Total hanya mencakup laporan pada bulan yang sama; angka 0 tetap dianggap laporan. Label dan unduhan menyebut bulan rekap yang sebenarnya. API memakai RPC bulanan yang sudah ada; tidak ada migrasi baru atau perubahan data tersimpan untuk pembaruan ini.
