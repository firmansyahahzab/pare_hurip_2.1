import "server-only";
import * as XLSX from "xlsx";
import { rowsFromMatrix, type Land, type Region } from "./domain";
import { createLandWorkbook } from "./workbook";
import { RequestError } from "./server";
export async function parseExcel(file: File) {
 if (!/\.(xlsx|xls)$/i.test(file.name)) throw new RequestError("Pilih file .xlsx atau .xls.");
 if (!file.size || file.size > 10 * 1024 * 1024) throw new RequestError("Ukuran file harus lebih dari 0 dan maksimum 10 MB.");
 try {
  const book = XLSX.read(await file.arrayBuffer(), { type: "array", sheetRows: 5002, cellFormula: false });
  const sheet = book.Sheets[book.SheetNames.includes("Data Luas Tanam") ? "Data Luas Tanam" : book.SheetNames[0]];
  if (!sheet) throw new Error("Lembar data tidak ditemukan.");
  const range = sheet["!fullref"] ?? sheet["!ref"] ?? "A1";
  if (XLSX.utils.decode_range(range).e.r > 5000) throw new Error("Maksimum 5.000 baris data per impor.");
  return rowsFromMatrix(XLSX.utils.sheet_to_json<unknown[]>(sheet, { header: 1, raw: false, defval: "" }));
 } catch (e) { throw new RequestError(e instanceof Error ? e.message : "File Excel tidak dapat dibaca."); }
}
export function excelResponse(rows: Land[] | null, regions: Region[] = []) {
 const book = createLandWorkbook(rows, regions);
 const bytes = XLSX.write(book, { type: "buffer", bookType: "xlsx" }) as Buffer;
 return new Response(new Uint8Array(bytes), { headers: { "Content-Type": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "Content-Disposition": `attachment; filename="${rows ? "data_luas_lahan_tanam" : "template_luas_lahan_tanam"}.xlsx"`, "Cache-Control": "no-store" } });
}
