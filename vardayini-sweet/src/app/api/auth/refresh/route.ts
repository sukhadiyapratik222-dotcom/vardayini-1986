import { getAuthUser, setAuthCookie } from "@/lib/auth";
import { NextResponse } from "next/server";

export const dynamic = "force-dynamic";

export async function POST(request: Request) {
  const auth = await getAuthUser(request);
  if (!auth) {
    return NextResponse.json({ error: "Unauthorized or expired session" }, { status: 401 });
  }

  const token = await setAuthCookie(auth.id, {
    email: auth.email,
    phone: auth.phone,
    role: auth.role,
    name: auth.name,
  });

  return NextResponse.json({
    success: true,
    token,
    expiresInDays: 14,
    expiresAt: Date.now() + 14 * 24 * 60 * 60 * 1000,
    user: {
      id: auth.id,
      name: auth.name,
      email: auth.email,
      phone: auth.phone,
      role: auth.role,
    },
  });
}
