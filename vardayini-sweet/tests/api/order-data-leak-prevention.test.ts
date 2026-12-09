import { describe, it, expect, beforeEach } from "vitest";
import { GET as listOrders, POST as createOrder } from "@/app/api/orders/route";
import { GET as getOrder } from "@/app/api/orders/[orderNumber]/route";
import { GET as trackOrder } from "@/app/api/orders/track/route";
import {
  buildRequest,
  loginAs,
  logout,
  getTestFixtures,
  mockCookieStore,
} from "../helpers";
import { db } from "@/db";
import { orders, users } from "@/db/schema";
import { ensureSeeded } from "@/db/seed";
import { eq } from "drizzle-orm";

describe("Order Data Leak Prevention & Cross-Account Isolation Tests", () => {
  let userA: any;
  let userB: any;
  let orderA: any;
  let orderB: any;

  beforeEach(async () => {
    await ensureSeeded();
    const fixtures = await getTestFixtures();
    userA = fixtures.customer;

    // Create or find customer B
    const [existingB] = await db
      .select()
      .from(users)
      .where(eq(users.email, "customer_b_leak_test@vardayini.com"))
      .limit(1);

    if (existingB) {
      userB = existingB;
    } else {
      const [newB] = await db
        .insert(users)
        .values({
          name: "Customer B",
          email: "customer_b_leak_test@vardayini.com",
          phone: "9825100002",
          passwordHash: userA.passwordHash || "$2b$10$hashedpasswordplaceholder",
          role: "customer",
        });
      const [fetchedB] = await db
        .select()
        .from(users)
        .where(eq(users.email, "customer_b_leak_test@vardayini.com"))
        .limit(1);
      userB = fetchedB;
    }

    await logout();
    mockCookieStore.clear();

    // Create distinct test orders for User A and User B
    const numA = `VSM-TEST-USERA-${Date.now()}`;
    const numB = `VSM-TEST-USERB-${Date.now() + 1}`;

    await db.insert(orders).values({
      orderNumber: numA,
      userId: userA.id,
      guestName: userA.name,
      guestPhone: userA.phone || "9876543210",
      status: "confirmed",
      subtotal: 500,
      total: 549,
      deliveryFee: 49,
      fulfillmentType: "delivery",
      paymentMethod: "cod",
      deliverySlot: "Evening (4pm - 8pm)",
      addressSnapshot: JSON.stringify({ line1: "User A Street", city: "Kalol", pincode: "382721" }),
    });

    await db.insert(orders).values({
      orderNumber: numB,
      userId: userB.id,
      guestName: userB.name,
      guestPhone: userB.phone || "9825100002",
      status: "confirmed",
      subtotal: 750,
      total: 750,
      deliveryFee: 0,
      fulfillmentType: "delivery",
      paymentMethod: "upi",
      deliverySlot: "Morning Batch (8:00 AM – 11:30 AM)",
      addressSnapshot: JSON.stringify({ line1: "User B Street", city: "Kalol", pincode: "382721" }),
    });

    const [ordARow] = await db.select().from(orders).where(eq(orders.orderNumber, numA)).limit(1);
    const [ordBRow] = await db.select().from(orders).where(eq(orders.orderNumber, numB)).limit(1);
    orderA = ordARow;
    orderB = ordBRow;
  });

  // Scenario 1: User A & User B Order Isolation
  it("Scenario 1: User A logs in -> sees ONLY User A's orders; User B logs in -> sees ONLY User B's orders", async () => {
    // 1. User A logs in
    await loginAs(userA.id);
    const reqA = buildRequest({ method: "GET", url: "/api/orders" });
    const resA = await listOrders(reqA);
    expect(resA.status).toBe(200);
    const bodyA = await resA.json();
    const orderNumbersA = bodyA.orders.map((o: any) => o.orderNumber);
    expect(orderNumbersA).toContain(orderA.orderNumber);
    expect(orderNumbersA).not.toContain(orderB.orderNumber);

    // 2. User B logs in
    await loginAs(userB.id);
    const reqB = buildRequest({ method: "GET", url: "/api/orders" });
    const resB = await listOrders(reqB);
    expect(resB.status).toBe(200);
    const bodyB = await resB.json();
    const orderNumbersB = bodyB.orders.map((o: any) => o.orderNumber);
    expect(orderNumbersB).toContain(orderB.orderNumber);
    expect(orderNumbersB).not.toContain(orderA.orderNumber);
  });

  // Scenario 2: User B tries to open User A's order by URL/API -> gets 404 or 403
  it("Scenario 2: User B tries to access User A's order via /api/orders/[orderNumber] -> receives 404 Not Found", async () => {
    await loginAs(userB.id);
    const req = buildRequest({
      method: "GET",
      url: `/api/orders/${orderA.orderNumber}`,
    });
    const res = await getOrder(req, { params: Promise.resolve({ orderNumber: orderA.orderNumber }) });
    expect([403, 404]).toContain(res.status);
    const body = await res.json();
    expect(body.error).toBeDefined();
  });

  // Scenario 3: User A logs out -> User B logs in on SAME device -> sees ONLY User B's data
  it("Scenario 3: User A logs out -> User B logs in on same session -> User B sees ONLY User B's data", async () => {
    // User A active
    await loginAs(userA.id);
    let req = buildRequest({ method: "GET", url: "/api/orders" });
    let res = await listOrders(req);
    expect(res.status).toBe(200);

    // User A logs out
    await logout();
    mockCookieStore.clear();

    // Verify unauthenticated right after logout
    req = buildRequest({ method: "GET", url: "/api/orders" });
    res = await listOrders(req);
    expect(res.status).toBe(401);

    // User B logs in on same client
    await loginAs(userB.id);
    req = buildRequest({ method: "GET", url: "/api/orders" });
    res = await listOrders(req);
    expect(res.status).toBe(200);
    const bodyB = await res.json();
    const ids = bodyB.orders.map((o: any) => o.orderNumber);
    expect(ids).toContain(orderB.orderNumber);
    expect(ids).not.toContain(orderA.orderNumber);
  });

  // Scenario 4: User A's order tracking shows User A's status, not accessible by User B
  it("Scenario 4: User A's order tracking (/api/orders/track) is accessible to User A, but returns 404 for User B", async () => {
    // User A tracking own order -> 200 OK
    await loginAs(userA.id);
    const reqOwner = buildRequest({
      method: "GET",
      url: `/api/orders/track?orderId=${orderA.orderNumber}`,
    });
    const resOwner = await trackOrder(reqOwner);
    expect(resOwner.status).toBe(200);
    const bodyOwner = await resOwner.json();
    expect(bodyOwner.success).toBe(true);
    expect(bodyOwner.order.orderNumber).toBe(orderA.orderNumber);

    // User B attempting to track User A's order -> 404 Not Found
    await loginAs(userB.id);
    const reqAttacker = buildRequest({
      method: "GET",
      url: `/api/orders/track?orderId=${orderA.orderNumber}`,
    });
    const resAttacker = await trackOrder(reqAttacker);
    expect([403, 404]).toContain(resAttacker.status);
    const bodyAttacker = await resAttacker.json();
    expect(bodyAttacker.order).toBeUndefined();
  });

  // Scenario 5: Unauthenticated user calling /api/orders gets 401
  it("Scenario 5: Unauthenticated caller accessing /api/orders receives 401 Unauthorized", async () => {
    await logout();
    mockCookieStore.clear();
    const req = buildRequest({ method: "GET", url: "/api/orders" });
    const res = await listOrders(req);
    expect(res.status).toBe(401);
    const body = await res.json();
    expect(body.error).toMatch(/log in/i);
    expect(res.headers.get("Cache-Control")).toContain("no-store");
  });
});
