import { listCategories, listProducts, getRealTopSellingProducts } from "@/lib/products";
import { HomePageClient } from "@/components/home-page-client";
import { db } from "@/db";
import { stores, reviews, users, products, addresses } from "@/db/schema";
import { getUiConfigSafe } from "@/lib/ui-config";
import { ensureSeeded } from "@/db/seed";
import { desc, eq, sql } from "drizzle-orm";
import {
  resolveCustomerLocation,
  isAuthenticReview,
  DEFAULT_VERIFIED_REVIEWS,
} from "@/lib/reviews-data";
import { safeIsoDate } from "@/lib/kitchen-cam";
import { requireAdmin } from "@/lib/auth";
import { getHomepageStateForMode } from "@/lib/homepage-studio";
import { verifyPreviewToken } from "@/lib/homepage-preview-token";

export const dynamic = "force-dynamic";

export default async function HomePage({
  searchParams,
}: {
  searchParams?: Promise<{ preview?: string; previewToken?: string }>;
}) {
  await ensureSeeded();
  const resolvedParams = searchParams ? await searchParams : {};
  let previewMode: "published" | "draft" = "published";
  if (resolvedParams?.preview === "draft") {
    if (verifyPreviewToken(resolvedParams.previewToken)) {
      previewMode = "draft";
    } else {
      const adminCheck = await requireAdmin().catch(() => ({ error: "Unauthorized" }));
      if (!("error" in adminCheck) || !adminCheck.error) {
        previewMode = "draft";
      }
    }
  }
  const uiConfig = getUiConfigSafe();
  const specialConfig = uiConfig?.specialItems ?? {
    enabled: true,
    badge: "Customers' Special Selection",
    title: "Our Special Items",
    subtitle: "Prepared fresh every morning with 100% Shuddh Desi Ghee. Handcrafted Gujarati delicacies.",
    productIds: [1, 2, 4, 6],
    linkText: "See all 24+ items →",
    linkUrl: "/shop",
  };

  const specialIds: number[] =
    Array.isArray(specialConfig.productIds) && specialConfig.productIds.length > 0
      ? specialConfig.productIds
      : [];

  const [categories, featured, allCatalogProducts, specialProducts, storeRows, reviewRows, realTopSellers] = await Promise.all([
    listCategories(),
    listProducts({ featured: true, limit: 8 }),
    listProducts({ limit: 40 }),
    specialIds.length > 0
      ? listProducts({ ids: specialIds })
      : listProducts({ featured: true, limit: 4 }),
    db.select().from(stores).orderBy(stores.id).catch(() => []),
    db
      .select({
        id: reviews.id,
        rating: reviews.rating,
        comment: reviews.comment,
        isVerified: reviews.isVerified,
        createdAt: reviews.createdAt,
        name: sql<string>`coalesce(${users.name}, ${reviews.userName}, 'Valued Patron')`,
        city: sql<string>`coalesce(${addresses.city}, 'Gujarat')`,
        productName: products.name,
      })
      .from(reviews)
      .leftJoin(users, eq(reviews.userId, users.id))
      .leftJoin(products, eq(reviews.productId, products.id))
      .leftJoin(addresses, eq(users.id, addresses.userId))
      .orderBy(desc(reviews.createdAt), desc(reviews.id))
      .catch(() => []),
    getRealTopSellingProducts(20).catch(() => []),
  ]);

  // Build top 20 real bestsellers ordered by actual sales volume first, then best_seller/catalog fallback
  const productBySlug = new Map(allCatalogProducts.map((p) => [p.slug, p]));
  const bestsellersMap = new Map<number, (typeof allCatalogProducts)[0]>();
  for (const top of realTopSellers) {
    const prod = productBySlug.get(top.slug);
    if (prod && !bestsellersMap.has(prod.id)) {
      bestsellersMap.set(prod.id, prod);
    }
  }
  for (const prod of allCatalogProducts) {
    if (bestsellersMap.size >= 20) break;
    if (!bestsellersMap.has(prod.id)) {
      bestsellersMap.set(prod.id, prod);
    }
  }
  const bestsellers = Array.from(bestsellersMap.values()).slice(0, 20);

  // Deduplicate reviews by review ID and per user+product (keep latest review only)
  const seenReviews = new Set<number>();
  const seenUserProduct = new Set<string>();
  let uniqueReviews = reviewRows
    .filter((r) => {
      if (seenReviews.has(r.id)) return false;
      seenReviews.add(r.id);
      if (!isAuthenticReview(r.name, r.comment)) return false;
      const userProdKey = `${String(r.name || "").trim().toLowerCase()}::${String(r.productName || r.comment || "").trim().toLowerCase()}`;
      if (seenUserProduct.has(userProdKey)) return false;
      seenUserProduct.add(userProdKey);
      return true;
    })
    .map((r) => ({
      id: String(r.id),
      name: r.name,
      location: resolveCustomerLocation(r.name, r.city),
      rating: r.rating,
      quote: r.comment,
      productName: r.productName || undefined,
      isVerified: r.isVerified ?? true,
      createdAt: safeIsoDate(r.createdAt, new Date().toISOString())!,
    }));

  // Retain only authentic real customer reviews. When the admin deletes all reviews, do not resurrect mock/default reviews.
  const bestsellersConfig = uiConfig?.bestsellersSection;
  const autoCalculate = bestsellersConfig?.autoCalculateFromSales !== false;

  const testimonialsConfig = uiConfig?.testimonialsSection;
  const autoRealReviews = testimonialsConfig?.autoShowRealReviews !== false;

  const enrichedUiConfig = {
    ...uiConfig,
    bestsellersSection: {
      ...bestsellersConfig,
      enabled: bestsellersConfig?.enabled ?? true,
      autoCalculateFromSales: autoCalculate,
      badge: bestsellersConfig?.badge || "MOST LOVED",
      title: bestsellersConfig?.title || "CUSTOMER BESTSELLERS",
      viewAllText: bestsellersConfig?.viewAllText || "Explore All Kalol Bestsellers",
      viewAllUrl: bestsellersConfig?.viewAllUrl || "/shop?tag=best_seller",
      items:
        autoCalculate && realTopSellers.length > 0
          ? realTopSellers.slice(0, 4)
          : bestsellersConfig?.items && bestsellersConfig.items.length > 0
          ? bestsellersConfig.items
          : realTopSellers.slice(0, 4),
      realSalesRankings: realTopSellers,
    },
    testimonialsSection: {
      ...testimonialsConfig,
      enabled: testimonialsConfig?.enabled ?? true,
      autoShowRealReviews: autoRealReviews,
      badge: testimonialsConfig?.badge || "TESTIMONIALS",
      title: testimonialsConfig?.title || "WHAT OUR CUSTOMERS SAY",
      subtitle:
        testimonialsConfig?.subtitle ||
        "Real verified reviews from our patrons across Gujarat and India",
      showTrustBadge: testimonialsConfig?.showTrustBadge ?? true,
      trustBadgeText:
        testimonialsConfig?.trustBadgeText ||
        "Over 1,850+ verified reviews across Kalol, Gujarat & Pan-India",
      reviews: autoRealReviews
        ? uniqueReviews
        : testimonialsConfig?.reviews || [],
      realDbReviews: uniqueReviews,
    },
  };

  const homepageState = getHomepageStateForMode(enrichedUiConfig, previewMode);

  return (
    <main className="w-full min-h-screen">
      <HomePageClient
        categories={categories}
        featured={featured}
        bestsellers={bestsellers}
        specialItemsConfig={specialConfig}
        specialProducts={specialProducts}
        stores={storeRows}
        reviews={uniqueReviews}
        uiConfig={enrichedUiConfig}
        homepageState={homepageState}
        isPreview={previewMode === "draft"}
      />
    </main>
  );
}
