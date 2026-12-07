import type { Metadata, Viewport } from "next";
import type { ReactNode } from "react";
import { SiteFooter } from "@/components/site-footer";
import { SiteHeader } from "@/components/site-header";
import { GlobalBreadcrumbs } from "@/components/global-breadcrumbs";
import { WelcomeOfferPopup } from "@/components/welcome-offer-popup";
import { ensureSeeded } from "@/db/seed";
import { getUiConfigSafe } from "@/lib/ui-config";
import "./globals.css";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  metadataBase: new URL(process.env.NEXT_PUBLIC_SITE_URL || "https://vardaynisweet.com"),
  title: "Vardayini Sweet Mart | Fresh handmade mithai",
  description:
    "Order kaju katli, motichoor ladoo, rasmalai and festive hampers from Vardayini Sweet Mart in Kalol, Gujarat.",
  icons: {
    icon: "/favicon.ico",
    shortcut: "/images/brand-logo.png",
    apple: "/images/brand-logo.png",
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  maximumScale: 5,
  themeColor: "#0b2f8a",
};

export default async function RootLayout({ children }: { children: ReactNode }) {
  try {
    await ensureSeeded();
  } catch (err) {
    // Never let a seeding problem replace the whole site with Next's global
    // error page; log it so Vercel runtime logs still show the cause.
    console.error("[layout] ensureSeeded failed:", err);
  }
  const uiConfig = getUiConfigSafe();

  return (
    <html lang="en">
      <head>
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="anonymous" />
        <link
          href="https://fonts.googleapis.com/css2?family=Cormorant+Garamond:ital,wght@0,500;0,600;0,700;1,500&family=Outfit:wght@300;400;500;600;700&display=swap"
          rel="stylesheet"
        />
        <link
          rel="stylesheet"
          href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,100..700,0..1,-50..200"
        />
      </head>
      <body className="font-[family-name:var(--font-sans)] antialiased">
        <div className="site-shell">
          <SiteHeader initialConfig={uiConfig} />
          <GlobalBreadcrumbs />
          {children}
          <SiteFooter initialConfig={uiConfig} />
          <WelcomeOfferPopup config={uiConfig?.welcomeOffer} />
        </div>
      </body>
    </html>
  );
}

