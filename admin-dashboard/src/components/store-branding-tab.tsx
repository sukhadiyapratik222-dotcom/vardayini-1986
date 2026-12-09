"use client";

import { useState, useEffect } from "react";
import { UiConfig, api } from "@/lib/api";
import { toast } from "@/lib/toast";
import { ImagePickerField } from "@/components/image-picker-field";
import { getPublicStoreUrl } from "@/lib/store-url";

interface StoreBrandingTabProps {
  config: UiConfig | null;
  isStoreOnline?: boolean;
  onRefresh: () => void;
}

const CREST_COLOR_PRESETS = [
  { name: "Royal Navy Blue", bg: "#0b2f8a", border: "#dfb755", text: "#dfb755" },
  { name: "Deep Royal Maroon", bg: "#6b1124", border: "#dfb755", text: "#dfb755" },
  { name: "Imperial Emerald", bg: "#064e3b", border: "#dfb755", text: "#dfb755" },
  { name: "Heritage Midnight", bg: "#071330", border: "#f59e0b", text: "#ffffff" },
  { name: "Saffron Gold", bg: "#b45309", border: "#fef08a", text: "#ffffff" },
  { name: "Classic Noir Gold", bg: "#0f172a", border: "#dfb755", text: "#dfb755" },
];

export function StoreBrandingTab({
  config,
  isStoreOnline = true,
  onRefresh,
}: StoreBrandingTabProps) {
  // Logo State
  const [logoType, setLogoType] = useState<"crest" | "image">(config?.logo?.type ?? "crest");
  const [dbSyncing, setDbSyncing] = useState(false);
  const [dbScanResult, setDbScanResult] = useState<{
    scannedAt: string;
    newlyTagged: number;
    counts: { products: number; categories: number; orders: number; customers: number; pages: number; stores: number };
  } | null>(null);

  const handleDbSync = async () => {
    try {
      setDbSyncing(true);
      const res = await api.syncDatabase();
      setDbScanResult(res);
      await onRefresh();
      toast.success(
        `✓ DB scanned & synced: ${res.counts.products} products, ${res.counts.categories} categories, ${res.counts.orders} orders.`
      );
    } catch (err: any) {
      toast.error(err?.message || "Failed to scan & sync database");
    } finally {
      setDbSyncing(false);
    }
  };
  const [crestLetter, setCrestLetter] = useState(config?.logo?.crestLetter ?? "વ");
  const [crestBgColor, setCrestBgColor] = useState(config?.logo?.crestBgColor ?? "#0b2f8a");
  const [crestBorderColor, setCrestBorderColor] = useState(config?.logo?.crestBorderColor ?? "#dfb755");
  const [crestTextColor, setCrestTextColor] = useState(config?.logo?.crestTextColor ?? "#dfb755");
  const [logoImageUrl, setLogoImageUrl] = useState(config?.logo?.imageUrl ?? "/images/brand-logo.png");
  const [brandName, setBrandName] = useState(config?.logo?.brandName ?? "VARDAYINI");
  const [brandSubtitle, setBrandSubtitle] = useState(
    config?.logo?.brandSubtitle ?? `Sweet Mart · ${config?.storeInfo?.established || "1976"}`
  );

  // Store Info State
  const [storeName, setStoreName] = useState(config?.storeInfo?.name ?? "Vardayini Sweet Mart");
  const [tagline, setTagline] = useState(
    config?.storeInfo?.tagline ?? "Pure Ghee Gujarati Mithai & Live Morning Farsan"
  );
  const [established, setEstablished] = useState(config?.storeInfo?.established ?? "1976");
  const [phone, setPhone] = useState(config?.storeInfo?.phone ?? "+91 63521 19329");
  const [whatsapp, setWhatsapp] = useState(config?.storeInfo?.whatsapp ?? "+91 63521 19329");
  const [email, setEmail] = useState(config?.storeInfo?.email ?? "orders@vardayini.com");
  const [address, setAddress] = useState(
    config?.storeInfo?.address ?? "6A, Navjivan Shopping Center, Kalol - 382721"
  );
  const [city, setCity] = useState(config?.storeInfo?.city ?? "Kalol, Gujarat");
  const [hours, setHours] = useState(config?.storeInfo?.hours ?? "8:00 AM – 8:30 PM (All 7 Days)");

  const [saving, setSaving] = useState(false);

  useEffect(() => {
    const timer = setTimeout(() => {
      if (config?.logo) {
        setLogoType(config.logo.type ?? "crest");
        setCrestLetter(config.logo.crestLetter ?? "વ");
        setCrestBgColor(config.logo.crestBgColor ?? "#0b2f8a");
        setCrestBorderColor(config.logo.crestBorderColor ?? "#dfb755");
        setCrestTextColor(config.logo.crestTextColor ?? "#dfb755");
        setLogoImageUrl(config.logo.imageUrl ?? "/images/brand-logo.png");
        setBrandName(config.logo.brandName ?? "VARDAYINI");
        setBrandSubtitle(config.logo.brandSubtitle ?? `Sweet Mart · ${config.storeInfo?.established || "1976"}`);
      }
      if (config?.storeInfo) {
        setStoreName(config.storeInfo.name ?? "Vardayini Sweet Mart");
        setTagline(config.storeInfo.tagline ?? "Pure Ghee Gujarati Mithai & Live Morning Farsan");
        setEstablished(config.storeInfo.established ?? "1976");
        const cleanPhone = (config.storeInfo.phone ?? "+91 63521 19329").replace("63531", "63521");
        const cleanWhatsapp = (config.storeInfo.whatsapp ?? "+91 63521 19329").replace("63531", "63521");
        setPhone(cleanPhone);
        setWhatsapp(cleanWhatsapp);
        setEmail(config.storeInfo.email ?? "orders@vardayini.com");
        setAddress(config.storeInfo.address ?? "6A, Navjivan Shopping Center, Kalol - 382721");
        setCity(config.storeInfo.city ?? "Kalol, Gujarat");
        setHours(config.storeInfo.hours ?? "8:00 AM – 8:30 PM (All 7 Days)");
      }
    }, 0);
    return () => clearTimeout(timer);
  }, [config]);

  const handleSaveAll = async () => {
    setSaving(true);
    try {
      await api.updateUiConfig({
        logo: {
          type: logoType,
          crestLetter,
          crestBgColor,
          crestBorderColor,
          crestTextColor,
          imageUrl: logoImageUrl,
          brandName,
          brandSubtitle,
        },
        storeInfo: {
          name: storeName,
          tagline,
          established,
          phone,
          whatsapp,
          email,
          address,
          city,
          hours,
        },
      });
      toast.success("Logo and brand details updated successfully!");
      onRefresh();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Failed to update logo. Ensure storefront server is running.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6 max-w-4xl mx-auto">
      {/* Storefront Connection & System Status Banner */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 p-5 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm">
        <div className="flex items-center gap-3">
          <span className="relative flex h-3.5 w-3.5">
            <span
              className={`animate-ping absolute inline-flex h-full w-full rounded-full opacity-75 ${
                isStoreOnline ? "bg-emerald-400" : "bg-rose-500"
              }`}
            ></span>
            <span
              className={`relative inline-flex rounded-full h-3.5 w-3.5 ${
                isStoreOnline ? "bg-emerald-500" : "bg-rose-500"
              }`}
            ></span>
          </span>
          <div>
            <h2 className="text-sm font-bold text-[#182230]">
              Storefront Status:{" "}
              <span className={isStoreOnline ? "text-emerald-700" : "text-rose-600"}>
                {isStoreOnline ? "Online & Synchronized (Port 9449)" : "Connecting..."}
              </span>
            </h2>
            <p className="text-xs text-[#5e6d82]">
              Karigar admin controls running on{" "}
              <span className="text-[#0b2f8a] font-mono font-semibold">
                http://localhost:3001
              </span>
            </p>
          </div>
        </div>

        <div className="flex items-center gap-3">
          <a
            href={getPublicStoreUrl()}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl text-xs font-semibold btn-primary shadow-sm"
          >
            <span>Visit Customer Store</span>
            <svg className="w-3.5 h-3.5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path
                strokeLinecap="round"
                strokeLinejoin="round"
                strokeWidth={2}
                d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14"
              />
            </svg>
          </a>
          <button
            onClick={onRefresh}
            className="px-3.5 py-2 rounded-xl text-xs font-semibold bg-white hover:bg-[#0b2f8a]/5 text-[#182230] border border-[#0b2f8a]/15 shadow-sm transition cursor-pointer"
          >
            Refresh
          </button>
        </div>
      </div>

      {/* Database Sync & Catalog Scanner */}
      <div className="p-5 rounded-2xl bg-white border border-[#0b2f8a]/15 shadow-sm space-y-3">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
          <div>
            <h3 className="text-sm font-bold text-[#182230] flex items-center gap-2">
              <span>🗄️</span>
              <span>Database Sync &amp; Scanner</span>
            </h3>
            <p className="text-xs text-[#5e6d82] mt-0.5">
              Scan your live database after adding or removing products, categories, or pages so Admin stays synchronized.
            </p>
          </div>
          <button
            type="button"
            onClick={handleDbSync}
            disabled={dbSyncing}
            className="px-4 py-2 rounded-xl text-xs font-bold bg-[#0b2f8a] hover:bg-[#071c54] text-white shadow-sm transition cursor-pointer disabled:opacity-50 shrink-0"
          >
            {dbSyncing ? "Scanning Database..." : "🔄 Sync & Scan DB"}
          </button>
        </div>

        {dbScanResult && (
          <div className="grid grid-cols-3 sm:grid-cols-6 gap-2 pt-2 border-t border-slate-100 text-center">
            {[
              { label: "Products", val: dbScanResult.counts.products },
              { label: "Categories", val: dbScanResult.counts.categories },
              { label: "Orders", val: dbScanResult.counts.orders },
              { label: "Customers", val: dbScanResult.counts.customers },
              { label: "CMS Pages", val: dbScanResult.counts.pages },
              { label: "Stores", val: dbScanResult.counts.stores },
            ].map((stat) => (
              <div key={stat.label} className="rounded-xl bg-slate-50 border border-slate-200/80 p-2">
                <p className="text-[10px] font-bold uppercase text-slate-500">{stat.label}</p>
                <p className="text-sm font-extrabold text-[#0b2f8a]">{stat.val}</p>
              </div>
            ))}
          </div>
        )}
      </div>

      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm">
        <div>
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-[#0b2f8a]/10 text-[#0b2f8a] text-xs font-bold uppercase tracking-wider mb-2">
            <span>✨ Logo &amp; Identity Studio</span>
          </div>
          <h2 className="font-[family-name:var(--font-display)] text-2xl font-bold text-[#0b2f8a]">
            Change Store Logo &amp; Brand Identity
          </h2>
          <p className="text-xs text-[#5e6d82] mt-1">
            Customize the circular crest logo, Gujarati letter, brand colors, and company details displayed in the storefront navbar.
          </p>
        </div>

        <button
          onClick={handleSaveAll}
          disabled={saving}
          className="px-6 py-3 rounded-xl font-bold text-xs bg-[#0b2f8a] hover:bg-[#071c54] text-white shadow-md shadow-[#0b2f8a]/20 transition flex items-center justify-center gap-2 disabled:opacity-50"
        >
          {saving ? "Saving..." : "Save & Publish Logo"}
        </button>
      </div>

      {/* 1. REAL-TIME LIVE LOGO PREVIEW */}
      <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/15 shadow-sm space-y-3">
        <div className="flex items-center justify-between pb-2 border-b border-slate-100">
          <span className="text-xs font-bold text-[#0b2f8a] flex items-center gap-2">
            <span>👁️</span> Live Navbar Logo Preview (Exact Render on {getPublicStoreUrl()})
          </span>
          <span className="text-[11px] text-slate-500 font-medium">Updates in real time</span>
        </div>

        {/* Navbar Preview Replica Bar */}
        <div className="p-4 rounded-xl bg-[#fdfcfa] border border-slate-200 flex items-center justify-between">
          <div className="flex items-center gap-3">
            {/* Logo Icon */}
            {logoType === "image" && logoImageUrl ? (
              <div className="relative h-12 w-12 rounded-full overflow-hidden border border-[#dfb755]/60 shadow-md">
                <img src={logoImageUrl} alt="Logo" className="w-full h-full object-cover" />
              </div>
            ) : (
              <div
                className="relative flex h-12 w-12 items-center justify-center rounded-full p-0.5 shadow-md transition-all"
                style={{
                  background: `linear-gradient(135deg, ${crestBorderColor}, #b89130)`,
                }}
              >
                <div
                  className="flex h-full w-full items-center justify-center rounded-full text-white shadow-inner"
                  style={{ backgroundColor: crestBgColor }}
                >
                  <span
                    className="font-[family-name:var(--font-display)] text-2xl font-bold tracking-tight"
                    style={{ color: crestTextColor }}
                  >
                    {crestLetter || "વ"}
                  </span>
                </div>
              </div>
            )}

            {/* Brand Text */}
            <div className="text-left">
              <span className="block font-[family-name:var(--font-display)] text-2xl font-bold leading-none tracking-tight text-[#0b2f8a]">
                {brandName || "VARDAYINI"}
              </span>
              <span className="text-[10px] font-semibold uppercase tracking-[0.22em] text-[#b89130]">
                {brandSubtitle || "Sweet Mart · 1976"}
              </span>
            </div>
          </div>

          <div className="hidden sm:flex items-center gap-2 text-xs text-slate-400 font-medium">
            <span>Preview in header context</span>
          </div>
        </div>
      </div>

      {/* 2. LOGO CONFIGURATION CONTROLS */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Left: Logo Style & Colors */}
        <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-4">
          <h3 className="font-bold text-sm text-[#0b2f8a] flex items-center gap-2 pb-2 border-b border-slate-100">
            <span>🎨</span> Logo Type &amp; Crest Styling
          </h3>

          {/* Type Toggle: Crest Badge vs Image */}
          <div className="flex gap-2 p-1 bg-slate-100 rounded-xl">
            <button
              type="button"
              onClick={() => setLogoType("crest")}
              className={`flex-1 py-2 text-xs font-bold rounded-lg transition ${
                logoType === "crest"
                  ? "bg-white text-[#0b2f8a] shadow-sm"
                  : "text-slate-600 hover:text-[#0b2f8a]"
              }`}
            >
              👑 Royal Crest Badge (Letter)
            </button>
            <button
              type="button"
              onClick={() => setLogoType("image")}
              className={`flex-1 py-2 text-xs font-bold rounded-lg transition ${
                logoType === "image"
                  ? "bg-white text-[#0b2f8a] shadow-sm"
                  : "text-slate-600 hover:text-[#0b2f8a]"
              }`}
            >
              🖼️ Custom Image Logo
            </button>
          </div>

          {logoType === "crest" ? (
            <div className="space-y-4">
              {/* Crest Character / Letter */}
              <div>
                <label className="block text-xs font-bold text-slate-700 mb-1">
                  {'Crest Character / Initial (e.g. Gujarati "વ", "V", "શ્રી")'}
                </label>
                <div className="flex gap-2">
                  <input
                    type="text"
                    value={crestLetter}
                    onChange={(e) => setCrestLetter(e.target.value)}
                    maxLength={3}
                    placeholder="વ"
                    className="w-24 px-3.5 py-2 text-center text-lg font-bold rounded-xl border border-slate-200 outline-none focus:border-[#0b2f8a]"
                  />
                  <div className="flex items-center gap-1.5 flex-wrap">
                    {["વ", "V", "શ્રી", "ૐ", "સ"].map((char) => (
                      <button
                        key={char}
                        type="button"
                        onClick={() => setCrestLetter(char)}
                        className={`px-3 py-1.5 rounded-lg border text-xs font-bold transition ${
                          crestLetter === char
                            ? "bg-[#0b2f8a] text-white border-[#0b2f8a]"
                            : "bg-slate-50 text-slate-700 border-slate-200 hover:bg-slate-100"
                        }`}
                      >
                        {char}
                      </button>
                    ))}
                  </div>
                </div>
              </div>

              {/* Color Presets */}
              <div>
                <label className="block text-xs font-bold text-slate-700 mb-2">
                  Quick Royal Color Schemes
                </label>
                <div className="grid grid-cols-2 gap-2">
                  {CREST_COLOR_PRESETS.map((scheme) => (
                    <button
                      key={scheme.name}
                      type="button"
                      onClick={() => {
                        setCrestBgColor(scheme.bg);
                        setCrestBorderColor(scheme.border);
                        setCrestTextColor(scheme.text);
                      }}
                      className="p-2 rounded-xl border border-slate-200 hover:border-slate-300 text-left flex items-center gap-2.5 transition"
                    >
                      <span
                        className="w-5 h-5 rounded-full border shadow-sm shrink-0"
                        style={{ backgroundColor: scheme.bg, borderColor: scheme.border }}
                      />
                      <span className="text-[11px] font-semibold text-slate-800 truncate">
                        {scheme.name}
                      </span>
                    </button>
                  ))}
                </div>
              </div>

              {/* Custom Color Pickers */}
              <div className="grid grid-cols-3 gap-3 pt-2">
                <div>
                  <label className="block text-[11px] font-bold text-slate-700 mb-1">
                    Background Color
                  </label>
                  <div className="flex items-center gap-2">
                    <input
                      type="color"
                      value={crestBgColor}
                      onChange={(e) => setCrestBgColor(e.target.value)}
                      className="w-8 h-8 rounded-lg cursor-pointer border border-slate-200"
                    />
                    <input
                      type="text"
                      value={crestBgColor}
                      onChange={(e) => setCrestBgColor(e.target.value)}
                      className="w-full text-[11px] font-mono p-1 border rounded"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-[11px] font-bold text-slate-700 mb-1">
                    Border / Rim Gold
                  </label>
                  <div className="flex items-center gap-2">
                    <input
                      type="color"
                      value={crestBorderColor}
                      onChange={(e) => setCrestBorderColor(e.target.value)}
                      className="w-8 h-8 rounded-lg cursor-pointer border border-slate-200"
                    />
                    <input
                      type="text"
                      value={crestBorderColor}
                      onChange={(e) => setCrestBorderColor(e.target.value)}
                      className="w-full text-[11px] font-mono p-1 border rounded"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-[11px] font-bold text-slate-700 mb-1">
                    Letter Text Color
                  </label>
                  <div className="flex items-center gap-2">
                    <input
                      type="color"
                      value={crestTextColor}
                      onChange={(e) => setCrestTextColor(e.target.value)}
                      className="w-8 h-8 rounded-lg cursor-pointer border border-slate-200"
                    />
                    <input
                      type="text"
                      value={crestTextColor}
                      onChange={(e) => setCrestTextColor(e.target.value)}
                      className="w-full text-[11px] font-mono p-1 border rounded"
                    />
                  </div>
                </div>
              </div>
            </div>
          ) : (
            <div>
              <ImagePickerField
                label="Custom Brand Logo Image"
                value={logoImageUrl}
                onChange={(url) => setLogoImageUrl(url)}
                helperText="Upload your store logo file (.png, .jpg, .webp), choose from brand presets, or paste a URL."
                presetFilter="Logo"
              />
            </div>
          )}
        </div>

        {/* Right: Brand Text Beside Logo */}
        <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-4">
          <h3 className="font-bold text-sm text-[#0b2f8a] flex items-center gap-2 pb-2 border-b border-slate-100">
            <span>✍️</span> Brand Name &amp; Subtitle
          </h3>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              Primary Brand Name (Main Text)
            </label>
            <input
              type="text"
              value={brandName}
              onChange={(e) => setBrandName(e.target.value)}
              placeholder="VARDAYINI"
              className="w-full px-3.5 py-2 text-xs font-bold rounded-xl border border-slate-200 outline-none focus:border-[#0b2f8a]"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              Subtitle Line (Year &amp; Category)
            </label>
            <input
              type="text"
              value={brandSubtitle}
              onChange={(e) => setBrandSubtitle(e.target.value)}
              placeholder="Sweet Mart · 1976"
              className="w-full px-3.5 py-2 text-xs font-medium rounded-xl border border-slate-200 outline-none focus:border-[#0b2f8a]"
            />
          </div>

          <div className="pt-2">
            <button
              type="button"
              onClick={handleSaveAll}
              disabled={saving}
              className="w-full py-3.5 rounded-xl font-bold text-xs bg-[#dfb755] hover:bg-[#c99f3b] text-[#071c54] shadow-md transition"
            >
              {saving ? "Saving Changes..." : "Apply Logo & Brand Changes Live"}
            </button>
          </div>
        </div>
      </div>

      {/* 3. STORE CONTACT & GENERAL INFO */}
      <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-4">
        <h3 className="font-bold text-sm text-[#0b2f8a] flex items-center gap-2 pb-2 border-b border-slate-100">
          <span>📞</span> Store Contact &amp; Operating Hours
        </h3>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              Phone Number
            </label>
            <input
              type="text"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-slate-200 outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              WhatsApp Ordering
            </label>
            <input
              type="text"
              value={whatsapp}
              onChange={(e) => setWhatsapp(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-slate-200 outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              Store City / Region
            </label>
            <input
              type="text"
              value={city}
              onChange={(e) => setCity(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-slate-200 outline-none"
            />
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              Store Address
            </label>
            <input
              type="text"
              value={address}
              onChange={(e) => setAddress(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-slate-200 outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">
              Operating Hours
            </label>
            <input
              type="text"
              value={hours}
              onChange={(e) => setHours(e.target.value)}
              className="w-full px-3 py-2 text-xs rounded-xl border border-slate-200 outline-none"
            />
          </div>
        </div>

        <div className="pt-2 flex justify-end">
          <button
            type="button"
            onClick={handleSaveAll}
            disabled={saving}
            className="px-6 py-2.5 rounded-xl font-bold text-xs bg-[#0b2f8a] text-white hover:bg-[#071c54] transition shadow-sm"
          >
            {saving ? "Saving..." : "Save Store Details"}
          </button>
        </div>
      </div>
    </div>
  );
}
