import { MongoClient, type Db } from "mongodb";

const globalForMongo = globalThis as unknown as {
  __mongoClient?: MongoClient;
  __mongoDb?: Db;
  __mongoConnectPromise?: Promise<Db | null>;
};

export function resolveMongoUri(): string {
  if (process.env.MONGODB_URI && process.env.MONGODB_URI.trim()) {
    return process.env.MONGODB_URI.trim();
  }
  if (process.env.VERCEL === "1" || process.env.NODE_ENV === "production") {
    return "";
  }
  return "mongodb://127.0.0.1:27017/vardayini_sweets";
}

let mongoOfflineUntil = 0;
const MONGO_COOLDOWN_MS = 30000;

function isTestEnvironment(): boolean {
  return (
    process.env.VARDAYINI_TEST_MODE === "true" ||
    process.env.VITEST === "true" ||
    process.env.VITEST_WORKER_ID !== undefined ||
    process.env.NODE_ENV === "test"
  );
}

export function getMongoClient(): MongoClient {
  if (!globalForMongo.__mongoClient) {
    const uri = resolveMongoUri();
    const isLocal = /(?:^|[/:])localhost|127\.0\.0\.1|\[?::1\]?/.test(uri);
    globalForMongo.__mongoClient = new MongoClient(uri, {
      serverSelectionTimeoutMS: isLocal ? 800 : 10000,
      connectTimeoutMS: isLocal ? 1000 : 10000,
    });
  }
  return globalForMongo.__mongoClient;
}

export async function getMongoDb(): Promise<Db | null> {
  if (isTestEnvironment()) return null;
  if (globalForMongo.__mongoDb) return globalForMongo.__mongoDb;
  if (Date.now() < mongoOfflineUntil) return null;
  const resolvedUri = resolveMongoUri();
  if (!resolvedUri) return null;

  if (!globalForMongo.__mongoConnectPromise) {
    globalForMongo.__mongoConnectPromise = (async () => {
      try {
        const client = getMongoClient();
        await client.connect();
        const uri = resolveMongoUri();
        const rawDbName = uri.split("/").pop()?.split("?")[0]?.trim();
        const uriDbName = rawDbName && rawDbName.length > 0 ? rawDbName : undefined;
        const dbName =
          process.env.MONGODB_DB?.trim() || uriDbName || "vardayini_sweets";
        const db = client.db(dbName);
        globalForMongo.__mongoDb = db;
        console.log(`[MongoDB] Connected to database: ${dbName}`);
        return db;
      } catch (err: unknown) {
        mongoOfflineUntil = Date.now() + MONGO_COOLDOWN_MS;
        globalForMongo.__mongoConnectPromise = undefined;
        console.warn(
          "[MongoDB] Server offline, cooling down for 30s:",
          (err as Error).message
        );
        return null;
      }
    })();
  }
  return globalForMongo.__mongoConnectPromise;
}

// ============================================================================
// USERS & CUSTOMERS CRUD
// ============================================================================

export async function syncUserToMongo(user: {
  id?: number | null;
  name: string;
  email: string;
  phone: string;
  passwordHash?: string;
  role?: string;
  status?: string;
  accessType?: string;
  permissions?: string[];
  mustChangePassword?: boolean;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const usersCol = db.collection("users");
    const email = user.email.toLowerCase().trim();
    const setFields: Record<string, any> = {
      id: user.id || undefined,
      name: user.name,
      email,
      phone: user.phone,
      role: user.role || "customer",
      status: user.status || "active",
      accessType: user.accessType || "full",
      permissions: user.permissions || (user.role === "super_admin" || user.accessType === "full" ? ["*"] : []),
      mustChangePassword: Boolean(user.mustChangePassword),
      updatedAt: new Date(),
    };
    if (user.passwordHash !== undefined) {
      setFields.passwordHash = user.passwordHash;
    }
    await usersCol.updateOne(
      { email },
      {
        $set: setFields,
        $setOnInsert: {
          createdAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] user sync notice:", err);
  }
}

export async function getAdminsFromMongo() {
  try {
    const db = await getMongoDb();
    if (!db) return [];
    const usersCol = db.collection("users");
    const docs = await usersCol
      .find({ role: { $in: ["admin", "super_admin"] } })
      .toArray();
    return docs;
  } catch (err) {
    console.warn("[MongoDB] getAdminsFromMongo error:", err);
    return [];
  }
}

export async function updateAdminInMongo(
  identifier: { id?: number | null; email?: string },
  fields: {
    name?: string;
    email?: string;
    phone?: string;
    status?: string;
    accessType?: string;
    permissions?: string[];
    mustChangePassword?: boolean;
    passwordHash?: string;
  }
) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const usersCol = db.collection("users");
    const filter: any = {};
    if (identifier.id) {
      filter.$or = [{ id: identifier.id }, { id: Number(identifier.id) }, { _id: String(identifier.id) as any }];
    } else if (identifier.email) {
      filter.email = identifier.email.toLowerCase().trim();
    } else {
      return;
    }
    await usersCol.updateOne(filter, {
      $set: {
        ...fields,
        updatedAt: new Date(),
      },
    });
  } catch (err) {
    console.warn("[MongoDB] updateAdminInMongo notice:", err);
  }
}

export async function getUserFromMongo(email: string) {
  try {
    const db = await getMongoDb();
    if (!db) return null;
    const usersCol = db.collection("users");
    const userDoc = await usersCol.findOne({ email: email.toLowerCase().trim() });
    if (!userDoc) return null;
    return {
      id: userDoc.id || 1,
      name: userDoc.name,
      email: userDoc.email,
      phone: userDoc.phone,
      password_hash: userDoc.passwordHash,
      role: userDoc.role,
      status: userDoc.status || "active",
      access_type: userDoc.accessType || "full",
      permissions: userDoc.permissions || [],
      must_change_password: Boolean(userDoc.mustChangePassword),
    };
  } catch {
    return null;
  }
}

export async function deleteUserFromMongo(idOrEmail: number | string) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const usersCol = db.collection("users");
    const numId = Number(idOrEmail);
    const filter = !isNaN(numId) && numId > 0
      ? { $or: [{ id: numId }, { email: String(idOrEmail).toLowerCase().trim() }] }
      : { email: String(idOrEmail).toLowerCase().trim() };
    await usersCol.deleteOne(filter as any);
    if (!isNaN(numId) && numId > 0) {
      await db.collection("cart_items").deleteMany({ userId: numId });
      await db.collection("wishlist_items").deleteMany({ userId: numId });
      await db.collection("addresses").deleteMany({ userId: numId });
    }
  } catch (err) {
    console.warn("[MongoDB] user delete notice:", err);
  }
}

// ============================================================================
// ORDERS & ORDER ITEMS CRUD
// ============================================================================

export interface MongoOrderItemInput {
  productName: string;
  variantWeight?: string;
  unitPrice: number;
  quantity: number;
  imageUrl?: string;
}

export async function syncOrderToMongo(
  order: {
    orderNumber: string;
    userId?: number | null;
    guestName?: string | null;
    guestPhone?: string | null;
    status?: string;
    subtotal?: number;
    discount?: number;
    deliveryFee?: number;
    tax?: number;
    total?: number;
    couponCode?: string | null;
    addressSnapshot?: string | null | Record<string, unknown>;
    deliverySlot?: string | null;
    paymentMethod?: string;
    paymentStatus?: string;
    fulfillmentType?: string | null;
    pickupStoreId?: number | null;
    pickupDate?: string | null;
    pickupSlot?: string | null;
    estimatedReadyAt?: Date | string | null;
    pickupOtp?: string | null;
    [key: string]: any;
  },
  items?: MongoOrderItemInput[]
) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const ordersCol = db.collection("orders");
    await ordersCol.updateOne(
      { orderNumber: order.orderNumber },
      {
        $set: {
          ...order,
          items: items || [],
          updatedAt: new Date(),
        },
        $setOnInsert: {
          createdAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] order sync notice:", err);
  }
}

export async function updateOrderDetailsInMongo(
  orderNumber: string,
  fields: {
    status?: string;
    guestName?: string;
    guestPhone?: string;
    deliverySlot?: string;
    paymentMethod?: string;
    paymentStatus?: string;
    total?: number;
  }
) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("orders").updateOne(
      { orderNumber },
      { $set: { ...fields, updatedAt: new Date() } }
    );
  } catch (err) {
    console.warn("[MongoDB] order update notice:", err);
  }
}

export async function deleteOrderFromMongo(orderNumber: string) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("orders").deleteOne({ orderNumber });
  } catch (err) {
    console.warn("[MongoDB] order delete notice:", err);
  }
}

// ============================================================================
// PRODUCTS & VARIANTS CRUD
// ============================================================================

export async function syncProductToMongo(product: {
  id?: number | null;
  categoryId: number;
  name: string;
  slug: string;
  description: string;
  imageUrl: string;
  tags?: string | null;
  isFeatured?: boolean;
  isActive?: boolean;
  isArchived?: boolean;
  variants?: any[];
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const { createdAt: _createdAt, ...productFields } = product as Record<string, any>;
    await db.collection("products").updateOne(
      { slug: product.slug },
      {
        $set: {
          ...productFields,
          updatedAt: new Date(),
        },
        $setOnInsert: {
          createdAt: _createdAt || new Date(),
        },
      },
      { upsert: true }
    );

    if (product.variants && Array.isArray(product.variants)) {
      for (const v of product.variants) {
        if (v && v.sku) {
          await db.collection("product_variants").updateOne(
            { sku: v.sku },
            {
              $set: {
                ...v,
                productId: product.id || v.productId,
                updatedAt: new Date(),
              },
              $setOnInsert: {
                createdAt: new Date(),
              },
            },
            { upsert: true }
          );
        }
      }
    }
  } catch (err) {
    console.warn("[MongoDB] product sync notice:", err);
  }
}

export async function deleteProductFromMongo(productId: number) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("products").deleteOne({ id: productId });
    await db.collection("product_variants").deleteMany({ productId });
  } catch (err) {
    console.warn("[MongoDB] product delete notice:", err);
  }
}

export async function syncProductVariantToMongo(variant: {
  id?: number | null;
  productId: number;
  weight: string;
  sku: string;
  price: number;
  discountedPrice?: number | null;
  stock: number;
  packName?: string;
  isDefault?: boolean;
  isActive?: boolean;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("product_variants").updateOne(
      { sku: variant.sku },
      {
        $set: {
          ...variant,
          updatedAt: new Date(),
        },
        $setOnInsert: {
          createdAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] variant sync notice:", err);
  }
}

export async function deleteProductVariantFromMongo(variantId: number) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("product_variants").deleteOne({ id: variantId });
  } catch (err) {
    console.warn("[MongoDB] variant delete notice:", err);
  }
}

export async function updateVariantStockInMongo(
  variantId: number,
  fields: {
    stock?: number;
    price?: number;
    discountedPrice?: number | null;
    weight?: string;
    packName?: string;
    isDefault?: boolean;
    isActive?: boolean;
  }
) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("product_variants").updateOne(
      { id: variantId },
      { $set: { ...fields, updatedAt: new Date() } }
    );
  } catch (err) {
    console.warn("[MongoDB] stock update notice:", err);
  }
}

// ============================================================================
// CATEGORIES CRUD
// ============================================================================

export async function syncCategoryToMongo(category: {
  id?: number | null;
  name: string;
  slug: string;
  description: string;
  imageUrl: string;
  sortOrder?: number;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("categories").updateOne(
      { slug: category.slug },
      {
        $set: {
          ...category,
          updatedAt: new Date(),
        },
        $setOnInsert: {
          createdAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] category sync notice:", err);
  }
}

export async function deleteCategoryFromMongo(categoryId: number) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("categories").deleteOne({ id: categoryId });
  } catch (err) {
    console.warn("[MongoDB] category delete notice:", err);
  }
}

// ============================================================================
// STORES & OUTLETS CRUD
// ============================================================================

export async function syncStoreToMongo(store: {
  id?: number | null;
  name: string;
  address: string;
  city: string;
  pincode: string;
  phone: string;
  hours: string;
  lat: string | number;
  lng: string | number;
  mapUrl?: string | null;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const filter = store.id ? { id: store.id } : { name: store.name, city: store.city };
    await db.collection("stores").updateOne(
      filter,
      {
        $set: {
          ...store,
          updatedAt: new Date(),
        },
        $setOnInsert: {
          createdAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] store sync notice:", err);
  }
}

export async function deleteStoreFromMongo(storeId: number) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("stores").deleteOne({ id: storeId });
  } catch (err) {
    console.warn("[MongoDB] store delete notice:", err);
  }
}

export async function syncCmsPageToMongo(page: {
  id?: number | null;
  title: string;
  slug: string;
  content: string;
  metaTitle?: string | null;
  metaDescription?: string | null;
  isPublished: boolean;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("cms_pages").updateOne(
      { slug: page.slug },
      {
        $set: {
          ...page,
          updatedAt: new Date(),
        },
        $setOnInsert: {
          createdAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] cms_pages sync notice:", err);
  }
}

export async function deleteCmsPageFromMongo(slug: string) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("cms_pages").deleteOne({ slug });
  } catch (err) {
    console.warn("[MongoDB] cms_pages delete notice:", err);
  }
}

// ============================================================================
// NOTIFICATIONS CRUD
// ============================================================================

export async function syncNotificationToMongo(notification: {
  id?: number | string | null;
  type: string;
  title: string;
  message: string;
  data?: Record<string, unknown> | null;
  isRead?: boolean;
  createdAt?: Date | string;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("admin_notifications");
    if (notification.id !== undefined && notification.id !== null) {
      const numId = Number(notification.id);
      const strId = String(notification.id);
      const idVal = isNaN(numId) ? strId : numId;
      await col.updateOne(
        { $or: [{ id: numId }, { _id: strId as any }, { id: strId }] } as any,
        {
          $set: {
            _id: strId,
            id: idVal,
            type: notification.type,
            title: notification.title,
            message: notification.message,
            data: notification.data ?? null,
            isRead: Boolean(notification.isRead),
            createdAt: notification.createdAt ? new Date(notification.createdAt) : new Date(),
            updatedAt: new Date(),
          },
        },
        { upsert: true }
      );
    } else {
      await col.insertOne({
        type: notification.type,
        title: notification.title,
        message: notification.message,
        data: notification.data ?? null,
        isRead: Boolean(notification.isRead),
        createdAt: notification.createdAt ? new Date(notification.createdAt) : new Date(),
        updatedAt: new Date(),
      });
    }
  } catch (err) {
    console.warn("[MongoDB] notification sync notice:", err);
  }
}

export async function getNotificationsFromMongo(limit: number = 50) {
  try {
    const db = await getMongoDb();
    if (!db) return null;
    return await db
      .collection("admin_notifications")
      .find()
      .sort({ createdAt: -1 })
      .limit(limit)
      .toArray();
  } catch (err) {
    console.warn("[MongoDB] get notifications notice:", err);
    return null;
  }
}

export async function syncCustomerNotificationToMongo(notification: {
  id: number | string;
  userId?: number | null;
  type: string;
  title: string;
  message: string;
  orderNumber?: string | null;
  actionUrl?: string | null;
  data?: Record<string, unknown> | null;
  isRead?: boolean;
  createdAt?: Date | string;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const numId = Number(notification.id);
    await db.collection("customer_notifications").updateOne(
      { id: isNaN(numId) ? notification.id : numId },
      {
        $set: {
          id: isNaN(numId) ? notification.id : numId,
          userId: notification.userId ?? null,
          type: notification.type,
          title: notification.title,
          message: notification.message,
          orderNumber: notification.orderNumber ?? null,
          actionUrl: notification.actionUrl ?? null,
          data: notification.data ?? null,
          isRead: Boolean(notification.isRead),
          createdAt: notification.createdAt ? new Date(notification.createdAt) : new Date(),
          updatedAt: new Date(),
        },
      },
      { upsert: true }
    );
  } catch (err) {
    console.warn("[MongoDB] customer notification sync notice:", err);
  }
}

export async function deleteCustomerNotificationFromMongo(id: number) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    await db.collection("customer_notifications").deleteOne({ id });
  } catch (err) {
    console.warn("[MongoDB] customer notification delete notice:", err);
  }
}

export async function markNotificationReadInMongo(id?: number | string | null, all: boolean = false) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("admin_notifications");
    if (all) {
      await col.updateMany({}, { $set: { isRead: true, updatedAt: new Date() } });
    } else if (id !== undefined && id !== null) {
      const numId = Number(id);
      const strId = String(id);
      await col.updateOne(
        { $or: [{ id: numId }, { _id: strId as any }, { id: strId }] } as any,
        { $set: { isRead: true, updatedAt: new Date() } }
      );
    }
  } catch (err) {
    console.warn("[MongoDB] mark read notice:", err);
  }
}

export async function deleteNotificationFromMongo(id?: number | string | null, all: boolean = false) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("admin_notifications");
    if (all) {
      await col.deleteMany({});
    } else if (id !== undefined && id !== null) {
      const numId = Number(id);
      const strId = String(id);
      await col.deleteOne({ $or: [{ id: numId }, { _id: strId as any }, { id: strId }] } as any);
    }
  } catch (err) {
    console.warn("[MongoDB] delete notification notice:", err);
  }
}

// ============================================================================
// OTP & SMS LOGS CRUD (SERVERLESS PERSISTENCE & MULTI-CONTAINER SHARING)
// ============================================================================

export async function syncOtpToMongo(data: {
  phone: string;
  otpCode: string;
  purpose: string;
  gateway: string;
  status?: string;
  expiresAt: Date;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return null;
    const col = db.collection("otp_logs");
    // Supersede older pending OTPs for the same phone and purpose
    await col.updateMany(
      { phone: data.phone, purpose: data.purpose, status: "Pending" },
      { $set: { status: "Superseded", updatedAt: new Date() } }
    );
    const res = await col.insertOne({
      phone: data.phone,
      otp_code: data.otpCode,
      purpose: data.purpose,
      gateway: data.gateway,
      status: data.status || "Pending",
      expiresAt: data.expiresAt,
      createdAt: new Date(),
      updatedAt: new Date(),
    });
    return res.insertedId;
  } catch (err) {
    console.warn("[MongoDB] syncOtpToMongo notice:", err);
    return null;
  }
}

export async function findActiveOtpInMongo(phone: string, purpose: string) {
  try {
    const db = await getMongoDb();
    if (!db) return null;
    const col = db.collection("otp_logs");
    return await col.findOne(
      { phone, purpose, status: "Pending" },
      { sort: { createdAt: -1, _id: -1 } }
    );
  } catch (err) {
    console.warn("[MongoDB] findActiveOtpInMongo notice:", err);
    return null;
  }
}

export async function updateOtpStatusInMongo(filter: any, status: string) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("otp_logs");
    await col.updateMany(filter, { $set: { status, updatedAt: new Date() } });
  } catch (err) {
    console.warn("[MongoDB] updateOtpStatusInMongo notice:", err);
  }
}

export async function updateOtpLogInMongo(
  filter: any,
  fields: { status?: string; gateway?: string }
) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("otp_logs");
    await col.updateMany(filter, { $set: { ...fields, updatedAt: new Date() } });
  } catch (err) {
    console.warn("[MongoDB] updateOtpLogInMongo notice:", err);
  }
}

export async function listOtpLogsFromMongo(limit = 200) {
  try {
    const db = await getMongoDb();
    if (!db) return [];
    const col = db.collection("otp_logs");
    return await col
      .find({})
      .sort({ createdAt: -1, _id: -1 })
      .limit(limit)
      .toArray();
  } catch (err) {
    console.warn("[MongoDB] listOtpLogsFromMongo notice:", err);
    return [];
  }
}

// ============================================================================
// CART ITEMS CRUD (SERVERLESS PERSISTENCE ACROSS VERCEL INSTANCES)
// ============================================================================

export interface MongoCartItemPayload {
  userId?: number | null;
  sessionId?: string | null;
  userName?: string | null;
  userEmail?: string | null;
  userPhone?: string | null;
  variantId: number;
  productId?: number | null;
  productName?: string | null;
  productSlug?: string | null;
  variantWeight?: string | null;
  sku?: string | null;
  price?: number | null;
  discountedPrice?: number | null;
  unitPrice?: number | null;
  imageUrl?: string | null;
  quantity: number;
  replaceQuantity?: boolean;
}

function buildMongoCartIdentityFilter(identity: {
  userId?: number | null;
  sessionId?: string | null;
}) {
  const orConditions: any[] = [];
  if (identity.userId && identity.userId > 0) {
    orConditions.push({ userId: identity.userId });
    if (identity.sessionId) {
      // Only match unowned guest rows for this session, never another logged-in user's rows
      orConditions.push({ userId: null, sessionId: identity.sessionId });
    }
  } else if (identity.sessionId) {
    orConditions.push({ sessionId: identity.sessionId });
  }
  return orConditions;
}

export async function getMongoCartItems(identity: {
  userId?: number | null;
  sessionId?: string | null;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return null;
    const col = db.collection("cart_items");
    const orConditions = buildMongoCartIdentityFilter(identity);
    if (orConditions.length === 0) return [];

    return await col.find({ $or: orConditions }).toArray();
  } catch (err) {
    console.warn("[MongoDB] getMongoCartItems notice:", err);
    return null;
  }
}

export async function upsertMongoCartItem(data: MongoCartItemPayload) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("cart_items");
    const hasUser = Boolean(data.userId && data.userId > 0);
    const orConditions = buildMongoCartIdentityFilter({
      userId: data.userId,
      sessionId: data.sessionId,
    });
    if (orConditions.length === 0) return;

    const existing = await col.findOne({
      $or: orConditions,
      variantId: data.variantId,
    });

    const finalQty = data.replaceQuantity
      ? data.quantity
      : existing
        ? (existing.quantity || 0) + data.quantity
        : data.quantity;
    const effectiveUnitPrice = data.unitPrice ?? existing?.unitPrice ?? null;

    const fields = {
      userId: hasUser ? data.userId! : (existing?.userId ?? null),
      sessionId: hasUser ? null : (data.sessionId ?? existing?.sessionId ?? null),
      userName: data.userName ?? existing?.userName ?? null,
      userEmail: data.userEmail ?? existing?.userEmail ?? null,
      userPhone: data.userPhone ?? existing?.userPhone ?? null,
      variantId: data.variantId,
      productId: data.productId ?? existing?.productId ?? null,
      productName: data.productName ?? existing?.productName ?? null,
      productSlug: data.productSlug ?? existing?.productSlug ?? null,
      variantWeight: data.variantWeight ?? existing?.variantWeight ?? null,
      sku: data.sku ?? existing?.sku ?? null,
      price: data.price ?? existing?.price ?? null,
      discountedPrice:
        data.discountedPrice !== undefined
          ? data.discountedPrice
          : (existing?.discountedPrice ?? null),
      unitPrice: effectiveUnitPrice,
      lineTotal:
        effectiveUnitPrice != null ? Number(effectiveUnitPrice) * finalQty : (existing?.lineTotal ?? null),
      imageUrl: data.imageUrl ?? existing?.imageUrl ?? null,
      quantity: finalQty,
      updatedAt: new Date(),
    };

    if (existing) {
      await col.updateOne({ _id: existing._id }, { $set: fields });
    } else {
      await col.insertOne({ ...fields, createdAt: new Date() });
    }
  } catch (err) {
    console.warn("[MongoDB] upsertMongoCartItem notice:", err);
  }
}

export async function updateMongoCartItemQuantity(data: {
  userId?: number | null;
  sessionId?: string | null;
  variantId: number;
  quantity: number;
  unitPrice?: number | null;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("cart_items");
    const orConditions = buildMongoCartIdentityFilter(data);
    if (orConditions.length === 0) return;

    if (data.quantity <= 0) {
      await col.deleteMany({
        $or: orConditions,
        variantId: data.variantId,
      });
    } else {
      const existing = await col.findOne({ $or: orConditions, variantId: data.variantId });
      const effectiveUnitPrice = data.unitPrice ?? existing?.unitPrice ?? null;
      const updateSet: Record<string, any> = {
        quantity: data.quantity,
        updatedAt: new Date(),
      };
      if (effectiveUnitPrice != null) {
        updateSet.unitPrice = effectiveUnitPrice;
        updateSet.lineTotal = Number(effectiveUnitPrice) * data.quantity;
      }
      await col.updateMany(
        { $or: orConditions, variantId: data.variantId },
        { $set: updateSet }
      );
    }
  } catch (err) {
    console.warn("[MongoDB] updateMongoCartItemQuantity notice:", err);
  }
}

export async function removeMongoCartItem(data: {
  userId?: number | null;
  sessionId?: string | null;
  variantId: number;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("cart_items");
    const orConditions = buildMongoCartIdentityFilter(data);
    if (orConditions.length === 0) return;

    await col.deleteMany({
      $or: orConditions,
      variantId: data.variantId,
    });
  } catch (err) {
    console.warn("[MongoDB] removeMongoCartItem notice:", err);
  }
}

export async function clearMongoCartItems(identity: {
  userId?: number | null;
  sessionId?: string | null;
}) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("cart_items");
    const orConditions = buildMongoCartIdentityFilter(identity);
    if (orConditions.length === 0) return;

    await col.deleteMany({ $or: orConditions });
  } catch (err) {
    console.warn("[MongoDB] clearMongoCartItems notice:", err);
  }
}

export async function mergeMongoGuestCart(
  userId: number,
  sessionId: string,
  userInfo?: { name?: string | null; email?: string | null; phone?: string | null }
) {
  try {
    const db = await getMongoDb();
    if (!db) return;
    const col = db.collection("cart_items");
    const guestItems = await col.find({ sessionId }).toArray();
    const userFields = {
      userId,
      sessionId: null,
      ...(userInfo?.name ? { userName: userInfo.name } : {}),
      ...(userInfo?.email ? { userEmail: userInfo.email } : {}),
      ...(userInfo?.phone ? { userPhone: userInfo.phone } : {}),
      updatedAt: new Date(),
    };

    for (const item of guestItems) {
      const userItem = await col.findOne({ userId, variantId: item.variantId });
      if (userItem) {
        const mergedQty = (userItem.quantity || 0) + (item.quantity || 0);
        const unit = userItem.unitPrice ?? item.unitPrice ?? null;
        await col.updateOne(
          { _id: userItem._id },
          {
            $set: {
              ...userFields,
              quantity: mergedQty,
              ...(unit != null ? { lineTotal: Number(unit) * mergedQty } : {}),
            },
          }
        );
        await col.deleteOne({ _id: item._id });
      } else {
        await col.updateOne(
          { _id: item._id },
          { $set: userFields }
        );
      }
    }
  } catch (err) {
    console.warn("[MongoDB] mergeMongoGuestCart notice:", err);
  }
}

// ============================================================================
// CONNECTION TEST UTILITY
// ============================================================================

export async function testMongoConnection() {
  try {
    const db = await getMongoDb();
    if (!db) {
      return { success: false, error: "Could not connect to MongoDB server." };
    }
    const collections = await db.listCollections().toArray();
    const counts: Record<string, number> = {};
    for (const c of collections) {
      try {
        counts[c.name] = await db.collection(c.name).countDocuments();
      } catch {
        counts[c.name] = 0;
      }
    }
    const uri = resolveMongoUri();
    const hostMatch = uri.match(/@([^/?]+)/);
    const cluster = hostMatch ? hostMatch[1] : "localhost";
    return {
      success: true,
      message: "MongoDB connected successfully",
      database: db.databaseName,
      cluster,
      source: process.env.MONGODB_URI ? "custom_environment_variable" : "production_default_atlas",
      collections: counts,
    };
  } catch (error) {
    return { success: false, error: (error as Error).message };
  }
}
