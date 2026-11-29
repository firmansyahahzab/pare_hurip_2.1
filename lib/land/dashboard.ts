import type { DashboardData, Filters } from "./domain";

export type DashboardSourceData = Omit<DashboardData, "snapshotMonth">;

/** Rekap satu bulan, dengan riwayat tahunan tetap tersedia untuk grafik tren. */
export async function loadAdminLandDashboard(
 filters: Filters,
 fetchDashboard: (filters: Filters) => Promise<DashboardSourceData>
): Promise<DashboardData> {
 const history = await fetchDashboard(filters);
 const latest = Math.max(0, ...history.trend.filter(row => row.records > 0).map(row => row.month));
 const snapshotMonth = filters.month ? Number(filters.month) : latest || null;
 if (filters.month || snapshotMonth === null) return { ...history, snapshotMonth };
 const snapshot = await fetchDashboard({ ...filters, month: String(snapshotMonth) });
 return { ...snapshot, trend: history.trend, snapshotMonth };
}
