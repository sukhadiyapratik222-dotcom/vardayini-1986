import { verifyPayment } from "@/lib/payments";
import { readJsonSafe } from "@/lib/validation";

export const dynamic = "force-dynamic";

export async function POST(request: Request) {
  try {
    const body = await readJsonSafe(request);
    if (!body || typeof body !== "object") {
      return Response.json({ success: false, error: "Invalid verification payload." }, { status: 400 });
    }

    const { paymentId, transactionId, status, signature, gatewayResponse } = body as Record<string, any>;

    if (!paymentId && !transactionId) {
      return Response.json(
        { success: false, error: "Either 'paymentId' or 'transactionId' is required for verification." },
        { status: 400 }
      );
    }

    const targetStatus = status === "Cancelled" ? "Cancelled" : status === "Failed" ? "Failed" : "Success";

    const result = await verifyPayment({
      paymentId: paymentId ? Number(paymentId) : undefined,
      transactionId: transactionId ? String(transactionId) : undefined,
      status: targetStatus,
      signature: signature ? String(signature) : undefined,
      gatewayResponse,
    });

    return Response.json({ success: true, payment: result });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Payment verification failed." }, { status: 400 });
  }
}
