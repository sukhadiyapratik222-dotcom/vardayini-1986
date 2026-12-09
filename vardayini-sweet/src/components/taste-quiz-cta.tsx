"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import Image from "next/image";

const PREVIEW_SWEETS = [
  { name: "Kaju Katli", src: "/images/kaju-katli.jpg" },
  { name: "Gulab Jamun", src: "/images/gulab-jamun.jpg" },
  { name: "Festive Hamper", src: "/images/festive-hamper.jpg" },
];

export function TasteQuizCta() {
  const [savedMatch, setSavedMatch] = useState<any>(null);

  useEffect(() => {
    function checkSaved() {
      if (typeof window !== "undefined") {
        try {
          const stored = localStorage.getItem("vsm_last_mithai_match");
          if (stored) {
            setSavedMatch(JSON.parse(stored));
          }
        } catch { }
      }
    }

    checkSaved();

    const handleQuizCompleted = (e: any) => {
      if (e.detail) setSavedMatch(e.detail);
    };

    window.addEventListener("vsm:quiz_completed", handleQuizCompleted);
    return () => {
      window.removeEventListener("vsm:quiz_completed", handleQuizCompleted);
    };
  }, []);

  // If visitor has already taken the quiz: show their personalized full-width section
  if (savedMatch && savedMatch.personality) {
    return (
      <section className="relative w-full overflow-hidden py-10 sm:py-14 bg-gradient-to-r from-[#2e003e] via-[#451025] to-[#6b1d1d] border-y border-[#dfb755]/25 text-white">
        <div className="absolute top-0 right-0 -mr-20 -mt-20 w-72 h-72 bg-radial from-amber-400/20 to-transparent rounded-full blur-3xl pointer-events-none" />
        <div className="absolute bottom-0 left-0 -ml-20 -mb-20 w-72 h-72 bg-radial from-orange-500/20 to-transparent rounded-full blur-3xl pointer-events-none" />

        <div className="relative z-10 mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 grid grid-cols-1 lg:grid-cols-12 gap-6 lg:gap-10 items-center">
          <div className="lg:col-span-7 space-y-2.5 text-center lg:text-left">
            <div className="inline-flex items-center gap-1.5 rounded-full px-3.5 py-1 text-[11px] font-black uppercase tracking-widest bg-[#dfb755] text-[#140638] shadow-sm">
              <span>✦</span>
              <span>Your Last Mithai Match</span>
            </div>
            <h3 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl lg:text-4xl font-extrabold text-amber-100">
              {savedMatch.personality.name}
            </h3>
            <p className="text-xs sm:text-sm text-amber-200/90 italic">
              &ldquo;{savedMatch.personality.tagline}&rdquo;
            </p>
            <p className="text-xs sm:text-sm text-stone-200/90 leading-relaxed">
              {savedMatch.matches?.length || 0} personalized sweets curated for your taste preference.
            </p>
          </div>

          <div className="lg:col-span-5 flex justify-center lg:justify-end">
            <div className="w-full max-w-md rounded-2xl bg-white/10 backdrop-blur-xl border border-[#dfb755]/30 p-5 shadow-2xl flex flex-col sm:flex-row lg:flex-col items-center justify-between gap-4">
              <div className="flex items-center gap-3 w-full">
                <div className="flex -space-x-3 overflow-hidden p-1 shrink-0">
                  {savedMatch.matches?.slice(0, 3).map((m: any, idx: number) => (
                    <div
                      key={m.id || idx}
                      className="relative h-12 w-12 rounded-full border-2 border-[#dfb755] overflow-hidden bg-amber-50 shadow-md shrink-0"
                      title={m.name}
                    >
                      <Image
                        src={m.imageUrl || "/images/kaju-katli.jpg"}
                        alt={m.name}
                        fill
                        sizes="48px"
                        className="object-cover"
                      />
                    </div>
                  ))}
                </div>
                <div className="text-left min-w-0">
                  <p className="text-xs font-bold text-amber-100 truncate">Your Curated Box</p>
                  <p className="text-[11px] text-amber-200/80">Ready with 10% combo savings</p>
                </div>
              </div>

              <div className="flex items-center gap-2.5 w-full">
                <Link
                  href="/find-your-mithai"
                  className="flex-1 text-center px-5 py-2.5 rounded-xl text-xs font-black uppercase tracking-wider bg-gradient-to-r from-[#f5c518] via-[#dfb755] to-[#e2be62] hover:brightness-105 text-[#140638] shadow-md transition active:scale-95"
                >
                  View Matches →
                </Link>
                <Link
                  href="/find-your-mithai"
                  className="px-4 py-2.5 rounded-xl text-xs font-semibold bg-white/15 hover:bg-white/25 text-white border border-white/25 transition"
                >
                  Retake
                </Link>
              </div>
            </div>
          </div>
        </div>
      </section>
    );
  }

  // Default CTA: Full-width balanced two-column section inviting to take quiz
  return (
    <section className="relative w-full overflow-hidden py-10 sm:py-14 bg-gradient-to-br from-[#2e003e] via-[#451025] to-[#6b1d1d] border-y border-[#dfb755]/25 text-white">
      {/* Decorative Lighting */}
      <div className="absolute top-0 right-0 -mr-20 -mt-20 w-72 h-72 bg-radial from-amber-400/20 to-transparent rounded-full blur-3xl pointer-events-none" />
      <div className="absolute bottom-0 left-0 -ml-20 -mb-20 w-72 h-72 bg-radial from-orange-500/20 to-transparent rounded-full blur-3xl pointer-events-none" />

      <div className="relative z-10 mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-10 items-center">
        <div className="lg:col-span-7 space-y-4 text-center lg:text-left">
          <div className="inline-flex items-center gap-2 rounded-full px-3.5 py-1 text-[11px] font-black uppercase tracking-widest bg-gradient-to-r from-[#f5c518] via-[#dfb755] to-[#e2be62] text-[#140638] shadow-md">
            <span>✦</span>
            <span>Taste Match Finder</span>
          </div>

          <h2 className="font-[family-name:var(--font-display)] text-2xl sm:text-3xl lg:text-4xl font-extrabold text-amber-100 leading-tight">
            Not sure what to pick? Find your perfect mithai in 30 seconds.
          </h2>

          <p className="text-xs sm:text-sm text-stone-200/90 leading-relaxed font-sans max-w-2xl mx-auto lg:mx-0">
            Answer 5 quick taste questions — sweetness preference, nut allergy filters, occasion, and budget — and let our 75-year Kalol halwai recipes calculate your personalized mithai matches.
          </p>

          <div className="flex flex-wrap items-center justify-center lg:justify-start gap-x-5 gap-y-2 pt-1 text-xs text-amber-200/95 font-medium">
            <span className="flex items-center gap-1.5">
              <span className="text-[#dfb755] font-bold">✓</span> 100% Nut-Free &amp; Diet Filters
            </span>
            <span className="flex items-center gap-1.5">
              <span className="text-[#dfb755] font-bold">✓</span> Instant Match Score
            </span>
            <span className="flex items-center gap-1.5">
              <span className="text-[#dfb755] font-bold">✓</span> 10% Combo Savings
            </span>
          </div>
        </div>

        {/* Right Card: Sweet Preview Art & Primary CTA */}
        <div className="lg:col-span-5 flex justify-center lg:justify-end">
          <div className="w-full max-w-md rounded-3xl bg-white/10 backdrop-blur-xl border border-[#dfb755]/30 p-5 sm:p-6 shadow-2xl space-y-4">
            <div className="flex items-center gap-3.5">
              <div className="flex -space-x-3 shrink-0">
                {PREVIEW_SWEETS.map((sweet) => (
                  <div
                    key={sweet.name}
                    className="relative h-12 w-12 rounded-full border-2 border-[#dfb755] overflow-hidden bg-amber-50 shadow-md"
                  >
                    <Image
                      src={sweet.src}
                      alt={sweet.name}
                      fill
                      sizes="48px"
                      className="object-cover"
                    />
                  </div>
                ))}
              </div>
              <div className="min-w-0 text-left">
                <p className="text-xs font-bold text-amber-100">Personalized Mithai Box</p>
                <p className="text-[11px] text-amber-200/80">Matched from 24+ fresh Kalol recipes</p>
              </div>
            </div>

            <div className="flex flex-wrap gap-2 text-[11px] font-semibold text-amber-100/90">
              <span className="rounded-full bg-white/10 border border-white/15 px-3 py-1">Sweetness Level</span>
              <span className="rounded-full bg-white/10 border border-white/15 px-3 py-1">Nut-Free Filter</span>
              <span className="rounded-full bg-white/10 border border-white/15 px-3 py-1">Festive Gifting</span>
            </div>

            <div className="space-y-2 pt-1">
              <Link
                href="/find-your-mithai"
                className="w-full inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-2xl text-xs sm:text-sm font-black uppercase tracking-wider bg-gradient-to-r from-[#f5c518] via-[#dfb755] to-[#e2be62] hover:brightness-105 text-[#140638] shadow-xl hover:shadow-2xl transition transform active:scale-95"
              >
                <span>Take the Taste Quiz</span>
                <span>→</span>
              </Link>
              <p className="text-center text-[11px] text-amber-200/75 tracking-wide">
                Takes just 30 seconds · No login required
              </p>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}

