"use client";

import { useState, useEffect, useMemo } from "react";
import { createPortal } from "react-dom";
import Image from "next/image";

import {
  type CustomerReview,
  DEFAULT_VERIFIED_REVIEWS,
  getAvatarForName,
  getInitials,
  isAuthenticReview,
  resolveCustomerLocation,
} from "@/lib/reviews-data";

export type { CustomerReview };

export interface TestimonialsSectionConfig {
  enabled?: boolean;
  autoShowRealReviews?: boolean;
  badge?: string;
  title?: string;
  subtitle?: string;
  showTrustBadge?: boolean;
  trustBadgeText?: string;
  reviews?: CustomerReview[];
}

interface TestimonialsSectionProps {
  className?: string;
  config?: TestimonialsSectionConfig;
  initialReviews?: CustomerReview[];
}

export function TestimonialsSection({
  className = "",
  config,
  initialReviews,
}: TestimonialsSectionProps) {
  if (config?.enabled === false) return null;

  const badge = config?.badge || "TESTIMONIALS";
  const title = config?.title || "WHAT OUR CUSTOMERS SAY";
  const subtitle = config?.subtitle || "Real feedback and verified reviews from families across Gujarat & India.";
  const showTrustBadge = config?.showTrustBadge ?? true;
  const trustBadgeText = config?.trustBadgeText || "Real Customer Reviews from Kalol, Gandhinagar & Pan-Gujarat";

  const autoShowRealReviews = config?.autoShowRealReviews !== false;

  const configReviews = useMemo(() => {
    return config?.reviews && config.reviews.length > 0
      ? config.reviews.filter((r: any) => r.active !== false)
      : null;
  }, [config?.reviews]);

  // If autoShowRealReviews is enabled, prioritize real verified customer reviews
  const effectiveInitial = useMemo(() => {
    if (autoShowRealReviews && Array.isArray(initialReviews)) {
      return initialReviews;
    }
    if (configReviews && configReviews.length > 0) {
      return configReviews;
    }
    if (Array.isArray(initialReviews)) {
      return initialReviews;
    }
    return [];
  }, [autoShowRealReviews, configReviews, initialReviews]);

  const [reviewsList, setReviewsList] = useState<CustomerReview[]>(effectiveInitial);
  const [totalCount, setTotalCount] = useState<number>(effectiveInitial.length);
  const [avgRating, setAvgRating] = useState<string>("5.0");
  const [showAll, setShowAll] = useState(false);

  // Sync state ONLY when incoming configuration reviews or initial reviews change
  const reviewsSerialized = JSON.stringify(config?.reviews || initialReviews || []);
  useEffect(() => {
    if (autoShowRealReviews) {
      const list = Array.isArray(initialReviews) ? initialReviews : [];
      setReviewsList(list);
      setTotalCount(list.length);
    } else if (configReviews && configReviews.length > 0) {
      setReviewsList(configReviews);
      setTotalCount(configReviews.length);
    } else {
      const list = Array.isArray(initialReviews) ? initialReviews : [];
      setReviewsList(list);
      setTotalCount(list.length);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [reviewsSerialized, autoShowRealReviews]);

  // Modal State for Submitting Real Reviews
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [mounted, setMounted] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [reviewerName, setReviewerName] = useState("");
  const [reviewerCity, setReviewerCity] = useState("Kalol");
  const [reviewRating, setReviewRating] = useState(5);
  const [reviewComment, setReviewComment] = useState("");
  const [submitSuccess, setSubmitSuccess] = useState(false);
  const [submitError, setSubmitError] = useState("");

  useEffect(() => {
    setMounted(true);
  }, []);

  useEffect(() => {
    if (isModalOpen) {
      const originalOverflow = document.body.style.overflow;
      document.body.style.overflow = "hidden";
      const handleKeyDown = (e: KeyboardEvent) => {
        if (e.key === "Escape") {
          setIsModalOpen(false);
        }
      };
      window.addEventListener("keydown", handleKeyDown);
      return () => {
        document.body.style.overflow = originalOverflow;
        window.removeEventListener("keydown", handleKeyDown);
      };
    }
  }, [isModalOpen]);

  // Fetch real verified reviews from database API
  useEffect(() => {
    let isMounted = true;
    async function loadRealReviews() {
      try {
        const res = await fetch("/api/reviews");
        if (res.ok && isMounted) {
          const data = await res.json();
          if (Array.isArray(data.reviews)) {
            const mapped: CustomerReview[] = data.reviews
              .filter((r: any) => isAuthenticReview(r.name || r.userName, r.comment))
              .map((r: any) => ({
                id: String(r.id),
                name: r.name || r.userName,
                location: resolveCustomerLocation(r.name || r.userName, r.city),
                rating: r.rating || 5,
                quote: r.comment,
                avatarUrl: getAvatarForName(r.name || r.userName) || undefined,
                productName: r.productName || undefined,
                isVerified: r.isVerified ?? true,
                createdAt: r.createdAt || new Date().toISOString(),
              }));
            setReviewsList(mapped);
            setTotalCount(data.totalCount ?? mapped.length);
            setAvgRating(data.averageRating || (mapped.length > 0 ? "5.0" : "0.0"));
          }
        }
      } catch (e) {
        console.error("Failed to fetch real customer reviews", e);
      }
    }
    loadRealReviews();
    return () => {
      isMounted = false;
    };
  }, [autoShowRealReviews]);

  async function handleReviewSubmit(e: React.FormEvent) {
    e.preventDefault();
    const cleanName = reviewerName.trim();
    if (!cleanName || cleanName.length < 2 || cleanName.toLowerCase() === "valued customer") {
      setSubmitError("Please enter your full name to post a verified customer review.");
      return;
    }
    if (!reviewComment.trim() || reviewComment.trim().length < 8) {
      setSubmitError("Please write at least 8 characters in your review comment.");
      return;
    }

    setSubmitting(true);
    setSubmitError("");

    try {
      const res = await fetch("/api/reviews", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          userName: cleanName,
          city: reviewerCity.trim() || "Kalol",
          rating: reviewRating,
          comment: reviewComment.trim(),
        }),
      });

      const data = await res.json();
      if (!res.ok) {
        setSubmitError(data?.error || "Could not submit review.");
        return;
      }

      setSubmitSuccess(true);
      const nowIso = new Date().toISOString();
      const newReview: CustomerReview = {
        id: String(data.review?.id || `client-${Date.now()}`),
        name: cleanName,
        location: resolveCustomerLocation(cleanName, reviewerCity.trim() || "Kalol"),
        rating: reviewRating,
        quote: reviewComment.trim(),
        avatarUrl: getAvatarForName(cleanName) || undefined,
        isVerified: true,
        createdAt: nowIso,
      };

      // Always prepend new review so the newest review shows first!
      setReviewsList((prev) => [newReview, ...prev.filter((r) => r.id !== newReview.id)]);
      setTotalCount((prev) => prev + 1);

      setTimeout(() => {
        setIsModalOpen(false);
        setSubmitSuccess(false);
        setReviewComment("");
        setReviewerName("");
      }, 1500);
    } catch {
      setSubmitError("Failed to submit review. Please try again.");
    } finally {
      setSubmitting(false);
    }
  }

  // Ensure newest reviews ALWAYS show first (sorted by createdAt or ID descending)
  const sortedReviewsList = useMemo(() => {
    return [...reviewsList].sort((a, b) => {
      const timeA = a.createdAt ? new Date(a.createdAt).getTime() : 0;
      const timeB = b.createdAt ? new Date(b.createdAt).getTime() : 0;
      if (timeA !== timeB) return timeB - timeA;
      const numA = parseInt(String(a.id).replace(/\D/g, "") || "0", 10);
      const numB = parseInt(String(b.id).replace(/\D/g, "") || "0", 10);
      return numB - numA;
    });
  }, [reviewsList]);

  // Display top 3 reviews initially with full expansion option
  const displayedReviews = showAll ? sortedReviewsList : sortedReviewsList.slice(0, 3);

  return (
    <section
      id="testimonials"
      className={`py-14 sm:py-24 bg-gradient-to-b from-[#fcfbf9] via-white to-[#fcfbf9] border-t border-slate-200/80 relative overflow-hidden ${className}`}
    >
      <div className="mx-auto max-w-7xl px-3 sm:px-6 lg:px-8">
        {/* Section Header */}
        <div className="text-center max-w-2xl mx-auto mb-10 sm:mb-14">
          {/* Muted beige pill badge */}
          <div className="inline-block bg-[#d8d2c8] text-[#3a3532] text-[10px] sm:text-xs font-bold tracking-[0.22em] uppercase px-3 py-1 rounded-[3px] mb-3 select-none">
            {badge}
          </div>

          {/* Main Display Heading */}
          <h2 className="font-[family-name:var(--font-display)] font-serif text-2xl sm:text-4xl lg:text-[42px] font-bold text-[#1f242e] tracking-tight sm:tracking-normal uppercase leading-tight">
            {title}
          </h2>
          <p className="mt-2 text-xs sm:text-sm text-neutral-500">
            {subtitle}
          </p>
        </div>

        {/* Real Customer Reviews List or Empty State */}
        {displayedReviews.length === 0 ? (
          <div className="max-w-xl mx-auto text-center py-12 px-6 rounded-2xl bg-white border border-[#eee8df] shadow-xs">
            <span className="text-4xl select-none mb-3 block">💬</span>
            <h3 className="font-serif text-lg font-bold text-[#1f242e] mb-1">
              No customer reviews yet
            </h3>
            <p className="text-xs sm:text-sm text-neutral-500 mb-6">
              Be the first to share your experience with our authentic Gujarati sweets and farsan!
            </p>
            <button
              type="button"
              onClick={() => setIsModalOpen(true)}
              className="inline-flex items-center gap-2 rounded-full bg-[#3b1e54] hover:bg-[#24142e] text-white px-6 py-2.5 text-xs sm:text-sm font-bold shadow-xs transition active:scale-95 cursor-pointer"
            >
              <span>✍️ Be the First to Review</span>
            </button>
          </div>
        ) : (
          <>
            <div className="max-w-3xl mx-auto space-y-4 sm:space-y-6">
              {displayedReviews.map((review) => {
                const hasAvatarImg = !!review.avatarUrl;
                const initials = getInitials(review.name);

                return (
                  <div
                    key={review.id}
                    className="bg-white rounded-2xl sm:rounded-3xl p-5 sm:p-8 md:p-10 border border-[#eee8df] shadow-[0_4px_20px_rgba(0,0,0,0.03)] hover:shadow-md transition-all duration-200"
                  >
                    {/* 5 Gold Stars Rating + Verified Badge */}
                    <div className="flex items-center justify-between mb-3 sm:mb-4">
                      <div
                        className="flex items-center gap-1 text-[#eab308] text-sm sm:text-base"
                        aria-label={`${review.rating} out of 5 stars`}
                      >
                        {[...Array(review.rating)].map((_, i) => (
                          <span key={i} className="leading-none select-none">
                            ★
                          </span>
                        ))}
                      </div>

                      {review.isVerified && (
                        <span className="inline-flex items-center gap-1 text-[11px] font-semibold text-emerald-700 bg-emerald-50 px-2.5 py-0.5 rounded-full border border-emerald-100">
                          <span>✓</span>
                          <span>Verified Customer</span>
                        </span>
                      )}
                    </div>

                    {/* Product Reviewed Pill (Full width, never truncated) */}
                    {review.productName && (
                      <div className="mb-2.5 sm:mb-3">
                        <span className="inline-flex items-center gap-1.5 text-[11px] sm:text-xs font-semibold text-[#3b1e54] bg-[#faf6ee] px-3 py-1 rounded-full border border-[#3b1e54]/15">
                          <span>🍬</span>
                          <span>{review.productName}</span>
                        </span>
                      </div>
                    )}

                    {/* Review Quote / Actual Comment */}
                    <blockquote className="text-neutral-700 italic font-normal text-sm sm:text-base md:text-[17px] leading-relaxed mb-4 sm:mb-6">
                      &ldquo;{review.quote}&rdquo;
                    </blockquote>

                    {/* Customer Author Row */}
                    <div className="flex items-center gap-3 sm:gap-3.5 pt-3 border-t border-neutral-100">
                      {/* Circular Avatar / Initials */}
                      <div className="relative h-10 w-10 sm:h-12 sm:w-12 rounded-full overflow-hidden shrink-0 border border-neutral-200 bg-[#f5efe1] shadow-2xs flex items-center justify-center font-bold text-xs sm:text-sm text-[#3b1e54]">
                        {hasAvatarImg ? (
                          <Image
                            src={review.avatarUrl!}
                            alt={review.name}
                            width={48}
                            height={48}
                            className="h-full w-full object-cover"
                          />
                        ) : (
                          <span>{initials}</span>
                        )}
                      </div>

                      {/* Name, Location & Full Review Date/Time */}
                      <div className="min-w-0 flex-1">
                        <div className="flex flex-wrap items-baseline justify-between gap-x-2 gap-y-0.5">
                          <h4 className="font-bold text-neutral-900 text-sm sm:text-base">
                            {review.name}
                          </h4>
                          {review.createdAt && (
                            <span className="text-[11px] text-neutral-400 font-medium">
                              {new Date(review.createdAt).toLocaleString("en-IN", {
                                timeZone: "Asia/Kolkata",
                                day: "numeric",
                                month: "short",
                                year: "numeric",
                                hour: "2-digit",
                                minute: "2-digit",
                              })}
                            </span>
                          )}
                        </div>
                        <p className="text-neutral-500 text-xs sm:text-sm mt-0.5">
                          {review.location}
                        </p>
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>

            {/* View More / Toggle Controls */}
            <div className="text-center mt-8 sm:mt-10 flex flex-wrap items-center justify-center gap-3">
              {reviewsList.length > 3 && (
                <button
                  type="button"
                  onClick={() => setShowAll(!showAll)}
                  className="inline-flex items-center gap-2 rounded-full border border-[#3b1e54]/20 hover:border-[#3b1e54] bg-white px-5 sm:px-6 py-2.5 text-xs sm:text-sm font-bold text-[#3b1e54] shadow-xs hover:bg-[#faf6ee] transition active:scale-95 cursor-pointer"
                >
                  <span>{showAll ? "Show Less" : `View More Customer Reviews (${reviewsList.length})`}</span>
                  <span className="text-sm">{showAll ? "↑" : "↓"}</span>
                </button>
              )}

              <button
                type="button"
                onClick={() => setIsModalOpen(true)}
                className="inline-flex items-center gap-2 rounded-full bg-[#3b1e54] hover:bg-[#24142e] text-white px-5 sm:px-6 py-2.5 text-xs sm:text-sm font-bold shadow-xs transition active:scale-95 cursor-pointer"
              >
                <span>✍️ Write a Review</span>
              </button>
            </div>
          </>
        )}

        {/* Real Accurate Customer Trust Strip */}
        {showTrustBadge && reviewsList.length > 0 && (
          <div className="mt-12 sm:mt-16 text-center">
            <p className="text-xs sm:text-sm text-neutral-600 flex items-center justify-center flex-wrap gap-2">
              <span className="font-bold text-[#b45309]">★ {avgRating} / 5</span>
              <span>·</span>
              <span>{trustBadgeText}</span>
            </p>
          </div>
        )}
      </div>

      {/* Write a Review Modal (Portaled) */}
      {mounted &&
        isModalOpen &&
        createPortal(
          <div
            role="dialog"
            aria-modal="true"
            aria-label="Write a Customer Review"
            className="fixed inset-0 z-[9999] flex items-center justify-center bg-black/70 backdrop-blur-sm p-4 animate-in fade-in duration-200"
            onClick={() => setIsModalOpen(false)}
          >
            <div
              className="bg-white rounded-3xl max-w-lg w-full p-6 sm:p-8 shadow-2xl border border-neutral-100 relative animate-in zoom-in-95 duration-200"
              onClick={(e) => e.stopPropagation()}
            >
            <div className="flex items-center justify-between pb-4 border-b border-neutral-100">
              <div>
                <h3 className="font-[family-name:var(--font-display)] text-lg sm:text-xl font-bold text-neutral-900">
                  Write a Customer Review
                </h3>
                <p className="text-xs text-neutral-500 mt-0.5">
                  Share your authentic experience with Vardayini Sweet Mart
                </p>
              </div>
              <button
                type="button"
                onClick={() => setIsModalOpen(false)}
                className="text-neutral-400 hover:text-neutral-700 text-xl font-bold p-1 cursor-pointer"
              >
                ✕
              </button>
            </div>

            {submitSuccess ? (
              <div className="py-8 text-center space-y-2">
                <span className="text-4xl">✓</span>
                <p className="font-bold text-emerald-700 text-base">Thank you for your review!</p>
                <p className="text-xs text-neutral-500">Your authentic comment has been added.</p>
              </div>
            ) : (
              <form onSubmit={handleReviewSubmit} className="mt-4 space-y-4">
                <div>
                  <label className="block text-xs font-bold text-neutral-700 mb-1">
                    Your Rating
                  </label>
                  <div className="flex items-center gap-2">
                    {[1, 2, 3, 4, 5].map((star) => (
                      <button
                        key={star}
                        type="button"
                        onClick={() => setReviewRating(star)}
                        className={`text-2xl transition ${star <= reviewRating ? "text-[#eab308]" : "text-neutral-300"
                          } hover:scale-110 cursor-pointer`}
                      >
                        ★
                      </button>
                    ))}
                    <span className="text-xs font-semibold text-neutral-600 ml-2">
                      ({reviewRating} / 5 Stars)
                    </span>
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                  <div>
                    <label className="block text-xs font-bold text-neutral-700 mb-1">
                      Your Name
                    </label>
                    <input
                      type="text"
                      value={reviewerName}
                      onChange={(e) => setReviewerName(e.target.value)}
                      placeholder="e.g. Pooja Trivedi"
                      className="w-full rounded-xl border border-neutral-200 px-3 py-2 text-xs text-neutral-800 focus:outline-none focus:border-[#3b1e54]"
                    />
                  </div>

                  <div>
                    <label className="block text-xs font-bold text-neutral-700 mb-1">
                      City / Location
                    </label>
                    <input
                      type="text"
                      value={reviewerCity}
                      onChange={(e) => setReviewerCity(e.target.value)}
                      placeholder="e.g. Kalol, Gandhinagar"
                      className="w-full rounded-xl border border-neutral-200 px-3 py-2 text-xs text-neutral-800 focus:outline-none focus:border-[#3b1e54]"
                    />
                  </div>
                </div>

                <div>
                  <label className="block text-xs font-bold text-neutral-700 mb-1">
                    Your Review &amp; Comment *
                  </label>
                  <textarea
                    rows={4}
                    value={reviewComment}
                    onChange={(e) => {
                      setReviewComment(e.target.value);
                      if (submitError) setSubmitError("");
                    }}
                    placeholder="Tell us about the purity, taste, packaging, and freshness of your sweet or farsan order..."
                    className="w-full rounded-xl border border-neutral-200 p-3 text-xs text-neutral-800 focus:outline-none focus:border-[#3b1e54]"
                  />
                </div>

                {submitError && (
                  <p className="text-xs text-rose-600 font-medium">{submitError}</p>
                )}

                <div className="pt-2 flex items-center justify-end gap-2">
                  <button
                    type="button"
                    onClick={() => setIsModalOpen(false)}
                    className="rounded-full border border-neutral-200 px-4 py-2 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 cursor-pointer"
                  >
                    Cancel
                  </button>
                  <button
                    type="submit"
                    disabled={submitting}
                    className="rounded-full bg-[#3b1e54] hover:bg-[#24142e] text-white px-5 py-2 text-xs font-bold shadow-sm transition active:scale-95 cursor-pointer"
                  >
                    {submitting ? "Submitting..." : "Submit Real Review"}
                  </button>
                </div>
              </form>
            )}
          </div>
        </div>,
        document.body
      )}
    </section>
  );
}
