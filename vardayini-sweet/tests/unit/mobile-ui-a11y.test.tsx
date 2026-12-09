import { describe, it, expect, vi } from "vitest";
import React from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { SiteHeader } from "@/components/site-header";
import { ProductListMarquee } from "@/components/product-list-marquee";
import { TestimonialsSection } from "@/components/testimonials-section";

vi.mock("next/navigation", () => ({
  useRouter: () => ({ push: vi.fn(), refresh: vi.fn() }),
  usePathname: () => "/",
}));

describe("Mobile UI & Accessibility Regression Checks", () => {
  it("renders mobile header primary touch targets at 44x44px with aria-expanded and aria-controls", () => {
    const html = renderToStaticMarkup(React.createElement(SiteHeader));
    expect(html).toContain('aria-label="Toggle navigation menu"');
    expect(html).toContain('aria-expanded="false"');
    expect(html).toContain('aria-controls="mobile-navigation-drawer"');
    expect(html).toContain("min-h-[44px] min-w-[44px]");
  });

  it("renders ProductListMarquee with an accessible pause/resume button", () => {
    const html = renderToStaticMarkup(React.createElement(ProductListMarquee));
    expect(html).toContain('aria-pressed="false"');
    expect(html).toContain('aria-label="Pause scrolling product marquee"');
    expect(html).toContain('data-paused="false"');
  });

  it("renders TestimonialsSection without low-contrast neutral-400 text", () => {
    const html = renderToStaticMarkup(
      React.createElement(TestimonialsSection, {
        initialReviews: [
          {
            id: "1",
            name: "Pratik",
            location: "Kalol, Gujarat",
            rating: 5,
            quote: "Fresh sweets!",
            isVerified: true,
            createdAt: "2026-12-09T10:00:00.000Z",
          },
        ],
      })
    );
    expect(html).not.toContain("text-neutral-400");
    expect(html).toContain("text-neutral-600");
  });
});
