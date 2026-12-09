'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';

export const STORE_PRODUCT_NAMES: string[] = [
  'Kaju Katli (Royal Silver Foil)',
  'Shahi Gulab Jamun',
  'Kesar Peda',
  'Pure Desi Ghee Mohanthal',
  'Kalol Special Nankhatai',
  'Steamed Nylon Khaman',
  'Bhavnagari Gathiya',
  'Crispy Methi Khakhra',
  'Kaju Kesar Roll',
  'Motichoor Ladoo',
  'Anjeer Dry Fruit Barfi',
  'Farali Chevdo',
  'Flaky Butter Khari',
  'Mathura Peda',
];

export interface ProductListMarqueeProps {
  products?: string[];
  variant?: 'basil' | 'paprika' | 'cream';
  duration?: string;
  separator?: string;
  className?: string;
  linkable?: boolean;
}

export function ProductListMarquee({
  products = STORE_PRODUCT_NAMES,
  variant = 'basil',
  duration = '32s',
  separator = '✳',
  className = '',
  linkable = true,
}: ProductListMarqueeProps) {
  const [prefersReducedMotion, setPrefersReducedMotion] = useState(false);
  const [userPaused, setUserPaused] = useState<boolean | null>(null);

  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    setPrefersReducedMotion(mq.matches);
    const onChange = (e: MediaQueryListEvent) => setPrefersReducedMotion(e.matches);
    mq.addEventListener('change', onChange);
    return () => mq.removeEventListener('change', onChange);
  }, []);

  const isPaused = userPaused !== null ? userPaused : prefersReducedMotion;

  const variantClass =
    variant === 'paprika'
      ? 'bb-marquee--paprika'
      : variant === 'cream'
      ? 'bb-marquee--cream'
      : '';

  const buttonThemeClass =
    variant === 'cream'
      ? 'bg-[#1b1915]/10 hover:bg-[#1b1915]/20 text-[#1b1915] border-[#1b1915]/25'
      : 'bg-black/30 hover:bg-black/45 text-[#f7f4ea] border-white/25';

  return (
    <aside
      className={`bb-marquee ${variantClass} ${className}`.trim()}
      style={{ '--bb-marquee-duration': duration } as React.CSSProperties}
      data-paused={isPaused ? 'true' : 'false'}
      aria-label="Artisan product catalog list"
    >
      <div className="bb-marquee__viewport">
        <div className="bb-marquee__track">
          {/* Track 1 */}
          <div className="bb-marquee__group">
            {products.map((name, index) => (
              <span key={`p1-${index}`} className="bb-marquee__item">
                {linkable ? (
                  <Link
                    href={`/shop?q=${encodeURIComponent(name.split('(')[0].trim())}`}
                    className="hover:underline transition-opacity hover:opacity-90"
                  >
                    {name}
                  </Link>
                ) : (
                  <span>{name}</span>
                )}
                <i aria-hidden="true">{separator}</i>
              </span>
            ))}
          </div>

          {/* Track 2 (Duplicate for seamless infinite animation) */}
          <div className="bb-marquee__group" aria-hidden="true">
            {products.map((name, index) => (
              <span key={`p2-${index}`} className="bb-marquee__item">
                {linkable ? (
                  <Link
                    href={`/shop?q=${encodeURIComponent(name.split('(')[0].trim())}`}
                    className="hover:underline transition-opacity hover:opacity-90"
                    tabIndex={-1}
                  >
                    {name}
                  </Link>
                ) : (
                  <span>{name}</span>
                )}
                <i>{separator}</i>
              </span>
            ))}
          </div>
        </div>
      </div>

      <div className="shrink-0 pl-2 pr-2.5 sm:pr-4">
        <button
          type="button"
          onClick={() => setUserPaused(!isPaused)}
          aria-pressed={isPaused}
          aria-label={isPaused ? 'Resume scrolling product marquee' : 'Pause scrolling product marquee'}
          className={`inline-flex items-center justify-center gap-1 min-h-[44px] min-w-[44px] px-2.5 py-1.5 rounded-full border text-xs font-bold transition cursor-pointer focus:outline-none focus-visible:ring-2 focus-visible:ring-[#f3b137] ${buttonThemeClass}`}
        >
          <span aria-hidden="true">{isPaused ? '▶' : '⏸'}</span>
          <span className="hidden sm:inline">{isPaused ? 'Play' : 'Pause'}</span>
        </button>
      </div>
    </aside>
  );
}

export default ProductListMarquee;
