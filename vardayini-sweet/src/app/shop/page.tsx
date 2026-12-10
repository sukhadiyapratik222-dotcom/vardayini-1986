import Link from "next/link";
import { ProductCard } from "@/components/product-card";
import { listCategories, listProducts, CATEGORY_GROUPS } from "@/lib/products";
import { ShopDepartmentSidebar } from "@/components/shop-department-sidebar";
import { ShowingDropdown } from "@/components/showing-dropdown";

export const dynamic = "force-dynamic";

export default async function ShopPage({
  searchParams,
}: {
  searchParams: Promise<{
    category?: string;
    group?: string;
    q?: string;
    search?: string;
    sort?: string;
    tag?: string;
    minPrice?: string;
    maxPrice?: string;
    limit?: string;
    page?: string;
  }>;
}) {
  const params = await searchParams;
  const search = params.search || params.q;

  const minPrice = params.minPrice ? Number(params.minPrice) : undefined;
  const maxPrice = params.maxPrice ? Number(params.maxPrice) : undefined;

  const [categories, allProducts, products] = await Promise.all([
    listCategories(),
    listProducts({}),
    listProducts({
      category: params.category,
      group: params.group,
      search,
      sort: params.sort,
      tag: params.tag,
    }),
  ]);

  // Compute live counts for each specific category
  const categoryCounts: Record<string, number> = {};
  for (const cat of categories) {
    categoryCounts[cat.slug] = allProducts.filter((p) => p.categorySlug === cat.slug).length;
  }

  // Compute live counts for top-level departments
  const departmentCounts: Record<string, number> = {
    sweets: allProducts.filter((p) => CATEGORY_GROUPS.sweets?.slugs.includes(p.categorySlug)).length,
    namkeen: allProducts.filter((p) => CATEGORY_GROUPS.namkeen?.slugs.includes(p.categorySlug)).length,
    bakery: allProducts.filter((p) => CATEGORY_GROUPS.bakery?.slugs.includes(p.categorySlug)).length,
  };

  // Determine active department group if a specific category is chosen
  const catSlugLower = params.category?.toLowerCase();
  const activeGroup =
    params.group ||
    (catSlugLower &&
    (catSlugLower === "namkeen" ||
      catSlugLower === "namkeen-farsan" ||
      catSlugLower === "farsan" ||
      catSlugLower === "gujarati-farsan" ||
      catSlugLower === "farsan-snacks" ||
      catSlugLower === "traditional-gujarati-snacks" ||
      catSlugLower === "sev-and-gathiya" ||
      catSlugLower === "sev" ||
      catSlugLower === "gathiya")
      ? "namkeen"
      : catSlugLower === "gift-hampers" || catSlugLower === "hampers"
      ? "sweets"
      : catSlugLower
      ? Object.keys(CATEGORY_GROUPS).find((g) =>
          CATEGORY_GROUPS[g].slugs.includes(catSlugLower)
        )
      : undefined);

  const activeCategoryObj = params.category
    ? categories.find((c) => c.slug === params.category)
    : null;

  // Apply price filtering
  let filteredProducts = products;
  if (minPrice !== undefined) {
    filteredProducts = filteredProducts.filter((p) => p.fromPrice >= minPrice);
  }
  if (maxPrice !== undefined) {
    filteredProducts = filteredProducts.filter((p) => p.fromPrice <= maxPrice);
  }

  // Pagination & "Showing" Limit (default: all, options: 9, 15, 24, all)
  const limitParam = params.limit || "all";
  const limit = limitParam === "all" ? filteredProducts.length : Number(limitParam);
  const currentPage = Math.max(1, Number(params.page || 1));
  const totalItems = filteredProducts.length;
  const totalPages = Math.max(1, Math.ceil(totalItems / (limit || 1)));
  const startIndex = (currentPage - 1) * limit;
  const endIndex = Math.min(startIndex + limit, totalItems);
  const paginatedProducts = filteredProducts.slice(startIndex, endIndex);

  const buildPaginationUrl = (pageNumber: number) => {
    const q = new URLSearchParams({
      ...(params.category ? { category: params.category } : {}),
      ...(params.group ? { group: params.group } : {}),
      ...(search ? { search } : {}),
      ...(params.sort ? { sort: params.sort } : {}),
      ...(params.minPrice ? { minPrice: params.minPrice } : {}),
      ...(params.maxPrice ? { maxPrice: params.maxPrice } : {}),
      ...(params.limit ? { limit: params.limit } : {}),
      page: String(pageNumber),
    });
    return `/shop?${q.toString()}`;
  };

  const heading = search
    ? `Results for “${search}”`
    : activeCategoryObj
      ? activeCategoryObj.name
      : activeGroup && CATEGORY_GROUPS[activeGroup]
        ? CATEGORY_GROUPS[activeGroup].label
        : "Traditional Sweets, Namkeen & Bakery";

  const subHeading = activeCategoryObj
    ? `Handcrafted fresh in Kalol · Authentic purity in every bite`
    : activeGroup && CATEGORY_GROUPS[activeGroup]
      ? CATEGORY_GROUPS[activeGroup].description
      : "100% Shuddh Desi Ghee Mithai, Crunchy Farsan & Bakery Delights";

  return (
    <main className="mx-auto w-full max-w-7xl px-3 sm:px-6 lg:px-8 py-2.5 sm:py-8 box-border">
      {/* Main Page Title Header & Search Bar */}
      <div className="flex flex-col md:flex-row md:items-end justify-between gap-2 sm:gap-4 border-b border-[#0b2f8a]/10 pb-2.5 sm:pb-6 w-full">
        <div className="flex items-baseline justify-between gap-2 md:block">
          <h1 className="font-[family-name:var(--font-display)] text-xl sm:text-3xl lg:text-4xl font-bold text-[#0b2f8a]">
            {heading}
          </h1>
          <p className="mt-0.5 sm:mt-1 text-[11px] sm:text-sm text-[#182230]/75 shrink-0">
            <span className="hidden sm:inline">{subHeading} · </span>
            <strong className="text-[#0b2f8a] font-semibold">
              {filteredProducts.length} items
            </strong>{" "}
            <span className="hidden sm:inline">available</span>
          </p>
        </div>

        {/* Search & Sort Form */}
        <form className="flex flex-wrap items-center gap-2 max-w-full">
          {params.category ? <input type="hidden" name="category" value={params.category} /> : null}
          {params.group && !params.category ? <input type="hidden" name="group" value={params.group} /> : null}
          {params.minPrice ? <input type="hidden" name="minPrice" value={params.minPrice} /> : null}
          {params.maxPrice ? <input type="hidden" name="maxPrice" value={params.maxPrice} /> : null}
          {params.limit ? <input type="hidden" name="limit" value={params.limit} /> : null}

          <div className="relative w-full sm:w-auto flex-1 sm:flex-initial min-w-0">
            <input
              name="search"
              defaultValue={search}
              placeholder="Search sweets & farsan..."
              className="w-full rounded-xl border border-[#0b2f8a]/15 bg-white px-3 py-1.5 sm:py-2 text-xs sm:text-sm text-[#182230] shadow-2xs outline-none focus:border-[#0b2f8a]"
            />
          </div>
          <select
            name="sort"
            defaultValue={params.sort || ""}
            className="rounded-xl border border-[#0b2f8a]/15 bg-white px-2.5 sm:px-3 py-1.5 sm:py-2 text-xs sm:text-sm text-[#182230] shadow-2xs outline-none focus:border-[#0b2f8a]"
          >
            <option value="">Featured</option>
            <option value="price_asc">Price: Low to High</option>
            <option value="price_desc">Price: High to Low</option>
            <option value="name">Name: A to Z</option>
          </select>
          <button
            type="submit"
            className="rounded-xl bg-[#0b2f8a] px-3 sm:px-4 py-1.5 sm:py-2 text-xs sm:text-sm font-semibold text-white shadow-2xs hover:bg-[#082266] transition cursor-pointer shrink-0"
          >
            Filter
          </button>
        </form>
      </div>

      {/* 2-Column Responsive Layout: Left Sidebar + Right Products Grid */}
      <div className="mt-2.5 sm:mt-8 flex flex-col lg:flex-row gap-2.5 sm:gap-6 lg:gap-8 items-start w-full">
        {/* Left Column: Categories & Filter by Price Sidebar */}
        <div className="w-full lg:w-64 xl:w-72 2xl:w-80 shrink-0">
          <ShopDepartmentSidebar
            categories={categories}
            totalProductsCount={allProducts.length}
            categoryCounts={categoryCounts}
            departmentCounts={departmentCounts}
            activeCategory={params.category}
            activeGroup={activeGroup}
            activeMinPrice={minPrice}
            activeMaxPrice={maxPrice}
          />
        </div>

        {/* Right Column: Active Chips, Showing Bar & Product Grid */}
        <div className="flex-1 min-w-0 w-full flex flex-col gap-2.5 sm:gap-6">
          {/* Active Filter Chips Bar */}
          {(params.category || activeGroup || minPrice !== undefined || maxPrice !== undefined || search) && (
            <div className="px-2.5 py-1.5 sm:p-3.5 rounded-xl sm:rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-2xs flex flex-nowrap sm:flex-wrap items-center gap-1.5 sm:gap-2 overflow-x-auto no-scrollbar">
              <span className="text-[11px] sm:text-xs font-bold text-slate-500 shrink-0">Active:</span>

              {activeCategoryObj && (
                <Link
                  href={activeGroup ? `/shop?group=${activeGroup}` : "/shop"}
                  className="px-2.5 py-0.5 sm:px-3 sm:py-1 rounded-full text-[11px] sm:text-xs font-bold bg-[#dfb755] text-slate-900 flex items-center gap-1.5 hover:opacity-90 whitespace-nowrap shrink-0"
                >
                  <span>{activeCategoryObj.name}</span>
                  <span className="font-mono">✕</span>
                </Link>
              )}

              {activeGroup && !activeCategoryObj && (
                <Link
                  href="/shop"
                  className="px-2.5 py-0.5 sm:px-3 sm:py-1 rounded-full text-[11px] sm:text-xs font-bold bg-[#0b2f8a] text-white flex items-center gap-1.5 hover:opacity-90 whitespace-nowrap shrink-0"
                >
                  <span>{CATEGORY_GROUPS[activeGroup]?.label}</span>
                  <span className="font-mono">✕</span>
                </Link>
              )}

              {(minPrice !== undefined || maxPrice !== undefined) && (
                <Link
                  href={`/shop?${new URLSearchParams({
                    ...(params.category ? { category: params.category } : {}),
                    ...(params.group ? { group: params.group } : {}),
                    ...(search ? { search } : {}),
                    ...(params.sort ? { sort: params.sort } : {}),
                    ...(params.limit ? { limit: params.limit } : {}),
                  }).toString()}`}
                  className="px-2.5 py-0.5 sm:px-3 sm:py-1 rounded-full text-[11px] sm:text-xs font-bold bg-slate-800 text-white flex items-center gap-1.5 hover:opacity-90 whitespace-nowrap shrink-0"
                >
                  <span>
                    {minPrice !== undefined ? `₹${minPrice}` : "₹0"}–{maxPrice !== undefined ? `₹${maxPrice}` : "Any"}
                  </span>
                  <span className="font-mono">✕</span>
                </Link>
              )}

              {search && (
                <span className="px-2.5 py-0.5 sm:px-3 sm:py-1 rounded-full text-[11px] sm:text-xs font-bold bg-slate-100 text-slate-800 whitespace-nowrap shrink-0">
                  &ldquo;{search}&rdquo;
                </span>
              )}

              <Link
                href="/shop"
                className="ml-auto text-[11px] sm:text-xs font-bold text-rose-600 hover:underline px-1.5 whitespace-nowrap shrink-0"
              >
                Clear All
              </Link>
            </div>
          )}

          {/* Taste Quiz Banner (shown after products on mobile so products come first) */}
          <div className="order-4 lg:order-none rounded-xl sm:rounded-2xl bg-gradient-to-r from-amber-50 via-amber-100/60 to-orange-50 border border-amber-300/80 px-3 py-2 sm:p-4 flex flex-row items-center justify-between gap-2.5 sm:gap-3 shadow-xs">
            <div className="flex items-center gap-2 sm:gap-3 min-w-0">
              <span className="text-lg sm:text-2xl p-1.5 sm:p-2 rounded-lg sm:rounded-xl bg-white shadow-2xs shrink-0">🪄</span>
              <div className="min-w-0">
                <p className="text-[11px] sm:text-sm font-bold text-[#6b1d1d] leading-snug">
                  Can&apos;t decide? Let our Taste Quiz find your perfect mithai in 30 seconds!
                </p>
                <p className="hidden sm:block text-[11px] text-amber-800/80">
                  Personalized sweet matches based on sweetness preference, nut allergies &amp; budget.
                </p>
              </div>
            </div>
            <Link
              href="/find-your-mithai"
              className="shrink-0 px-2.5 sm:px-4 py-1.5 sm:py-2 rounded-lg sm:rounded-xl text-[10px] sm:text-xs font-bold uppercase tracking-wider bg-[#6b1d1d] hover:bg-[#852525] text-white shadow-xs transition whitespace-nowrap"
            >
              Take Quiz ✨
            </Link>
          </div>

          {/* Showing Toolbar matching User Screenshot */}
          <div className="flex flex-row items-center justify-between gap-2 px-3 py-2 sm:p-4 rounded-xl sm:rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-2xs">
            <div className="text-xs text-slate-600 font-medium">
              Showing{" "}
              <strong className="text-slate-900 font-bold">
                {totalItems === 0 ? 0 : startIndex + 1}–{endIndex}
              </strong>{" "}
              of <strong className="text-[#0b2f8a] font-bold">{totalItems}</strong> products
            </div>

            {/* Showing: 9, 15, 24 Dropdown */}
            <div className="flex items-center gap-2.5">
              <ShowingDropdown currentLimit={params.limit} />
            </div>
          </div>

          {/* Product Cards Grid: 1 col on mobile, 2 cols on tablet/laptop, 3 cols on desktop */}
          <div className="grid gap-3 sm:gap-4 grid-cols-2 lg:grid-cols-2 xl:grid-cols-3">
            {paginatedProducts.map((product) => (
              <ProductCard key={product.id} product={product} />
            ))}
          </div>

          {/* Pagination Controls */}
          {totalPages > 1 && (
            <div className="flex flex-wrap items-center justify-center gap-2 pt-6 border-t border-[#0b2f8a]/10">
              {currentPage > 1 && (
                <Link
                  href={buildPaginationUrl(currentPage - 1)}
                  className="px-4 py-2 rounded-xl text-xs font-bold bg-white hover:bg-slate-50 text-slate-700 border border-slate-200 shadow-2xs transition"
                >
                  ← Previous
                </Link>
              )}

              {Array.from({ length: totalPages }, (_, i) => i + 1).map((p) => {
                const isCurrent = p === currentPage;
                return (
                  <Link
                    key={p}
                    href={buildPaginationUrl(p)}
                    className={`w-9 h-9 rounded-xl flex items-center justify-center font-bold text-xs transition ${
                      isCurrent
                        ? "bg-[#0b2f8a] text-white shadow-md shadow-[#0b2f8a]/20"
                        : "bg-white border border-slate-200 text-slate-700 hover:bg-slate-50 shadow-2xs"
                    }`}
                  >
                    {p}
                  </Link>
                );
              })}

              {currentPage < totalPages && (
                <Link
                  href={buildPaginationUrl(currentPage + 1)}
                  className="px-4 py-2 rounded-xl text-xs font-bold bg-white hover:bg-slate-50 text-slate-700 border border-slate-200 shadow-2xs transition"
                >
                  Next →
                </Link>
              )}
            </div>
          )}

          {/* Empty State */}
          {filteredProducts.length === 0 && (
            <div className="text-center py-16 rounded-3xl bg-white border border-[#0b2f8a]/10 p-8 shadow-sm">
              <span className="text-4xl">🍬</span>
              <h3 className="font-[family-name:var(--font-display)] text-2xl font-bold text-[#0b2f8a] mt-2">
                No items found
              </h3>
              <p className="mt-2 text-sm text-[#182230]/70 max-w-md mx-auto">
                We couldn&apos;t find any sweets or farsan matching your current category and price filters.
              </p>
              <Link
                href="/shop"
                className="mt-5 inline-block rounded-xl bg-[#0b2f8a] px-6 py-2.5 text-xs font-bold uppercase tracking-wider text-white shadow-md hover:bg-[#082266] transition"
              >
                Reset All Filters &amp; View All
              </Link>
            </div>
          )}
        </div>
      </div>

      {/* Floating Glass Quiz Button */}
      <Link
        href="/find-your-mithai"
        className="fixed bottom-20 right-6 z-40 rounded-full px-4 py-2.5 bg-gradient-to-r from-[#2e003e]/90 to-[#6b1d1d]/90 hover:from-[#3d0052] hover:to-[#852525] text-amber-200 border border-amber-300/40 shadow-2xl backdrop-blur-md text-xs font-black uppercase tracking-wider flex items-center gap-2 transition transform hover:scale-105 active:scale-95 group"
      >
        <span className="text-base group-hover:rotate-12 transition">✨</span>
        <span className="hidden sm:inline">Find Your Mithai</span>
        <span className="sm:hidden">Quiz</span>
      </Link>
    </main>
  );
}
