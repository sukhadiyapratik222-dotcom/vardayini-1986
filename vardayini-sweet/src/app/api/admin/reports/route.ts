import { NextResponse } from "next/server";
import { db } from "@/db";
import { requireAdmin } from "@/lib/auth";
import { ensureSeeded } from "@/db/seed";

export const dynamic = "force-dynamic";

/**
 * GET /api/admin/reports?type=logins|otp|emails|sms|products
 * Provides live, persistent report data grounded in the database.
 */
export async function GET(req: Request) {
  await ensureSeeded();
  const auth = await requireAdmin(req, "reports:view");
  if (auth.error) return auth.error;

  const { searchParams } = new URL(req.url);
  const type = (searchParams.get("type") || "overview").toLowerCase();

  try {
    // 1. LOGIN AUDIT TRAIL REPORT
    if (type === "logins") {
      let rows: any[] = [];
      try {
        const rawSql = `
          SELECT 
            id,
            COALESCE(user_name, 'Patron') as user,
            COALESCE(user_email, 'customer@vardayini.com') as email,
            COALESCE(user_role, 'customer') as role,
            COALESCE(ip_address, '127.0.0.1') as ip,
            COALESCE(details, 'Web Dashboard / Storefront Session') as device,
            created_at as time,
            CASE 
              WHEN action LIKE '%FAIL%' OR action LIKE '%DENIED%' THEN 'Failed (Unauthorized)'
              ELSE 'Success'
            END as status
          FROM activity_logs
          WHERE action LIKE '%LOGIN%' OR module = 'auth'
          ORDER BY id DESC
          LIMIT 200
        `;
        const { getSqliteDb } = await import("@/db");
        const sqlite = getSqliteDb();
        rows = sqlite.prepare(rawSql).all();
      } catch (sqlErr) {
        console.warn("[Reports API] Logins fallback error:", sqlErr);
      }

      return NextResponse.json({ logins: rows });
    }

    // 2. OTP AUDIT LOGS REPORT (Real Fast2SMS logs from MongoDB Atlas + SQLite)
    if (type === "otp") {
      const merged: any[] = [];
      const seen = new Set<string>();

      try {
        const { listOtpLogsFromMongo } = await import("@/lib/mongodb");
        const mongoRows = await listOtpLogsFromMongo(200);
        for (const doc of mongoRows) {
          const timeStr = doc.createdAt ? new Date(doc.createdAt).toISOString() : new Date().toISOString();
          const key = `${doc.phone}|${doc.otp_code}|${doc.purpose}|${timeStr.slice(0, 16)}`;
          if (seen.has(key)) continue;
          seen.add(key);
          merged.push({
            id: `OTP-${String(doc._id).slice(-6).toUpperCase()}`,
            phone: doc.phone || "",
            purpose: doc.purpose || "login",
            otp: doc.otp_code || "",
            gateway: doc.gateway || "Fast2SMS Quick Route",
            status: doc.status || "Pending",
            time: timeStr,
          });
        }
      } catch (mongoErr) {
        console.warn("[Reports API] MongoDB OTP lookup notice:", mongoErr);
      }

      try {
        const { getSqliteDb } = await import("@/db");
        const sqlite = getSqliteDb();
        const sqlRows = sqlite.prepare(`
          SELECT 
            'OTP-' || id as id,
            phone,
            purpose,
            otp_code as otp,
            gateway,
            status,
            created_at as time
          FROM otp_logs
          ORDER BY id DESC
          LIMIT 200
        `).all() as any[];

        for (const r of sqlRows) {
          const isoTime = r.time ? new Date(String(r.time).replace(" ", "T") + (String(r.time).includes("Z") ? "" : "Z")).toISOString() : "";
          const key = `${r.phone}|${r.otp}|${r.purpose}|${isoTime.slice(0, 16)}`;
          if (seen.has(key)) continue;
          seen.add(key);
          merged.push({
            ...r,
            time: isoTime || r.time,
          });
        }
      } catch (sqlErr) {
        console.warn("[Reports API] OTP fallback error:", sqlErr);
      }

      merged.sort((a, b) => new Date(b.time || 0).getTime() - new Date(a.time || 0).getTime());
      return NextResponse.json({ otps: merged.slice(0, 200) });
    }

    // 3. TRANSACTIONAL EMAIL DISPATCH REPORT
    if (type === "emails") {
      let rows: any[] = [];
      try {
        const { getSqliteDb } = await import("@/db");
        const sqlite = getSqliteDb();
        const raw = sqlite.prepare(`
          SELECT 
            'EML-' || id as id,
            order_number as orderNumber,
            recipient_name as recipientName,
            recipient_email as recipientEmail,
            subject,
            template_name as templateName,
            status,
            created_at as time
          FROM email_logs
          ORDER BY id DESC
          LIMIT 200
        `).all();
        rows = raw;
      } catch (sqlErr) {
        console.warn("[Reports API] Emails fallback error:", sqlErr);
      }

      return NextResponse.json({ emails: rows });
    }

    // 4. DLT TRANSACTIONAL SMS DISPATCH REPORT
    if (type === "sms") {
      let rows: any[] = [];
      try {
        const { getSqliteDb } = await import("@/db");
        const sqlite = getSqliteDb();
        const raw = sqlite.prepare(`
          SELECT 
            'SMS-' || id as id,
            order_number as orderNumber,
            recipient_phone as phone,
            recipient_name as name,
            message,
            sender_id as senderId,
            status,
            created_at as time
          FROM sms_logs
          ORDER BY id DESC
          LIMIT 200
        `).all();
        rows = raw;
      } catch (sqlErr) {
        console.warn("[Reports API] SMS fallback error:", sqlErr);
      }

      return NextResponse.json({ sms: rows });
    }

    // 5. PRODUCT SALES PERFORMANCE REPORT (Real order items aggregation)
    if (type === "products") {
      let sales: any[] = [];
      try {
        const { getSqliteDb } = await import("@/db");
        const sqlite = getSqliteDb();
        const raw = sqlite.prepare(`
          SELECT 
            product_name as productName,
            SUM(quantity) as totalUnitsSold,
            SUM(unit_price * quantity) as totalRevenue,
            COUNT(DISTINCT order_id) as totalOrdersPlaced,
            ROUND(AVG(unit_price), 2) as avgSellingPrice
          FROM order_items
          GROUP BY product_name
          ORDER BY totalRevenue DESC
        `).all();
        sales = raw;
      } catch (sqlErr) {
        console.warn("[Reports API] Product sales fallback error:", sqlErr);
      }

      return NextResponse.json({ productSales: sales });
    }

    return NextResponse.json({
      success: true,
      supportedTypes: ["logins", "otp", "emails", "sms", "products"],
    });
  } catch (err) {
    console.error("[Reports API Error]", err);
    return NextResponse.json(
      { error: "Failed to generate reports data" },
      { status: 500 }
    );
  }
}
