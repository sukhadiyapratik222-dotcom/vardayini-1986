import { refundPayment } from "@/lib/payments";
import { requireAdmin } from "@/lib/auth";
import { readJsonSafe } from "@/lib/validation";

export const dynamic = "force-dynamic";

export async function POST(request: Request) {
  try {
    const adminAuth = await requireAdmin(request);
    if (adminAuth.error) {
      return Response.json({ success: false, error: adminAuth.error }, { status: 403 });
    }

    const body = await readJsonSafe(request);
    if (!body || typeof body !== "object") {
      return Response.json({ success: false, error: "Invalid refund payload." }, { status: 400 });
    }

    const { paymentId, amount, reason } = body as Record<string, any>;
    if (!paymentId) {
      return Response.json({ success: false, error: "Missing required field: 'paymentId'." }, { status: 400 });
    }

    const result = await refundPayment({
      paymentId: Number(paymentId),
      amount: amount !== undefined ? Number(amount) : undefined,
      reason: reason ? String(reason) : undefined,
      adminUser: adminAuth.user ? `${adminAuth.user.name} (${adminAuth.user.email})` : "Admin",
    });

    return Response.json({ success: true, refund: result });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Refund processing failed." }, { status: 400 });
  }
}
