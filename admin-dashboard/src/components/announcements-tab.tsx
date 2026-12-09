"use client";

import { useEffect, useState } from "react";
import { CustomerNotificationItem, UiConfig, api } from "@/lib/api";
import { toast } from "@/lib/toast";

interface AnnouncementsTabProps {
  config: UiConfig | null;
  onRefresh: () => void;
}

export function AnnouncementsTab({ config, onRefresh }: AnnouncementsTabProps) {
  const [enabled, setEnabled] = useState(config?.announcement?.enabled ?? true);
  const [badge, setBadge] = useState(config?.announcement?.badge ?? "DIWALI PRE-ORDERS OPEN");
  const [text, setText] = useState(
    config?.announcement?.text ??
      "Get 15% off pure ghee festive gift boxes with code FESTIVE15 • Same-day dispatch across Gujarat"
  );
  const [linkText, setLinkText] = useState(config?.announcement?.linkText ?? "Order Hampers →");
  const [linkUrl, setLinkUrl] = useState(config?.announcement?.linkUrl ?? "/shop?category=hampers");

  // Promo coupon
  const [couponCode, setCouponCode] = useState(config?.promotions?.couponCode ?? "FESTIVE15");
  const [discountPercent, setDiscountPercent] = useState(config?.promotions?.discountPercent ?? 15);
  const [promoDesc, setPromoDesc] = useState(
    config?.promotions?.description ?? "Flat 15% discount on all orders above ₹999"
  );
  const [promoActive, setPromoActive] = useState(config?.promotions?.isActive ?? true);

  const [saving, setSaving] = useState(false);

  // Customer push/inbox notification broadcast
  const [notifTitle, setNotifTitle] = useState("");
  const [notifMessage, setNotifMessage] = useState("");
  const [notifType, setNotifType] = useState<"promo" | "offer" | "system">("promo");
  const [sendingNotif, setSendingNotif] = useState(false);
  const [customerNotifs, setCustomerNotifs] = useState<CustomerNotificationItem[]>([]);

  async function loadCustomerNotifs() {
    try {
      const res = await api.getCustomerNotifications();
      setCustomerNotifs(res.notifications || []);
    } catch {}
  }

  useEffect(() => {
    loadCustomerNotifs();
  }, []);

  async function handleSendBroadcast(e: React.FormEvent) {
    e.preventDefault();
    if (!notifTitle.trim() || !notifMessage.trim()) {
      toast.error("Please enter both notification title and message.");
      return;
    }
    setSendingNotif(true);
    try {
      await api.sendCustomerNotification({
        title: notifTitle.trim(),
        message: notifMessage.trim(),
        type: notifType,
      });
      toast.success("Broadcast notification published to Android & Website customers!");
      setNotifTitle("");
      setNotifMessage("");
      loadCustomerNotifs();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Failed to publish notification.");
    } finally {
      setSendingNotif(false);
    }
  }

  async function handleDeleteBroadcast(id: number) {
    try {
      await api.deleteCustomerNotification(id);
      setCustomerNotifs((prev) => prev.filter((n) => n.id !== id));
      toast.success("Notification removed.");
    } catch {
      toast.error("Failed to remove notification.");
    }
  }

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    try {
      await api.updateUiConfig({
        announcement: {
          enabled,
          badge,
          text,
          linkText,
          linkUrl,
        },
        promotions: {
          couponCode,
          discountPercent: Number(discountPercent),
          description: promoDesc,
          isActive: promoActive,
        },
      });
      toast.success("Banners & announcements updated successfully!");
      onRefresh();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Failed to update announcement on storefront.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6 max-w-4xl">
      <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm">
        <h2 className="font-[family-name:var(--font-display)] text-2xl font-bold text-[#0b2f8a] flex items-center gap-2">
          <span>📢 Banners & Announcements Manager</span>
        </h2>
        <p className="text-xs text-[#5e6d82] mt-1">
          Configure the top alert banner and promotional discounts that customers see across all pages on your store.
        </p>
      </div>

      {/* Live Preview of the Banner */}
      <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-3">
        <h3 className="text-xs font-bold uppercase tracking-wider text-[#b89130]">
          Live Top Banner Preview (Customer View)
        </h3>
        <div className="rounded-xl overflow-hidden shadow-sm border border-[#0b2f8a]/10">
          <div className="bg-[#0b2f8a] text-white px-4 py-2.5 text-xs flex flex-wrap items-center justify-between gap-2">
            <span className="hidden sm:inline text-white/80 font-medium">
              Kalol · Since 1986 · 100% Shuddh Desi Ghee
            </span>
            <span className="mx-auto sm:mx-0 font-medium text-[#dfb755] flex items-center gap-2 text-center">
              {badge && (
                <span className="px-2 py-0.5 rounded text-[10px] font-bold bg-[#dfb755] text-[#071c54] uppercase">
                  {badge}
                </span>
              )}
              <span>{text}</span>
            </span>
            <span className="hidden md:inline text-white/80 font-mono text-[11px]">
              Call: +91 98250 19760
            </span>
          </div>
        </div>
        {!enabled && (
          <p className="text-xs text-rose-600 font-medium">
            ⚠️ Note: The banner is currently DISABLED and hidden from customers.
          </p>
        )}
      </div>

      {/* Edit Form */}
      <form onSubmit={handleSave} className="space-y-6">
        {/* Top Announcement Bar */}
        <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-5">
          <div className="flex items-center justify-between pb-3 border-b border-[#0b2f8a]/10">
            <div>
              <h3 className="text-base font-bold text-[#0b2f8a]">Top Announcement Bar</h3>
              <p className="text-xs text-[#5e6d82]">Controls the marquee notice at the very top of header</p>
            </div>
            <div className="flex items-center gap-2">
              <span className="text-xs font-semibold text-[#182230]">{enabled ? "Enabled" : "Disabled"}</span>
              <button
                type="button"
                onClick={() => setEnabled(!enabled)}
                className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors ${
                  enabled ? "bg-[#0b2f8a]" : "bg-slate-300"
                }`}
              >
                <span
                  className={`inline-block h-4 w-4 transform rounded-full bg-white transition-transform ${
                    enabled ? "translate-x-6" : "translate-x-1"
                  }`}
                />
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-[#182230] mb-1.5">
                Badge Tag (e.g. DIWALI SPECIAL, FRESH BATCH)
              </label>
              <input
                type="text"
                value={badge}
                onChange={(e) => setBadge(e.target.value)}
                placeholder="DIWALI SPECIAL"
                className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none font-bold"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-[#182230] mb-1.5">
                Call to Action Button / Link Text
              </label>
              <input
                type="text"
                value={linkText}
                onChange={(e) => setLinkText(e.target.value)}
                placeholder="Order Hampers →"
                className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none"
              />
            </div>

            <div className="md:col-span-2">
              <label className="block text-xs font-semibold text-[#182230] mb-1.5">
                Main Announcement Message
              </label>
              <textarea
                rows={2}
                value={text}
                onChange={(e) => setText(e.target.value)}
                placeholder="Enter message for customers..."
                className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none"
              />
            </div>
          </div>
        </div>

        {/* Promotional Coupon & Discount */}
        <div className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-5">
          <div className="flex items-center justify-between pb-3 border-b border-[#0b2f8a]/10">
            <div>
              <h3 className="text-base font-bold text-[#0b2f8a]">Promotional Coupon & Discount</h3>
              <p className="text-xs text-[#5e6d82]">Coupon code automatically eligible at checkout</p>
            </div>
            <div className="flex items-center gap-2">
              <span className="text-xs font-semibold text-[#182230]">{promoActive ? "Active" : "Paused"}</span>
              <button
                type="button"
                onClick={() => setPromoActive(!promoActive)}
                className={`relative inline-flex h-6 w-11 items-center rounded-full transition-colors ${
                  promoActive ? "bg-[#0b2f8a]" : "bg-slate-300"
                }`}
              >
                <span
                  className={`inline-block h-4 w-4 transform rounded-full bg-white transition-transform ${
                    promoActive ? "translate-x-6" : "translate-x-1"
                  }`}
                />
              </button>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-[#182230] mb-1.5">
                Coupon Code
              </label>
              <input
                type="text"
                value={couponCode}
                onChange={(e) => setCouponCode(e.target.value.toUpperCase())}
                placeholder="FESTIVE15"
                className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#0b2f8a] font-mono font-bold tracking-wider focus:border-[#0b2f8a] outline-none uppercase"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-[#182230] mb-1.5">
                Discount Percentage (%)
              </label>
              <input
                type="number"
                min={1}
                max={90}
                value={discountPercent}
                onChange={(e) => setDiscountPercent(Number(e.target.value))}
                className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] font-mono focus:border-[#0b2f8a] outline-none"
              />
            </div>

            <div className="md:col-span-2">
              <label className="block text-xs font-semibold text-[#182230] mb-1.5">
                Offer Terms / Description
              </label>
              <input
                type="text"
                value={promoDesc}
                onChange={(e) => setPromoDesc(e.target.value)}
                placeholder="e.g. Flat 15% discount on all orders above ₹999"
                className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none"
              />
            </div>
          </div>
        </div>

        <div className="flex justify-end">
          <button
            type="submit"
            disabled={saving}
            className="px-8 py-3 rounded-xl font-bold text-xs btn-primary shadow-md hover:shadow-lg transition"
          >
            {saving ? "Saving Changes..." : "Save Announcement Settings"}
          </button>
        </div>
      </form>

      {/* Customer App & Website Notification Broadcast */}
      <form onSubmit={handleSendBroadcast} className="p-6 rounded-2xl bg-white border border-[#0b2f8a]/10 shadow-sm space-y-5">
        <div className="pb-3 border-b border-[#0b2f8a]/10">
          <h3 className="text-base font-bold text-[#0b2f8a]">🔔 Broadcast Notification to Customers</h3>
          <p className="text-xs text-[#5e6d82]">
            Send instant offer alerts, fresh batch announcements, or festival notices directly to the Android app & website inbox.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div className="md:col-span-2">
            <label className="block text-xs font-semibold text-[#182230] mb-1.5">Notification Title</label>
            <input
              type="text"
              value={notifTitle}
              onChange={(e) => setNotifTitle(e.target.value)}
              placeholder="Fresh Kesar Malai Penda Batch Out Now!"
              className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-[#182230] mb-1.5">Category</label>
            <select
              value={notifType}
              onChange={(e) => setNotifType(e.target.value as any)}
              className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none"
            >
              <option value="promo">Festive Promo</option>
              <option value="offer">Special Discount</option>
              <option value="system">Store Update</option>
            </select>
          </div>
          <div className="md:col-span-3">
            <label className="block text-xs font-semibold text-[#182230] mb-1.5">Message Body</label>
            <textarea
              rows={2}
              value={notifMessage}
              onChange={(e) => setNotifMessage(e.target.value)}
              placeholder="Enjoy 15% OFF on pure desi ghee hampers today with code FESTIVE15."
              className="w-full text-xs rounded-xl bg-white border border-[#0b2f8a]/15 p-3 text-[#182230] focus:border-[#0b2f8a] outline-none"
            />
          </div>
        </div>

        <div className="flex justify-end">
          <button
            type="submit"
            disabled={sendingNotif}
            className="px-6 py-2.5 rounded-xl font-bold text-xs bg-[#0b2f8a] text-white hover:bg-[#071c54] transition"
          >
            {sendingNotif ? "Publishing..." : "Send Notification to Customers"}
          </button>
        </div>

        {customerNotifs.length > 0 && (
          <div className="pt-4 border-t border-slate-100 space-y-2">
            <h4 className="text-xs font-bold text-slate-600 uppercase tracking-wider">Recent Sent Notifications</h4>
            <div className="divide-y divide-slate-100 max-h-56 overflow-y-auto">
              {customerNotifs.slice(0, 10).map((n) => (
                <div key={n.id} className="py-2.5 flex items-start justify-between gap-3">
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-xs font-bold text-[#0b2f8a]">{n.title}</span>
                      <span className="text-[10px] px-2 py-0.5 rounded-full bg-slate-100 text-slate-600">
                        {n.isBroadcast ? "Broadcast" : `Order ${n.orderNumber || ""}`}
                      </span>
                    </div>
                    <p className="text-xs text-slate-600 mt-0.5">{n.message}</p>
                  </div>
                  <button
                    type="button"
                    onClick={() => handleDeleteBroadcast(n.id)}
                    className="text-xs text-rose-600 hover:underline shrink-0"
                  >
                    Delete
                  </button>
                </div>
              ))}
            </div>
          </div>
        )}
      </form>
    </div>
  );
}
