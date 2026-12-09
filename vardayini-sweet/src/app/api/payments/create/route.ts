import { createPayment } from "@/lib/payments";
import { getAuthUser } from "@/lib/auth";
import { readJsonSafe } from "@/lib/validation";

export const dynamic = "force-dynamic";

export async function POST(request: Request) {
  try {
    const body = await readJsonSafe(request);
    if (!body || typeof body !== "object") {
      return Response.json({ success: false, error: "Invalid request payload." }, { status: 400 });
    }

    const { orderId, paymentMethod, amount, gatewayDetails } = body as Record<string, any>;
    if (!orderId || !paymentMethod) {
      return Response.json(
        { success: false, error: "Missing required fields: 'orderId' and 'paymentMethod' are mandatory." },
        { status: 400 }
      );
    }

    const authUser = await getAuthUser(request);
    const userId = authUser?.id ?? (body.userId ? Number(body.userId) : null);

    const result = await createPayment({
      orderId: Number(orderId),
      paymentMethod: String(paymentMethod),
      amount: amount !== undefined ? Number(amount) : undefined,
      userId,
      gatewayDetails,
    });

    return Response.json({ success: true, payment: result }, { status: 201 });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Failed to initiate payment." }, { status: 400 });
  }
}
