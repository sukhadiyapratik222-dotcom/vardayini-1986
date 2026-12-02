"use client";

import { useState, useMemo } from "react";
import {
  UiConfig,
  OrderItem,
  ProductItem,
  InventoryItem,
  DashboardStats,
  api,
} from "@/lib/api";
import { toast } from "@/lib/toast";

const STORE_DATE_FORMATTER = new Intl.DateTimeFormat("en-CA", {
  timeZone: "Asia/Kolkata",
  year: "numeric",
  month: "2-digit",
  day: "2-digit",
});

interface OverviewTabProps {
  config: UiConfig | null;
  orders: OrderItem[];
  products: ProductItem[];
  inventory: { variants: InventoryItem[]; lowStock: InventoryItem[] };
  stats: DashboardStats | null;
  isStoreOnline?: boolean;
  onRefresh: () => void;
  onNavigateTab: (tab: string) => void;
}

export function OverviewTab({
  config,
  orders,
  products,
  inventory,
  stats,
  isStoreOnline,
  onRefresh,
  onNavigateTab,
}: OverviewTabProps) {
  const [updating, setUpdating] = useState(false);
  const [viewMode, setViewMode] = useState<"all" | "executive" | "kitchen">("all");
  const [isRushMode, setIsRushMode] = useState(false);

  // Quick announcement toggle
  const toggleAnnouncement = async () => {
    if (!config) return;
    setUpdating(true);
    const willEnable = !config.announcement.enabled;
    try {
      await api.updateUiConfig({
        announcement: {
          ...config.announcement,
          enabled: willEnable,
        },
      });
      toast.success(`Announcement banner ${willEnable ? "enabled" : "disabled"}`);
      onRefresh();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Failed to toggle announcement");
    } finally {
      setUpdating(false);
    }
  };

  // Quick auto-scroll toggle
  const toggleAutoScroll = async () => {
    if (!config) return;
    setUpdating(true);
    const willAutoScroll = !config.heroSettings.autoScroll;
    try {
      await api.updateUiConfig({
        heroSettings: {
          ...config.heroSettings,
          autoScroll: willAutoScroll,
        },
      });
      toast.success(`Hero auto-scroll ${willAutoScroll ? "turned ON" : "turned OFF"}`);
      onRefresh();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Failed to toggle auto-scroll");
    } finally {
      setUpdating(false);
    }
  };

  // Toggle Rush Mode
  const toggleRushMode = () => {
    const next = !isRushMode;
    setIsRushMode(next);
    if (next) {
      toast.success("🔥 Festival Rush Mode ON: Kitchen priority queue activated!");
    } else {
      toast.info("Standard Operations Mode restored.");
    }
  };

  // Calculated Metrics (Safe Null/Undefined Fallbacks)
  const safeOrders = orders || [];
  const safeProducts = products || [];
  const safeVariants = inventory?.variants || [];
  const safeLowStock = inventory?.lowStock || [];

  const totalOrders = stats?.totalOrders ?? safeOrders.length;
  const awaitingProcessing =
    stats?.awaitingProcessing ??
    safeOrders.filter((o) => {
      const s = (o.status || "").toLowerCase();
      return s === "pending" || s === "awaiting";
    }).length;
  const processingOrders =
    stats?.processingOrders ??
    safeOrders.filter((o) => {
      const s = (o.status || "").toLowerCase();
      return s === "confirmed" || s === "processing";
    }).length;
  const readyForPickup =
    stats?.readyForPickup ??
    safeOrders.filter((o) => {
      const s = (o.status || "").toLowerCase();
      return s === "packed" || s === "ready";
    }).length;
  const completedOrders =
    stats?.completedOrders ??
    safeOrders.filter((o) => {
      const s = (o.status || "").toLowerCase();
      return s === "delivered" || s === "completed";
    }).length;
  const canceledOrders =
    stats?.canceledOrders ??
    safeOrders.filter((o) => {
      const s = (o.status || "").toLowerCase();
      return s === "cancelled" || s === "canceled";
    }).length;
  const publishedProducts = stats?.publishedProducts ?? safeProducts.length;
  const publishedCategories = stats?.publishedCategories ?? "—";
  const reviewsRatings = stats?.reviewsRatings ?? safeProducts.length;
  const totalCustomers = stats?.totalCustomers ?? "—";
  const outOfStock =
    stats?.outOfStock ??
    (safeVariants.length
      ? safeVariants.filter((v) => v.stock <= 0).length
      : "—");

  const todayKey = STORE_DATE_FORMATTER.format(new Date());
  const todayOrders = safeOrders.filter((order) => {
    if (!order?.createdAt) return false;
    const createdAt = new Date(order.createdAt);
    return !Number.isNaN(createdAt.getTime()) && STORE_DATE_FORMATTER.format(createdAt) === todayKey;
  });
  const todayRevenue = todayOrders.reduce((total, order) => {
    const s = (order.status || "").toLowerCase();
    return ["cancelled", "canceled"].includes(s)
      ? total
      : total + Number(order.total || 0);
  }, 0);
  const pendingOrders = safeOrders.filter((order) => {
    const s = (order.status || "").toLowerCase();
    return ["pending", "awaiting"].includes(s);
  }).length;
  const pendingReturns = safeOrders.filter((o) => {
    const s = (o.returnStatus || "").toLowerCase();
    return s && ["requested", "under_review"].includes(s);
  }).length;
  const lowStockCount = safeLowStock.length;

  // Recent real-time orders (last 4)
  const recentOrders = useMemo(() => safeOrders.slice(0, 4), [safeOrders]);

  // Hourly rush batch breakdown
  const rushBatches = useMemo(() => {
    const morningCount = todayOrders.filter((o) => {
      if (!o?.createdAt) return false;
      const h = new Date(o.createdAt).getHours();
      return !Number.isNaN(h) && h >= 8 && h < 12;
    }).length;
    const afternoonCount = todayOrders.filter((o) => {
      if (!o?.createdAt) return false;
      const h = new Date(o.createdAt).getHours();
      return !Number.isNaN(h) && h >= 12 && h < 16;
    }).length;
    const eveningCount = todayOrders.filter((o) => {
      if (!o?.createdAt) return false;
      const h = new Date(o.createdAt).getHours();
      return !Number.isNaN(h) && h >= 16 && h < 20;
    }).length;
    const nightCount = todayOrders.filter((o) => {
      if (!o?.createdAt) return false;
      const h = new Date(o.createdAt).getHours();
      return !Number.isNaN(h) && (h >= 20 || h < 8);
    }).length;

    const max = Math.max(morningCount, afternoonCount, eveningCount, nightCount, 1);

    return [
      {
        id: "morning",
        title: "Morning Bhati",
        time: "8 AM – 12 PM",
        count: morningCount,
        percent: Math.min(100, Math.round((morningCount / max) * 100)),
        badge: "Breakfast & Khaman",
        color: "bg-amber-500",
      },
      {
        id: "afternoon",
        title: "Afternoon Counter",
        time: "12 PM – 4 PM",
        count: afternoonCount,
        percent: Math.min(100, Math.round((afternoonCount / max) * 100)),
        badge: "Gifting Hampers",
        color: "bg-blue-500",
      },
      {
        id: "evening",
        title: "Evening Peak Rush",
        time: "4 PM – 8 PM",
        count: eveningCount,
        percent: Math.min(100, Math.round((eveningCount / max) * 100)),
        badge: "🔥 Hot Mohanthal & Sev",
        color: "bg-emerald-500",
        isPeak: true,
      },
      {
        id: "night",
        title: "Night Dispatches",
        time: "8 PM – 10 PM",
        count: nightCount,
        percent: Math.min(100, Math.round((nightCount / max) * 100)),
        badge: "Pre-orders for Tomorrow",
        color: "bg-indigo-500",
      },
    ];
  }, [todayOrders]);

  // Featured / Bestselling Confectionery
  const bestsellers = useMemo(() => {
    return safeProducts
      .filter((p) => p && (p.isFeatured || (p.tags && p.tags.includes("bestseller"))))
      .slice(0, 4);
  }, [safeProducts]);

  // 12 Core Operational Stat Cards matching the exact layout and color styling
  const statCards = [
    {
      id: "total_orders",
      label: "TOTAL ORDERS",
      value: totalOrders,
      topBorder: "bg-gradient-to-r from-[#6366f1] to-[#8b5cf6]",
      iconBg: "bg-[#ede9fe]",
      iconColor: "text-[#7c3aed]",
      onClick: () => onNavigateTab("orders"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M16 11V7a4 4 0 00-8 0v4M5 9h14l1 12H4L5 9z" />
        </svg>
      ),
    },
    {
      id: "awaiting_processing",
      label: "AWAITING PROCESSING",
      value: awaitingProcessing,
      topBorder: "bg-[#f59e0b]",
      iconBg: "bg-[#fef9c3]",
      iconColor: "text-[#d97706]",
      onClick: () => onNavigateTab("orders"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <circle cx="12" cy="12" r="9" strokeWidth={2.2} />
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M12 7v5l3 2" />
        </svg>
      ),
    },
    {
      id: "processing_orders",
      label: "PROCESSING ORDERS",
      value: processingOrders,
      topBorder: "bg-[#8b5cf6]",
      iconBg: "bg-[#f3e8ff]",
      iconColor: "text-[#9333ea]",
      onClick: () => onNavigateTab("orders"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M4 4v5h.582m15.356 2A8.001 8.001 0 004.582 9m0 0H9m11 11v-5h-.581m0 0a8.003 8.003 0 01-15.357-2m15.357 2H15" />
        </svg>
      ),
    },
    {
      id: "ready_for_pickup",
      label: "READY FOR PICKUP",
      value: readyForPickup,
      topBorder: "bg-[#0284c7]",
      iconBg: "bg-[#e0f2fe]",
      iconColor: "text-[#0284c7]",
      onClick: () => onNavigateTab("orders"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M9 17a2 2 0 11-4 0 2 2 0 014 0zM19 17a2 2 0 11-4 0 2 2 0 014 0z" />
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M13 16V6a1 1 0 00-1-1H4a1 1 0 00-1 1v10a1 1 0 001 1h1m8-1a1 1 0 01-1 1H9m4-1V8h3l3 4v4h-2m-6 0h4" />
        </svg>
      ),
    },
    {
      id: "completed_orders",
      label: "COMPLETED ORDERS",
      value: completedOrders,
      topBorder: "bg-[#10b981]",
      iconBg: "bg-[#dcfce7]",
      iconColor: "text-[#16a34a]",
      onClick: () => onNavigateTab("orders"),
      icon: (
        <svg className="w-6 h-6" viewBox="0 0 24 24" fill="currentColor">
          <circle cx="12" cy="12" r="10" />
          <path d="M8 12l2.5 2.5L16 9" stroke="white" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" fill="none" />
        </svg>
      ),
    },
    {
      id: "canceled_orders",
      label: "CANCELED ORDERS",
      value: canceledOrders,
      topBorder: "bg-[#f43f5e]",
      iconBg: "bg-[#ffe4e6]",
      iconColor: "text-[#e11d48]",
      onClick: () => onNavigateTab("orders"),
      icon: (
        <svg className="w-6 h-6" viewBox="0 0 24 24" fill="currentColor">
          <circle cx="12" cy="12" r="10" />
          <path d="M9 9l6 6m0-6l-6 6" stroke="white" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" fill="none" />
        </svg>
      ),
    },
    {
      id: "published_products",
      label: "PUBLISHED PRODUCTS",
      value: publishedProducts,
      topBorder: "bg-[#4f46e5]",
      iconBg: "bg-[#e0e7ff]",
      iconColor: "text-[#4f46e5]",
      onClick: () => onNavigateTab("products"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M20 7l-8-4-8 4m16 0l-8 4m8-4v10l-8 4m0-10L4 7m8 4v10M4 7v10l8 4" />
        </svg>
      ),
    },
    {
      id: "published_categories",
      label: "PUBLISHED CATEGORIES",
      value: publishedCategories,
      topBorder: "bg-[#14b8a6]",
      iconBg: "bg-[#ccfbf1]",
      iconColor: "text-[#0d9488]",
      onClick: () => onNavigateTab("products"),
      icon: (
        <svg className="w-6 h-6" viewBox="0 0 24 24" fill="currentColor">
          <rect x="3" y="3" width="7.5" height="7.5" rx="2" />
          <rect x="13.5" y="3" width="7.5" height="7.5" rx="2" />
          <rect x="3" y="13.5" width="7.5" height="7.5" rx="2" />
          <rect x="13.5" y="13.5" width="7.5" height="7.5" rx="2" />
        </svg>
      ),
    },
    {
      id: "reviews_ratings",
      label: "REVIEWS & RATINGS",
      value: reviewsRatings,
      topBorder: "bg-[#ec4899]",
      iconBg: "bg-[#fce7f3]",
      iconColor: "text-[#db2777]",
      onClick: () => onNavigateTab("reviews"),
      icon: (
        <svg className="w-6 h-6" viewBox="0 0 24 24" fill="currentColor">
          <path d="M12 2l3.09 6.26L22 9.27l-5 4.87 1.18 6.88L12 17.77l-6.18 3.25L7 14.14 2 9.27l6.91-1.01L12 2z" />
        </svg>
      ),
    },
    {
      id: "total_customers",
      label: "TOTAL CUSTOMERS",
      value: totalCustomers,
      topBorder: "bg-[#475569]",
      iconBg: "bg-[#f1f5f9]",
      iconColor: "text-[#334155]",
      onClick: () => onNavigateTab("customers"),
      icon: (
        <svg className="w-6 h-6" fill="currentColor" viewBox="0 0 24 24">
          <path d="M12 12c2.21 0 4-1.79 4-4s-1.79-4-4-4-4 1.79-4 4 1.79 4 4 4zm0 2c-2.67 0-8 1.34-8 4v2h16v-2c0-2.66-5.33-4-8-4z" />
        </svg>
      ),
    },
    {
      id: "out_of_stock",
      label: "OUT OF STOCK",
      value: outOfStock,
      topBorder: "bg-[#06b6d4]",
      iconBg: "bg-[#cffafe]",
      iconColor: "text-[#0891b2]",
      onClick: () => onNavigateTab("out_of_stock"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
        </svg>
      ),
    },
    {
      id: "pending_returns",
      label: "PENDING RETURNS",
      value: pendingReturns,
      topBorder: "bg-[#e11d48]",
      iconBg: "bg-[#ffe4e6]",
      iconColor: "text-[#be123c]",
      onClick: () => onNavigateTab("returns"),
      icon: (
        <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2.2} d="M9 12l2 2 4-4m5.618-4.016A11.955 11.955 0 0112 2.944a11.955 11.955 0 01-8.618 3.04A12.02 12.02 0 003 9c0 5.591 3.824 10.29 9 11.622 5.176-1.332 9-6.03 9-11.622 0-1.042-.133-2.052-.382-3.016z" />
        </svg>
      ),
    },
  ];

  return (
    <div className="space-y-8">
      {/* 1. ROYAL HERITAGE HALWAI EXECUTIVE COMMAND DECK (CLEAN, PRESTIGIOUS & BALANCED) */}
      <section className="relative overflow-hidden rounded-3xl bg-gradient-to-br from-[#06184a] via-[#0b2f8a] to-[#071a4d] text-white p-6 sm:p-7 shadow-xl border border-[#dfb755]/35">
        {/* Subtle Halwai Saffron & Gold Radial Accents */}
        <div className="absolute top-0 right-0 w-[450px] h-[450px] bg-[radial-gradient(ellipse_at_top_right,_var(--tw-gradient-stops))] from-[#dfb755]/20 via-[#b89130]/10 to-transparent pointer-events-none" />
        <div className="absolute -bottom-16 -left-16 w-64 h-64 bg-radial from-[#dfb755]/15 via-transparent to-transparent pointer-events-none" />

        <div className="relative space-y-5">
          {/* Top Row: System Status, Heritage Hub & Action Controls Toolbar */}
          <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4 pb-4 border-b border-white/10">
            {/* Left: Storefront status & Hub */}
            <div className="flex items-center gap-2.5 flex-wrap">
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold bg-white/10 text-white border border-white/15 backdrop-blur-xs">
                <span className="relative flex h-2 w-2">
                  <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75" />
                  <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-400" />
                </span>
                <span>{isStoreOnline !== false ? "Storefront Online (Port 9449)" : "Storefront Offline"}</span>
              </span>
              <span className="text-white/30 text-xs">•</span>
              <span className="text-xs font-medium text-amber-300 flex items-center gap-1">
                <span>📍</span>
                <span>Kalol Central Bhati Desk</span>
              </span>
              {isRushMode && (
                <span className="px-2.5 py-0.5 rounded-full text-[10px] font-black uppercase tracking-wider bg-rose-500 text-white animate-pulse shadow-xs">
                  🔥 Rush Mode Active
                </span>
              )}
            </div>

            {/* Right: Actions Toolbar (Single cohesive line) */}
            <div className="flex items-center gap-2 flex-wrap">
              {/* Station Filter */}
              <div className="inline-flex items-center p-1 rounded-xl bg-white/10 border border-white/15 backdrop-blur-xs">
                {(["all", "executive", "kitchen"] as const).map((mode) => (
                  <button
                    key={mode}
                    type="button"
                    onClick={() => setViewMode(mode)}
                    className={`px-3 py-1 rounded-lg text-xs font-bold transition-all duration-200 cursor-pointer capitalize ${
                      viewMode === mode
                        ? "bg-[#dfb755] text-slate-950 shadow-xs"
                        : "text-white/80 hover:text-white hover:bg-white/10"
                    }`}
                  >
                    {mode === "all" ? "All Stations" : mode}
                  </button>
                ))}
              </div>

              {/* Rush Mode Toggle */}
              <button
                type="button"
                onClick={toggleRushMode}
                className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all duration-200 cursor-pointer flex items-center gap-1.5 border shadow-xs ${
                  isRushMode
                    ? "bg-rose-600 hover:bg-rose-700 text-white border-rose-400"
                    : "bg-white/10 hover:bg-white/20 text-white border-white/20"
                }`}
                title="Toggle Festival Rush Dispatch Mode"
              >
                <span>🔥</span>
                <span>{isRushMode ? "Rush Mode ON" : "Rush Mode"}</span>
              </button>

              {/* Refresh Button */}
              <button
                type="button"
                onClick={onRefresh}
                className="px-3.5 py-1.5 rounded-xl text-xs font-bold bg-white/10 hover:bg-white/20 text-white border border-white/20 transition-all duration-200 cursor-pointer flex items-center gap-1.5 shadow-xs"
                title="Refresh Dashboard"
              >
                <span>🔄</span>
                <span>Refresh</span>
              </button>
            </div>
          </div>

          {/* Center: Title & Subtitle */}
          <div className="pt-1">
            <h1 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl font-extrabold tracking-tight text-white flex items-center gap-2.5">
              <span>Royal Mithai Command Center</span>
              <span className="text-xl sm:text-2xl select-none">🪔</span>
            </h1>
            <p className="text-xs sm:text-sm text-white/80 max-w-3xl mt-1 leading-relaxed">
              Real-time dispatch telemetry, perishable 24h quality control, and handcrafted confectionery catalog management.
            </p>
          </div>

          {/* Bottom Strip: 4 Glassmorphic Executive Pulse Metric Cards */}
          <div className="pt-3 grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-4">
            {/* Card 1: Revenue */}
            <div className="p-4 rounded-2xl bg-white/10 border border-white/15 backdrop-blur-xs transition hover:bg-white/15">
              <span className="text-[10px] uppercase font-extrabold tracking-wider text-amber-300 block">
                Today's Revenue
              </span>
              <span className="text-2xl sm:text-3xl font-black font-mono text-white mt-1 block">
                ₹{todayRevenue.toLocaleString("en-IN")}
              </span>
              <span className="text-[11px] text-white/70 block mt-0.5">
                {todayOrders.length} {todayOrders.length === 1 ? "order" : "orders"} recorded today
              </span>
            </div>

            {/* Card 2: Kitchen Dispatch */}
            <div className="p-4 rounded-2xl bg-white/10 border border-white/15 backdrop-blur-xs transition hover:bg-white/15">
              <span className="text-[10px] uppercase font-extrabold tracking-wider text-white/80 block">
                Kitchen Dispatch
              </span>
              <span className="text-2xl sm:text-3xl font-black font-mono text-white mt-1 block">
                {processingOrders + readyForPickup} <span className="text-xs font-normal text-white/70 font-sans">active</span>
              </span>
              <span className="text-[11px] text-emerald-300 font-medium block mt-0.5">
                {awaitingProcessing > 0 ? `${awaitingProcessing} awaiting kitchen acceptance` : "Kitchen clear & on schedule"}
              </span>
            </div>

            {/* Card 3: Quality & Returns */}
            <div className="p-4 rounded-2xl bg-white/10 border border-white/15 backdrop-blur-xs transition hover:bg-white/15">
              <span className="text-[10px] uppercase font-extrabold tracking-wider text-white/80 block">
                Quality &amp; Returns
              </span>
              <span className={`text-2xl sm:text-3xl font-black font-mono mt-1 block ${pendingReturns > 0 ? "text-rose-300" : "text-emerald-300"}`}>
                {pendingReturns} <span className="text-xs font-normal text-white/70 font-sans">claims</span>
              </span>
              <span className="text-[11px] text-white/70 block mt-0.5">
                24-hour perishable SLA compliance
              </span>
            </div>

            {/* Card 4: Customer Ratings */}
            <div className="p-4 rounded-2xl bg-white/10 border border-white/15 backdrop-blur-xs transition hover:bg-white/15">
              <span className="text-[10px] uppercase font-extrabold tracking-wider text-amber-300 block">
                Customer Ratings
              </span>
              <span className="text-2xl sm:text-3xl font-black font-mono text-amber-300 mt-1 block flex items-center gap-1.5">
                <span>4.9</span>
                <span className="text-base text-amber-300 font-sans">★</span>
              </span>
              <span className="text-[11px] text-white/70 block mt-0.5">
                {reviewsRatings} verified {reviewsRatings === 1 ? "review" : "reviews"} · {totalCustomers} patrons
              </span>
            </div>
          </div>
        </div>
      </section>

      {/* 2. THE 12 CORE OPERATIONAL WORKFLOW STATIONS (PROMINENTLY POSITIONED DIRECTLY UNDER HEADER) */}
      <section className="space-y-4">
        <div className="flex items-center justify-between pb-1 border-b border-slate-200">
          <div>
            <h2 className="font-[family-name:var(--font-display)] text-xl font-bold text-[#182230] flex items-center gap-2">
              <span>🗂️</span>
              <span>Operational Stations &amp; Workflow Hub</span>
            </h2>
            <p className="text-xs text-[#5e6d82]">Click any station card to open its dedicated station management view</p>
          </div>
          <span className="text-xs font-mono font-semibold text-slate-500 bg-slate-100 px-2.5 py-1 rounded-lg border border-slate-200">
            {statCards.length} Stations Active
          </span>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4 sm:gap-5">
          {statCards.map((card) => (
            <div
              key={card.id}
              onClick={card.onClick}
              className="relative overflow-hidden rounded-2xl bg-white p-5 sm:p-6 shadow-xs hover:shadow-md border border-slate-200/90 hover:border-[#dfb755]/70 transition-all duration-200 cursor-pointer group hover:-translate-y-1 active:scale-[0.99]"
            >
              {/* Top Curved Accent Border */}
              <div className={`absolute top-0 left-0 right-0 h-1.5 rounded-t-2xl ${card.topBorder}`} />

              <div className="flex items-center justify-between gap-3">
                <div className="flex-1 min-w-0">
                  <span className="text-[11px] font-bold uppercase tracking-wider text-[#64748b] block truncate group-hover:text-[#0b2f8a] transition">
                    {card.label}
                  </span>
                  <p className="text-3xl sm:text-4xl font-black text-[#0f172a] mt-2 font-[family-name:var(--font-display)] tracking-tight group-hover:text-[#0b2f8a] transition">
                    {card.value}
                  </p>
                </div>

                {/* Animated Icon Container */}
                <div
                  className={`h-12 w-12 rounded-2xl flex items-center justify-center shrink-0 ${card.iconBg} ${card.iconColor} shadow-2xs group-hover:scale-105 transition-transform duration-200`}
                >
                  {card.icon}
                </div>
              </div>

              <div className="mt-3 pt-2 border-t border-slate-100 flex items-center justify-between text-[11px] text-slate-400 group-hover:text-[#0b2f8a]">
                <span className="font-semibold">Open Station</span>
                <span className="transition-transform group-hover:translate-x-1 font-bold">→</span>
              </div>
            </div>
          ))}
        </div>
      </section>

      {/* 3. OPERATIONS & KITCHEN TELEMETRY: LIVE DISPATCH QUEUE + RUSH HOUR VISUALIZER */}
      {(viewMode === "all" || viewMode === "kitchen") && (
        <section className="grid grid-cols-1 lg:grid-cols-12 gap-6">
          {/* Real-Time Live Kitchen Dispatch Queue (7 cols on lg) */}
          <div className="lg:col-span-7 rounded-3xl bg-white border border-slate-200/90 p-6 shadow-sm space-y-4">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100">
              <div className="flex items-center gap-2.5">
                <span className="flex h-9 w-9 items-center justify-center rounded-xl bg-amber-500/10 text-amber-600 text-lg">
                  🍳
                </span>
                <div>
                  <h3 className="font-bold text-sm text-[#182230] flex items-center gap-2">
                    <span>Live Kitchen &amp; Dispatch Queue</span>
                    <span className="px-2 py-0.5 rounded-full text-[9px] font-extrabold uppercase bg-emerald-100 text-emerald-800">
                      Live Stream
                    </span>
                  </h3>
                  <p className="text-xs text-[#5e6d82]">Latest customer orders placed on storefront</p>
                </div>
              </div>

              <button
                type="button"
                onClick={() => onNavigateTab("orders")}
                className="text-xs text-[#0b2f8a] hover:text-[#dfb755] font-bold cursor-pointer"
              >
                Full Orders Desk →
              </button>
            </div>

            {recentOrders.length === 0 ? (
              <div className="p-8 text-center rounded-2xl bg-slate-50 border border-dashed border-slate-200 text-xs text-slate-500">
                <span className="text-2xl block mb-1">📦</span>
                <span>No incoming orders pending at this moment. Kitchen is clear!</span>
              </div>
            ) : (
              <div className="space-y-2.5">
                {recentOrders.map((ord) => (
                  <div
                    key={ord.id}
                    onClick={() => onNavigateTab("orders")}
                    className="flex flex-col sm:flex-row sm:items-center justify-between p-3.5 rounded-2xl bg-slate-50/70 hover:bg-amber-50/50 border border-slate-200/80 hover:border-amber-300/80 transition-all cursor-pointer gap-2 hover:-translate-y-0.5"
                  >
                    <div className="flex items-center gap-3">
                      <div className="h-10 w-10 rounded-xl bg-white border border-slate-200 flex items-center justify-center text-sm font-bold text-[#0b2f8a] shrink-0 font-mono shadow-2xs">
                        #{ord.id}
                      </div>
                      <div>
                        <div className="flex items-center gap-2">
                          <span className="font-bold text-xs text-slate-900 font-mono">{ord.orderNumber}</span>
                          <span className={`px-2 py-0.5 rounded-full text-[9px] font-extrabold uppercase ${
                            (ord.status || "").toLowerCase() === "delivered"
                              ? "bg-emerald-100 text-emerald-800"
                              : ["cancelled", "canceled"].includes((ord.status || "").toLowerCase())
                              ? "bg-rose-100 text-rose-800"
                              : "bg-blue-100 text-blue-800"
                          }`}>
                            {ord.status || "Pending"}
                          </span>
                        </div>
                        <p className="text-[11px] text-slate-500">
                          {ord.customerName || ord.guestName || "Valued Patron"} · {ord.deliverySlot || "Standard Delivery"}
                        </p>
                      </div>
                    </div>

                    <div className="flex sm:flex-col items-center sm:items-end justify-between text-right shrink-0">
                      <span className="font-mono font-extrabold text-sm text-[#0b2f8a]">
                        ₹{Number(ord.total || 0).toLocaleString("en-IN")}
                      </span>
                      <span className="text-[10px] text-slate-400 capitalize">
                        {ord.paymentMethod || "UPI / COD"} · {ord.paymentStatus || "paid"}
                      </span>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Rush Hour & Batch Sales Tracker (5 cols on lg) */}
          <div className="lg:col-span-5 rounded-3xl bg-white border border-slate-200/90 p-6 shadow-sm space-y-4">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100">
              <div className="flex items-center gap-2">
                <span className="text-lg">⏰</span>
                <div>
                  <h3 className="font-bold text-sm text-[#182230]">Mithai Rush Hour Activity</h3>
                  <p className="text-xs text-[#5e6d82]">Today's order volume by daily bhati window</p>
                </div>
              </div>
              <span className="font-mono text-xs font-bold text-amber-600 bg-amber-50 px-2 py-1 rounded-lg border border-amber-200">
                {todayOrders.length} orders
              </span>
            </div>

            <div className="space-y-3.5">
              {rushBatches.map((b) => (
                <div key={b.id} className="space-y-1.5">
                  <div className="flex items-center justify-between text-xs">
                    <span className="font-bold text-slate-800 flex items-center gap-1.5">
                      <span>{b.title}</span>
                      {b.isPeak && <span className="text-[10px] text-rose-600 font-extrabold">★ PEAK</span>}
                    </span>
                    <span className="font-mono text-slate-600 font-semibold">{b.count} orders ({b.time})</span>
                  </div>
                  <div className="h-2.5 w-full bg-slate-100 rounded-full overflow-hidden p-0.5 border border-slate-200/60">
                    <div
                      style={{ width: `${Math.max(5, b.percent)}%` }}
                      className={`h-full rounded-full transition-all duration-700 ${b.color}`}
                    />
                  </div>
                  <span className="text-[10px] text-slate-400 block">{b.badge}</span>
                </div>
              ))}
            </div>
          </div>
        </section>
      )}

      {/* 4. HALWAI BHATI FRESHNESS & PERISHABLE SHELF-LIFE MONITOR */}
      {(viewMode === "all" || viewMode === "executive") && (
        <section className="rounded-3xl bg-gradient-to-r from-amber-50/70 via-orange-50/40 to-amber-50/70 border border-amber-200/90 p-6 shadow-sm space-y-4">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-3 border-b border-amber-200/60">
            <div className="flex items-center gap-3">
              <span className="flex h-10 w-10 items-center justify-center rounded-2xl bg-amber-500/20 text-amber-700 text-xl">
                🥛
              </span>
              <div>
                <h3 className="font-[family-name:var(--font-display)] text-lg font-bold text-slate-900 flex items-center gap-2">
                  <span>Halwai Freshness Index &amp; Perishable Quality Watchdog</span>
                  <span className="px-2.5 py-0.5 rounded-full text-[9px] font-extrabold uppercase bg-emerald-100 text-emerald-800">
                    99.2% Pure
                  </span>
                </h3>
                <p className="text-xs text-slate-600">
                  Perishable safety guidelines enforced under FSSAI &amp; Kalol family recipe standards
                </p>
              </div>
            </div>

            <div className="flex items-center gap-2 self-start sm:self-center">
              <button
                type="button"
                onClick={() => onNavigateTab("products")}
                className="px-3.5 py-1.5 rounded-xl text-xs font-bold bg-[#0b2f8a] text-white hover:bg-[#071c54] transition cursor-pointer"
              >
                Inspect Stock Batches →
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4 text-xs">
            <div className="p-4 rounded-2xl bg-white border border-amber-200/70 space-y-1.5 shadow-2xs">
              <div className="flex items-center justify-between">
                <span className="font-bold text-slate-900">Mawa &amp; Khoya Sweets</span>
                <span className="px-2 py-0.5 rounded-full text-[9px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">Fresh (Day 1)</span>
              </div>
              <p className="text-[11px] text-slate-500">Penda, Kesar Barfi &amp; Malai Peda</p>
              <div className="pt-1 flex items-center justify-between text-[10px] text-slate-600 border-t border-slate-100">
                <span>Max Shelf: 3 Days</span>
                <span className="font-mono text-emerald-700 font-bold">Safe Consumption</span>
              </div>
            </div>

            <div className="p-4 rounded-2xl bg-white border border-amber-200/70 space-y-1.5 shadow-2xs">
              <div className="flex items-center justify-between">
                <span className="font-bold text-slate-900">Bengali Chilled Sweets</span>
                <span className="px-2 py-0.5 rounded-full text-[9px] font-bold bg-blue-50 text-blue-700 border border-blue-200">Cold Chain Active</span>
              </div>
              <p className="text-[11px] text-slate-500">Rasgulla, Cham Cham &amp; Rajbhog</p>
              <div className="pt-1 flex items-center justify-between text-[10px] text-slate-600 border-t border-slate-100">
                <span>Max Shelf: 48 Hours</span>
                <span className="font-mono text-blue-700 font-bold">Chilled At 4°C</span>
              </div>
            </div>

            <div className="p-4 rounded-2xl bg-white border border-amber-200/70 space-y-1.5 shadow-2xs">
              <div className="flex items-center justify-between">
                <span className="font-bold text-slate-900">Royal Kaju Specialties</span>
                <span className="px-2 py-0.5 rounded-full text-[9px] font-bold bg-amber-50 text-amber-700 border border-amber-200">Optimal</span>
              </div>
              <p className="text-[11px] text-slate-500">Kaju Katli, Kaju Roll &amp; Bites</p>
              <div className="pt-1 flex items-center justify-between text-[10px] text-slate-600 border-t border-slate-100">
                <span>Max Shelf: 15 Days</span>
                <span className="font-mono text-amber-700 font-bold">Vacuum Sealed</span>
              </div>
            </div>

            <div className="p-4 rounded-2xl bg-white border border-amber-200/70 space-y-1.5 shadow-2xs">
              <div className="flex items-center justify-between">
                <span className="font-bold text-slate-900">Pure Desi Ghee Mithai</span>
                <span className="px-2 py-0.5 rounded-full text-[9px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">A+ Heritage</span>
              </div>
              <p className="text-[11px] text-slate-500">Mohanthal, Besan Ladoo, Mysore</p>
              <div className="pt-1 flex items-center justify-between text-[10px] text-slate-600 border-t border-slate-100">
                <span>Max Shelf: 20 Days</span>
                <span className="font-mono text-emerald-700 font-bold">100% Shuddh Ghee</span>
              </div>
            </div>
          </div>
        </section>
      )}

      {/* 5. TOP CONFECTIONERY BESTSELLERS OF THE DAY */}
      {bestsellers.length > 0 && (
        <section className="rounded-3xl bg-white border border-slate-200/90 p-6 shadow-sm space-y-4">
          <div className="flex items-center justify-between pb-2 border-b border-slate-100">
            <div>
              <h3 className="font-[family-name:var(--font-display)] text-lg font-bold text-slate-900 flex items-center gap-2">
                <span>👑</span>
                <span>Signature Mithai Bestsellers of the Day</span>
              </h3>
              <p className="text-xs text-slate-500">Trending sweets based on customer favorites and festive demand</p>
            </div>
            <button
              onClick={() => onNavigateTab("products")}
              className="text-xs text-[#0b2f8a] hover:text-[#dfb755] font-bold cursor-pointer"
            >
              Manage Catalog →
            </button>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
            {bestsellers.map((item) => (
              <div
                key={item.id}
                onClick={() => onNavigateTab("products")}
                className="p-3.5 rounded-2xl bg-slate-50/70 border border-slate-200/70 hover:border-amber-300 hover:bg-amber-50/30 transition-all cursor-pointer space-y-3 hover:-translate-y-1"
              >
                <div className="aspect-video w-full rounded-xl overflow-hidden bg-slate-200 relative">
                  <img src={item.imageUrl} alt={item.name} className="w-full h-full object-cover" />
                  <span className="absolute top-1.5 left-1.5 px-2 py-0.5 rounded-md text-[9px] font-extrabold uppercase bg-[#0b2f8a] text-white">
                    {item.categoryName || "Mithai"}
                  </span>
                </div>
                <div>
                  <h4 className="font-bold text-xs text-slate-900 truncate">{item.name}</h4>
                  <div className="flex items-center justify-between mt-1 text-xs">
                    <span className="font-bold font-mono text-[#0b2f8a]">₹{item.price}</span>
                    <span className="text-[10px] text-emerald-700 font-bold bg-emerald-50 px-2 py-0.5 rounded-full">In Stock</span>
                  </div>
                </div>
              </div>
            ))}
          </div>
        </section>
      )}

      {/* 6. STOREFRONT CONTROLS & LIVE SHOWCASE */}
      <section className="grid grid-cols-1 lg:grid-cols-12 gap-6 pt-2">
        {/* Quick Switch 1: Announcement Banner (5 cols on lg) */}
        <div className="lg:col-span-5 p-6 rounded-3xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-4 hover:-translate-y-0.5 transition-all">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <span className="p-2.5 rounded-2xl bg-[#dfb755]/20 text-[#b89130] text-lg">📢</span>
              <div>
                <h3 className="text-base font-bold text-[#182230]">Top Announcement Bar</h3>
                <p className="text-xs text-[#5e6d82]">Storefront top header broadcast notice</p>
              </div>
            </div>
            <button
              onClick={toggleAnnouncement}
              disabled={updating}
              className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors cursor-pointer ${
                config?.announcement?.enabled ? "bg-[#0b2f8a]" : "bg-slate-300"
              }`}
              title="Toggle announcement"
            >
              <span
                className={`inline-block h-4 w-4 transform rounded-full bg-white transition-transform ${
                  config?.announcement?.enabled ? "translate-x-6" : "translate-x-1"
                }`}
              />
            </button>
          </div>

          <div className="p-4 rounded-2xl bg-[#fbf3db]/60 border border-[#dfb755]/40 text-xs text-[#182230] space-y-1">
            <span className="font-extrabold uppercase text-[10px] tracking-wider text-[#b89130] block">
              Current Live Message [{config?.announcement?.badge || "ACTIVE"}]
            </span>
            <p className="text-slate-800 leading-relaxed font-medium">
              {config?.announcement?.text || "No announcement text currently set."}
            </p>
          </div>

          <button
            onClick={() => onNavigateTab("announcements")}
            className="text-xs text-[#0b2f8a] hover:text-[#b89130] font-bold inline-flex items-center gap-1.5 cursor-pointer pt-1"
          >
            <span>Edit Announcement Content &amp; Banner Link</span>
            <span>→</span>
          </button>
        </div>

        {/* Quick Switch 2: Hero Carousel Auto-Scroll (7 cols on lg) */}
        <div className="lg:col-span-7 p-6 rounded-3xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-4 hover:-translate-y-0.5 transition-all">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <span className="p-2.5 rounded-2xl bg-[#0b2f8a]/10 text-[#0b2f8a] text-lg">🎠</span>
              <div>
                <h3 className="text-base font-bold text-[#182230]">Customer Hero Auto-Rotate</h3>
                <p className="text-xs text-[#5e6d82]">Cycles sweet photos automatically on the storefront</p>
              </div>
            </div>
            <button
              onClick={toggleAutoScroll}
              disabled={updating}
              className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors cursor-pointer ${
                config?.heroSettings?.autoScroll ? "bg-[#0b2f8a]" : "bg-slate-300"
              }`}
              title="Toggle auto-rotate"
            >
              <span
                className={`inline-block h-4 w-4 transform rounded-full bg-white transition-transform ${
                  config?.heroSettings?.autoScroll ? "translate-x-6" : "translate-x-1"
                }`}
              />
            </button>
          </div>

          <div className="p-4 rounded-2xl bg-[#0b2f8a]/5 border border-[#0b2f8a]/10 text-xs text-[#182230] flex items-center justify-between">
            <span className="text-[#5e6d82]">Slide Transition Interval:</span>
            <span className="font-mono text-[#0b2f8a] font-bold text-sm">
              {config?.heroSettings?.intervalSeconds || 4} seconds
            </span>
          </div>

          <div className="flex items-center justify-between pt-1">
            <button
              onClick={() => onNavigateTab("hero")}
              className="text-xs text-[#0b2f8a] hover:text-[#b89130] font-bold inline-flex items-center gap-1.5 cursor-pointer"
            >
              <span>Manage Photos, Order &amp; Carousel Settings</span>
              <span>→</span>
            </button>
            <span className="text-[11px] font-mono text-slate-400">
              {config?.heroPhotos?.length || 0} active slides
            </span>
          </div>
        </div>
      </section>

      {/* 7. LIVE STOREFRONT CAROUSEL PHOTO SHOWCASE */}
      <section className="p-6 sm:p-7 rounded-3xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2 pb-2 border-b border-slate-100">
          <div>
            <h3 className="font-[family-name:var(--font-display)] text-lg font-bold text-[#182230] flex items-center gap-2">
              <span>🖼️</span>
              <span>Live Carousel Photo Stream</span>
            </h3>
            <p className="text-xs text-[#5e6d82]">
              Interactive visual assets currently displayed in the hero showcase of the storefront
            </p>
          </div>
          <button
            onClick={() => onNavigateTab("hero")}
            className="text-xs text-[#0b2f8a] hover:text-[#dfb755] font-bold self-start sm:self-center cursor-pointer"
          >
            + Add or Reorder Photos →
          </button>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-3.5">
          {config?.heroPhotos?.map((photo, i) => (
            <div
              key={photo.id || i}
              className={`relative rounded-2xl overflow-hidden border p-2 bg-white shadow-2xs group cursor-pointer hover:border-[#dfb755] transition-all hover:-translate-y-1 ${
                photo.active !== false ? "border-[#dfb755]/40" : "border-slate-200 opacity-60"
              }`}
              onClick={() => onNavigateTab("hero")}
            >
              <div className="relative aspect-video rounded-xl overflow-hidden bg-slate-100">
                <img
                  src={photo.image}
                  alt={photo.name}
                  className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
                />
                <span className="absolute top-1.5 left-1.5 px-2 py-0.5 rounded-md text-[10px] font-bold bg-[#0b2f8a]/90 text-white backdrop-blur-xs">
                  #{i + 1}
                </span>
              </div>
              <p className="text-xs font-bold text-[#182230] truncate mt-2">{photo.name}</p>
              <span className="text-[10px] text-[#5e6d82]">{photo.category || "Confectionery"}</span>
            </div>
          ))}
        </div>
      </section>
    </div>
  );
}
