import { listPayments } from "@/lib/payments";
import { requireAdmin } from "@/lib/auth";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  try {
    const adminAuth = await requireAdmin(request);
    if (adminAuth.error) {
      return Response.json({ success: false, error: adminAuth.error }, { status: 403 });
    }

    const { searchParams } = new URL(request.url);
    const search = searchParams.get("search") || undefined;
    const status = searchParams.get("status") || undefined;
    const method = searchParams.get("method") || undefined;
    const startDate = searchParams.get("startDate") || undefined;
    const endDate = searchParams.get("endDate") || undefined;
    const page = parseInt(searchParams.get("page") || "1", 10);
    const limit = parseInt(searchParams.get("limit") || "25", 10);
    const format = searchParams.get("format");

    const result = await listPayments({
      search,
      status,
      method,
      startDate,
      endDate,
      page,
      limit,
    });

    if (format === "csv") {
      const headers = [
        "Payment ID",
        "Order Number",
        "Customer Name",
        "Customer Phone",
        "Payment Method",
        "Transaction ID",
        "Amount (INR)",
        "Status",
        "Refund Amount",
        "Date",
      ];
      const rows = result.payments.map((p) => [
        p.id,
        `"${p.orderNumber || ""}"`,
        `"${(p.customerName || "").replace(/"/g, '""')}"`,
        `"${p.customerPhone || ""}"`,
        p.paymentMethodLabel || p.paymentMethod,
        `"${p.transactionId || ""}"`,
        p.amount.toFixed(2),
        p.paymentStatus,
        p.refundAmount?.toFixed(2) || "0.00",
        `"${p.paymentDate || p.createdAt || ""}"`,
      ]);

      const csvContent = [headers.join(","), ...rows.map((r) => r.join(","))].join("\n");
      return new Response(csvContent, {
        headers: {
          "Content-Type": "text/csv; charset=utf-8",
          "Content-Disposition": `attachment; filename="vardayini_payments_${new Date().toISOString().slice(0, 10)}.csv"`,
        },
      });
    }

    return Response.json({ success: true, ...result });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Failed to load payment transactions." }, { status: 500 });
  }
}
