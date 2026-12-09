"use client";

import { Suspense } from "react";
import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";

const LABEL_MAP: Record<string, string> = {
  shop: "Shop",
  collections: "Collections",
  cart: "Cart",
  checkout: "Checkout",
  account: "My Account",
  orders: "Orders",
  track: "Track Order",
  wishlist: "Wishlist",
  stores: "Our Stores",
  policies: "Store Policies",
  festivals: "Festivals",
  "find-your-mithai": "Taste Quiz",
  "find-your-sweet": "Taste Quiz",
  "new-arrivals": "New Arrivals",
  "new-launches": "New Launches",
  "new-products": "New Products",
  about: "About Us",
  login: "Sign In",
  register: "Register",
  "forgot-password": "Forgot Password",
  "reset-password": "Reset Password",
  pages: "Pages",
  invoice: "Invoice",
};

const GROUP_LABELS: Record<string, string> = {
  sweets: "Sweets",
  namkeen: "Namkeen & Farsan",
  bakery: "Bakery",
};

function formatSegment(seg: string): string {
  const clean = decodeURIComponent(seg).trim();
  const mapped = LABEL_MAP[clean.toLowerCase()];
  if (mapped) return mapped;
  return clean.replace(/[-_]+/g, " ").toUpperCase();
}

function GlobalBreadcrumbsInner() {
  const pathname = usePathname();
  const searchParams = useSearchParams();

  if (
    !pathname ||
    pathname === "/" ||
    pathname.startsWith("/admin") ||
    pathname.startsWith("/kitchen") ||
    pathname.startsWith("/m") ||
    // Pages that already render this exact dark-banner breadcrumb
    pathname.startsWith("/collections/") ||
    pathname === "/return-policy" ||
    pathname === "/our-story"
  ) {
    return null;
  }

  const segments = pathname.split("/").filter(Boolean);
  const crumbs: Array<{ label: string; href?: string }> = [];

  segments.forEach((seg, idx) => {
    const href = "/" + segments.slice(0, idx + 1).join("/");
    const isLastPath = idx === segments.length - 1;

    // On /pages/[slug], skip the intermediate "pages" segment
    if (seg === "pages" && segments.length > 1) return;

    const hasShopFilters =
      pathname === "/shop" && Boolean(searchParams.get("group") || searchParams.get("category") || searchParams.get("search") || searchParams.get("q"));
    const hasPolicyTab = pathname === "/policies" && Boolean(searchParams.get("tab"));

    crumbs.push({
      label: formatSegment(seg),
      href: !isLastPath || hasShopFilters || hasPolicyTab ? href : undefined,
    });
  });

  if (pathname === "/shop") {
    const group = searchParams.get("group");
    const category = searchParams.get("category");
    const q = searchParams.get("search") || searchParams.get("q");
    if (group) {
      const groupLabel = GROUP_LABELS[group.toLowerCase()] || formatSegment(group);
      crumbs.push({
        label: groupLabel,
        href: category ? `/shop?group=${encodeURIComponent(group)}` : undefined,
      });
    }
    if (category) {
      crumbs.push({ label: formatSegment(category) });
    } else if (q) {
      crumbs.push({ label: `Search: ${q}` });
    }
  } else if (pathname === "/policies") {
    const tab = searchParams.get("tab");
    if (tab) {
      crumbs.push({ label: formatSegment(tab) });
    }
  }

  if (crumbs.length === 0) return null;

  return (
    <div className="w-full border-b border-[#dfb755]/25 bg-[#071c54] py-3">
      <nav
        aria-label="Breadcrumb"
        className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 flex flex-wrap items-center gap-2 text-xs font-semibold uppercase tracking-wider text-[#dfb755]"
      >
        <Link href="/" className="hover:underline">
          Home
        </Link>
        {crumbs.map((crumb, idx) => {
          const isLast = idx === crumbs.length - 1;
          return (
            <span key={`${crumb.label}-${idx}`} className="inline-flex items-center gap-2">
              <span>/</span>
              {crumb.href && !isLast ? (
                <Link href={crumb.href} className="hover:underline">
                  {crumb.label}
                </Link>
              ) : (
                <span className="text-white">{crumb.label}</span>
              )}
            </span>
          );
        })}
      </nav>
    </div>
  );
}

export function GlobalBreadcrumbs() {
  return (
    <Suspense fallback={null}>
      <GlobalBreadcrumbsInner />
    </Suspense>
  );
}
