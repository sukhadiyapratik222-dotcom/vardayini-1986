import { getPaymentsByOrderId } from "@/lib/payments";

export const dynamic = "force-dynamic";

export async function GET(request: Request, { params }: { params: Promise<{ orderId: string }> }) {
  try {
    const { orderId } = await params;
    const idNum = parseInt(orderId, 10);
    if (isNaN(idNum) || idNum <= 0) {
      return Response.json({ success: false, error: "Invalid order ID." }, { status: 400 });
    }

    const payments = await getPaymentsByOrderId(idNum);
    return Response.json({ success: true, payments, count: payments.length });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Failed to retrieve order payments." }, { status: 500 });
  }
}
