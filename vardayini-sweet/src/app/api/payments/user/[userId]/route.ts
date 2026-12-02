import { getPaymentsByUserId } from "@/lib/payments";
import { getAuthUser } from "@/lib/auth";

export const dynamic = "force-dynamic";

export async function GET(request: Request, { params }: { params: Promise<{ userId: string }> }) {
  try {
    const auth = await getAuthUser(request);
    if (!auth) {
      return Response.json({ success: false, error: "Unauthorized" }, { status: 401 });
    }

    const { userId } = await params;
    const idNum = parseInt(userId, 10);
    if (isNaN(idNum) || idNum <= 0) {
      return Response.json({ success: false, error: "Invalid user ID." }, { status: 400 });
    }

    if (auth.id !== idNum && auth.role !== "admin" && auth.role !== "super_admin") {
      return Response.json({ success: false, error: "Forbidden" }, { status: 403 });
    }

    const payments = await getPaymentsByUserId(idNum);
    return Response.json({ success: true, payments, count: payments.length });
  } catch (error: any) {
    return Response.json({ success: false, error: error?.message || "Failed to retrieve user payments." }, { status: 500 });
  }
}
