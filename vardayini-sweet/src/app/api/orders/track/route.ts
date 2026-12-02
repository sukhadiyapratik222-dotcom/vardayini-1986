import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { and, desc, eq, or, sql } from "drizzle-orm";
import { db, ensureDbMigrations } from "@/db";
import { orderItems, orders, stores, orderStatusHistory, orderMedia } from "@/db/schema";
import { getAuthUser } from "@/lib/auth";
import { maskPhone, maskName, parseAddressSnapshot, maskAddress } from "@/lib/order-utils";

export const dynamic = "force-dynamic";

interface TimelineStep {
  key: string;
  title: string;
  description: string;
  time?: string | null;
  completed: boolean;
  current: boolean;
  media?: any[];
}

export async function GET(request: Request) {
  try {
    await ensureDbMigrations();
    const url = new URL(request.url);
    const rawQuery = (url.searchParams.get("orderId") || url.searchParams.get("id") || "").trim();

    if (!rawQuery) {
      return NextResponse.json(
        { error: "Please provide an Order ID or Order Number to track." },
        { status: 400 }
      );
    }

    const cleanQuery = rawQuery.replace(/^#/, "").trim();
    const numericId = parseInt(cleanQuery, 10);
    const isNumeric = !isNaN(numericId) && String(numericId) === cleanQuery;

    // 1. Query SQLite / Primary Database
    let orderRow: any = null;
    try {
      if (isNumeric) {
        const rows = await db
          .select()
          .from(orders)
          .where(or(eq(orders.id, numericId), eq(orders.orderNumber, cleanQuery)))
          .limit(1);
        orderRow = rows[0] || null;
      } else {
        const rows = await db
          .select()
          .from(orders)
          .where(eq(orders.orderNumber, cleanQuery))
          .limit(1);
        orderRow = rows[0] || null;
      }
    } catch (dbErr) {
      console.warn("[Order Track] Local DB query error:", dbErr);
    }

    // 2. Fallback to MongoDB if not found in SQLite
    if (!orderRow) {
      try {
        const { getMongoDb } = await import("@/lib/mongodb");
        const mongo = await getMongoDb();
        if (mongo) {
          const col = mongo.collection("orders");
          let mDoc: any = null;
          if (isNumeric) {
            mDoc = await col.findOne({
              $or: [{ id: numericId }, { orderNumber: cleanQuery }],
            });
          } else {
            mDoc = await col.findOne({ orderNumber: cleanQuery });
          }

          if (mDoc) {
            orderRow = {
              id: mDoc.id || 0,
              orderNumber: mDoc.orderNumber || cleanQuery,
              userId: mDoc.userId || null,
              guestName: mDoc.guestName || "Customer",
              guestPhone: mDoc.guestPhone || "",
              status: mDoc.status || "confirmed",
              subtotal: mDoc.subtotal || 0,
              discount: mDoc.discount || 0,
              deliveryFee: mDoc.deliveryFee || 0,
              total: mDoc.total || 0,
              addressSnapshot: typeof mDoc.addressSnapshot === "object" ? JSON.stringify(mDoc.addressSnapshot) : mDoc.addressSnapshot,
              deliverySlot: mDoc.deliverySlot || "Standard Delivery",
              fulfillmentType: mDoc.fulfillmentType || (mDoc.pickupStoreId ? "pickup" : "delivery"),
              pickupStoreId: mDoc.pickupStoreId || null,
              pickupDate: mDoc.pickupDate || null,
              pickupSlot: mDoc.pickupSlot || null,
              estimatedReadyAt: mDoc.estimatedReadyAt || null,
              actualReadyAt: mDoc.actualReadyAt || null,
              pickupOtp: mDoc.pickupOtp || null,
              paymentMethod: mDoc.paymentMethod || "cod",
              paymentStatus: mDoc.paymentStatus || "pending",
              courierName: mDoc.courierName || null,
              trackingNumber: mDoc.trackingNumber || null,
              trackingUrl: mDoc.trackingUrl || null,
              expectedDeliveryDate: mDoc.expectedDeliveryDate || null,
              deliveredAt: mDoc.deliveredAt || null,
              cancelledAt: mDoc.cancelledAt || null,
              cancelReason: mDoc.cancelReason || null,
              createdAt: mDoc.createdAt || new Date().toISOString(),
              items: mDoc.items || [],
            };
          }
        }
      } catch (mErr) {
        console.warn("[Order Track] MongoDB fallback error:", mErr);
      }
    }

    if (!orderRow) {
      return NextResponse.json(
        {
          error: `No order found matching "${rawQuery}". Please check your Order ID and try again.`,
        },
        { status: 404 }
      );
    }

    // 3. Fetch Items
    let items: any[] = [];
    if (orderRow.items && Array.isArray(orderRow.items) && orderRow.items.length > 0) {
      items = orderRow.items;
    } else if (orderRow.id) {
      try {
        items = await db
          .select({
            id: orderItems.id,
            productName: orderItems.productName,
            variantWeight: orderItems.variantWeight,
            unitPrice: orderItems.unitPrice,
            quantity: orderItems.quantity,
            imageUrl: orderItems.imageUrl,
          })
          .from(orderItems)
          .where(eq(orderItems.orderId, orderRow.id));
      } catch (itemErr) {
        console.warn("[Order Track] Items fetch notice:", itemErr);
      }
    }

    // 4. Fetch Pickup Store Details if Store Pickup Order
    const isPickup = orderRow.fulfillmentType === "pickup" || Boolean(orderRow.pickupStoreId);
    let pickupStoreDetails: any = null;

    if (orderRow.pickupStoreId) {
      try {
        const [foundStore] = await db
          .select()
          .from(stores)
          .where(eq(stores.id, orderRow.pickupStoreId))
          .limit(1);

        if (foundStore) {
          const lat = foundStore.lat;
          const lng = foundStore.lng;
          const addressEncoded = encodeURIComponent(
            `${foundStore.name}, ${foundStore.address}, ${foundStore.city}, Gujarat ${foundStore.pincode}`
          );

          pickupStoreDetails = {
            id: foundStore.id,
            name: foundStore.name,
            address: foundStore.address,
            city: foundStore.city,
            pincode: foundStore.pincode,
            phone: foundStore.phone,
            hours: foundStore.hours,
            openingTime: foundStore.openingTime,
            closingTime: foundStore.closingTime,
            prepTimeMinutes: foundStore.prepTimeMinutes,
            latitude: lat,
            longitude: lng,
            googleMapsUrl: lat && lng
              ? `https://www.google.com/maps/search/?api=1&query=${lat},${lng}`
              : `https://www.google.com/maps/search/?api=1&query=${addressEncoded}`,
            directionsUrl: lat && lng
              ? `https://www.google.com/maps/dir/?api=1&destination=${lat},${lng}`
              : `https://www.google.com/maps/dir/?api=1&destination=${addressEncoded}`,
          };
        }
      } catch (stErr) {
        console.warn("[Order Track] Store fetch error:", stErr);
      }
    }

    // 5. Fetch Order Status History
    let statusHistory: any[] = [];
    if (orderRow.id) {
      try {
        statusHistory = await db
          .select({
            status: orderStatusHistory.status,
            notes: orderStatusHistory.note,
            createdAt: orderStatusHistory.createdAt,
          })
          .from(orderStatusHistory)
          .where(eq(orderStatusHistory.orderId, orderRow.id))
          .orderBy(desc(orderStatusHistory.createdAt));
      } catch {}
    }

    // 5b. Fetch media uploaded by kitchen for this order
    const mediaByStage: Record<string, any[]> = {
      order_received: [],
      confirmed: [],
      preparing: [],
      kitchen: [],
      packed: [],
      ready_for_pickup: [],
      shipped: [],
      completed: [],
      delivered: [],
    };
    if (orderRow.id) {
      try {
        const mRows = await db
          .select()
          .from(orderMedia)
          .where(and(eq(orderMedia.orderId, orderRow.id), eq(orderMedia.hidden, false)))
          .orderBy(orderMedia.createdAt);
        for (const m of mRows) {
          const item = {
            id: m.id,
            stage: m.stage,
            fileUrl: m.fileUrl,
            mediaType: m.mediaType,
            caption: m.caption,
            uploadedBy: m.uploadedBy,
            createdAt: m.createdAt,
          };
          if (!mediaByStage[m.stage]) mediaByStage[m.stage] = [];
          mediaByStage[m.stage].push(item);
          if (m.stage === "preparing") mediaByStage["kitchen"]?.push(item);
          if (m.stage === "order_received") mediaByStage["confirmed"]?.push(item);
          if (m.stage === "ready_for_pickup") mediaByStage["shipped"]?.push(item);
          if (m.stage === "completed") mediaByStage["delivered"]?.push(item);
        }
      } catch {}
    }

    // 5c. Generate or fetch private Kitchen Cam tracking token
    let kitchenCamToken: string | null = null;
    let kitchenCamUrl: string | null = null;
    try {
      const { getOrCreatePickupTrackingToken } = await import("@/lib/kitchen-cam");
      kitchenCamToken = await getOrCreatePickupTrackingToken(
        orderRow.id,
        orderRow.orderNumber,
        isPickup ? "pickup" : "delivery"
      );
      if (kitchenCamToken) {
        kitchenCamUrl = `/pickup-cam/${kitchenCamToken}`;
      }
    } catch (camErr) {
      console.warn("[Order Track] Kitchen cam token fetch notice:", camErr);
    }

    // Check if requester is authorized to view this order
    const authUser = await getAuthUser(request);
    const guestToken = url.searchParams.get("token") || url.searchParams.get("guestToken") || request.headers.get("x-guest-token");
    let cookieGuestCartId: string | undefined;
    try {
      const cookieStore = await cookies();
      cookieGuestCartId = cookieStore.get("vs_cart")?.value;
    } catch {}

    const isAdmin = authUser?.role === "admin" || authUser?.role === "super_admin";
    let isAllowed = false;

    if (isAdmin) {
      isAllowed = true;
    } else if (orderRow.userId) {
      // Registered user order: STRICT OWNERSHIP (prevents IDOR between User A and User B)
      if (authUser && authUser.id === orderRow.userId) {
        isAllowed = true;
      }
    } else {
      // Guest order: allowed for public tracking, with sensitive fields masked (phone, OTP, address)
      isAllowed = true;
    }

    if (!isAllowed) {
      return NextResponse.json(
        { error: "Order tracking information not found." },
        { status: 404, headers: { "Cache-Control": "no-store, private" } }
      );
    }

    const isOwner = Boolean(
      (authUser && orderRow.userId && authUser.id === orderRow.userId) ||
      isAdmin ||
      (!orderRow.userId && authUser?.phone && orderRow.guestPhone === authUser.phone)
    );

    // Format address
    const addr = maskAddress(orderRow.addressSnapshot);

    // 6. Construct Live Tracking Timeline
    const recordedCreatedAt = orderRow.createdAt || statusHistory[statusHistory.length - 1]?.createdAt;
    const createdAtDate = recordedCreatedAt ? new Date(recordedCreatedAt) : null;
    const createdDateStr = createdAtDate && Number.isFinite(createdAtDate.getTime())
      ? createdAtDate.toLocaleDateString("en-IN", {
          day: "numeric",
          month: "short",
          hour: "2-digit",
          minute: "2-digit",
        })
      : null;

    const status = (orderRow.status || "confirmed").toLowerCase();
    const isCancelled = status === "cancelled";

    let timeline: TimelineStep[] = [];
    let currentStepIndex = 0;

    if (isCancelled) {
      currentStepIndex = -1;
      timeline = [
        {
          key: "confirmed",
          title: "Order Placed",
          description: "Your order was successfully recorded.",
          time: createdDateStr,
          completed: true,
          current: false,
        },
        {
          key: "cancelled",
          title: "Order Cancelled",
          description: orderRow.cancelReason || "Order was cancelled upon request.",
          time: orderRow.cancelledAt
            ? new Date(orderRow.cancelledAt).toLocaleDateString("en-IN", {
                day: "numeric",
                month: "short",
                hour: "2-digit",
                minute: "2-digit",
              })
            : "Cancelled",
          completed: true,
          current: true,
        },
      ];
    } else if (isPickup) {
      // Store Pickup Timeline:
      // Stage 0: Order Placed & Confirmed
      // Stage 1: Kitchen Fresh Preparation
      // Stage 2: Ready for Pickup
      // Stage 3: Picked Up
      if (status === "picked_up" || status === "delivered") {
        currentStepIndex = 3;
      } else if (status === "ready_for_pickup") {
        currentStepIndex = 2;
      } else if (status === "preparing" || status === "processing" || status === "packed") {
        currentStepIndex = 1;
      } else {
        currentStepIndex = 0;
      }

      const readyTimeStr = orderRow.actualReadyAt
        ? new Date(orderRow.actualReadyAt).toLocaleTimeString("en-IN", { hour: "2-digit", minute: "2-digit" })
        : orderRow.estimatedReadyAt || "As scheduled";

      const pickupTimeStr = orderRow.deliveredAt
        ? new Date(orderRow.deliveredAt).toLocaleDateString("en-IN", {
            day: "numeric",
            month: "short",
            hour: "2-digit",
            minute: "2-digit",
          })
        : "Collected";

      timeline = [
        {
          key: "confirmed",
          title: "Order Placed & Confirmed",
          description: `Order accepted for pickup at ${pickupStoreDetails?.name || "Store"}.`,
          time: createdDateStr,
          completed: currentStepIndex >= 0,
          current: currentStepIndex === 0,
          media: mediaByStage["confirmed"] || [],
        },
        {
          key: "preparing",
          title: "Fresh Kitchen Preparation",
          description: "Halwais are preparing your fresh sweets in 100% Shuddh Desi Ghee.",
          time: currentStepIndex >= 1 ? "In Progress / Handcrafted" : "Scheduled",
          completed: currentStepIndex >= 1,
          current: currentStepIndex === 1,
          media: mediaByStage["preparing"] || [],
        },
        {
          key: "ready_for_pickup",
          title: "Ready for Pickup",
          description: currentStepIndex >= 2
            ? `Your order is freshly packed at the counter. Show OTP: ${orderRow.pickupOtp || "******"}`
            : `Estimated ready around: ${orderRow.estimatedReadyAt || "Scheduled window"}`,
          time: currentStepIndex >= 2 ? readyTimeStr : "Estimated Soon",
          completed: currentStepIndex >= 2,
          current: currentStepIndex === 2,
          media: mediaByStage["ready_for_pickup"] || [],
        },
        {
          key: "picked_up",
          title: "Order Picked Up",
          description: currentStepIndex >= 3
            ? `Handed over to customer${orderRow.pickupVerifiedBy ? ` (Verified by ${orderRow.pickupVerifiedBy})` : ""}. Enjoy!`
            : "Pending customer collection at counter.",
          time: currentStepIndex >= 3 ? pickupTimeStr : "Awaiting Pickup",
          completed: currentStepIndex >= 3,
          current: currentStepIndex === 3,
          media: mediaByStage["completed"] || [],
        },
      ];
    } else {
      // Home Delivery Timeline
      if (status === "delivered") {
        currentStepIndex = 4;
      } else if (status === "shipped") {
        currentStepIndex = 3;
      } else if (status === "processing" || status === "packed") {
        currentStepIndex = 2;
      } else if (status === "confirmed" || status === "preparing") {
        currentStepIndex = 1;
      } else {
        currentStepIndex = 0;
      }

      timeline = [
        {
          key: "confirmed",
          title: "Order Placed & Confirmed",
          description: "Order accepted by Vardayini Sweet Mart kitchen desk.",
          time: createdDateStr,
          completed: currentStepIndex >= 0,
          current: currentStepIndex === 0,
          media: mediaByStage["confirmed"] || [],
        },
        {
          key: "kitchen",
          title: "Fresh Handcrafted Preparation",
          description: "Mithai crafted with 100% Shuddh Desi Ghee & fresh batch preparation.",
          time: currentStepIndex >= 1 ? "In Progress / Prepared" : "Scheduled",
          completed: currentStepIndex >= 1,
          current: currentStepIndex === 1,
          media: mediaByStage["kitchen"] || [],
        },
        {
          key: "packed",
          title: "Aroma-Lock Insulated Packaging",
          description: "Inspected for golden texture, sealed in food-grade fresh box.",
          time: currentStepIndex >= 2 ? "Sealed & Labeled" : "Pending Packing",
          completed: currentStepIndex >= 2,
          current: currentStepIndex === 2,
          media: mediaByStage["packed"] || [],
        },
        {
          key: "shipped",
          title: "Out for Express Dispatch",
          description: orderRow.courierName
            ? `Dispatched via ${orderRow.courierName} ${orderRow.trackingNumber ? `(#${orderRow.trackingNumber})` : ""}`
            : "Handed over to our Kalol express delivery partner.",
          time: currentStepIndex >= 3 ? "On the Way" : "Estimated Dispatch",
          completed: currentStepIndex >= 3,
          current: currentStepIndex === 3,
          media: mediaByStage["shipped"] || [],
        },
        {
          key: "delivered",
          title: "Delivered to Doorstep",
          description: "Enjoy sweet moments with authentic Gujarati mithai!",
          time: orderRow.deliveredAt
            ? new Date(orderRow.deliveredAt).toLocaleDateString("en-IN", {
                day: "numeric",
                month: "short",
                hour: "2-digit",
                minute: "2-digit",
              })
            : orderRow.deliverySlot || "Expected Soon",
          completed: currentStepIndex >= 4,
          current: currentStepIndex === 4,
          media: mediaByStage["delivered"] || [],
        },
      ];
    }

    return NextResponse.json({
      success: true,
      order: {
        id: orderRow.id,
        orderNumber: orderRow.orderNumber,
        status: orderRow.status,
        fulfillmentType: isPickup ? "pickup" : "delivery",
        kitchenCamToken,
        kitchenCamUrl,
        isCancelled,
        total: orderRow.total,
        subtotal: orderRow.subtotal,
        discount: orderRow.discount,
        deliveryFee: orderRow.deliveryFee,
        deliverySlot: orderRow.deliverySlot || "Standard Delivery Slot",
        paymentMethod: orderRow.paymentMethod || "cod",
        paymentStatus: orderRow.paymentStatus || "pending",
        createdAt: createdAtDate && Number.isFinite(createdAtDate.getTime())
          ? createdAtDate.toISOString()
          : null,
        expectedDeliveryDate: orderRow.expectedDeliveryDate,
        deliveredAt: orderRow.deliveredAt,
        cancelledAt: orderRow.cancelledAt,
        cancelReason: orderRow.cancelReason,
        returnStatus: orderRow.returnStatus || "none",
        returnReason: orderRow.returnReason || null,
        refundStatus: orderRow.refundStatus || "none",
        refundAmount: orderRow.refundAmount || 0,
        // Store Pickup specific payload
        pickupDetails: isPickup
          ? {
              storeId: pickupStoreDetails?.id || orderRow.pickupStoreId,
              storeName: pickupStoreDetails?.name || "Vardayini Sweet Mart",
              storeAddress: pickupStoreDetails?.address || "Mandvi Main Road",
              storeCity: pickupStoreDetails?.city || "Kalol",
              storePincode: pickupStoreDetails?.pincode || "390001",
              storePhone: pickupStoreDetails?.phone || "+91 98250 19760",
              storeHours: pickupStoreDetails?.hours || "8:00 AM - 10:00 PM",
              pickupDate: orderRow.pickupDate,
              pickupSlot: orderRow.pickupSlot,
              estimatedReadyAt: orderRow.estimatedReadyAt,
              actualReadyAt: orderRow.actualReadyAt,
              pickupOtp: isOwner ? orderRow.pickupOtp : "******",
              pickupVerifiedBy: orderRow.pickupVerifiedBy,
              googleMapsUrl: pickupStoreDetails?.googleMapsUrl || `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent("Vardayini Sweet Mart Kalol")}`,
              directionsUrl: pickupStoreDetails?.directionsUrl || `https://www.google.com/maps/dir/?api=1&destination=${encodeURIComponent("Vardayini Sweet Mart Kalol")}`,
              instructions: [
                "Please show your 6-digit Pickup OTP or Order Number at the store express counter.",
                "Inspect sweets packaging seal before leaving the counter.",
                orderRow.paymentStatus === "paid"
                  ? "Order is prepaid online. Collect directly without payment."
                  : "Pay at counter via Cash, UPI, or Card upon collection.",
              ],
            }
          : null,
        courier: !isPickup
          ? {
              name: orderRow.courierName || (currentStepIndex >= 3 ? "Gujarat Express Local Fleet" : null),
              trackingNumber: orderRow.trackingNumber || (currentStepIndex >= 3 ? `VSM-EXP-${orderRow.id}` : null),
              trackingUrl: orderRow.trackingUrl || null,
            }
          : null,
        recipient: {
          name: isOwner ? (orderRow.guestName || "Customer") : maskName(orderRow.guestName),
          phone: isOwner ? orderRow.guestPhone : maskPhone(orderRow.guestPhone),
          city: addr.city,
          state: addr.state,
          pincode: addr.pincode,
          addressDisplay: isOwner ? addr.fullAddress : addr.maskedSummary,
        },
        timeline,
        currentStepIndex,
        items: items.map((it) => ({
          id: it.id,
          productName: it.productName,
          variantWeight: it.variantWeight || "500g",
          unitPrice: it.unitPrice,
          quantity: it.quantity || 1,
          imageUrl: it.imageUrl || "/images/motichoor-showcase.jpg",
        })),
      },
    }, { headers: { "Cache-Control": "no-store, private" } });
  } catch (error: any) {
    console.error("[Order Tracking API Error]:", error);
    return NextResponse.json(
      { error: "Failed to retrieve order tracking information. Please try again." },
      { status: 500, headers: { "Cache-Control": "no-store, private" } }
    );
  }
}

export async function POST(request: Request) {
  // Support POST with { orderId: "..." }
  try {
    const body = await request.json().catch(() => ({}));
    const orderId = body.orderId || body.orderNumber || body.id;
    if (!orderId) {
      return NextResponse.json(
        { error: "Order ID is required." },
        { status: 400, headers: { "Cache-Control": "no-store, private" } }
      );
    }
    const headers = new Headers();
    const authHeader = request.headers.get("authorization");
    if (authHeader) headers.set("authorization", authHeader);
    const cookieHeader = request.headers.get("cookie");
    if (cookieHeader) headers.set("cookie", cookieHeader);

    const mockReq = new Request(`http://localhost/api/orders/track?orderId=${encodeURIComponent(String(orderId))}`, {
      headers,
    });
    return GET(mockReq);
  } catch (err: any) {
    return NextResponse.json({ error: err.message }, { status: 500 });
  }
}
