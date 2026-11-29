import { NextResponse } from "next/server";
import { guarded, rpc, jsonBody, RequestError } from "@/lib/land/server";
import { currentPeriod, futurePeriodRows, normalizeRow, periodLabel, previewRows, resolveImportRegions, uuidValid, type Options, type RawRow } from "@/lib/land/domain";
import { parseExcel } from "@/lib/land/excel";
export const runtime = "nodejs";
function checkImportPeriods(rows: RawRow[]) {
 const now = new Date();
 const future = futurePeriodRows(rows, now);
 if (future.length) {
  const numbers = future.slice(0, 5).map(row => row.row_number).join(", ");
  throw new RequestError("Periode tidak boleh melewati bulan berjalan (" + periodLabel(currentPeriod(now)) + ", WIB). Perbaiki baris " + numbers + (future.length > 5 ? " dan " + (future.length - 5) + " baris lainnya" : "") + " sebelum mengimpor data.");
 }
}
export async function POST(req: Request) { return guarded(req, async () => {
 if (req.headers.get("content-type")?.includes("multipart/form-data")) {
  if (Number(req.headers.get("content-length") || 0) > 11 * 1024 * 1024) throw new RequestError("File melebihi 10 MB.", 413);
  const form = await req.formData(); const file = form.get("file");
  if (!(file instanceof File)) throw new RequestError("Pilih file Excel terlebih dahulu.");
  const raw = await parseExcel(file);
  checkImportPeriods(raw);
  const [options, existing] = await Promise.all([rpc<Options>("ph_lahan_options"), rpc<{ kode_wilayah: string; periode: string }[]>("ph_lahan_existing", { p_rows: raw })]);
  const resolved = resolveImportRegions(raw, options.regions);
  return NextResponse.json({ rows: previewRows(resolved, options.regions, existing), raw: resolved });
 }
 const b = await jsonBody(req);
 if (!uuidValid(b.requestId) || !Array.isArray(b.rows) || b.rows.length < 1 || b.rows.length > 5000) throw new RequestError("Permintaan impor tidak valid.");
 const rows = b.rows.map(normalizeRow);
 checkImportPeriods(rows);
 const options = await rpc<Options>("ph_lahan_options");
 // Nama wilayah selalu berasal dari referensi server, bukan isian Excel/browser.
 const resolved = resolveImportRegions(rows, options.regions);
 // Database memvalidasi ulang setiap baris, termasuk relasi, duplikasi dan batas angka.
 return NextResponse.json(await rpc("ph_lahan_import_reporter", { p_request: b.requestId, p_rows: resolved }));
}); }
