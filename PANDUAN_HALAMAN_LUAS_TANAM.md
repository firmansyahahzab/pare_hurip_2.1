# Halaman publik Luas Lahan Tanam

Halaman baru: http://localhost:3000/luas-lahan-tanam.
Menu **Luas Lahan Tanam** tersedia di navigasi desktop dan ponsel, termasuk dari beranda.

## Mengaktifkan pada proyek yang adminnya sudah berjalan

1. Gunakan source proyek ini dan konfigurasi `.env.local` proyek Anda yang sudah terhubung ke Supabase. Jangan membagikan file rahasia tersebut.
2. Di SQL Editor Supabase yang sama dengan halaman admin, jalankan **`supabase/migrations/002_luas_tanam_public.sql`**. Jalankan setelah migrasi `001_luas_tanam.sql`; tidak perlu mengulang schema awal pada database yang sudah berjalan. Migrasi baru tidak menghapus data dan dapat dijalankan ulang.
3. Pasang dependensi jika belum tersedia: `pnpm install --frozen-lockfile` (menggunakan versi pnpm pada `package.json`). Alternatif: `npm install`.
4. Jalankan `pnpm dev` atau `npm run dev`, lalu buka URL halaman di atas.
5. Tambahkan/edit/impor data di **Admin → Data Luas Lahan Tanam**. Kembali ke tab halaman publik atau klik **Perbarui data**. Pilih tahun/bulan/kecamatan yang sesuai dan klik **Terapkan Filter**.

Untuk database baru, ikuti panduan awal proyek terlebih dahulu, kemudian jalankan migrasi publik di langkah 2.

## Perilaku data

- Sumber yang sama dengan admin: tabel `kecamatan` dan `luas_lahan_tanam`. Tidak ada data contoh dalam halaman produksi.
- Tahun awal/reset mengikuti tahun terbaru yang memiliki data. Bila database kosong, menggunakan tahun berjalan di Asia/Jakarta.
- Saat Semua Bulan dipilih, grafik tren menampilkan nilai tiap bulan selama tahun terpilih. Ringkasan, grafik perbandingan, tabel, insight, dan CSV memakai satu bulan terbaru yang memiliki data dalam pilihan tahun/kecamatan tersebut. Jika Desember memiliki data, rekap menggunakan Desember.
- Jika bulan dipilih secara eksplisit, seluruh hasil memakai bulan itu. Bulan kosong tidak diganti dengan bulan lain.
- Total hektare adalah jumlah luas antar-kecamatan pada bulan yang sama, bukan akumulasi antarbulan. Kecamatan yang belum melapor pada bulan rekap ditampilkan sebagai Belum ada data, tanpa membawa nilai bulan sebelumnya. Nilai 0 ha tetap laporan valid.
- Judul rekap dan isi/nama berkas CSV menyebut bulan aktual. Jumlah kecamatan dengan data membantu menunjukkan kelengkapan total sementara.
- Angka luas ditampilkan dengan titik desimal tanpa pemisah ribuan (contoh 2.5 atau 1234.56), termasuk isi unduhan CSV.
- Data kosong dibedakan dari nilai 0 ha. Persentase tidak tersedia bila total nol atau tidak ada data.
- Tabel menampilkan 5 kecamatan per halaman. Unduhan CSV mencakup seluruh kecamatan yang sesuai filter, termasuk yang belum memiliki data, dan dapat dibuka dengan Excel.
- Tanggal pembaruan adalah aktivitas terbaru modul luas tanam secara keseluruhan; waktu ditampilkan dalam WIB.
- Label instansi mengikuti desain: Dinas Pertanian Kota Tasikmalaya.
- Halaman memuat ulang data saat tab mendapat fokus dan menyediakan tombol pembaruan manual; bukan langganan Supabase Realtime.

## Akses

`GET /api/public/land?year=2024&month=1&district=kode-wilayah` dapat dibaca tanpa login.
Parameter bersifat opsional. Endpoint menggunakan RPC `ph_public_lahan_dashboard` dengan anon key yang sudah digunakan proyek.
API menambahkan snapshotMonth untuk bulan rekap. Saat Semua Bulan dipilih dan tersedia data, API membaca tren tahunan lalu meminta RPC untuk bulan terbaru; hasil tahunan tidak dipakai sebagai total rekap. Perbaikan ini tidak membutuhkan migrasi database baru.

RPC hanya mengembalikan agregat dan referensi wilayah. Identitas admin, email, catatan internal, dan rincian aktivitas tidak dikirim ke publik.
Hak baca tabel privat serta hak tambah/edit/hapus admin tetap seperti sebelumnya; tidak perlu memberikan service-role key ke browser.

## Pemeriksaan

- `npm run typecheck`
- `npm test` — termasuk uji database PostgreSQL lokal melalui PGlite untuk alur input/edit/impor/hapus admin → agregat publik, filter, pembatasan akses, nilai nol, dan CSV.
- `npm run build`

Pengujian visual tambahan: jalankan aplikasi, lalu `node tests/browser-public-land.mjs` (Edge di Windows). Gunakan environment `QA_ORIGIN` bila port aplikasi berbeda dan `BROWSER_PATH` untuk lokasi browser alternatif. Pengujian ini memakai profil browser terpisah dan mencegat API dengan database PGlite berisi data uji; tidak mengubah database Supabase. Tangkapan layar disimpan di `artifacts/`.

File utama yang ditambahkan: halaman di `app/(public)/luas-lahan-tanam`, komponen `components/land/PublicLandDashboard.tsx` beserta CSS module, API `app/api/public/land/route.ts`, helper `lib/land/public.ts`, dan migrasi `002_luas_tanam_public.sql`.
