"use client";

import { useEffect, useState, useTransition } from "react";

interface PaymentItem {
  id: number;
  orderId: number;
  orderNumber: string;
  userId: number | null;
  customerName: string;
  customerPhone: string;
  customerEmail: string;
  paymentMethod: string;
  paymentMethodLabel: string;
  paymentStatus: "Pending" | "Processing" | "Success" | "Failed" | "Cancelled" | "Refunded";
  transactionId: string;
  amount: number;
  refundAmount?: number;
  refundReason?: string;
  paymentDate: string;
  createdAt: string;
}

interface PaymentMetrics {
  totalRevenue: number;
  totalTransactions: number;
  successfulCount: number;
  pendingCount: number;
  failedCount: number;
  refundedCount: number;
  refundedAmount: number;
}

export function PaymentsTab() {
  const [payments, setPayments] = useState<PaymentItem[]>([]);
  const [metrics, setMetrics] = useState<PaymentMetrics>({
    totalRevenue: 0,
    totalTransactions: 0,
    successfulCount: 0,
    pendingCount: 0,
    failedCount: 0,
    refundedCount: 0,
    refundedAmount: 0,
  });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [methodFilter, setMethodFilter] = useState("all");
  const [startDate, setStartDate] = useState("");
  const [endDate, setEndDate] = useState("");

  // Modal / Detail state
  const [selectedPayment, setSelectedPayment] = useState<PaymentItem | null>(null);
  const [showRefundModal, setShowRefundModal] = useState(false);
  const [refundPaymentTarget, setRefundPaymentTarget] = useState<PaymentItem | null>(null);
  const [refundAmount, setRefundAmount] = useState("");
  const [refundReason, setRefundReason] = useState("");
  const [refunding, setRefunding] = useState(false);
  const [refundSuccessMsg, setRefundSuccessMsg] = useState("");
  const [isPending, startTransition] = useTransition();

  async function fetchPayments() {
    setLoading(true);
    setError("");
    try {
      const params = new URLSearchParams();
      if (search.trim()) params.set("search", search.trim());
      if (statusFilter !== "all") params.set("status", statusFilter);
      if (methodFilter !== "all") params.set("method", methodFilter);
      if (startDate) params.set("startDate", startDate);
      if (endDate) params.set("endDate", endDate);

      const res = await fetch(`/api/admin/payments?${params.toString()}`);
      if (!res.ok) {
        throw new Error(`Failed to load payments (HTTP ${res.status})`);
      }
      const data = await res.json();
      if (data.success) {
        setPayments(data.payments || []);
        if (data.metrics) {
          const m = data.metrics;
          setMetrics({
            totalRevenue: Number(m.totalRevenue ?? 0),
            totalTransactions: Number(m.totalTransactions ?? 0),
            successfulCount: Number(m.successfulCount ?? m.successCount ?? 0),
            pendingCount: Number(m.pendingCount ?? 0),
            failedCount: Number(m.failedCount ?? 0),
            refundedCount: Number(m.refundedCount ?? 0),
            refundedAmount: Number(m.refundedAmount ?? m.totalRefundedAmount ?? 0),
          });
        }
      } else {
        throw new Error(data.error || "Could not retrieve payments.");
      }
    } catch (err: any) {
      setError(err?.message || "Failed to fetch payment records.");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchPayments();
  }, [statusFilter, methodFilter, startDate, endDate]);

  function handleSearchSubmit(e: React.FormEvent) {
    e.preventDefault();
    fetchPayments();
  }

  function handleExportCsv() {
    const params = new URLSearchParams();
    if (search.trim()) params.set("search", search.trim());
    if (statusFilter !== "all") params.set("status", statusFilter);
    if (methodFilter !== "all") params.set("method", methodFilter);
    if (startDate) params.set("startDate", startDate);
    if (endDate) params.set("endDate", endDate);
    params.set("format", "csv");
    window.open(`/api/admin/payments?${params.toString()}`, "_blank");
  }

  async function handleProcessRefund() {
    if (!refundPaymentTarget) return;
    setRefunding(true);
    setError("");
    setRefundSuccessMsg("");

    try {
      const res = await fetch("/api/store/payments/refund", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          paymentId: refundPaymentTarget.id,
          amount: refundAmount ? parseFloat(refundAmount) : refundPaymentTarget.amount,
          reason: refundReason.trim() || "Admin initiated refund",
        }),
      });

      const data = await res.json();
      if (!res.ok || !data.success) {
        throw new Error(data.error || "Refund processing failed.");
      }

      setRefundSuccessMsg(`Refund of ₹${data.refund.refundAmount} issued successfully.`);
      setShowRefundModal(false);
      setRefundPaymentTarget(null);
      setRefundAmount("");
      setRefundReason("");
      fetchPayments();
    } catch (err: any) {
      setError(err?.message || "Failed to process refund.");
    } finally {
      setRefunding(false);
    }
  }

  function getStatusBadge(status: string) {
    switch (status) {
      case "Success":
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-emerald-100 text-emerald-800">Success</span>;
      case "Pending":
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-amber-100 text-amber-800">Pending</span>;
      case "Processing":
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-blue-100 text-blue-800">Processing</span>;
      case "Failed":
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-rose-100 text-rose-800">Failed</span>;
      case "Cancelled":
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-slate-100 text-slate-800">Cancelled</span>;
      case "Refunded":
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-purple-100 text-purple-800">Refunded</span>;
      default:
        return <span className="px-2.5 py-1 text-xs font-bold rounded-full bg-slate-100 text-slate-700">{status}</span>;
    }
  }

  function getMethodIcon(method: string) {
    switch (method.toLowerCase()) {
      case "cod":
        return "💵";
      case "upi":
        return "📱";
      case "gpay":
        return "🟢";
      case "phonepe":
        return "🟣";
      case "paytm":
        return "🔵";
      case "debit_card":
      case "credit_card":
        return "💳";
      case "net_banking":
        return "🏦";
      default:
        return "💰";
    }
  }

  return (
    <div className="space-y-6">
      {/* Tab Header & Action Bar */}
      <div className="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4 bg-white p-6 rounded-2xl border border-slate-200/80 shadow-xs">
        <div>
          <h2 className="text-xl font-bold text-slate-900 flex items-center gap-2">
            <span>💳</span> Payment Management System
          </h2>
          <p className="text-sm text-slate-500 mt-1">
            Real-time multi-channel payment reconciliation, audit trails & refund processing.
          </p>
        </div>
        <div className="flex items-center gap-2.5">
          <button
            onClick={fetchPayments}
            className="px-3.5 py-2 text-xs font-semibold text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-xl transition flex items-center gap-1.5"
          >
            <span>🔄</span> Refresh
          </button>
          <button
            onClick={handleExportCsv}
            className="px-4 py-2 text-xs font-bold text-white bg-[#071c54] hover:bg-[#071c54]/90 rounded-xl transition flex items-center gap-1.5 shadow-xs"
          >
            <span>📥</span> Export CSV Report
          </button>
        </div>
      </div>

      {refundSuccessMsg && (
        <div className="p-4 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm font-semibold flex items-center justify-between">
          <span>✅ {refundSuccessMsg}</span>
          <button onClick={() => setRefundSuccessMsg("")} className="text-xs underline text-emerald-700">Dismiss</button>
        </div>
      )}

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm font-semibold flex items-center justify-between">
          <span>⚠️ {error}</span>
          <button onClick={() => setError("")} className="text-xs underline text-rose-700">Dismiss</button>
        </div>
      )}

      {/* Metrics Row */}
      <div className="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-4">
        <div className="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-xs">
          <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Gross Settled</div>
          <div className="text-xl font-extrabold text-[#071c54] mt-1">₹{(metrics.totalRevenue ?? 0).toLocaleString("en-IN", { minimumFractionDigits: 2 })}</div>
          <div className="text-[11px] text-emerald-600 font-semibold mt-1">● {metrics.successfulCount ?? 0} Successful</div>
        </div>

        <div className="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-xs">
          <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Total Orders</div>
          <div className="text-xl font-extrabold text-slate-800 mt-1">{metrics.totalTransactions ?? 0}</div>
          <div className="text-[11px] text-slate-500 font-semibold mt-1">Transactions logged</div>
        </div>

        <div className="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-xs">
          <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Successful</div>
          <div className="text-xl font-extrabold text-emerald-700 mt-1">{metrics.successfulCount ?? 0}</div>
          <div className="text-[11px] text-emerald-600 font-semibold mt-1">Settled / Verified</div>
        </div>

        <div className="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-xs">
          <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Pending / COD</div>
          <div className="text-xl font-extrabold text-amber-700 mt-1">{metrics.pendingCount ?? 0}</div>
          <div className="text-[11px] text-amber-600 font-semibold mt-1">Awaiting settlement</div>
        </div>

        <div className="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-xs">
          <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Failed / Cancelled</div>
          <div className="text-xl font-extrabold text-rose-700 mt-1">{metrics.failedCount ?? 0}</div>
          <div className="text-[11px] text-rose-600 font-semibold mt-1">Declined attempts</div>
        </div>

        <div className="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-xs">
          <div className="text-xs font-semibold text-slate-500 uppercase tracking-wider">Refunded</div>
          <div className="text-xl font-extrabold text-purple-700 mt-1">₹{(metrics.refundedAmount ?? 0).toLocaleString("en-IN", { minimumFractionDigits: 2 })}</div>
          <div className="text-[11px] text-purple-600 font-semibold mt-1">● {metrics.refundedCount ?? 0} Claims refunded</div>
        </div>
      </div>

      {/* Filter and Search Bar */}
      <div className="bg-white p-5 rounded-2xl border border-slate-200/80 shadow-xs space-y-4">
        <form onSubmit={handleSearchSubmit} className="grid grid-cols-1 md:grid-cols-12 gap-3">
          <div className="md:col-span-4 relative">
            <input
              type="text"
              placeholder="Search by Payment ID, Order #, Name, Txn Ref..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              className="w-full pl-9 pr-4 py-2.5 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white focus:outline-none focus:ring-2 focus:ring-[#071c54]/20"
            />
            <span className="absolute left-3 top-2.5 text-slate-400 text-xs">🔍</span>
          </div>

          <div className="md:col-span-2">
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="w-full py-2.5 px-3 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white focus:outline-none focus:ring-2 focus:ring-[#071c54]/20"
            >
              <option value="all">All Statuses</option>
              <option value="Success">Success (Paid)</option>
              <option value="Pending">Pending (COD/Open)</option>
              <option value="Processing">Processing</option>
              <option value="Failed">Failed</option>
              <option value="Cancelled">Cancelled</option>
              <option value="Refunded">Refunded</option>
            </select>
          </div>

          <div className="md:col-span-2">
            <select
              value={methodFilter}
              onChange={(e) => setMethodFilter(e.target.value)}
              className="w-full py-2.5 px-3 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white focus:outline-none focus:ring-2 focus:ring-[#071c54]/20"
            >
              <option value="all">All Methods</option>
              <option value="cod">Cash on Delivery (COD)</option>
              <option value="upi">UPI (Generic / QR)</option>
              <option value="gpay">Google Pay</option>
              <option value="phonepe">PhonePe</option>
              <option value="paytm">Paytm</option>
              <option value="debit_card">Debit Card</option>
              <option value="credit_card">Credit Card</option>
              <option value="net_banking">Net Banking</option>
            </select>
          </div>

          <div className="md:col-span-3 flex items-center gap-2">
            <input
              type="date"
              value={startDate}
              onChange={(e) => setStartDate(e.target.value)}
              className="w-full py-2 px-2 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white"
            />
            <span className="text-slate-400 text-xs">to</span>
            <input
              type="date"
              value={endDate}
              onChange={(e) => setEndDate(e.target.value)}
              className="w-full py-2 px-2 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white"
            />
          </div>

          <div className="md:col-span-1">
            <button
              type="submit"
              className="w-full h-full py-2 text-xs font-bold text-white bg-[#071c54] rounded-xl hover:bg-[#071c54]/90 transition"
            >
              Filter
            </button>
          </div>
        </form>
      </div>

      {/* Transactions Table */}
      <div className="bg-white rounded-2xl border border-slate-200/80 shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs text-slate-700">
            <thead className="bg-slate-50/75 border-b border-slate-200 text-slate-600 font-bold uppercase tracking-wider text-[11px]">
              <tr>
                <th className="py-3.5 px-4">Payment ID</th>
                <th className="py-3.5 px-4">Order #</th>
                <th className="py-3.5 px-4">Customer</th>
                <th className="py-3.5 px-4">Method</th>
                <th className="py-3.5 px-4">Transaction Ref</th>
                <th className="py-3.5 px-4">Amount</th>
                <th className="py-3.5 px-4">Status</th>
                <th className="py-3.5 px-4">Date</th>
                <th className="py-3.5 px-4 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {loading ? (
                <tr>
                  <td colSpan={9} className="py-12 text-center text-slate-400">
                    <div className="inline-block animate-spin text-xl mb-2">🔄</div>
                    <p>Loading payment transactions...</p>
                  </td>
                </tr>
              ) : payments.length === 0 ? (
                <tr>
                  <td colSpan={9} className="py-12 text-center text-slate-400">
                    <p className="text-sm font-semibold text-slate-600">No payment records found.</p>
                    <p className="text-xs text-slate-400 mt-1">Try adjusting your search criteria or date filters.</p>
                  </td>
                </tr>
              ) : (
                payments.map((p) => (
                  <tr key={p.id} className="hover:bg-slate-50/60 transition">
                    <td className="py-3.5 px-4 font-mono font-bold text-slate-800">#{p.id}</td>
                    <td className="py-3.5 px-4 font-semibold text-[#071c54]">{p.orderNumber || `Order #${p.orderId}`}</td>
                    <td className="py-3.5 px-4">
                      <div className="font-semibold text-slate-900">{p.customerName || "Valued Patron"}</div>
                      <div className="text-[11px] text-slate-400">{p.customerPhone || "—"}</div>
                    </td>
                    <td className="py-3.5 px-4">
                      <span className="flex items-center gap-1.5 font-medium">
                        <span>{getMethodIcon(p.paymentMethod)}</span>
                        <span>{p.paymentMethodLabel || p.paymentMethod.toUpperCase()}</span>
                      </span>
                    </td>
                    <td className="py-3.5 px-4 font-mono text-[11px] text-slate-600 max-w-[150px] truncate">
                      {p.transactionId || "—"}
                    </td>
                    <td className="py-3.5 px-4 font-bold text-slate-900">₹{p.amount.toFixed(2)}</td>
                    <td className="py-3.5 px-4">{getStatusBadge(p.paymentStatus)}</td>
                    <td className="py-3.5 px-4 text-slate-500 text-[11px]">
                      {p.paymentDate ? new Date(p.paymentDate).toLocaleDateString("en-IN", { day: "numeric", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" }) : "—"}
                    </td>
                    <td className="py-3.5 px-4 text-right space-x-1.5 whitespace-nowrap">
                      <button
                        onClick={() => setSelectedPayment(p)}
                        className="px-2.5 py-1 text-[11px] font-semibold text-[#071c54] bg-[#071c54]/10 hover:bg-[#071c54]/20 rounded-lg transition"
                      >
                        Details
                      </button>
                      {p.paymentStatus === "Success" && (
                        <button
                          onClick={() => {
                            setRefundPaymentTarget(p);
                            setRefundAmount(p.amount.toString());
                            setShowRefundModal(true);
                          }}
                          className="px-2.5 py-1 text-[11px] font-semibold text-rose-700 bg-rose-50 hover:bg-rose-100 rounded-lg transition"
                        >
                          Refund
                        </button>
                      )}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Details Slide-Over / Modal */}
      {selectedPayment && (
        <div className="fixed inset-0 z-50 bg-slate-900/50 backdrop-blur-xs flex items-center justify-center p-4">
          <div className="bg-white rounded-3xl max-w-lg w-full p-6 shadow-2xl border border-slate-100 space-y-5 animate-in fade-in zoom-in-95 duration-150">
            <div className="flex items-center justify-between border-b border-slate-100 pb-4">
              <div>
                <h3 className="text-base font-bold text-slate-900">Payment Transaction #{selectedPayment.id}</h3>
                <p className="text-xs text-slate-500 mt-0.5">Order Ref: {selectedPayment.orderNumber}</p>
              </div>
              <button
                onClick={() => setSelectedPayment(null)}
                className="w-8 h-8 rounded-full bg-slate-100 text-slate-500 hover:bg-slate-200 flex items-center justify-center text-sm font-bold"
              >
                ✕
              </button>
            </div>

            <div className="space-y-3 text-xs">
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Transaction ID:</span>
                <span className="font-mono font-bold text-slate-800">{selectedPayment.transactionId || "—"}</span>
              </div>
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Customer Name:</span>
                <span className="font-semibold text-slate-800">{selectedPayment.customerName}</span>
              </div>
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Customer Contact:</span>
                <span className="font-semibold text-slate-800">{selectedPayment.customerPhone} {selectedPayment.customerEmail ? `· ${selectedPayment.customerEmail}` : ""}</span>
              </div>
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Payment Method:</span>
                <span className="font-semibold flex items-center gap-1">
                  <span>{getMethodIcon(selectedPayment.paymentMethod)}</span>
                  <span>{selectedPayment.paymentMethodLabel || selectedPayment.paymentMethod.toUpperCase()}</span>
                </span>
              </div>
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Order Amount:</span>
                <span className="font-bold text-base text-[#071c54]">₹{selectedPayment.amount.toFixed(2)}</span>
              </div>
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Payment Status:</span>
                <span>{getStatusBadge(selectedPayment.paymentStatus)}</span>
              </div>
              <div className="flex justify-between py-1.5 border-b border-slate-50">
                <span className="text-slate-500">Payment Date:</span>
                <span className="font-medium text-slate-700">{selectedPayment.paymentDate || selectedPayment.createdAt}</span>
              </div>
              {(selectedPayment.refundAmount ?? 0) > 0 && (
                <div className="p-3 rounded-xl bg-purple-50 border border-purple-200 mt-2">
                  <div className="font-bold text-purple-900">Refund Issued: ₹{Number(selectedPayment.refundAmount ?? 0).toFixed(2)}</div>
                  {selectedPayment.refundReason && (
                    <div className="text-purple-700 text-[11px] mt-0.5">Reason: {selectedPayment.refundReason}</div>
                  )}
                </div>
              )}
            </div>

            <div className="flex gap-2 pt-2">
              <button
                onClick={() => setSelectedPayment(null)}
                className="w-full py-2.5 text-xs font-semibold text-slate-700 bg-slate-100 hover:bg-slate-200 rounded-xl transition"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Refund Modal */}
      {showRefundModal && refundPaymentTarget && (
        <div className="fixed inset-0 z-50 bg-slate-900/50 backdrop-blur-xs flex items-center justify-center p-4">
          <div className="bg-white rounded-3xl max-w-md w-full p-6 shadow-2xl border border-slate-100 space-y-4 animate-in fade-in zoom-in-95 duration-150">
            <div className="flex items-center justify-between border-b border-slate-100 pb-3">
              <h3 className="text-base font-bold text-slate-900 flex items-center gap-2">
                <span>↩️</span> Issue Payment Refund
              </h3>
              <button
                onClick={() => setShowRefundModal(false)}
                className="w-8 h-8 rounded-full bg-slate-100 text-slate-500 hover:bg-slate-200 flex items-center justify-center text-sm font-bold"
              >
                ✕
              </button>
            </div>

            <div className="p-3 rounded-xl bg-amber-50 border border-amber-200 text-amber-900 text-xs">
              Refunding Payment #{refundPaymentTarget.id} for Order <strong>{refundPaymentTarget.orderNumber}</strong> ({refundPaymentTarget.customerName}).
            </div>

            <div className="space-y-3">
              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">Refund Amount (₹)</label>
                <input
                  type="number"
                  step="0.01"
                  max={refundPaymentTarget.amount}
                  value={refundAmount}
                  onChange={(e) => setRefundAmount(e.target.value)}
                  className="w-full px-3 py-2 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white focus:outline-none focus:ring-2 focus:ring-[#071c54]/20 font-bold text-slate-900"
                />
                <span className="text-[11px] text-slate-400">Max refundable: ₹{refundPaymentTarget.amount.toFixed(2)}</span>
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">Reason for Refund</label>
                <textarea
                  rows={3}
                  value={refundReason}
                  onChange={(e) => setRefundReason(e.target.value)}
                  placeholder="e.g. 24-hr sweet exchange claim verified, perishable item replacement..."
                  className="w-full px-3 py-2 text-xs bg-slate-50 rounded-xl border border-slate-200 focus:bg-white focus:outline-none focus:ring-2 focus:ring-[#071c54]/20"
                />
              </div>
            </div>

            <div className="flex gap-2 pt-2">
              <button
                type="button"
                onClick={() => setShowRefundModal(false)}
                className="flex-1 py-2.5 text-xs font-semibold text-slate-600 bg-slate-100 hover:bg-slate-200 rounded-xl transition"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={refunding}
                onClick={handleProcessRefund}
                className="flex-1 py-2.5 text-xs font-bold text-white bg-rose-600 hover:bg-rose-700 rounded-xl transition disabled:opacity-50"
              >
                {refunding ? "Processing..." : "Confirm Refund"}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
