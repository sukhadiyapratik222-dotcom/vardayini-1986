import { NextResponse } from "next/server";
import { getSqliteDb } from "@/db";
import { ensureSeeded } from "@/db/seed";
import { getAuthUser } from "@/lib/auth";
import { readJsonSafe } from "@/lib/validation";

export const dynamic = "force-dynamic";

export async function GET(request: Request) {
  await ensureSeeded();
  const user = await getAuthUser(request);
  const sqlite = getSqliteDb();

  let rows: any[] = [];
  if (user) {
    rows = sqlite
      .prepare(
        `SELECT cn.*,
                CASE
                  WHEN cn.user_id IS NOT NULL THEN cn.is_read
                  WHEN cnr.id IS NOT NULL THEN 1
                  ELSE 0
                END AS resolved_read
         FROM customer_notifications cn
         LEFT JOIN customer_notification_reads cnr
           ON cnr.notification_id = cn.id AND cnr.user_id = ?
         WHERE cn.user_id = ? OR cn.user_id IS NULL
         ORDER BY cn.id DESC
         LIMIT 50`
      )
      .all(user.id, user.id) as any[];
  } else {
    rows = sqlite
      .prepare(
        `SELECT *, 0 AS resolved_read
         FROM customer_notifications
         WHERE user_id IS NULL
         ORDER BY id DESC
         LIMIT 25`
      )
      .all() as any[];
  }

  const notifications = rows.map((r) => {
    let parsedData: any = null;
    if (r.data) {
      try {
        parsedData = JSON.parse(r.data);
      } catch {
        parsedData = null;
      }
    }
    return {
      id: r.id,
      userId: r.user_id ?? null,
      isBroadcast: r.user_id === null || r.user_id === undefined,
      type: r.type,
      title: r.title,
      message: r.message,
      orderNumber: r.order_number ?? null,
      actionUrl: r.action_url ?? null,
      data: parsedData,
      isRead: Boolean(r.resolved_read),
      createdAt: r.created_at,
    };
  });

  const unreadCount = user ? notifications.filter((n) => !n.isRead).length : 0;

  return NextResponse.json({
    success: true,
    notifications,
    unreadCount,
  });
}

export async function PATCH(request: Request) {
  await ensureSeeded();
  const user = await getAuthUser(request);
  if (!user) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  const body = await readJsonSafe<{ notificationId?: number; markAll?: boolean }>(request);
  if (!body) {
    return NextResponse.json({ error: "Invalid JSON payload" }, { status: 400 });
  }

  const sqlite = getSqliteDb();

  if (body.markAll) {
    sqlite
      .prepare("UPDATE customer_notifications SET is_read = 1 WHERE user_id = ?")
      .run(user.id);
    const broadcasts = sqlite
      .prepare("SELECT id FROM customer_notifications WHERE user_id IS NULL")
      .all() as { id: number }[];
    const insertRead = sqlite.prepare(
      "INSERT OR IGNORE INTO customer_notification_reads (notification_id, user_id, read_at) VALUES (?, ?, datetime('now'))"
    );
    for (const b of broadcasts) {
      insertRead.run(b.id, user.id);
    }
    return NextResponse.json({ success: true });
  }

  if (body.notificationId) {
    const idNum = Number(body.notificationId);
    const row = sqlite
      .prepare("SELECT id, user_id FROM customer_notifications WHERE id = ? LIMIT 1")
      .get(idNum) as { id: number; user_id: number | null } | undefined;

    if (!row) {
      return NextResponse.json({ error: "Notification not found" }, { status: 404 });
    }
    if (row.user_id !== null && row.user_id !== user.id) {
      return NextResponse.json({ error: "Forbidden" }, { status: 403 });
    }

    if (row.user_id === user.id) {
      sqlite
        .prepare("UPDATE customer_notifications SET is_read = 1 WHERE id = ? AND user_id = ?")
        .run(idNum, user.id);
    } else {
      sqlite
        .prepare(
          "INSERT OR IGNORE INTO customer_notification_reads (notification_id, user_id, read_at) VALUES (?, ?, datetime('now'))"
        )
        .run(idNum, user.id);
    }
    return NextResponse.json({ success: true });
  }

  return NextResponse.json({ error: "notificationId or markAll is required" }, { status: 400 });
}
