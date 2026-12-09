import { NextResponse } from "next/server";
import { getSqliteDb } from "@/db";
import { ensureSeeded } from "@/db/seed";
import { requireAdmin } from "@/lib/auth";
import { recordCustomerNotification } from "@/lib/notifications";
import { readJsonSafe } from "@/lib/validation";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  await ensureSeeded();
  const auth = await requireAdmin(request);
  if (auth.error) return auth.error;

  const sqlite = getSqliteDb();
  const rows = sqlite
    .prepare(
      `SELECT id, user_id, type, title, message, order_number, action_url, created_at
       FROM customer_notifications
       ORDER BY id DESC
       LIMIT 100`
    )
    .all() as any[];

  return NextResponse.json({
    success: true,
    notifications: rows.map((r) => ({
      id: r.id,
      userId: r.user_id ?? null,
      isBroadcast: r.user_id === null,
      type: r.type,
      title: r.title,
      message: r.message,
      orderNumber: r.order_number ?? null,
      actionUrl: r.action_url ?? null,
      createdAt: r.created_at,
    })),
  });
}

export async function POST(request: Request) {
  await ensureSeeded();
  const auth = await requireAdmin(request);
  if (auth.error) return auth.error;

  const body = await readJsonSafe<{
    title?: string;
    message?: string;
    type?: "promo" | "offer" | "system" | "order_update" | "pickup_ready";
    userId?: number | null;
    actionUrl?: string | null;
  }>(request);

  if (!body || !body.title?.trim() || !body.message?.trim()) {
    return NextResponse.json({ error: "title and message are required" }, { status: 400 });
  }

  const id = await recordCustomerNotification({
    userId: body.userId ?? null,
    type: body.type || "promo",
    title: body.title.trim(),
    message: body.message.trim(),
    actionUrl: body.actionUrl?.trim() || null,
  });

  return NextResponse.json(
    {
      success: true,
      id,
      message: body.userId
        ? "Notification sent to customer."
        : "Broadcast notification sent to all customers.",
    },
    { status: 201 }
  );
}

export async function DELETE(request: Request) {
  await ensureSeeded();
  const auth = await requireAdmin(request);
  if (auth.error) return auth.error;

  const url = new URL(request.url);
  const idNum = Number(url.searchParams.get("id") || "0");
  if (!idNum || idNum <= 0) {
    return NextResponse.json({ error: "Valid notification id is required" }, { status: 400 });
  }

  const sqlite = getSqliteDb();
  sqlite.prepare("DELETE FROM customer_notification_reads WHERE notification_id = ?").run(idNum);
  sqlite.prepare("DELETE FROM customer_notifications WHERE id = ?").run(idNum);

  try {
    const { deleteCustomerNotificationFromMongo } = await import("@/lib/mongodb");
    await deleteCustomerNotificationFromMongo(idNum);
  } catch {}

  return NextResponse.json({ success: true, deletedId: idNum });
}
