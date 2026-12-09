import { describe, it, expect, beforeEach } from "vitest";
import { GET as getProfile, PUT as updateProfile, DELETE as deleteProfile } from "@/app/api/account/profile/route";
import { GET as getAddresses, POST as createAddress, PUT as updateAddress, DELETE as deleteAddress } from "@/app/api/account/addresses/route";
import { POST as changePassword } from "@/app/api/auth/change-password/route";
import { setAuthCookie } from "@/lib/auth";
import { buildRequest, loginAs } from "../helpers";
import { db } from "@/db";
import { users, addresses, orders } from "@/db/schema";
import { eq } from "drizzle-orm";

describe("Customer Profile & Address Lifecycle", () => {
  let testUserId: number;
  const testPhone = "9988776655";

  beforeEach(async () => {
    // Clean up test user if exists
    await db.delete(users).where(eq(users.phone, testPhone));

    const [res] = await db.insert(users).values({
      name: `Patron ${testPhone.slice(-4)}`,
      email: `${testPhone}@patron.vardayini.com`,
      phone: testPhone,
      passwordHash: "",
      role: "customer",
    });

    const [created] = await db.select().from(users).where(eq(users.id, res.insertId)).limit(1);
    testUserId = created.id;
  });

  it("rejects unauthorized access when session cookie is absent", async () => {
    const res = await getProfile();
    expect(res.status).toBe(401);
  });

  it("validates full name and updates customer profile", async () => {
    await setAuthCookie(testUserId, {
      name: `Patron ${testPhone.slice(-4)}`,
      phone: testPhone,
      email: `${testPhone}@patron.vardayini.com`,
      role: "customer",
    });

    // 1. Validation failure on short name
    const badReq = new Request("http://localhost:3000/api/account/profile", {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ name: "A" }),
    });
    const badRes = await updateProfile(badReq);
    expect(badRes.status).toBe(400);

    // 2. Successful profile update
    const validReq = new Request("http://localhost:3000/api/account/profile", {
      method: "PUT",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        name: "Pratik Patel",
        email: "pratik.patel@example.com",
      }),
    });
    const validRes = await updateProfile(validReq);
    expect(validRes.status).toBe(200);

    const body = await validRes.json();
    expect(body.success).toBe(true);
    expect(body.user.name).toBe("Pratik Patel");
    expect(body.user.email).toBe("pratik.patel@example.com");

    // Check DB persisted value
    const [dbUser] = await db.select().from(users).where(eq(users.id, testUserId)).limit(1);
    expect(dbUser.name).toBe("Pratik Patel");
    expect(dbUser.email).toBe("pratik.patel@example.com");
  });

  it("saves and retrieves customer delivery addresses", async () => {
    await loginAs(testUserId);

    const addReq = buildRequest({
      method: "POST",
      url: "http://localhost:3000/api/account/addresses",
      body: {
        label: "Home",
        fullName: "Pratik Patel",
        phone: testPhone,
        line1: "12, Shanti Sadan, Race Course Road",
        city: "Vadodara",
        state: "Gujarat",
        pincode: "390007",
      },
    });

    const addRes = await createAddress(addReq);
    const addBody = await addRes.json();
    if (addRes.status !== 200) {
      console.error("createAddress failed:", addBody);
    }
    expect(addRes.status).toBe(200);
    expect(addBody.success).toBe(true);
    expect(addBody.address.line1).toBe("12, Shanti Sadan, Race Course Road");

    const getRes = await getAddresses();
    expect(getRes.status).toBe(200);
    const getBody = await getRes.json();
    expect(getBody.addresses.length).toBeGreaterThanOrEqual(1);
    expect(getBody.addresses[0].city).toBe("Vadodara");

    // 1. Edit (PUT) Address
    const editReq = buildRequest({
      method: "PUT",
      url: "http://localhost:3000/api/account/addresses",
      body: {
        id: addBody.address.id,
        label: "Office",
        line1: "45, Navrang Complex, Kalol",
        city: "Kalol",
        state: "Gujarat",
        pincode: "382630",
        phone: testPhone,
      },
    });
    const editRes = await updateAddress(editReq);
    expect(editRes.status).toBe(200);
    const editData = await editRes.json();
    expect(editData.success).toBe(true);
    expect(editData.address.line1).toBe("45, Navrang Complex, Kalol");
    expect(editData.address.label).toBe("Office");

    // 2. Delete (DELETE) Address
    const delReq = buildRequest({
      method: "DELETE",
      url: `http://localhost:3000/api/account/addresses?id=${addBody.address.id}`,
    });
    const delRes = await deleteAddress(delReq);
    expect(delRes.status).toBe(200);
    const delData = await delRes.json();
    expect(delData.success).toBe(true);

    // Verify it is removed
    const verifyGet = await getAddresses();
    const verifyBody = await verifyGet.json();
    expect(verifyBody.addresses.some((a: any) => a.id === addBody.address.id)).toBe(false);
  });

  it("allows setting a new password for OTP-registered user without existing password", async () => {
    await loginAs(testUserId);

    const changeReq = buildRequest({
      method: "POST",
      url: "http://localhost:3000/api/auth/change-password",
      body: {
        newPassword: "SecurePassword123!",
      },
    });

    const res = await changePassword(changeReq);
    expect(res.status).toBe(200);
    const body = await res.json();
    expect(body.success).toBe(true);
  });

  it("enforces rules & regulations on account deletion", async () => {
    await loginAs(testUserId);

    // 1. Rejects deletion if user did not agree to rules
    const noAgreeReq = buildRequest({
      method: "DELETE",
      url: "http://localhost:3000/api/account/profile",
      body: {
        confirmation: "DELETE",
        agreedToRules: false,
      },
    });
    const noAgreeRes = await deleteProfile(noAgreeReq);
    expect(noAgreeRes.status).toBe(400);
    const noAgreeData = await noAgreeRes.json();
    expect(noAgreeData.error).toContain("Rules & Regulations");

    // 2. Rejects deletion if active orders exist (Rule 1)
    await db.insert(orders).values({
      orderNumber: "VSM-TEST-DEL-01",
      userId: testUserId,
      status: "out_for_delivery",
      subtotal: 500,
      total: 500,
      deliveryFee: 0,
      addressSnapshot: "{}",
      deliverySlot: "Morning",
      paymentMethod: "cod",
    });

    const activeOrderReq = buildRequest({
      method: "DELETE",
      url: "http://localhost:3000/api/account/profile",
      body: {
        confirmation: "DELETE",
        agreedToRules: true,
      },
    });
    const activeOrderRes = await deleteProfile(activeOrderReq);
    expect(activeOrderRes.status).toBe(400);
    const activeOrderData = await activeOrderRes.json();
    expect(activeOrderData.code).toBe("ACTIVE_ORDERS_EXIST");

    // Clean up active order
    await db.delete(orders).where(eq(orders.orderNumber, "VSM-TEST-DEL-01"));

    // 3. Successfully deletes account when all rules are satisfied
    const validDelReq = buildRequest({
      method: "DELETE",
      url: "http://localhost:3000/api/account/profile",
      body: {
        confirmation: "DELETE",
        agreedToRules: true,
      },
    });
    const validDelRes = await deleteProfile(validDelReq);
    expect(validDelRes.status).toBe(200);
    const validDelData = await validDelRes.json();
    expect(validDelData.success).toBe(true);

    // Verify user is deleted from database
    const [checkUser] = await db.select().from(users).where(eq(users.id, testUserId)).limit(1);
    expect(checkUser).toBeUndefined();
  });
});
