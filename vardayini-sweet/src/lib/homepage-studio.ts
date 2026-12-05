export type HomepageTemplateId = "warm-cream" | "classic-royal-navy";

export type CustomSectionPosition = "after_hero" | "middle" | "bottom";

export interface HomepageSectionContent {
  badge?: string;
  title?: string;
  subtitle?: string;
  buttonText?: string;
  buttonUrl?: string;
  imageUrl?: string;
  imageAlt?: string;
  imageUrl2?: string;
  imageAlt2?: string;
  title2?: string;
  subtitle2?: string;
  imageUrl3?: string;
  imageAlt3?: string;
  title3?: string;
  subtitle3?: string;
  bgStyle?: "cream" | "navy" | "gold" | "white";
  textColor?: "dark" | "light" | "navy";
  position?: CustomSectionPosition;
  startAt?: string;
  endAt?: string;
}

export function isSafeSectionUrl(url?: string | null): boolean {
  if (!url || !url.trim()) return true;
  const trimmed = url.trim();
  return (
    trimmed.startsWith("/") ||
    trimmed.startsWith("https://") ||
    trimmed.startsWith("http://")
  );
}

export interface HomepageSectionConfig {
  id: string;
  label: string;
  enabled: boolean;
  layoutVariant?: string;
  spacing?: "compact" | "normal" | "spacious";
  onlyInTemplate?: HomepageTemplateId;
  isCustom?: boolean;
  content?: HomepageSectionContent;
}

export interface HomepageAppearanceConfig {
  backgroundColor: string;
  surfaceColor: string;
  accentColor: string;
  textColor: string;
  fontHeading: string;
  fontBody: string;
  sectionSpacing: "compact" | "normal" | "spacious";
  headerStyle?: "shared" | "template-matched";
}

export interface HomepageTemplateConfig {
  sections: HomepageSectionConfig[];
  appearance: HomepageAppearanceConfig;
}

export interface HomepageStudioState {
  activeTemplate: HomepageTemplateId;
  templates: Record<HomepageTemplateId, HomepageTemplateConfig>;
  publishedAt?: string;
  publishedBy?: string;
  updatedAt?: string;
}

export interface HomepageStudioConfig {
  published: HomepageStudioState;
  draft: HomepageStudioState;
  previousPublished?: HomepageStudioState | null;
}

export const DEFAULT_WARM_CREAM_SECTIONS: HomepageSectionConfig[] = [
  { id: "hero", label: "Classic Heritage Hero", enabled: true, layoutVariant: "split", spacing: "normal" },
  { id: "marquee", label: "Product List Marquee", enabled: true, layoutVariant: "default", spacing: "compact" },
  { id: "categories", label: "Shop By Category Strip", enabled: true, layoutVariant: "strip", spacing: "normal" },
  { id: "special_items", label: "Our Special Items", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "bestsellers", label: "Customer Bestsellers", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "weekly_slogans", label: "Weekly Slogans", enabled: true, layoutVariant: "default", spacing: "normal" },
  { id: "festival_collections", label: "Festival Collections", enabled: true, layoutVariant: "grid", spacing: "normal", onlyInTemplate: "warm-cream" },
  { id: "culinary_experience", label: "Culinary Experience", enabled: true, layoutVariant: "split", spacing: "normal" },
  { id: "taste_quiz", label: "Taste Quiz CTA", enabled: true, layoutVariant: "default", spacing: "normal" },
  { id: "kitchen_cam", label: "Live Kitchen Cam", enabled: true, layoutVariant: "default", spacing: "normal" },
  { id: "outlets", label: "Our Outlets", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "testimonials", label: "Customer Testimonials", enabled: true, layoutVariant: "carousel", spacing: "normal" },
];

export const DEFAULT_ROYAL_NAVY_SECTIONS: HomepageSectionConfig[] = [
  { id: "hero", label: "Luxury Hero Carousel", enabled: true, layoutVariant: "carousel", spacing: "normal" },
  { id: "marquee", label: "Product List Marquee", enabled: true, layoutVariant: "default", spacing: "compact" },
  { id: "categories", label: "Browse By Category", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "special_items", label: "Our Special Items", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "bestsellers", label: "Customer Bestsellers", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "weekly_slogans", label: "Weekly Slogans", enabled: true, layoutVariant: "default", spacing: "normal" },
  { id: "festive_season", label: "Festive Season Banner", enabled: true, layoutVariant: "default", spacing: "normal", onlyInTemplate: "classic-royal-navy" },
  { id: "culinary_experience", label: "Culinary Experience", enabled: true, layoutVariant: "split", spacing: "normal" },
  { id: "taste_quiz", label: "Taste Quiz CTA", enabled: true, layoutVariant: "default", spacing: "normal" },
  { id: "kitchen_cam", label: "Live Kitchen Cam", enabled: true, layoutVariant: "default", spacing: "normal" },
  { id: "outlets", label: "Our Outlets", enabled: true, layoutVariant: "grid", spacing: "normal" },
  { id: "testimonials", label: "Customer Testimonials", enabled: true, layoutVariant: "carousel", spacing: "normal" },
];

export function getDefaultHomepageStudio(): HomepageStudioConfig {
  const baseState: HomepageStudioState = {
    activeTemplate: "warm-cream",
    templates: {
      "warm-cream": {
        sections: DEFAULT_WARM_CREAM_SECTIONS.map((s) => ({ ...s })),
        appearance: {
          backgroundColor: "#fdfcfa",
          surfaceColor: "#ffffff",
          accentColor: "#dfb755",
          textColor: "#182230",
          fontHeading: "Cormorant Garamond",
          fontBody: "Outfit",
          sectionSpacing: "normal",
          headerStyle: "shared",
        },
      },
      "classic-royal-navy": {
        sections: DEFAULT_ROYAL_NAVY_SECTIONS.map((s) => ({ ...s })),
        appearance: {
          backgroundColor: "#f8fafc",
          surfaceColor: "#ffffff",
          accentColor: "#0b2f8a",
          textColor: "#0f172a",
          fontHeading: "Cormorant Garamond",
          fontBody: "Outfit",
          sectionSpacing: "normal",
          headerStyle: "shared",
        },
      },
    },
  };

  return {
    published: structuredClone(baseState),
    draft: structuredClone(baseState),
    previousPublished: null,
  };
}

export function resolveHomepageStudio(uiConfig: any): HomepageStudioConfig {
  const defaults = getDefaultHomepageStudio();
  const studio = uiConfig?.homepageStudio;
  if (!studio || typeof studio !== "object") {
    return defaults;
  }
  return {
    published: studio.published?.activeTemplate ? studio.published : defaults.published,
    draft: studio.draft?.activeTemplate ? studio.draft : studio.published?.activeTemplate ? structuredClone(studio.published) : defaults.draft,
    previousPublished: studio.previousPublished ?? null,
  };
}

export function getHomepageStateForMode(
  uiConfig: any,
  mode: "published" | "draft" = "published"
): HomepageStudioState {
  const studio = resolveHomepageStudio(uiConfig);
  return mode === "draft" ? studio.draft : studio.published;
}
