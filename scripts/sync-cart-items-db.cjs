const fs = require("fs");
const path = require("path");
const { DatabaseSync } = require("node:sqlite");

// Load ai-genrated/.env.local or root .env.local without printing secrets
for (const rel of ["../ai-genrated/.env.local", "../.env.local"]) {
  try {
    const envPath = path.resolve(__dirname, rel);
    if (fs.existsSync(envPath)) {
      const lines = fs.readFileSync(envPath, "utf8").split(/\r?\n/);
      for (const line of lines) {
        const trimmed = line.trim();
        if (!trimmed || trimmed.startsWith("#")) continue;
        const eqIdx = trimmed.indexOf("=");
        if (eqIdx === -1) continue;
        const key = trimmed.slice(0, eqIdx).trim();
        let val = trimmed.slice(eqIdx + 1).trim();
        if ((val.startsWith('"') && val.endsWith('"')) || (val.startsWith("'") && val.endsWith("'"))) {
          val = val.slice(1, -1);
        }
        if (!process.env[key]) process.env[key] = val;
      }
    }
  } catch {}
}

const { MongoClient } = require(path.resolve(__dirname, "../ai-genrated/node_modules/mongodb"));

const APPLY = process.argv.includes("--apply");
const ATLAS_ONLY = process.argv.includes("--atlas-only");
const LOCAL_ONLY = process.argv.includes("--local-only");
const dbArg = process.argv.find((a) => a.startsWith("--db="))?.slice(5).trim();
const TEST_SESSION_REGEX = /(?:^coupon-test-session$|^buyer-session-A$|^checkout-lifecycle-session$|^cart[_-]test|test[-_]session)/i;
const TEST_PRODUCT_REGEX = /^Cart & Checkout Integrity\b/i;

function computeUnitPrice(price, discountedPrice) {
  if (discountedPrice !== null && discountedPrice !== undefined && Number(discountedPrice) > 0 && Number(discountedPrice) < Number(price)) {
    return Number(discountedPrice);
  }
  return Number(price || 0);
}

function loadSqliteCatalog(sqlite) {
  const usersById = new Map();
  for (const u of sqlite.prepare("SELECT id, name, email, phone FROM users").all()) {
    usersById.set(u.id, u);
  }
  const productsById = new Map();
  for (const p of sqlite.prepare("SELECT id, name, slug, image_url, is_active, is_archived FROM products").all()) {
    productsById.set(p.id, p);
  }
  const variantsById = new Map();
  for (const v of sqlite.prepare("SELECT id, product_id, weight, sku, price, discounted_price, stock, is_active FROM product_variants").all()) {
    variantsById.set(v.id, v);
  }
  return { usersById, productsById, variantsById };
}

function processSqliteDb(dbPath) {
  if (!fs.existsSync(dbPath)) {
    console.log(`[SQLite] Skipped (not found): ${dbPath}`);
    return null;
  }
  const sqlite = new DatabaseSync(dbPath);
  const catalog = loadSqliteCatalog(sqlite);
  const rows = sqlite.prepare("SELECT * FROM cart_items").all();

  const testIds = [];
  const orphanedVariantIds = [];
  const orphanedUserIds = [];
  const validRows = [];

  for (const r of rows) {
    if (r.session_id && TEST_SESSION_REGEX.test(r.session_id)) {
      testIds.push(r.id);
      continue;
    }
    const v = catalog.variantsById.get(r.variant_id);
    const p = v ? catalog.productsById.get(v.product_id) : null;
    if (!v || !p) {
      orphanedVariantIds.push(r.id);
      continue;
    }
    if (r.user_id !== null && !catalog.usersById.has(r.user_id)) {
      orphanedUserIds.push(r.id);
      continue;
    }
    validRows.push(r);
  }

  console.log(`\n[SQLite] ${dbPath}`);
  console.log(`  Total rows: ${rows.length} | Valid: ${validRows.length}`);
  console.log(`  Test rows: ${testIds.length}, Orphaned variant: ${orphanedVariantIds.length}, Orphaned user: ${orphanedUserIds.length}`);

  const toDelete = [...testIds, ...orphanedVariantIds, ...orphanedUserIds];
  if (APPLY && toDelete.length > 0) {
    const placeholders = toDelete.map(() => "?").join(",");
    const info = sqlite.prepare(`DELETE FROM cart_items WHERE id IN (${placeholders})`).run(...toDelete);
    console.log(`  ✓ Deleted ${info.changes} invalid/test rows from SQLite.`);
  }

  return { sqlite, catalog, validRows };
}

async function processMongoTarget(label, uri, targetDbName, fallbackCatalog) {
  const client = new MongoClient(uri, { serverSelectionTimeoutMS: 3000, connectTimeoutMS: 3000 });
  try {
    await client.connect();
  } catch (err) {
    console.log(`\n[MongoDB: ${label}] Offline/unreachable (${err.message})`);
    return;
  }

  try {
    const db = client.db(targetDbName);
    const [mongoCartItems, mongoProducts, mongoVariants, mongoUsers, mongoOrders] = await Promise.all([
      db.collection("cart_items").find({}).toArray(),
      db.collection("products").find({}).toArray(),
      db.collection("product_variants").find({}).toArray(),
      db.collection("users").find({}).toArray(),
      db.collection("orders").find({}).toArray(),
    ]);

    const mUsersById = new Map(mongoUsers.filter((u) => u.id).map((u) => [u.id, u]));
    const mUsersByPhone = new Map(mongoUsers.filter((u) => u.phone).map((u) => [u.phone, u]));
    const mProductsById = new Map(mongoProducts.filter((p) => p.id).map((p) => [p.id, p]));
    const mVariantsById = new Map(mongoVariants.filter((v) => v.id).map((v) => [v.id, v]));

    // Build fallback user lookup from orders (handles serverless container IDs not matching users.id)
    const orderUserById = new Map();
    for (const o of mongoOrders) {
      if (o.userId && !orderUserById.has(o.userId)) {
        const matchedUser = o.guestPhone ? mUsersByPhone.get(o.guestPhone) : null;
        orderUserById.set(o.userId, {
          name: matchedUser?.name || o.guestName || null,
          email: matchedUser?.email || null,
          phone: matchedUser?.phone || o.guestPhone || null,
        });
      }
    }

    console.log(`\n[MongoDB: ${label} -> ${targetDbName}]`);
    console.log(`  cart_items: ${mongoCartItems.length}, products: ${mongoProducts.length}, variants: ${mongoVariants.length}, users: ${mongoUsers.length}`);

    let testCount = 0;
    let orphanedCount = 0;
    let backfillCount = 0;
    let alreadyCompleteCount = 0;

    for (const doc of mongoCartItems) {
      const isTest = doc.sessionId && TEST_SESSION_REGEX.test(doc.sessionId);
      if (isTest) {
        testCount++;
        console.log(`  - Test doc to delete: _id=${doc._id} sessionId=${doc.sessionId} variantId=${doc.variantId}`);
        if (APPLY) {
          await db.collection("cart_items").deleteOne({ _id: doc._id });
        }
        continue;
      }

      const v = mVariantsById.get(doc.variantId) || (mongoVariants.length === 0 ? fallbackCatalog?.variantsById.get(doc.variantId) : null);
      const prodId = v ? (v.productId ?? v.product_id) : null;
      const p = prodId ? (mProductsById.get(prodId) || (mongoProducts.length === 0 ? fallbackCatalog?.productsById.get(prodId) : null)) : null;

      if (p && TEST_PRODUCT_REGEX.test(p.name || "")) {
        testCount++;
        console.log(`  - Test-product doc to delete: _id=${doc._id} sessionId=${doc.sessionId} product=${p.name}`);
        if (APPLY) {
          await db.collection("cart_items").deleteOne({ _id: doc._id });
        }
        continue;
      }

      if (!v || !p) {
        orphanedCount++;
        console.log(`  - Orphaned variant doc to delete: _id=${doc._id} userId=${doc.userId} sessionId=${doc.sessionId} variantId=${doc.variantId}`);
        if (APPLY) {
          await db.collection("cart_items").deleteOne({ _id: doc._id });
        }
        continue;
      }

      const u = doc.userId
        ? (mUsersById.get(doc.userId) || orderUserById.get(doc.userId) || fallbackCatalog?.usersById.get(doc.userId) || null)
        : null;

      const discounted = v.discountedPrice !== undefined ? v.discountedPrice : (v.discounted_price ?? null);
      const unit = computeUnitPrice(v.price, discounted);
      const qty = Number(doc.quantity || 1);

      const needsUpdate =
        !doc.productName ||
        doc.unitPrice == null ||
        doc.lineTotal == null ||
        (doc.userId && (!doc.userName || doc.sessionId !== null));

      if (needsUpdate) {
        backfillCount++;
        console.log(`  - Backfill doc: _id=${doc._id} userId=${doc.userId} (${u?.name || "guest"}) -> ${p.name} (${v.weight}) x${qty} = ₹${unit * qty}`);
        if (APPLY) {
          await db.collection("cart_items").updateOne(
            { _id: doc._id },
            {
              $set: {
                userId: doc.userId ?? null,
                sessionId: doc.userId ? null : (doc.sessionId ?? null),
                userName: u?.name ?? null,
                userEmail: u?.email ?? null,
                userPhone: u?.phone ?? null,
                productId: prodId,
                productName: p.name,
                productSlug: p.slug,
                variantWeight: v.weight,
                sku: v.sku,
                price: v.price,
                discountedPrice: discounted,
                unitPrice: unit,
                lineTotal: unit * qty,
                imageUrl: p.imageUrl ?? p.image_url ?? "",
                updatedAt: new Date(),
              },
            }
          );
        }
      } else {
        alreadyCompleteCount++;
      }
    }

    console.log(`  Summary -> Test deleted: ${testCount}, Orphaned deleted: ${orphanedCount}, Backfilled: ${backfillCount}, Already complete: ${alreadyCompleteCount}`);
  } finally {
    await client.close().catch(() => {});
  }
}

async function main() {
  console.log(`Mode: ${APPLY ? "APPLY (writing changes)" : "DRY-RUN (inspect only)"}`);

  const primarySqlite = !ATLAS_ONLY
    ? processSqliteDb(path.resolve(__dirname, "../ai-genrated/.data/vardayini_local.db"))
    : { catalog: loadSqliteCatalog(new DatabaseSync(path.resolve(__dirname, "../ai-genrated/.data/vardayini_local.db"))) };
  if (!ATLAS_ONLY) {
    processSqliteDb(path.resolve(__dirname, "../.data/vardayini_local.db"));
  }

  const atlasUri = process.env.MONGODB_URI;
  if (!LOCAL_ONLY && atlasUri) {
    const rawDb = atlasUri.split("/").pop()?.split("?")[0]?.trim();
    const uriDbName = rawDb && rawDb.length > 0 ? rawDb : undefined;
    await processMongoTarget("Atlas", atlasUri, dbArg || uriDbName || "vardayini-sweets", primarySqlite?.catalog);
  }

  if (!ATLAS_ONLY) {
    await processMongoTarget("Local", "mongodb://127.0.0.1:27017", "vardayini-sweets", primarySqlite?.catalog);
    await processMongoTarget("Local", "mongodb://127.0.0.1:27017", "vardayini_sweets", primarySqlite?.catalog);
  }
}

main().catch((err) => {
  console.error("Failed:", err.message);
  process.exit(1);
});
