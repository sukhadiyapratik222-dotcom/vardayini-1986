import { db, getSqliteDb } from "@/db";
import { orders, payments, users } from "@/db/schema";
import { eq, desc, and, sql, or } from "drizzle-orm";
import crypto from "node:crypto";

export type PaymentMethod =
  | "cod"
  | "upi"
  | "gpay"
  | "phonepe"
  | "paytm"
  | "debit_card"
  | "credit_card"
  | "net_banking";

export type PaymentStatus =
  | "Pending"
  | "Processing"
  | "Success"
  | "Failed"
  | "Cancelled"
  | "Refunded";

export const PAYMENT_METHOD_LABELS: Record<string, string> = {
  cod: "Cash on Delivery (COD)",
  upi: "UPI (Generic / QR)",
  gpay: "Google Pay",
  google_pay: "Google Pay",
  phonepe: "PhonePe",
  paytm: "Paytm",
  debit_card: "Debit Card",
  credit_card: "Credit Card",
  net_banking: "Net Banking",
};

export function normalizePayment(row: any) {
  if (!row) return null;
  const pMethod = row.payment_method ?? row.paymentMethod ?? "";
  const pStatus = row.payment_status ?? row.paymentStatus ?? "";
  const tId = row.transaction_id ?? row.transactionId ?? "";
  const ordId = row.order_id ?? row.orderId;
  const uId = row.user_id ?? row.userId;

  return {
    ...row,
    id: row.id,
    orderId: ordId,
    order_id: ordId,
    orderNumber: row.order_number ?? row.orderNumber,
    order_number: row.order_number ?? row.orderNumber,
    userId: uId,
    user_id: uId,
    customerName: row.guest_name || row.user_name || row.customerName || "Customer",
    customerPhone: row.guest_phone || row.user_phone || row.customerPhone || "",
    customerEmail: row.user_email || row.customerEmail || "",
    paymentMethod: pMethod,
    payment_method: pMethod,
    paymentMethodLabel: PAYMENT_METHOD_LABELS[pMethod] || pMethod.toUpperCase(),
    paymentStatus: pStatus,
    payment_status: pStatus,
    transactionId: tId,
    transaction_id: tId,
    amount: Number(row.amount || 0),
    refundAmount: row.refund_amount !== null && row.refund_amount !== undefined ? Number(row.refund_amount) : row.refundAmount,
    refund_amount: row.refund_amount !== null && row.refund_amount !== undefined ? Number(row.refund_amount) : row.refundAmount,
    refundReason: row.refund_reason ?? row.refundReason,
    refund_reason: row.refund_reason ?? row.refundReason,
    paymentDate: row.payment_date ?? row.paymentDate,
    payment_date: row.payment_date ?? row.paymentDate,
    createdAt: row.created_at ?? row.createdAt,
    updatedAt: row.updated_at ?? row.updatedAt,
  };
}

/**
 * Generates a unique secure transaction reference for payments
 */
export function generateTransactionId(prefix = "TXN"): string {
  const timestamp = Date.now().toString(36).toUpperCase();
  const randomStr = crypto.randomBytes(4).toString("hex").toUpperCase();
  return `${prefix}-${timestamp}-${randomStr}`;
}

/**
 * Creates a HMAC signature to verify payment integrity and prevent tampering
 */
export function generatePaymentSignature(
  orderId: number | string,
  transactionId: string,
  amount: number | string
): string {
  const secretKey = process.env.PAYMENT_GATEWAY_SECRET || process.env.SESSION_SECRET || "vardayini_payment_secret_2026";
  const payload = `${orderId}|${transactionId}|${Number(amount).toFixed(2)}`;
  return crypto.createHmac("sha256", secretKey).update(payload).digest("hex");
}

/**
 * Validates a payment signature
 */
export function verifyPaymentSignature(
  orderId: number | string,
  transactionId: string,
  amount: number | string,
  signature: string
): boolean {
  if (!signature) return false;
  const expected = generatePaymentSignature(orderId, transactionId, amount);
  try {
    return crypto.timingSafeEqual(Buffer.from(signature), Buffer.from(expected));
  } catch {
    return signature === expected;
  }
}

/**
 * Create Payment Initiation (POST /api/payments/create)
 */
export async function createPayment({
  orderId,
  paymentMethod,
  amount,
  userId,
  gatewayDetails,
}: {
  orderId: number;
  paymentMethod: string;
  amount?: number;
  userId?: number | null;
  gatewayDetails?: Record<string, any>;
}) {
  const sqlite = getSqliteDb();

  // 1. Fetch order
  const orderRow = sqlite
    .prepare("SELECT id, order_number, user_id, total, status, payment_status, payment_method FROM orders WHERE id = ?")
    .get(orderId) as any;

  if (!orderRow) {
    throw new Error(`Order #${orderId} was not found.`);
  }

  const orderTotal = Number(orderRow.total);

  // 2. Prevent duplicate successful payments
  const existingSuccess = sqlite
    .prepare("SELECT id, transaction_id, payment_status FROM payments WHERE order_id = ? AND payment_status = 'Success'")
    .get(orderId) as any;

  if (existingSuccess) {
    throw new Error(`Order #${orderRow.order_number} has already been paid successfully (Transaction: ${existingSuccess.transaction_id}).`);
  }

  // 3. Validate payment amount against order total
  const reqAmount = amount !== undefined ? Number(amount) : orderTotal;
  if (Math.abs(reqAmount - orderTotal) > 0.01) {
    throw new Error(`Payment amount (₹${reqAmount}) does not match order total (₹${orderTotal}).`);
  }

  // 4. Determine initial status and transaction ID
  const cleanMethod = paymentMethod.trim().toLowerCase();
  const isCod = cleanMethod === "cod";
  const initialStatus: PaymentStatus = isCod ? "Pending" : "Processing";
  const transactionId = isCod
    ? `COD-${orderRow.order_number.replace(/[^A-Za-z0-9]/g, "").slice(-8)}`
    : generateTransactionId(cleanMethod.toUpperCase().slice(0, 4));

  const resolvedUserId = userId ?? orderRow.user_id ?? null;
  const signature = generatePaymentSignature(orderId, transactionId, orderTotal);

  // 5. Insert into payments table
  const insertStmt = sqlite.prepare(`
    INSERT INTO payments (
      order_id,
      user_id,
      payment_method,
      payment_status,
      transaction_id,
      amount,
      currency,
      gateway_response,
      payment_date,
      created_at,
      updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, 'INR', ?, datetime('now'), datetime('now'), datetime('now'))
  `);

  const info = insertStmt.run(
    orderId,
    resolvedUserId,
    cleanMethod,
    initialStatus,
    transactionId,
    orderTotal,
    JSON.stringify({
      ...gatewayDetails,
      orderNumber: orderRow.order_number,
      signature,
      clientInitiatedAt: new Date().toISOString(),
    })
  );

  const paymentId = Number(info.lastInsertRowid);

  // Update order with current payment method
  sqlite
    .prepare("UPDATE orders SET payment_method = ? WHERE id = ?")
    .run(cleanMethod, orderId);

  await syncOrderPaymentToCloud(sqlite, orderId, { paymentMethod: cleanMethod });

  return {
    paymentId,
    orderId,
    orderNumber: orderRow.order_number,
    userId: resolvedUserId,
    paymentMethod: cleanMethod,
    paymentMethodLabel: PAYMENT_METHOD_LABELS[cleanMethod] || cleanMethod.toUpperCase(),
    amount: orderTotal,
    currency: "INR",
    paymentStatus: initialStatus,
    transactionId,
    signature,
    isCod,
    checkoutPayload: {
      key: process.env.RAZORPAY_KEY_ID || "rzp_test_vardayini2026",
      amount: orderTotal * 100, // paise
      currency: "INR",
      name: "Vardayini Sweet Mart",
      description: `Order #${orderRow.order_number} Payment`,
      orderId: orderRow.order_number,
    },
  };
}

/**
 * Verify and Finalize Payment (POST /api/payments/verify)
 */
export async function verifyPayment({
  paymentId,
  transactionId,
  status,
  signature,
  gatewayResponse,
}: {
  paymentId?: number;
  transactionId?: string;
  status: "Success" | "Failed" | "Cancelled";
  signature?: string;
  gatewayResponse?: Record<string, any>;
}) {
  const sqlite = getSqliteDb();

  let paymentRow: any = null;
  if (paymentId) {
    paymentRow = sqlite.prepare("SELECT * FROM payments WHERE id = ?").get(paymentId);
  } else if (transactionId) {
    paymentRow = sqlite.prepare("SELECT * FROM payments WHERE transaction_id = ?").get(transactionId);
  }

  if (!paymentRow) {
    throw new Error("Payment record not found for verification.");
  }

  const orderId = paymentRow.order_id;
  const orderRow = sqlite.prepare("SELECT id, order_number, total FROM orders WHERE id = ?").get(orderId) as any;

  if (status === "Success") {
    // If signature provided, verify it
    if (signature) {
      const isValid = verifyPaymentSignature(orderId, paymentRow.transaction_id, paymentRow.amount, signature);
      if (!isValid && process.env.NODE_ENV === "production") {
        throw new Error("Invalid payment security signature. Transaction verification failed.");
      }
    }

    // Update payment record
    sqlite
      .prepare(`
        UPDATE payments
        SET payment_status = 'Success',
            gateway_response = ?,
            updated_at = datetime('now')
        WHERE id = ?
      `)
      .run(
        JSON.stringify({
          ...gatewayResponse,
          verifiedAt: new Date().toISOString(),
          status: "Success",
        }),
        paymentRow.id
      );

    // Update order status to paid
    sqlite
      .prepare(`
        UPDATE orders
        SET payment_status = 'paid',
            status = CASE WHEN status = 'pending' THEN 'confirmed' ELSE status END
        WHERE id = ?
      `)
      .run(orderId);

    // Record order status history
    try {
      sqlite
        .prepare(`
          INSERT INTO order_status_history (order_id, status, changed_by, note, created_at)
          VALUES (?, 'confirmed', 'Payment Gateway', ?, datetime('now'))
        `)
        .run(orderId, `Payment verified successfully via ${paymentRow.payment_method.toUpperCase()} (Txn: ${paymentRow.transaction_id}).`);
    } catch {}
  } else {
    // Mark as Failed or Cancelled
    const targetStatus = status === "Cancelled" ? "Cancelled" : "Failed";
    sqlite
      .prepare(`
        UPDATE payments
        SET payment_status = ?,
            gateway_response = ?,
            updated_at = datetime('now')
        WHERE id = ?
      `)
      .run(
        JSON.stringify({
          ...gatewayResponse,
          failedAt: new Date().toISOString(),
          reason: gatewayResponse?.reason || "Customer cancelled or gateway declined",
        }),
        paymentRow.id
      );

    sqlite
      .prepare(`
        UPDATE orders
        SET payment_status = 'failed'
        WHERE id = ?
      `)
      .run(orderId);
  }

  const updated = sqlite.prepare("SELECT * FROM payments WHERE id = ?").get(paymentRow.id) as any;
  const normalized = normalizePayment(updated);
  const latestOrder = sqlite.prepare("SELECT status, payment_status FROM orders WHERE id = ?").get(orderId) as any;
  await syncOrderPaymentToCloud(sqlite, orderId, {
    status: latestOrder?.status,
    paymentStatus: latestOrder?.payment_status || (status === "Success" ? "paid" : "failed"),
  });
  return {
    success: status === "Success",
    payment: normalized,
    orderId,
    orderNumber: orderRow?.order_number,
    status: normalized?.paymentStatus,
    paymentStatus: normalized?.paymentStatus,
    orderPaymentStatus: status === "Success" ? "paid" : "failed",
  };
}

/**
 * Refund Payment (POST /api/payments/refund)
 */
export async function refundPayment({
  paymentId,
  amount,
  reason,
  adminUser,
}: {
  paymentId: number;
  amount?: number;
  reason?: string;
  adminUser?: string;
}) {
  const sqlite = getSqliteDb();

  const payment = sqlite.prepare("SELECT * FROM payments WHERE id = ?").get(paymentId) as any;
  if (!payment) {
    throw new Error(`Payment #${paymentId} not found.`);
  }

  if (payment.payment_status !== "Success") {
    throw new Error(`Only successful payments can be refunded. Current status is '${payment.payment_status}'.`);
  }

  const refundAmt = amount ? Math.min(Number(amount), Number(payment.amount)) : Number(payment.amount);

  sqlite
    .prepare(`
      UPDATE payments
      SET payment_status = 'Refunded',
          refund_amount = ?,
          refund_reason = ?,
          gateway_response = json_set(COALESCE(gateway_response, '{}'), '$.refundedAt', datetime('now'), '$.refundedBy', ?),
          updated_at = datetime('now')
      WHERE id = ?
    `)
    .run(refundAmt, reason || "Store authorized refund", adminUser || "Admin", paymentId);

  // Update order status
  sqlite
    .prepare(`
      UPDATE orders
      SET payment_status = 'refunded',
          refund_status = 'completed',
          refund_amount = ?
      WHERE id = ?
    `)
    .run(refundAmt, payment.order_id);

  const updated = sqlite.prepare("SELECT * FROM payments WHERE id = ?").get(paymentId);
  const normalized = normalizePayment(updated);
  await syncOrderPaymentToCloud(sqlite, payment.order_id, {
    paymentStatus: "refunded",
  });
  return {
    success: true,
    message: `Payment #${paymentId} refunded successfully for ₹${refundAmt}.`,
    payment: normalized,
    paymentStatus: "Refunded",
    refundAmount: refundAmt,
  };
}

async function syncOrderPaymentToCloud(
  sqlite: any,
  orderId: number,
  patch: { status?: string; paymentStatus?: string; paymentMethod?: string }
) {
  try {
    const orderRow = sqlite
      .prepare("SELECT order_number FROM orders WHERE id = ?")
      .get(orderId) as { order_number?: string } | undefined;
    const orderNumber = orderRow?.order_number;
    if (!orderNumber) return;

    try {
      const { updateOrderDetailsInMongo } = await import("@/lib/mongodb");
      await updateOrderDetailsInMongo(orderNumber, patch);
    } catch {}
    try {
      const { updateOrderDetailsInMysql } = await import("@/lib/mysql");
      await updateOrderDetailsInMysql(orderNumber, patch);
    } catch {}
  } catch {}
}

/**
 * Get payment by ID
 */
export async function getPaymentById(paymentId: number) {
  const sqlite = getSqliteDb();
  const payment = sqlite
    .prepare(`
      SELECT p.*,
             o.order_number,
             o.total as order_total,
             o.status as order_status,
             o.guest_name,
             o.guest_phone,
             u.name as user_name,
             u.email as user_email
      FROM payments p
      LEFT JOIN orders o ON p.order_id = o.id
      LEFT JOIN users u ON p.user_id = u.id
      WHERE p.id = ?
    `)
    .get(paymentId) as any;

  return normalizePayment(payment);
}

/**
 * Get payments by Order ID
 */
export async function getPaymentsByOrderId(orderId: number) {
  const sqlite = getSqliteDb();
  const rows = sqlite
    .prepare(`
      SELECT p.*, o.order_number
      FROM payments p
      LEFT JOIN orders o ON p.order_id = o.id
      WHERE p.order_id = ?
      ORDER BY p.id DESC
    `)
    .all(orderId);
  return rows.map(normalizePayment);
}

/**
 * Get payments by User ID
 */
export async function getPaymentsByUserId(userId: number) {
  const sqlite = getSqliteDb();
  const rows = sqlite
    .prepare(`
      SELECT p.*, o.order_number
      FROM payments p
      LEFT JOIN orders o ON p.order_id = o.id
      WHERE p.user_id = ?
      ORDER BY p.id DESC
    `)
    .all(userId);
  return rows.map(normalizePayment);
}

/**
 * List payments for Admin Dashboard with search and filters
 */
export async function listPayments({
  search,
  status,
  method,
  startDate,
  endDate,
  page = 1,
  limit = 20,
}: {
  search?: string;
  status?: string;
  method?: string;
  startDate?: string;
  endDate?: string;
  page?: number;
  limit?: number;
}) {
  const sqlite = getSqliteDb();

  const whereClauses: string[] = ["1=1"];
  const params: any[] = [];

  if (search && search.trim()) {
    const s = `%${search.trim()}%`;
    whereClauses.push(
      "(p.transaction_id LIKE ? OR p.id LIKE ? OR o.order_number LIKE ? OR o.guest_name LIKE ? OR u.name LIKE ? OR u.phone LIKE ?)"
    );
    params.push(s, s, s, s, s, s);
  }

  if (status && status !== "all") {
    whereClauses.push("LOWER(p.payment_status) = LOWER(?)");
    params.push(status.trim());
  }

  if (method && method !== "all") {
    whereClauses.push("LOWER(p.payment_method) = LOWER(?)");
    params.push(method.trim());
  }

  if (startDate) {
    whereClauses.push("p.payment_date >= ?");
    params.push(startDate);
  }

  if (endDate) {
    whereClauses.push("p.payment_date <= ?");
    params.push(endDate + " 23:59:59");
  }

  const whereSql = whereClauses.join(" AND ");

  // Count total matching
  const totalCount = (
    sqlite
      .prepare(`
        SELECT COUNT(*) as count
        FROM payments p
        LEFT JOIN orders o ON p.order_id = o.id
        LEFT JOIN users u ON p.user_id = u.id
        WHERE ${whereSql}
      `)
      .get(...params) as any
  ).count;

  // Aggregate metrics
  const metrics = sqlite
    .prepare(`
      SELECT
        COUNT(*) as totalTransactions,
        SUM(CASE WHEN LOWER(payment_status) = 'success' THEN amount ELSE 0 END) as totalRevenue,
        COUNT(CASE WHEN LOWER(payment_status) = 'success' THEN 1 END) as successCount,
        COUNT(CASE WHEN LOWER(payment_status) = 'pending' THEN 1 END) as pendingCount,
        COUNT(CASE WHEN LOWER(payment_status) = 'processing' THEN 1 END) as processingCount,
        COUNT(CASE WHEN LOWER(payment_status) = 'failed' THEN 1 END) as failedCount,
        COUNT(CASE WHEN LOWER(payment_status) = 'cancelled' THEN 1 END) as cancelledCount,
        COUNT(CASE WHEN LOWER(payment_status) = 'refunded' THEN 1 END) as refundedCount,
        SUM(CASE WHEN LOWER(payment_status) = 'refunded' THEN refund_amount ELSE 0 END) as totalRefundedAmount
      FROM payments
    `)
    .get() as any;

  // Pagination
  const offset = (page - 1) * limit;
  const rows = sqlite
    .prepare(`
      SELECT p.*,
             o.order_number,
             o.status as order_status,
             o.guest_name,
             o.guest_phone,
             u.name as user_name,
             u.email as user_email,
             u.phone as user_phone
      FROM payments p
      LEFT JOIN orders o ON p.order_id = o.id
      LEFT JOIN users u ON p.user_id = u.id
      WHERE ${whereSql}
      ORDER BY p.id DESC
      LIMIT ? OFFSET ?
    `)
    .all(...params, limit, offset);

  return {
    payments: rows.map(normalizePayment),
    total: totalCount,
    page,
    limit,
    totalPages: Math.ceil(totalCount / limit) || 1,
    metrics: {
      totalTransactions: Number(metrics?.totalTransactions || 0),
      totalRevenue: Number(metrics?.totalRevenue || 0),
      successCount: Number(metrics?.successCount || 0),
      successfulCount: Number(metrics?.successCount || 0),
      pendingCount: Number(metrics?.pendingCount || 0),
      processingCount: Number(metrics?.processingCount || 0),
      failedCount: Number(metrics?.failedCount || 0),
      cancelledCount: Number(metrics?.cancelledCount || 0),
      refundedCount: Number(metrics?.refundedCount || 0),
      totalRefundedAmount: Number(metrics?.totalRefundedAmount || 0),
      refundedAmount: Number(metrics?.totalRefundedAmount || 0),
    },
  };
}
