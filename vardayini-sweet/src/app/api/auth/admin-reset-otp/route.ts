import bcrypt from "bcryptjs";
import { eq } from "drizzle-orm";
import { db } from "@/db";
import { users } from "@/db/schema";
import { ensureSeeded } from "@/db/seed";
import { sendOTP, verifyOTP } from "@/lib/otp-service";
import { readJsonSafe } from "@/lib/validation";
import { syncUserToMysql } from "@/lib/mysql";

export const dynamic = "force-dynamic";

const AUTHORIZED_ADMIN_PHONE = "6352119329";

export async function POST(request: Request) {
  await ensureSeeded();
  const body = await readJsonSafe<{
    action?: "send" | "reset";
    phone?: string;
    email?: string;
    otp?: string;
    otpProof?: string;
    newPassword?: string;
  }>(request);

  if (!body || !body.action) {
    return Response.json({ error: "Invalid request payload." }, { status: 400 });
  }

  const digits = (body.phone || "").replace(/\D/g, "");
  const cleanPhone = digits.length >= 10 ? digits.slice(-10) : digits;
  if (cleanPhone !== AUTHORIZED_ADMIN_PHONE) {
    return Response.json(
      { error: "Forbidden: Only authorized phone 6352119329 can reset the admin password." },
      { status: 403 }
    );
  }

  if (body.action === "send") {
    const res = await sendOTP(AUTHORIZED_ADMIN_PHONE, "reset", { length: 4 });
    if (!res.success) {
      return Response.json(
        { error: res.error || "Failed to send OTP." },
        { status: 400 }
      );
    }
    return Response.json({
      success: true,
      otpProof: res.otpProof,
      message: "OTP sent to 6352119329.",
    });
  }

  if (body.action === "reset") {
    const email = (body.email || "").trim().toLowerCase();
    const otp = (body.otp || "").trim();
    const newPassword = body.newPassword || "";

    if (!email) {
      return Response.json({ error: "Admin email is required." }, { status: 400 });
    }
    if (!otp) {
      return Response.json({ error: "OTP is required." }, { status: 400 });
    }
    if (newPassword.length < 8) {
      return Response.json(
        { error: "New password must be at least 8 characters." },
        { status: 400 }
      );
    }

    const verifyRes = await verifyOTP(
      AUTHORIZED_ADMIN_PHONE,
      otp,
      "reset",
      body.otpProof
    );
    if (!verifyRes.success) {
      return Response.json(
        { error: verifyRes.error || "Invalid or expired OTP." },
        { status: 400 }
      );
    }

    const [user] = await db
      .select()
      .from(users)
      .where(eq(users.email, email))
      .limit(1);

    if (!user || (user.role !== "admin" && user.role !== "super_admin")) {
      return Response.json(
        { error: "No admin account found for this email." },
        { status: 404 }
      );
    }

    const passwordHash = await bcrypt.hash(newPassword, 10);
    await db
      .update(users)
      .set({ passwordHash, mustChangePassword: false })
      .where(eq(users.id, user.id));

    try {
      const { syncUserToMongo } = await import("@/lib/mongodb");
      await syncUserToMongo({
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        passwordHash,
        role: user.role,
      });
    } catch {}

    await syncUserToMysql({
      id: user.id,
      name: user.name,
      email: user.email,
      phone: user.phone,
      passwordHash,
      role: user.role,
    });

    return Response.json({
      success: true,
      message: "Admin password changed successfully. You can now sign in.",
    });
  }

  return Response.json({ error: "Unsupported action." }, { status: 400 });
}
