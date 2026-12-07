import Link from "next/link";
import { notFound } from "next/navigation";
import { ProductCard } from "@/components/product-card";
import { CATEGORY_GROUPS, listCategories, listProducts } from "@/lib/products";

export const dynamic = "force-dynamic";

const COLLECTION_ALIASES: Record<
  string,
  { group?: string; category?: string; title?: string; description?: string }
> = {
  sweets: { group: "sweets" },
  namkeen: { group: "namkeen" },
  namkeens: { group: "namkeen" },
  savouries: { group: "namkeen" },
  bakery: { group: "bakery" },
  "gift-hampers": {
    category: "premium-packed-sweets",
    title: "Festive Hampers & Gift Boxes",
    description: "Assorted luxury gift boxes, festive hampers, and wedding mithai platters.",
  },
  "festive-hampers": {
    category: "premium-packed-sweets",
    title: "Festive Hampers & Gift Boxes",
    description: "Assorted luxury gift boxes, festive hampers, and wedding mithai platters.",
  },
  "gujarati-farsan": { category: "gujarati" },
  "spicy-powders": {
    category: "mixture",
    title: "Spicy Mixtures & Blends",
    description: "Signature Ratlami and Kalol spiced mixtures, chivda, and fiery farsan.",
  },
  "traditional-pickles": {
    category: "gujarati",
    title: "Traditional Gujarati Farsan",
    description: "Authentic Kalol snacks, khaman, khandvi, and timeless farsan delicacies.",
  },
  "farsan-snacks": { group: "namkeen" },
};

const SORT_OPTIONS = [
  { key: "", label: "Featured" },
  { key: "price_asc", label: "Price: Low to High" },
  { key: "price_desc", label: "Price: High to Low" },
  { key: "name", label: "Name: A to Z" },
];

export default async function CollectionCategoryPage({
  params,
  searchParams,
}: {
  params: Promise<{ slug: string }>;
  searchParams: Promise<{ sort?: string }>;
}) {
  const { slug } = await params;
  const resolvedSearch = await searchParams;
  const normalizedSlug = decodeURIComponent(slug).toLowerCase().trim();
  const activeSort = resolvedSearch.sort || "";

  const categories = await listCategories();
  const alias = COLLECTION_ALIASES[normalizedSlug];
  const matchedCategory = categories.find(
    (c) => c.slug.toLowerCase() === (alias?.category || normalizedSlug)
  );
  const groupKey =
    alias?.group ||
    (CATEGORY_GROUPS[normalizedSlug] ? normalizedSlug : undefined) ||
    (matchedCategory
      ? Object.keys(CATEGORY_GROUPS).find((g) =>
          CATEGORY_GROUPS[g].slugs.includes(matchedCategory.slug.toLowerCase())
        )
      : undefined);

  if (!matchedCategory && !groupKey && !alias) {
    notFound();
  }

  const groupInfo = groupKey ? CATEGORY_GROUPS[groupKey] : undefined;
  const filterCategory = matchedCategory?.slug || alias?.category;
  const filterGroup = !filterCategory ? groupKey : undefined;

  const products = await listProducts({
    category: filterCategory,
    group: filterGroup,
    sort: activeSort || undefined,
  });

  const title = alias?.title || matchedCategory?.name || groupInfo?.label || "Collection";
  const description =
    alias?.description ||
    matchedCategory?.description ||
    groupInfo?.description ||
    "Handcrafted fresh daily in Kalol with 100% Shuddh Desi Ghee.";

  const siblingCategories = groupInfo
    ? categories.filter((c) => groupInfo.slugs.includes(c.slug.toLowerCase()))
    : [];

  return (
    <main className="min-h-screen bg-[#faf6ee] pb-16">
      {/* Category Header Banner */}
      <section className="border-b border-[#dfb755]/25 bg-[#071c54] text-white py-10 sm:py-14">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 space-y-4">
          <nav className="flex flex-wrap items-center gap-2 text-xs font-semibold uppercase tracking-wider text-[#dfb755]">
            <Link href="/" className="hover:underline">
              Home
            </Link>
            <span>/</span>
            <Link href="/shop" className="hover:underline">
              Shop
            </Link>
            {groupInfo && matchedCategory && (
              <>
                <span>/</span>
                <Link href={`/collections/${groupKey}`} className="hover:underline">
                  {groupInfo.label}
                </Link>
              </>
            )}
            <span>/</span>
            <span className="text-white">{title}</span>
          </nav>

          <div className="flex flex-col md:flex-row md:items-end justify-between gap-4">
            <div className="space-y-2 max-w-2xl">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#dfb755]/20 border border-[#dfb755]/45 px-3 py-0.5 text-[11px] font-bold uppercase tracking-wider text-[#dfb755]">
                ✦ Category Collection
              </span>
              <h1 className="font-[family-name:var(--font-display)] text-3xl sm:text-4xl lg:text-5xl font-bold tracking-tight text-white">
                {title}
              </h1>
              <p className="text-xs sm:text-sm text-slate-200 leading-relaxed">
                {description} ·{" "}
                <strong className="text-[#dfb755]">{products.length} items</strong> available
              </p>
            </div>

            <Link
              href="/shop"
              className="self-start md:self-end rounded-full border border-[#dfb755]/50 bg-white/10 hover:bg-white/20 px-4 py-2 text-xs font-bold text-[#dfb755] transition shrink-0"
            >
              Browse All Categories →
            </Link>
          </div>
        </div>
      </section>

      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 pt-6 sm:pt-8 space-y-6">
        {/* Subcategory Pills & Sort Bar */}
        <div className="rounded-2xl bg-white/85 border border-[#0b2f8a]/10 p-4 shadow-xs space-y-3">
          {siblingCategories.length > 0 && (
            <div className="flex flex-wrap items-center gap-2 pb-3 border-b border-[#0b2f8a]/10">
              <span className="text-[11px] font-bold uppercase tracking-wider text-slate-500 mr-1 shrink-0">
                Filter:
              </span>
              {groupKey && (
                <Link
                  href={`/collections/${groupKey}`}
                  className={`px-3.5 py-1.5 rounded-full text-xs font-bold whitespace-nowrap transition border ${
                    !matchedCategory
                      ? "bg-[#071c54] text-[#dfb755] border-[#071c54]"
                      : "bg-white text-slate-700 border-slate-200 hover:border-[#071c54]"
                  }`}
                >
                  All {groupInfo?.label}
                </Link>
              )}
              {siblingCategories.map((cat) => {
                const isActive = matchedCategory?.slug === cat.slug;
                return (
                  <Link
                    key={cat.id}
                    href={`/collections/${cat.slug}`}
                    className={`px-3.5 py-1.5 rounded-full text-xs font-bold whitespace-nowrap transition border ${
                      isActive
                        ? "bg-[#071c54] text-[#dfb755] border-[#071c54]"
                        : "bg-white text-slate-700 border-slate-200 hover:border-[#071c54]"
                    }`}
                  >
                    {cat.name}
                  </Link>
                );
              })}
            </div>
          )}

          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
            <div className="text-xs font-semibold text-slate-600">
              Showing <span className="font-bold text-[#071c54]">{products.length}</span>{" "}
              {products.length === 1 ? "product" : "products"} in{" "}
              <span className="text-[#071c54] font-bold">{title}</span>
            </div>

            {/* Sort Pills */}
            <div className="flex flex-wrap items-center gap-1.5">
              <span className="text-[11px] font-bold uppercase tracking-wider text-slate-500 mr-1">
                Sort:
              </span>
              {SORT_OPTIONS.map((opt) => {
                const isSelected = activeSort === opt.key;
                const href = opt.key
                  ? `/collections/${encodeURIComponent(normalizedSlug)}?sort=${opt.key}`
                  : `/collections/${encodeURIComponent(normalizedSlug)}`;
                return (
                  <Link
                    key={opt.label}
                    href={href}
                    className={`px-3 py-1 rounded-xl text-xs font-semibold whitespace-nowrap transition border ${
                      isSelected
                        ? "bg-[#dfb755] text-[#140638] border-[#dfb755] font-bold"
                        : "bg-white text-slate-700 border-slate-200 hover:bg-slate-50"
                    }`}
                  >
                    {opt.label}
                  </Link>
                );
              })}
            </div>
          </div>
        </div>

        {/* Product Grid */}
        {products.length > 0 ? (
          <div className="grid gap-4 sm:gap-6 grid-cols-1 min-[420px]:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
            {products.map((product) => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>
        ) : (
          <div className="rounded-3xl border border-slate-200 bg-white p-12 text-center space-y-4">
            <div className="text-4xl">🍬</div>
            <h2 className="font-[family-name:var(--font-display)] text-2xl font-bold text-[#140638]">
              No products available in {title} right now
            </h2>
            <p className="text-xs sm:text-sm text-slate-600 max-w-md mx-auto">
              Fresh batches are added every morning. Explore our full mithai &amp; farsan catalog below.
            </p>
            <Link
              href="/shop"
              className="inline-flex items-center gap-2 rounded-full bg-[#071c54] text-[#dfb755] px-6 py-2.5 text-xs font-bold hover:bg-[#0b2f8a] transition"
            >
              View Full Catalog →
            </Link>
          </div>
        )}
      </div>
    </main>
  );
}
