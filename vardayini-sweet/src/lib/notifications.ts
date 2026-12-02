import { sql } from "drizzle-orm";
import { db } from "@/db";
import { adminNotifications } from "@/db/schema";

let tableEnsured = false;

export async function ensureNotificationTable() {
  if (tableEnsured) return;
  try {
    await db.execute(sql`
      CREATE TABLE IF NOT EXISTS \`admin_notifications\` (
        \`id\` int AUTO_INCREMENT PRIMARY KEY,
        \`type\` varchar(40) NOT NULL,
        \`title\` varchar(200) NOT NULL,
        \`message\` text NOT NULL,
        \`data\` text,
        \`is_read\` tinyint(1) NOT NULL DEFAULT 0,
        \`created_at\` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
    `);
    tableEnsured = true;
  } catch (err) {
    console.warn("ensureNotificationTable notice:", err);
  }
}

export interface NotificationPayload {
  type: "order_created" | "order_cancelled" | "user_login" | "user_registered" | "system";
  title: string;
  message: string;
  data?: Record<string, unknown> | null;
}

export async function recordAdminNotification(payload: NotificationPayload) {
  try {
    await ensureNotificationTable();
    let notifId: number | null = null;
    try {
      const [res] = await db.insert(adminNotifications).values({
        type: payload.type,
        title: payload.title,
        message: payload.message,
        data: payload.data ? JSON.stringify(payload.data) : null,
        isRead: false,
      });
      if ((res as any)?.insertId) {
        notifId = Number((res as any).insertId);
      }
    } catch (dbErr) {
      console.warn("[Notifications] Local DB insert notice:", dbErr);
    }

    // Maintain in MongoDB (background async)
    import("./mongodb")
      .then(({ syncNotificationToMongo }) => {
        syncNotificationToMongo({
          id: notifId,
          type: payload.type,
          title: payload.title,
          message: payload.message,
          data: payload.data ?? null,
          isRead: false,
          createdAt: new Date(),
        }).catch(() => {});
      })
      .catch(() => {});

    // Maintain in MySQL (background async)
    import("./mysql")
      .then(({ syncNotificationToMysql }) => {
        syncNotificationToMysql({
          type: payload.type,
          title: payload.title,
          message: payload.message,
          data: payload.data ?? null,
        }).catch(() => {});
      })
      .catch(() => {});
  } catch (err) {
    console.error("Failed to record admin notification:", err);
  }
}

export interface CustomerNotificationPayload {
  userId?: number | null;
  type?: "order_update" | "pickup_ready" | "promo" | "offer" | "system";
  title: string;
  message: string;
  orderNumber?: string | null;
  actionUrl?: string | null;
  data?: Record<string, unknown> | null;
}

export async function recordCustomerNotification(payload: CustomerNotificationPayload) {
  try {
    const { getSqliteDb } = await import("@/db");
    const sqlite = getSqliteDb();
    const dataStr = payload.data ? JSON.stringify(payload.data) : null;
    const type = payload.type || "order_update";
    const info = sqlite
      .prepare(
        `INSERT INTO customer_notifications (user_id, type, title, message, order_number, action_url, data, is_read, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, 0, datetime('now'))`
      )
      .run(
        payload.userId ?? null,
        type,
        payload.title,
        payload.message,
        payload.orderNumber ?? null,
        payload.actionUrl ?? null,
        dataStr
      );

    const insertedId = Number(info.lastInsertRowid);
    import("./mongodb")
      .then(({ syncCustomerNotificationToMongo }) => {
        syncCustomerNotificationToMongo({
          id: insertedId,
          userId: payload.userId ?? null,
          type,
          title: payload.title,
          message: payload.message,
          orderNumber: payload.orderNumber ?? null,
          actionUrl: payload.actionUrl ?? null,
          data: payload.data ?? null,
          isRead: false,
          createdAt: new Date(),
        }).catch(() => {});
      })
      .catch(() => {});

    return insertedId;
  } catch (err) {
    console.warn("Failed to record customer notification:", err);
    return null;
  }
}

const ORDER_STATUS_MESSAGES: Record<string, { title: string; message: string; type?: CustomerNotificationPayload["type"] }> = {
  pending: { title: "Order Placed", message: "We received your order and will confirm it shortly." },
  confirmed: { title: "Order Confirmed", message: "Your sweet order has been confirmed by our kitchen." },
  preparing: { title: "Preparing Fresh Sweets", message: "Master halwais are freshly crafting your order." },
  ready_for_pickup: {
    title: "Ready for Store Pickup",
    message: "Your order is freshly packed and ready at the counter.",
    type: "pickup_ready",
  },
  picked_up: { title: "Order Picked Up", message: "Thank you for visiting Vardayini Sweet Mart!" },
  packed: { title: "Order Packed", message: "Your order is aroma-lock sealed and ready for dispatch." },
  shipped: { title: "Out for Delivery", message: "Your sweets are on the way to your address!" },
  delivered: { title: "Order Delivered", message: "Your order has been delivered. Enjoy fresh sweets!" },
  cancelled: { title: "Order Cancelled", message: "Your order has been cancelled." },
};

export async function notifyCustomerOrderStatus(params: {
  userId?: number | null;
  orderNumber: string;
  status: string;
  pickupOtp?: string | null;
  cancelReason?: string | null;
}) {
  if (!params.userId) return null;
  const tpl = ORDER_STATUS_MESSAGES[params.status] || {
    title: `Order ${params.status.replace(/_/g, " ")}`,
    message: `Your order #${params.orderNumber} status updated to ${params.status}.`,
  };
  let message = tpl.message;
  if (params.status === "ready_for_pickup" && params.pickupOtp) {
    message = `${tpl.message} Counter OTP: ${params.pickupOtp}.`;
  } else if (params.status === "cancelled" && params.cancelReason) {
    message = `${tpl.message} Reason: ${params.cancelReason}`;
  }

  return recordCustomerNotification({
    userId: params.userId,
    type: tpl.type || "order_update",
    title: `${tpl.title} (#${params.orderNumber})`,
    message,
    orderNumber: params.orderNumber,
    actionUrl: `/orders/${params.orderNumber}`,
    data: { orderNumber: params.orderNumber, status: params.status },
  });
}
