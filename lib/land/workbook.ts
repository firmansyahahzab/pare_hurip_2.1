import * as XLSX from "xlsx";
import { currentYear, formatArea, type Land, type Region } from "./domain";
const templateHeaders = ["Kode Kecamatan", "Tahun", "Bulan", "Luas Tanam (ha)", "Nama Pelapor", "Keterangan"];
const exportHeaders = ["Kode Kecamatan", "Kecamatan", "Tahun", "Bulan", "Luas Tanam (ha)", "Nama Pelapor", "Keterangan"];
export function createLandWorkbook(rows: Land[] | null, regions: Region[] = []) {
 const book = XLSX.utils.book_new();
 const matrix: (string | number)[][] = [rows === null ? templateHeaders : exportHeaders];
 if (rows === null && regions.length) {
  const region = regions[0];
  [25.5, 40, 0].forEach((area, index) => matrix.push([
   region.kode_wilayah, Number(currentYear()) - 1, index + 1, area, "Contoh Pelapor",
   "CONTOH PENGISIAN - hapus baris ini sebelum impor",
  ]));
 }
 rows?.forEach(r => matrix.push([r.kode_wilayah, r.nama_kecamatan, Number(r.periode.slice(0, 4)), Number(r.periode.slice(5, 7)), formatArea(Number(r.luas_ha)), r.nama_pelapor ?? "", r.keterangan ?? ""]));
 const sheet = XLSX.utils.aoa_to_sheet(matrix);
 // Teks menjaga pemisah desimal titik pada hasil ekspor di berbagai locale Excel.
 if (rows !== null) rows.forEach((_, index) => { sheet[XLSX.utils.encode_cell({ r: index + 1, c: 4 })].z = "@"; });
 sheet["!cols"] = (rows === null ? [22, 10, 15, 22, 30, 50] : [22, 25, 10, 15, 22, 30, 50]).map(wch => ({ wch }));
 XLSX.utils.book_append_sheet(book, sheet, "Data Luas Tanam");
 if (!rows) {
  XLSX.utils.book_append_sheet(book, XLSX.utils.aoa_to_sheet([["Kode Kecamatan", "Kecamatan"], ...regions.map(r => [r.kode_wilayah, r.nama_kecamatan])]), "Referensi Kecamatan");
  const help = ["Isi sheet Data Luas Tanam. Jangan mengubah judul kolom.", "Isi hanya Kode Kecamatan sebagai teks dari Referensi Kecamatan. Nama kecamatan diisi otomatis oleh sistem berdasarkan kode, sehingga tidak perlu kolom Kecamatan pada sheet Data Luas Tanam.", "Tahun mulai 1900. Bulan: angka 1–12 atau nama bulan Indonesia. Periode maksimal bulan berjalan (WIB); file dengan periode mendatang harus diperbaiki sebelum diimpor.", "Luas dalam hektare: 0 atau lebih, maksimal dua desimal. Contoh 25,5 atau 25.5.", "Format angka Indonesia dengan ribuan: 1.234,56. Jangan memakai 1.234 untuk 1234.", "Nama Pelapor maksimal 100 karakter. Jika kosong, nama pelapor tidak diisi; boleh berbeda dari admin penginput.", "Keterangan opsional, maksimum 500 karakter.", "Satu data per kecamatan per bulan. Duplikat dan baris tidak valid dilewati.", "Maksimum 10 MB dan 5.000 baris per file. Format .xlsx atau .xls.", regions.length ? "Baris 2–4 adalah CONTOH PENGISIAN, bukan data sebenarnya. Hapus seluruh baris contoh sebelum mengisi data Anda dan melakukan impor. Pertahankan judul kolom di baris 1." : "Referensi kecamatan kosong. Tambahkan kecamatan melalui Referensi Wilayah, lalu unduh ulang template untuk memperoleh contoh yang valid.", "Contoh luas: desimal (25.5 ha), bilangan bulat (40 ha), dan nol (0 ha), pada tiga bulan berbeda. Tahun, bulan, dan luas hanya ilustrasi.", "Periksa preview sebelum menyimpan agar data contoh tidak ikut tersimpan."];
  book.Sheets["Referensi Kecamatan"]["!cols"] = [{ wch: 22 }, { wch: 25 }];
  const instructions = XLSX.utils.aoa_to_sheet([["Petunjuk"], ...help.map(t => [t])]);
  instructions["!cols"] = [{ wch: 180 }];
  XLSX.utils.book_append_sheet(book, instructions, "Petunjuk");
 }
 return book;
}
