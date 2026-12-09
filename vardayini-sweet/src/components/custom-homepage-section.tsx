"use client";

import { useState } from "react";
import Link from "next/link";
import {
  HomepageSectionConfig,
  HomepageTemplateId,
  isSafeSectionUrl,
} from "@/lib/homepage-studio";

interface CustomHomepageSectionProps {
  section: HomepageSectionConfig;
  template: HomepageTemplateId;
}

export function CustomHomepageSection({
  section,
  template,
}: CustomHomepageSectionProps) {
  const [imgError, setImgError] = useState(false);
  const content = section.content || {};
  const title = content.title?.trim() || section.label;
  const subtitle = content.subtitle?.trim() || "";
  const badge = content.badge?.trim() || "";
  const buttonText = content.buttonText?.trim() || "";
  const rawUrl = content.buttonUrl?.trim() || "";
  const buttonUrl = rawUrl && isSafeSectionUrl(rawUrl) ? rawUrl : "";
  const imageUrl =
    !imgError && content.imageUrl?.trim() && isSafeSectionUrl(content.imageUrl)
      ? content.imageUrl.trim()
      : "";
  const imageAlt = content.imageAlt?.trim() || title;

  const bgStyle =
    content.bgStyle || (template === "warm-cream" ? "cream" : "navy");
  const bgClass =
    bgStyle === "navy"
      ? "bg-[#0b2f8a]"
      : bgStyle === "gold"
      ? "bg-[#fbf3db]"
      : bgStyle === "white"
      ? "bg-white"
      : "bg-[#faf6ee]";

  const textColor =
    content.textColor || (bgStyle === "navy" ? "light" : "dark");
  const textClass =
    textColor === "light"
      ? "text-white"
      : textColor === "navy"
      ? "text-[#0b2f8a]"
      : "text-[#182230]";
  const mutedClass =
    textColor === "light" ? "text-white/80" : "text-[#5e6d82]";

  const layout = section.layoutVariant || "text_only";

  const now = Date.now();
  if (content.startAt) {
    const startMs = Date.parse(content.startAt);
    if (!Number.isNaN(startMs) && now < startMs) return null;
  }
  if (content.endAt) {
    const endMs = Date.parse(content.endAt);
    if (!Number.isNaN(endMs) && now > endMs) return null;
  }

  if (!title && !subtitle && !imageUrl) return null;

  return (
    <section className={`w-full py-10 sm:py-14 px-4 sm:px-6 ${bgClass} ${textClass}`}>
      <div className="mx-auto max-w-6xl">
        {layout === "banner" ? (
          <div className="rounded-3xl border border-black/10 p-6 sm:p-10 flex flex-col md:flex-row items-center justify-between gap-6 shadow-sm">
            <div className="space-y-2 text-center md:text-left">
              {badge && (
                <span className="inline-block px-3 py-1 rounded-full text-[11px] font-bold uppercase tracking-wider bg-[#dfb755] text-[#071c54]">
                  {badge}
                </span>
              )}
              <h2 className="font-[family-name:var(--font-display)] text-2xl sm:text-4xl font-bold">
                {title}
              </h2>
              {subtitle && <p className={`text-sm sm:text-base max-w-2xl ${mutedClass}`}>{subtitle}</p>}
            </div>
            {buttonText && buttonUrl && (
              <Link
                href={buttonUrl}
                className="shrink-0 px-6 py-3 rounded-xl font-bold text-sm bg-[#dfb755] text-[#071c54] hover:opacity-90 transition"
              >
                {buttonText}
              </Link>
            )}
          </div>
        ) : layout === "image_with_text" ? (
          <div className="grid grid-cols-1 md:grid-cols-2 gap-8 items-center">
            <div className="space-y-3">
              {badge && (
                <span className="inline-block px-3 py-1 rounded-full text-[11px] font-bold uppercase tracking-wider bg-[#dfb755] text-[#071c54]">
                  {badge}
                </span>
              )}
              <h2 className="font-[family-name:var(--font-display)] text-2xl sm:text-4xl font-bold">
                {title}
              </h2>
              {subtitle && <p className={`text-sm sm:text-base ${mutedClass}`}>{subtitle}</p>}
              {buttonText && buttonUrl && (
                <div className="pt-2">
                  <Link
                    href={buttonUrl}
                    className="inline-block px-6 py-3 rounded-xl font-bold text-sm bg-[#dfb755] text-[#071c54] hover:opacity-90 transition"
                  >
                    {buttonText}
                  </Link>
                </div>
              )}
            </div>
            <div className="rounded-2xl overflow-hidden border border-black/10 bg-black/5 aspect-[16/10] flex items-center justify-center">
              {imageUrl ? (
                <img
                  src={imageUrl}
                  alt={imageAlt}
                  onError={() => setImgError(true)}
                  className="w-full h-full object-cover"
                />
              ) : (
                <span className={`text-xs ${mutedClass}`}>Vardayini Sweet Mart</span>
              )}
            </div>
          </div>
        ) : layout === "cards" ? (
          <div className="space-y-6">
            <div className="text-center space-y-2">
              {badge && (
                <span className="inline-block px-3 py-1 rounded-full text-[11px] font-bold uppercase tracking-wider bg-[#dfb755] text-[#071c54]">
                  {badge}
                </span>
              )}
              <h2 className="font-[family-name:var(--font-display)] text-2xl sm:text-4xl font-bold">
                {title}
              </h2>
              {subtitle && <p className={`text-sm sm:text-base max-w-2xl mx-auto ${mutedClass}`}>{subtitle}</p>}
            </div>
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5">
              {[
                { img: imageUrl, alt: imageAlt, t: title, s: subtitle },
                {
                  img: content.imageUrl2?.trim() && isSafeSectionUrl(content.imageUrl2) ? content.imageUrl2.trim() : "",
                  alt: content.imageAlt2?.trim() || content.title2?.trim() || title,
                  t: content.title2?.trim() || title,
                  s: content.subtitle2?.trim() || subtitle,
                },
                {
                  img: content.imageUrl3?.trim() && isSafeSectionUrl(content.imageUrl3) ? content.imageUrl3.trim() : "",
                  alt: content.imageAlt3?.trim() || content.title3?.trim() || title,
                  t: content.title3?.trim() || title,
                  s: content.subtitle3?.trim() || subtitle,
                },
              ].map((card, idx) => (
                <div
                  key={idx}
                  className="rounded-2xl border border-black/10 bg-white/90 text-[#182230] p-5 shadow-xs space-y-2"
                >
                  {card.img && (
                    <img
                      src={card.img}
                      alt={card.alt}
                      onError={() => setImgError(true)}
                      className="w-full h-36 object-cover rounded-xl mb-2"
                    />
                  )}
                  <h3 className="font-bold text-base">{card.t}</h3>
                  {card.s && <p className="text-xs text-[#5e6d82]">{card.s}</p>}
                </div>
              ))}
            </div>
          </div>
        ) : (
          <div className="text-center max-w-3xl mx-auto space-y-3">
            {badge && (
              <span className="inline-block px-3 py-1 rounded-full text-[11px] font-bold uppercase tracking-wider bg-[#dfb755] text-[#071c54]">
                {badge}
              </span>
            )}
            <h2 className="font-[family-name:var(--font-display)] text-2xl sm:text-4xl font-bold">
              {title}
            </h2>
            {subtitle && <p className={`text-sm sm:text-base ${mutedClass}`}>{subtitle}</p>}
            {buttonText && buttonUrl && (
              <div className="pt-2">
                <Link
                  href={buttonUrl}
                  className="inline-block px-6 py-3 rounded-xl font-bold text-sm bg-[#dfb755] text-[#071c54] hover:opacity-90 transition"
                >
                  {buttonText}
                </Link>
              </div>
            )}
          </div>
        )}
      </div>
    </section>
  );
}
