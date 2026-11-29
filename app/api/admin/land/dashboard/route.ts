import { NextResponse } from "next/server";
import { loadAdminLandDashboard, type DashboardSourceData } from "@/lib/land/dashboard";
import { guarded, rpc, readFilters, RequestError } from "@/lib/land/server";
export async function GET(req: Request) { return guarded(req, async () => {
 const f = readFilters(req); if (!f.year) throw new RequestError("Pilih tahun.");
 return NextResponse.json(await loadAdminLandDashboard(f, selected => rpc<DashboardSourceData>("ph_lahan_dashboard", { p_year: Number(selected.year), p_month: selected.month ? Number(selected.month) : null, p_district: selected.district || null })));
}); }
