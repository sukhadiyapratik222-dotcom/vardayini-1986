"use client";

import { useState } from "react";
import Image from "next/image";
import Link from "next/link";
import { formatInr, unitPrice } from "@/lib/money";
import { PincodeDeliveryChecker } from "@/components/pincode-delivery-checker";
import { ProductOptionsModal, ModalProductData } from "@/components/product-options-modal";
import { LuxuryHeroCarousel } from "@/components/luxury-hero-carousel";
import { HeritageGlassHero } from "@/components/heritage-glass-hero";
import { ProductListMarquee } from "@/components/product-list-marquee";
import { ShopByCategoryStrip } from "@/components/shop-by-category-strip";
import { LuxuryBestsellersSection } from "@/components/luxury-bestsellers-section";
import { WeeklySloganSection } from "@/components/weekly-slogan-section";
import { FestivalCollectionsSection } from "@/components/festival-collections-section";
import { CulinaryExperienceSection } from "@/components/culinary-experience-section";
import { Magnetic } from "@/components/core/magnetic";
import { OutletsSection } from "@/components/outlets-section";
import { TestimonialsSection } from "@/components/testimonials-section";
import { KitchenCamHomepageSection } from "@/components/kitchen-cam-homepage-section";
import { TasteQuizCta } from "@/components/taste-quiz-cta";
import { CustomHomepageSection } from "@/components/custom-homepage-section";
import {
  Carousel,
  CarouselContent,
  CarouselNavigation,
  CarouselIndicator,
  CarouselItem,
} from "@/components/core/carousel";
import type { HomepageSectionConfig } from "@/lib/homepage-studio";
import type { SpecialItemsConfig } from "@/components/home-page-client";

interface CategoryData {
  id: number;
  name: string;
  slug: string;
  description?: string | null;
  imageUrl?: string | null;
}

interface ProductVariantData {
  id: number;
  weight: string;
  sku: string;
  price: number;
  discountedPrice: number | null;
  stock: number;
}

export interface HomepageProductData {
  id: number;
  name: string;
  slug: string;
  description: string;
  imageUrl: string;
  tags: string;
  isFeatured: boolean;
  categoryName?: string;
  categorySlug?: string;
  fromPrice: number;
  comparePrice: number | null;
  variants: ProductVariantData[];
}

interface WarmCreamHomepageProps {
  categories: CategoryData[];
  featuredProducts: HomepageProductData[];
  bestsellers: HomepageProductData[];
  specialItemsConfig?: SpecialItemsConfig;
  specialProducts?: HomepageProductData[];
  stores?: any[];
  reviews?: any[];
  uiConfig?: any;
  heroVariant?: string;
  customSections?: HomepageSectionConfig[];
  onToggleUiDesign?: () => void;
  currentUiDesign?: string;
}

export function WarmCreamHomepage({
  categories,
  featuredProducts,
  bestsellers,
  specialItemsConfig,
  specialProducts = [],
  stores = [],
  reviews = [],
  uiConfig,
  heroVariant = "classic-heritage",
  customSections = [],
  onToggleUiDesign,
  currentUiDesign = "warm-cream",
}: WarmCreamHomepageProps) {
  const [selectedProductForModal, setSelectedProductForModal] =
    useState<ModalProductData | null>(null);
  const [toastMessage, setToastMessage] = useState<string | null>(null);

  const homeSections: any[] = Array.isArray(uiConfig?.homeSections) ? uiConfig.homeSections : [];
  const getSec = (id: string) => homeSections.find((s) => s.id === id);
  const isSecEnabled = (id: string) => getSec(id)?.enabled !== false;
  const isSecNavy = (id: string) =>
    uiConfig?.themePreset === "classic_royal_navy" ||
    (uiConfig?.themePreset !== "warm_cream_2026" && getSec(id)?.variant === "royal_navy");
  const isSpecialNavy = isSecNavy("specialItems");
  const specialsList = specialProducts.length > 0 ? specialProducts : featuredProducts;
  const specialAutoScroll = specialItemsConfig?.autoScroll !== false && specialsList.length > 1;
  const specialAutoScrollIntervalMs = Math.max(
    1500,
    Number(specialItemsConfig?.autoScrollIntervalMs) || 3500
  );

  function handleOpenModal(product: HomepageProductData) {
    setSelectedProductForModal({
      id: product.id,
      name: product.name,
      slug: product.slug,
      description: product.description,
      imageUrl: product.imageUrl,
      categoryName: product.categoryName,
      variants: product.variants,
      fromPrice: product.fromPrice,
    });
  }

  function handleAddToCartSuccess(productName: string) {
    const cleanName = productName.replace(/^✓\s*"?|"?\s*added to your box!?/gi, "").trim();
    setToastMessage(cleanName || productName);
    setTimeout(() => setToastMessage(null), 4000);
  }

  // Map dynamic bestsellers from database (top 20 real most-sold products)
  const dynamicBestsellers =
    bestsellers && bestsellers.length > 0
      ? bestsellers.slice(0, 20).map((product) => {
        const primaryVariant = product.variants?.[0];
        const sellingPrice = primaryVariant
          ? unitPrice(primaryVariant.price, primaryVariant.discountedPrice)
          : product.fromPrice;
        const originalPrice =
          primaryVariant?.price && primaryVariant.price > sellingPrice
            ? primaryVariant.price
            : product.comparePrice && product.comparePrice > sellingPrice
              ? product.comparePrice
              : Math.round(sellingPrice * 1.15);

        return {
          id: `bs-${product.id}`,
          productId: product.id,
          variantId: primaryVariant?.id || product.id,
          name: product.name,
          slug: product.slug,
          price: sellingPrice,
          originalPrice: originalPrice,
          rating: (product as any).rating ?? null,
          reviewsCount: (product as any).reviewCount ?? 0,
          imageUrl: product.imageUrl || "/images/kaju-katli.jpg",
          weight: primaryVariant?.weight || "500g",
          badge: "BEST SELLER",
        };
      })
      : undefined;

  return (
    <div className="min-h-screen bg-[#faf6ee] text-[#24142e] selection:bg-[#d97706]/20">

      {/* ─────────────────────────────────────────────────────────────
          1. HERO CAROUSEL (Full Width, Auto-Slide Every 5s, Ken Burns)
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("hero") && (
        <div className={isSecNavy("hero") ? "bg-[#071c54] text-white" : ""}>
          {heroVariant === "luxury-carousel" ? (
            <LuxuryHeroCarousel autoplayInterval={5000} />
          ) : (
            <HeritageGlassHero />
          )}
          <ProductListMarquee variant="basil" />
        </div>
      )}

      {customSections
        .filter((s) => (s.content?.position || "after_hero") === "after_hero")
        .map((sec) => (
          <CustomHomepageSection key={sec.id} section={sec} template="warm-cream" />
        ))}

      {/* ─────────────────────────────────────────────────────────────
          2. SHOP BY CATEGORY (Horizontal Circular Row with Badges)
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("categories") && (
        <div className={isSecNavy("categories") ? "bg-[#0b2f8a] text-white" : ""}>
          <ShopByCategoryStrip />
        </div>
      )}

      {/* ─────────────────────────────────────────────────────────────
          2B. WEEKLY SLOGAN & SWEET OF THE WEEK (Glassmorphic Banner)
         ───────────────────────────────────────────────────────────── */}
      <WeeklySloganSection onAddToCartSuccess={handleAddToCartSuccess} />

      {/* ─────────────────────────────────────────────────────────────
          3. BEST SELLERS (Rounded Red Cards with Add To Bag)
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("bestsellers") && (
        <div className={isSecNavy("bestsellers") ? "bg-[#071c54] text-white" : ""}>
          <LuxuryBestsellersSection
            items={dynamicBestsellers}
            onAddToCartSuccess={handleAddToCartSuccess}
          />
        </div>
      )}

      {/* ─────────────────────────────────────────────────────────────
          4. FESTIVAL BANNER & 4 COLLECTIONS (Raksha Bandhan / Diwali)
         ───────────────────────────────────────────────────────────── */}
      <FestivalCollectionsSection />

      {/* ─────────────────────────────────────────────────────────────
          5.5 ELEVATING THE CULINARY EXPERIENCE PILLARS (Cleaned Medallions)
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("ourStory") && uiConfig?.culinaryPillars?.enabled !== false && (
        <div className={isSecNavy("ourStory") ? "bg-[#071c54] text-white" : ""}>
          <CulinaryExperienceSection />
        </div>
      )}

      {/* ─────────────────────────────────────────────────────────────
          6. FRESH DAILY SPECIALS: Admin-Managed Single-Line Auto-Scrolling Carousel
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("specialItems") && specialItemsConfig?.enabled !== false && specialsList.length > 0 && (
        <section className={`py-12 sm:py-20 border-y select-none ${isSpecialNavy ? "bg-[#071c54] text-white border-[#dfb755]/20" : "bg-white border-[#3b1e54]/10"}`}>
          <div className="mx-auto max-w-7xl px-3 sm:px-6 lg:px-8">
            <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-3 sm:gap-4 mb-6 sm:mb-10">
              <div>
                <span className={`text-xs font-bold uppercase tracking-widest ${isSpecialNavy ? "text-[#dfb755]" : "text-[#b45309]"}`}>
                  {specialItemsConfig?.badge || "Fresh Dawn Batches"}
                </span>
                <h2 className={`mt-1 font-[family-name:var(--font-display)] text-xl sm:text-3xl lg:text-4xl font-bold ${isSpecialNavy ? "text-white" : "text-[#24142e]"}`}>
                  {specialItemsConfig?.title || "Fresh Daily Specials"}
                </h2>
                <p className={`mt-1 text-xs sm:text-sm ${isSpecialNavy ? "text-slate-200" : "text-slate-600"}`}>
                  {specialItemsConfig?.subtitle || "Prepared every morning with 100% Shuddh Desi Ghee. Select your preferred pack size below."}
                </p>
              </div>
              <Link
                href={specialItemsConfig?.linkUrl || "/shop"}
                className={`text-xs sm:text-sm font-bold transition shrink-0 ${isSpecialNavy ? "text-[#dfb755] hover:text-white" : "text-[#3b1e54] hover:text-[#b45309]"}`}
              >
                {specialItemsConfig?.linkText || "Browse Complete Menu →"}
              </Link>
            </div>

            {/* Single-Line Auto-Scrolling Carousel */}
            <div className="relative pb-10 px-0 sm:px-5 md:px-6">
              <Carousel
                autoplay={specialAutoScroll}
                autoplayInterval={specialAutoScrollIntervalMs}
                pauseOnHover={true}
                loop={true}
                className="w-full"
              >
                <CarouselContent className="-ml-2.5 sm:-ml-5 py-2">
                  {specialsList.map((product) => {
                    const hasMultipleVariants = product.variants && product.variants.length > 1;
                    const primaryVariant = product.variants[0];
                    const displayPrice = primaryVariant
                      ? unitPrice(primaryVariant.price, primaryVariant.discountedPrice)
                      : product.fromPrice;

                    return (
                      <CarouselItem
                        key={product.id}
                        className="pl-2.5 sm:pl-5 basis-1/2 md:basis-1/3 lg:basis-1/4"
                      >
                        <article className="cream-card group flex h-full flex-col justify-between overflow-hidden p-2.5 sm:p-3.5">
                          {/* Large Product Food Photography */}
                          <div>
                            <Link
                              href={`/shop/${product.slug}`}
                              className="relative block aspect-square w-full overflow-hidden rounded-2xl bg-[#faf6ee]"
                            >
                              {product.imageUrl ? (
                                <Image
                                  src={product.imageUrl}
                                  alt={product.name}
                                  fill
                                  className="object-cover transition duration-500 group-hover:scale-105"
                                  sizes="(min-width: 1024px) 25vw, 50vw"
                                />
                              ) : (
                                <div className="flex h-full w-full items-center justify-center text-3xl">
                                  🍬
                                </div>
                              )}

                              {product.categoryName && (
                                <div className="hidden sm:block absolute top-2 left-2 rounded-full bg-white/95 px-2 py-0.5 text-[9px] font-bold uppercase tracking-wider text-[#3b1e54] shadow-xs backdrop-blur-md">
                                  {product.categoryName}
                                </div>
                              )}
                            </Link>

                            {/* Name & Pack Size */}
                            <div className="mt-2 sm:mt-3 space-y-1">
                              <Link href={`/shop/${product.slug}`}>
                                <h3 className="font-[family-name:var(--font-display)] text-xs sm:text-base font-bold text-[#24142e] group-hover:text-[#3b1e54] transition line-clamp-2 min-h-[2.1rem] sm:min-h-[2.5rem] leading-snug">
                                  {product.name}
                                </h3>
                              </Link>

                              <div className="hidden sm:flex items-center justify-between text-xs text-slate-600">
                                <span>Pack: <strong>{primaryVariant?.weight || "250 g"}</strong></span>
                                {hasMultipleVariants && (
                                  <span className="text-[#b45309] font-semibold">
                                    +{product.variants.length - 1} sizes
                                  </span>
                                )}
                              </div>
                            </div>
                          </div>

                          {/* Price & Purchase Action */}
                          <div className="mt-2 sm:mt-3 pt-2 sm:pt-2.5 border-t border-slate-100 space-y-2">
                            <div className="flex items-baseline justify-between gap-2 flex-wrap">
                              <div className="flex items-baseline gap-1.5 sm:gap-2 flex-wrap">
                                <span className="text-sm sm:text-lg font-bold text-[#24142e]">
                                  {formatInr(displayPrice)}
                                </span>
                                {primaryVariant?.discountedPrice && primaryVariant.price > displayPrice && (
                                  <span className="text-xs text-slate-600 line-through">
                                    {formatInr(primaryVariant.price)}
                                  </span>
                                )}
                                {primaryVariant?.discountedPrice && primaryVariant.price > displayPrice && (
                                  <span className="hidden sm:inline-block text-[10px] font-bold text-emerald-700 bg-emerald-50 px-1.5 py-0.5 rounded-full border border-emerald-200/70">
                                    {Math.round(((primaryVariant.price - displayPrice) / primaryVariant.price) * 100)}% OFF
                                  </span>
                                )}
                              </div>
                              <span className="hidden sm:inline-block text-[10px] font-bold text-emerald-700 bg-emerald-50 px-1.5 py-0.5 rounded shrink-0">
                                100% Desi Ghee
                              </span>
                            </div>

                            {/* Button */}
                            <Magnetic className="w-full">
                              <button
                                type="button"
                                onClick={() => handleOpenModal(product)}
                                className="btn-purple w-full rounded-xl py-2 text-xs font-bold transition flex items-center justify-center gap-1.5 cursor-pointer shadow-xs"
                              >
                                <span>{hasMultipleVariants ? "Choose options" : "Add to cart"}</span>
                                <span>{hasMultipleVariants ? "▾" : "🛒"}</span>
                              </button>
                            </Magnetic>
                          </div>
                        </article>
                      </CarouselItem>
                    );
                  })}
                </CarouselContent>
                <CarouselNavigation alwaysShow className="hidden sm:flex" />
                <CarouselIndicator className="-bottom-5" />
              </Carousel>
            </div>
          </div>
        </section>
      )}

      {/* ─────────────────────────────────────────────────────────────
          6.5. FIND YOUR MITHAI TASTE QUIZ CTA (Full-Width Body Section)
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("tasteQuiz") && <TasteQuizCta />}

      {/* ─────────────────────────────────────────────────────────────
          7. BENEFITS & PINCODE DELIVERY CHECKING
         ───────────────────────────────────────────────────────────── */}
      <section className="py-14 sm:py-20 bg-white border-t border-[#3b1e54]/10">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
            {/* Left 7 Cols: 4 Quality Pillars */}
            <div className="lg:col-span-7 space-y-6">
              <div>
                <span className="text-xs font-bold uppercase tracking-widest text-[#b45309]">
                  The Vardayini Standard
                </span>
                <h2 className="mt-1 font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-bold text-[#24142e]">
                  Purity You Can Trust in Every Bite
                </h2>
              </div>

              <div className="grid grid-cols-2 gap-3 sm:gap-4">
                <div className="p-3 sm:p-4 rounded-2xl bg-[#faf6ee] border border-slate-100 space-y-1.5">
                  <span className="text-2xl">🥛</span>
                  <h3 className="font-bold text-[#24142e] text-sm">100% Shuddh Desi Ghee</h3>
                  <p className="text-xs text-slate-600 leading-relaxed">
                    Prepared purely in Gir cow and buffalo desi ghee. Absolutely zero hydrogenated oils or dalda.
                  </p>
                </div>

                <div className="p-4 rounded-2xl bg-[#faf6ee] border border-slate-100 space-y-1.5">
                  <span className="text-2xl">🌿</span>
                  <h3 className="font-bold text-[#24142e] text-sm">Zero Preservatives</h3>
                  <p className="text-xs text-slate-600 leading-relaxed">
                    Prepared in dawn batches daily and dispatched warm. Never stored with artificial chemicals.
                  </p>
                </div>

                <div className="p-4 rounded-2xl bg-[#faf6ee] border border-slate-100 space-y-1.5">
                  <span className="text-2xl">📦</span>
                  <h3 className="font-bold text-[#24142e] text-sm">Food-Grade Sealed Box</h3>
                  <p className="text-xs text-slate-600 leading-relaxed">
                    Vacuum-packed in food-safe tin and gold boxes to preserve crispness and natural moisture.
                  </p>
                </div>

                <div className="p-4 rounded-2xl bg-[#faf6ee] border border-slate-100 space-y-1.5">
                  <span className="text-2xl">⚡</span>
                  <h3 className="font-bold text-[#24142e] text-sm">Kalol Same-Day Delivery</h3>
                  <p className="text-xs text-slate-600 leading-relaxed">
                    Same-day delivery across Kalol for orders before 2:00 PM. Express delivery pan-India.
                  </p>
                </div>
              </div>
            </div>

            {/* Right 5 Cols: Interactive Pincode Checker */}
            <div className="lg:col-span-5">
              <PincodeDeliveryChecker />
            </div>
          </div>
        </div>
      </section>

      {/* ─────────────────────────────────────────────────────────────
          9. TESTIMONIALS: What Our Customers Say
         ───────────────────────────────────────────────────────────── */}
      {isSecEnabled("testimonials") && uiConfig?.testimonialsSection?.enabled !== false && (
        <TestimonialsSection
          config={uiConfig?.testimonialsSection}
          initialReviews={reviews}
        />
      )}

      {/* ─────────────────────────────────────────────────────────────
          9.5. LIVE KITCHEN CAM & FRESH COUNTER PROMISE
         ───────────────────────────────────────────────────────────── */}
      <KitchenCamHomepageSection />

      {/* ─────────────────────────────────────────────────────────────
          10. OUR OUTLETS & STORES (section_contact14)
         ───────────────────────────────────────────────────────────── */}
      <OutletsSection initialStores={stores} />

      {/* ─────────────────────────────────────────────────────────────
          11. PRODUCT OPTIONS MODAL ("Choose options")
         ───────────────────────────────────────────────────────────── */}
      <ProductOptionsModal
        product={selectedProductForModal}
        onClose={() => setSelectedProductForModal(null)}
        onAddToCartSuccess={handleAddToCartSuccess}
      />

      {/* ─────────────────────────────────────────────────────────────
          12. WHATSAPP QUICK ORDER ASSISTANCE
              (Inline safe-area bar on mobile so it never covers content; floating on sm+)
         ───────────────────────────────────────────────────────────── */}
      <div className="px-3 pt-4 pb-[max(1rem,env(safe-area-inset-bottom))] flex justify-end sm:p-0">
        <a
          href="https://wa.me/919825019760?text=Hello%20Vardayini%20Sweet%20Mart!%20I%20would%20like%20to%20order%20sweets%20and%20gift%20boxes."
          target="_blank"
          rel="noopener noreferrer"
          aria-label="Order on WhatsApp"
          className="sm:fixed sm:bottom-6 sm:right-6 z-40 inline-flex items-center justify-center gap-2 min-h-[44px] px-4 py-2.5 sm:p-0 sm:h-14 sm:w-14 bg-[#15803d] hover:bg-[#166534] text-white rounded-full shadow-lg sm:shadow-xl hover:scale-105 active:scale-95 transition-all backdrop-blur-md border border-white/30 text-xs font-bold focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-[#dfb755]"
        >
          <svg className="w-5 h-5 sm:w-7 sm:h-7 fill-current shrink-0" viewBox="0 0 24 24" aria-hidden="true">
            <path d="M12.031 6.172c-3.181 0-5.767 2.586-5.768 5.766-.001 1.298.38 2.27 1.019 3.287l-.582 2.128 2.182-.573c.978.58 1.911.928 3.145.929 3.178 0 5.767-2.587 5.768-5.766.001-3.187-2.575-5.77-5.764-5.771zm3.392 8.244c-.144.405-.837.774-1.17.824-.312.045-.634.077-1.782-.397-1.464-.606-2.42-2.079-2.493-2.176-.073-.098-.598-.795-.598-1.516s.379-1.076.514-1.222c.134-.147.294-.184.393-.184.099 0 .197.002.282.006.09.004.21-.034.329.252.122.293.417 1.016.454 1.09.037.073.062.159.012.257-.05.097-.075.158-.149.244-.074.086-.156.192-.223.258-.075.074-.153.155-.066.304.087.15.385.635.827 1.028.568.505 1.047.662 1.196.736.149.074.236.062.324-.037.088-.099.377-.44.477-.591.1-.15.2-.125.337-.075.137.05.869.41 1.019.485.15.075.25.112.287.175.037.062.037.362-.107.767z" />
            <path d="M12 2C6.477 2 2 6.477 2 12c0 1.891.524 3.66 1.434 5.176L2 22l4.981-1.309A9.957 9.957 0 0012 22c5.523 0 10-4.477 10-10S17.523 2 12 2zm0 18.062c-1.637 0-3.154-.486-4.428-1.32l-.317-.209-2.964.778.791-2.893-.23-.332A8.04 8.04 0 014 12c0-4.411 3.589-8 8-8s8 3.589 8 8-3.589 8.062-8 8.062z" />
          </svg>
          <span className="sm:sr-only">Order on WhatsApp</span>
        </a>
      </div>

      {/* ─────────────────────────────────────────────────────────────
          13. ADDED TO CART NOTIFICATION TOAST
         ───────────────────────────────────────────────────────────── */}
      {toastMessage && (
        <aside
          role="status"
          aria-live="polite"
          className="fixed bottom-24 sm:bottom-8 left-1/2 -translate-x-1/2 z-50 w-[calc(100%-2rem)] sm:w-auto max-w-lg rounded-2xl bg-[#140638]/95 backdrop-blur-md text-white px-4 sm:px-5 py-3 text-xs sm:text-sm shadow-2xl border border-[#dfb755]/60 flex items-center justify-between gap-3 animate-in fade-in slide-in-from-bottom-4 duration-200"
        >
          <div className="flex items-center gap-3 min-w-0 flex-1">
            <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-emerald-500/20 text-emerald-300 border border-emerald-500/40 text-xs font-bold">
              ✓
            </span>
            <div className="min-w-0 flex-1">
              <p className="font-bold text-white leading-tight truncate">
                &ldquo;{toastMessage}&rdquo;
              </p>
              <p className="text-xs text-[#dfb755] mt-0.5 font-medium">
                Added to your sweet box! 🛍️
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <Link
              href="/cart"
              className="shrink-0 whitespace-nowrap rounded-full bg-gradient-to-r from-[#dfb755] to-[#f5c518] px-3.5 py-1.5 text-xs text-[#140638] font-black hover:brightness-105 active:scale-95 transition shadow-sm inline-flex items-center gap-1 cursor-pointer"
            >
              <span>Go to Cart</span>
              <span>→</span>
            </Link>
            <button
              type="button"
              onClick={() => setToastMessage(null)}
              className="text-white/85 hover:text-white p-1.5 min-h-[36px] min-w-[36px] transition text-xs font-bold cursor-pointer"
              aria-label="Dismiss notification"
            >
              ✕
            </button>
          </div>
        </aside>
      )}
    </div>
  );
}
