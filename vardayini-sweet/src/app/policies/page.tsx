"use client";

import { useSearchParams } from "next/navigation";
import { useState, useEffect, Suspense } from "react";
import Link from "next/link";

const POLICIES = {
  terms: {
    title: "Terms & Conditions",
    badge: "Customer Agreement",
    content: [
      {
        heading: "1. Authentic Heritage Guarantee",
        text: "All sweets and savouries from Vardayini Sweet Mart are prepared using 100% Shuddh Desi Ghee and traditional recipes dating back to 1976. Products are freshly made and inspected for premium purity before dispatch.",
      },
      {
        heading: "2. Orders & Order Acceptance",
        text: "Orders placed on our website or WhatsApp are subject to acceptance and stock availability. Same-day morning dispatch applies to orders placed before 1:00 PM across Gujarat.",
      },
      {
        heading: "3. Pricing, Coupons & Delivery",
        text: "All prices quoted are in Indian Rupees (INR) and are inclusive of applicable GST. Free delivery is automatically applied on orders above ₹799. Customers can use promotional code FESTIVE15 for 15% off orders above ₹999.",
      },
    ],
  },
  shipping: {
    title: "Shipping & Delivery",
    badge: "Delivery Information",
    content: [
      {
        heading: "1. Free Delivery Threshold",
        text: "We offer Free Delivery across Gujarat on all orders above ₹799. Orders below ₹799 incur a standard delivery charge of ₹49.",
      },
      {
        heading: "2. Same-Day Dispatch",
        text: "Orders placed before 1:00 PM are dispatched the same morning directly from our Kalol counter to guarantee optimal freshness.",
      },
      {
        heading: "3. Freshness Guarantee",
        text: "All mithai and farsan are hermetically packed in food-grade, tamper-proof boxes ensuring pure shuddh desi ghee taste and crisp texture.",
      },
    ],
  },
  privacy: {
    title: "Privacy Policy",
    badge: "Data Protection",
    content: [
      {
        heading: "1. Information We Collect",
        text: "We collect only essential details required to deliver your fresh mithai orders: your name, contact phone number, delivery address, and order preferences.",
      },
      {
        heading: "2. No Third-Party Data Sharing",
        text: "Your personal data is never sold, leased, or distributed to any third party. It is used strictly for order fulfillment, dispatch updates, and customer support.",
      },
      {
        heading: "3. Secure Payments",
        text: "All payment transactions through UPI or Cash on Delivery are encrypted and securely verified.",
      },
    ],
  },
  cancellation: {
    title: "Cancellation Policy",
    badge: "Order Changes & Cancellations",
    content: [
      {
        heading: "1. Cancellation Window & Online 1-Click Cancel",
        text: "You can easily cancel an order directly from your order tracking page or by messaging our WhatsApp support desk (+91 88661 69447) while the order is in 'Confirmed' or 'Preparing' status before the box is sealed and dispatched.",
      },
      {
        heading: "2. Fresh Perishable Sweets & FSSAI Standards",
        text: "All our mithai and farsan are prepared fresh daily using 100% Shuddh Desi Ghee and pure dairy ingredients without chemical preservatives. In compliance with FSSAI food safety regulations, cancellations cannot be accepted once the parcel has been dispatched with our delivery fleet or collected from our store counter.",
      },
      {
        heading: "3. Store Pickup (Click & Collect) Cancellations",
        text: "For in-store pickup orders from our Kalol flagship branch, orders can be cancelled anytime before the counter packaging is completed and handed to the customer.",
      },
      {
        heading: "4. Automated Kitchen & Inventory Restock",
        text: "Upon confirming cancellation, our Kalol kitchen desk receives an automated high-priority alert to immediately halt preparation, and all items are promptly restocked into available inventory.",
      },
    ],
  },
  returns: {
    title: "Returns Policy",
    badge: "Fresh Food Guidelines",
    content: [
      {
        heading: "1. Perishable Food Items Policy",
        text: "In accordance with FSSAI regulations, perishable food items (fresh traditional mithai, mawa sweets, Bengali chhena, live farsan) cannot be returned once delivered and opened.",
      },
      {
        heading: "2. Transit Damage & Tamper Seal Guarantee",
        text: "If your parcel arrives damaged, wet, or with a broken tamper-evident ghee seal, photograph the box and notify us within 1 hour of delivery on WhatsApp (+91 88661 69447) for an immediate free fresh replacement or store credit voucher. After 1 hour of delivery, products cannot be returned or exchanged.",
      },
    ],
  },
  refund: {
    title: "Refund Policy",
    badge: "Customer Assurance",
    content: [
      {
        heading: "1. 100% Refund on Eligible Cancellations",
        text: "Prepaid orders cancelled before dispatch receive a full 100% refund. Cash on Delivery (COD) orders require ₹0 payment and incur zero cancellation penalties.",
      },
      {
        heading: "2. Processing Timeline",
        text: "Prepaid UPI, Credit/Debit Card, or Netbanking refunds are credited directly back to the original source bank/wallet within 2 to 4 business days.",
      },
      {
        heading: "3. Escalations & Support",
        text: "For any billing or refund assistance, our Kalol store team is reachable via WhatsApp at +91 88661 69447 or by visiting our counter at 6A, Navjivan Shopping Center, Kalol, Gujarat.",
      },
    ],
  },
};

type PolicyKey = keyof typeof POLICIES;
const VALID_TABS = Object.keys(POLICIES) as PolicyKey[];

interface DbCmsPage {
  id: number;
  title: string;
  slug: string;
  content: string;
  metaTitle?: string;
  metaDescription?: string;
  updatedAt?: string;
}

const POLICY_SLUG_MAP: Record<PolicyKey, string[]> = {
  terms: ["terms"],
  shipping: ["shipping-policy", "shipping"],
  privacy: ["privacy-policy", "privacy"],
  cancellation: ["cancellation-policy", "cancellation"],
  returns: ["returns-policy", "return-policy", "returns"],
  refund: ["refund-policy", "refund"],
};
const BUILTIN_POLICY_SLUGS = new Set(Object.values(POLICY_SLUG_MAP).flat());

function PoliciesContent() {
  const searchParams = useSearchParams();
  const tabParam = searchParams.get("tab") as string | null;
  const initialKey = tabParam || "terms";
  const [activeKey, setActiveKey] = useState<string>(initialKey);
  const [dbPages, setDbPages] = useState<DbCmsPage[]>([]);

  useEffect(() => {
    if (tabParam) setActiveKey(tabParam);
  }, [tabParam]);

  useEffect(() => {
    fetch("/api/pages")
      .then((res) => (res.ok ? res.json() : null))
      .then((data) => {
        if (data && Array.isArray(data.pages)) {
          setDbPages(data.pages);
        }
      })
      .catch(() => { });
  }, []);

  // Check if current tab matches an admin-managed database CMS page
  const keyLower = activeKey.toLowerCase();
  const mappedSlugs = POLICY_SLUG_MAP[keyLower as PolicyKey] || [keyLower];
  const matchedDbPage = dbPages.find((p) => mappedSlugs.includes(p.slug.toLowerCase()));

  const fallbackPolicy = POLICIES[activeKey as PolicyKey] || POLICIES.terms;

  return (
    <div className="mx-auto max-w-5xl px-4 py-12 sm:px-6 lg:px-8">
      {/* Header */}
      <div className="text-center space-y-3 pb-8">
        <Link
          href="/"
          className="inline-flex items-center gap-1.5 text-xs text-[#0b2f8a] font-semibold hover:underline"
        >
          ← Back to Vardayini Sweets
        </Link>
        <h1 className="font-[family-name:var(--font-display)] text-4xl sm:text-5xl font-bold text-[#182230]">
          Store Policies & Guarantees
        </h1>
        <p className="text-sm text-[#5e6d82] max-w-xl mx-auto">
          Committed to 100% Shuddh Desi Ghee purity, transparent policies, and customer satisfaction since 1976.
        </p>
      </div>

      {/* Policy Selector Tabs */}
      <div className="flex flex-wrap items-center justify-center gap-2 pb-8 border-b border-[#0b2f8a]/10">
        {VALID_TABS.map((key) => {
          const isSelected = activeKey === key;
          return (
            <button
              key={key}
              onClick={() => setActiveKey(key)}
              className={`px-4 py-2 rounded-full text-xs font-semibold transition cursor-pointer ${isSelected
                ? "bg-[#0b2f8a] text-white shadow"
                : "bg-white text-[#182230] border border-[#0b2f8a]/15 hover:bg-slate-50"
                }`}
            >
              {POLICIES[key].title}
            </button>
          );
        })}

        {/* Dynamic Admin-Created Custom Pages */}
        {dbPages
          .filter((p) => !BUILTIN_POLICY_SLUGS.has(p.slug.toLowerCase()))
          .map((p) => {
            const isSelected = activeKey === p.slug;
            return (
              <button
                key={p.id}
                onClick={() => setActiveKey(p.slug)}
                className={`px-4 py-2 rounded-full text-xs font-semibold transition cursor-pointer ${isSelected
                  ? "bg-[#b45309] text-white shadow"
                  : "bg-amber-50 text-amber-900 border border-amber-200 hover:bg-amber-100"
                  }`}
              >
                {p.title}
              </button>
            );
          })}
      </div>

      {/* Policy Content Body */}
      <div className="mt-8 rounded-3xl bg-white border border-[#0b2f8a]/10 p-6 sm:p-10 shadow-sm space-y-6">
        {matchedDbPage ? (
          <div>
            <div className="flex items-center gap-3 border-b border-slate-100 pb-4 mb-6">
              <span className="px-3 py-1 rounded-full text-xs font-bold uppercase tracking-wider bg-[#dfb755]/20 text-[#b89130]">
                Official Store Policy
              </span>
              <h2 className="text-2xl font-bold font-[family-name:var(--font-display)] text-[#0b2f8a]">
                {matchedDbPage.title}
              </h2>
            </div>
            <div
              className="prose prose-sm sm:prose-base max-w-none text-slate-700 leading-relaxed space-y-4"
              dangerouslySetInnerHTML={{ __html: matchedDbPage.content }}
            />
          </div>
        ) : (
          <div>
            <div className="flex items-center gap-3">
              <span className="px-3 py-1 rounded-full text-xs font-bold uppercase tracking-wider bg-[#dfb755]/20 text-[#b89130]">
                {fallbackPolicy.badge}
              </span>
              <h2 className="text-2xl font-bold font-[family-name:var(--font-display)] text-[#0b2f8a]">
                {fallbackPolicy.title}
              </h2>
            </div>

            <div className="space-y-6 pt-4">
              {fallbackPolicy.content.map((sec, i) => (
                <div key={i} className="space-y-1.5 pb-4 border-b border-slate-100 last:border-b-0">
                  <h3 className="font-semibold text-[#182230] text-sm">{sec.heading}</h3>
                  <p className="text-xs sm:text-sm text-[#5e6d82] leading-relaxed">{sec.text}</p>
                </div>
              ))}
            </div>
          </div>
        )}

        <div className="pt-4 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 p-4 rounded-2xl bg-[#fbf3db]/60 border border-[#dfb755]/30">
          <div>
            <p className="text-xs font-bold text-[#b89130]">Need help with an existing order?</p>
            <p className="text-xs text-[#5e6d82]">Our Kalol flagship counter (Navjivan Shopping Center) is open daily 8:00 AM – 8:30 PM</p>
          </div>
          <Link
            href="/stores"
            className="rounded-full bg-[#0b2f8a] text-white px-4 py-2 text-xs font-bold hover:bg-[#071c54] transition shrink-0"
          >
            Find Our Stores →
          </Link>
        </div>
      </div>
    </div>
  );
}

export default function PoliciesPage() {
  return (
    <Suspense fallback={<div className="p-12 text-center text-xs text-slate-400">Loading policy details...</div>}>
      <PoliciesContent />
    </Suspense>
  );
}
