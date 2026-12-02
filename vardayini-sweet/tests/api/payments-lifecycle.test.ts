import { describe, it, expect, beforeAll } from "vitest";
import { POST as createPaymentRoute } from "@/app/api/payments/create/route";
import { POST as verifyPaymentRoute } from "@/app/api/payments/verify/route";
import { GET as getPaymentByIdRoute } from "@/app/api/payments/[paymentId]/route";
import { GET as getPaymentByOrderRoute } from "@/app/api/payments/order/[orderId]/route";
import { GET as getPaymentByUserRoute } from "@/app/api/payments/user/[userId]/route";
import { POST as refundPaymentRoute } from "@/app/api/payments/refund/route";
import { GET as adminPaymentsRoute } from "@/app/api/admin/payments/route";
import { getSqliteDb } from "@/db";
import { ensureSeeded } from "@/db/seed";
import { getTestFixtures, loginAs } from "../helpers";

describe("Payment Management System - End-to-End API Lifecycle", () => {
  let testOrderId: number;
  let testOrderNumber: string;
  let testOrderTotal: number;
  let testUserId: number;
  let adminUser: any;

  beforeAll(async () => {
    await ensureSeeded();
    const fixtures = await getTestFixtures();
    adminUser = fixtures.admin;

    const sqlite = getSqliteDb();

    // Create a dedicated test user and order
    const userEmail = `paytest_${Date.now()}@vardayini.com`;
    const userRes = sqlite.prepare(`
      INSERT INTO users (name, email, phone, password_hash, role, created_at)
      VALUES ('Payment Test Customer', ?, '9876543210', 'test_password_hash', 'customer', datetime('now'))
    `).run(userEmail);
    testUserId = Number(userRes.lastInsertRowid);

    testOrderNumber = `VSM-TEST-PAY-${Date.now().toString(36).toUpperCase()}`;
    testOrderTotal = 650.00;

    const orderRes = sqlite.prepare(`
      INSERT INTO orders (
        order_number, user_id, guest_name, guest_phone, status,
        subtotal, discount, delivery_fee, tax, total,
        fulfillment_type, delivery_slot, payment_method, payment_status,
        created_at
      ) VALUES (
        ?, ?, 'Payment Test Customer', '9876543210', 'pending',
        650.00, 0.00, 0.00, 0.00, ?,
        'delivery', 'Evening (4pm - 8pm)', 'upi', 'pending',
        datetime('now')
      )
    `).run(testOrderNumber, testUserId, testOrderTotal);

    testOrderId = Number(orderRes.lastInsertRowid);
  });

  let createdPaymentId: number;
  let createdTxnId: string;
  let paymentSignature: string;

  it("1. POST /api/payments/create initiates an online UPI payment with transaction ID and HMAC signature", async () => {
    const req = new Request("http://localhost:9449/api/payments/create", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        orderId: testOrderId,
        paymentMethod: "upi",
        amount: testOrderTotal,
        userId: testUserId,
      }),
    });

    const res = await createPaymentRoute(req);
    expect(res.status).toBe(201);
    const data = await res.json();

    expect(data.success).toBe(true);
    expect(data.payment).toBeDefined();
    expect(data.payment.orderId).toBe(testOrderId);
    expect(data.payment.amount).toBe(testOrderTotal);
    expect(data.payment.paymentStatus).toBe("Processing");
    expect(data.payment.transactionId).toMatch(/^UPI-/);
    expect(data.payment.signature).toBeDefined();

    createdPaymentId = data.payment.paymentId;
    createdTxnId = data.payment.transactionId;
    paymentSignature = data.payment.signature;
  });

  it("2. POST /api/payments/create rejects payment initiation when amount does not match order total", async () => {
    const req = new Request("http://localhost:9449/api/payments/create", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        orderId: testOrderId,
        paymentMethod: "upi",
        amount: 999.00, // mismatch
      }),
    });

    const res = await createPaymentRoute(req);
    expect(res.status).toBe(400);
    const data = await res.json();
    expect(data.success).toBe(false);
    expect(data.error).toContain("does not match order total");
  });

  it("3. GET /api/payments/[paymentId] returns accurate payment record", async () => {
    const req = new Request(`http://localhost:9449/api/payments/${createdPaymentId}`);
    const res = await getPaymentByIdRoute(req, { params: Promise.resolve({ paymentId: String(createdPaymentId) }) });

    expect(res.status).toBe(200);
    const data = await res.json();
    expect(data.success).toBe(true);
    expect(data.payment.id).toBe(createdPaymentId);
    expect(data.payment.transactionId).toBe(createdTxnId);
    expect(data.payment.paymentStatus).toBe("Processing");
  });

  it("4. GET /api/payments/order/[orderId] returns all payments associated with an order", async () => {
    const req = new Request(`http://localhost:9449/api/payments/order/${testOrderId}`);
    const res = await getPaymentByOrderRoute(req, { params: Promise.resolve({ orderId: String(testOrderId) }) });

    expect(res.status).toBe(200);
    const data = await res.json();
    expect(data.success).toBe(true);
    expect(data.payments.length).toBeGreaterThanOrEqual(1);
    expect(data.payments[0].orderId).toBe(testOrderId);
  });

  it("5. POST /api/payments/verify verifies security signature, marks payment Success and updates order to paid", async () => {
    const req = new Request("http://localhost:9449/api/payments/verify", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        paymentId: createdPaymentId,
        transactionId: createdTxnId,
        status: "Success",
        signature: paymentSignature,
        gatewayResponse: { bankRef: "HDFC99827361", code: "00" },
      }),
    });

    const res = await verifyPaymentRoute(req);
    expect(res.status).toBe(200);
    const data = await res.json();

    expect(data.success).toBe(true);
    expect(data.payment.paymentStatus).toBe("Success");
    expect(data.payment.orderPaymentStatus).toBe("paid");

    // Check order in DB
    const sqlite = getSqliteDb();
    const orderCheck = sqlite.prepare("SELECT payment_status FROM orders WHERE id = ?").get(testOrderId) as any;
    expect(orderCheck.payment_status).toBe("paid");
  });

  it("6. POST /api/payments/create prevents duplicate payments on already paid order", async () => {
    const req = new Request("http://localhost:9449/api/payments/create", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        orderId: testOrderId,
        paymentMethod: "gpay",
        amount: testOrderTotal,
      }),
    });

    const res = await createPaymentRoute(req);
    expect(res.status).toBe(400);
    const data = await res.json();
    expect(data.success).toBe(false);
    expect(data.error).toContain("already been paid successfully");
  });

  it("7. POST /api/payments/refund processes an authorized refund on a successful transaction", async () => {
    const auth = await loginAs(adminUser.id);

    const req = new Request("http://localhost:9449/api/payments/refund", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        cookie: auth.cookieHeader,
      },
      body: JSON.stringify({
        paymentId: createdPaymentId,
        amount: testOrderTotal,
        reason: "Customer verified fresh exchange policy request",
      }),
    });

    const res = await refundPaymentRoute(req);
    expect(res.status).toBe(200);
    const data = await res.json();

    expect(data.success).toBe(true);
    expect(data.refund.paymentStatus).toBe("Refunded");
    expect(data.refund.refundAmount).toBe(testOrderTotal);
  });

  it("8. GET /api/admin/payments lists reconciled transactions with audit metrics", async () => {
    const auth = await loginAs(adminUser.id);

    const req = new Request("http://localhost:9449/api/admin/payments?status=Refunded", {
      headers: {
        cookie: auth.cookieHeader,
      },
    });
    const res = await adminPaymentsRoute(req);
    expect(res.status).toBe(200);
    const data = await res.json();

    expect(data.success).toBe(true);
    expect(data.payments).toBeDefined();
    expect(data.metrics).toBeDefined();
    expect(data.metrics.refundedCount).toBeGreaterThanOrEqual(1);
  });

  it("9. GET /api/admin/payments?format=csv returns a downloadable CSV audit report", async () => {
    const auth = await loginAs(adminUser.id);

    const req = new Request("http://localhost:9449/api/admin/payments?format=csv", {
      headers: {
        cookie: auth.cookieHeader,
      },
    });
    const res = await adminPaymentsRoute(req);
    expect(res.status).toBe(200);
    expect(res.headers.get("Content-Type")).toContain("text/csv");
    const csv = await res.text();
    expect(csv).toContain("Payment ID,Order Number,Customer Name");
    expect(csv).toContain(testOrderNumber);
  });
});
