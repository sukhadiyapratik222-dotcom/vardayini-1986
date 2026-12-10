import { getPaymentById } from "@/lib/payments";
import { getAuthUser } from "@/lib/auth";

export const dynamic = "force-dynamic";

export async function GET(request: Request, { params }: { params: Promise<{ paymentId: string }> }) {
  try {
    const { paymentId } = await params;
    const idNum = parseInt(paymentId, 10);
    if (isNaN(idNum) || idNum <= 0) {
      return Response.json({ success: false, error: "Invalid payment ID." }, { status: 400 });
    }

    const payment = await getPaymentById(idNum);
    if (!payment) {
      return Response.json({ success: false, error: "Payment not found." }, { status: 404 });
    }

    return Response.json({ success: true, payment });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Failed to retrieve payment." }, { status: 500 });
  }
}
