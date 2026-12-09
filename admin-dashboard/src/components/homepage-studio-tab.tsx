"use client";

import { useEffect, useState } from "react";
import { toast } from "sonner";
import { getPublicStoreUrl } from "@/lib/store-url";

type TemplateId = "warm-cream" | "classic-royal-navy";

interface SectionContent {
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
  position?: "after_hero" | "middle" | "bottom";
  startAt?: string;
  endAt?: string;
}

interface SectionConfig {
  id: string;
  label: string;
  enabled: boolean;
  layoutVariant?: string;
  spacing?: "compact" | "normal" | "spacious";
  onlyInTemplate?: TemplateId;
  isCustom?: boolean;
  content?: SectionContent;
}

interface AppearanceConfig {
  backgroundColor: string;
  surfaceColor: string;
  accentColor: string;
  textColor: string;
  fontHeading: string;
  fontBody: string;
  sectionSpacing: "compact" | "normal" | "spacious";
  headerStyle?: "shared" | "template-matched";
}

interface StudioState {
  activeTemplate: TemplateId;
  templates: Record<
    TemplateId,
    {
      sections: SectionConfig[];
      appearance: AppearanceConfig;
    }
  >;
  publishedAt?: string;
  publishedBy?: string;
  updatedAt?: string;
}

interface HomepageStudioData {
  published: StudioState;
  draft: StudioState;
  previousPublished?: StudioState | null;
}

const BADGE_PRESETS = ["SPECIAL", "NEW LAUNCH", "FESTIVAL", "LIMITED", "BESTSELLER"];
const LINK_PRESETS = ["/shop", "/new-products", "/our-story", "/taste-quiz", "/stores", "/contact"];
const IMAGE_PRESETS = [
  "/images/heritage-hero-banner.png",
  "/images/kaju-katli-showcase.jpg",
  "/images/motichoor-showcase.jpg",
  "/images/festive-hamper.jpg",
];

function PresetOrOtherField({
  value,
  presets,
  placeholder,
  onChange,
}: {
  value: string;
  presets: string[];
  placeholder: string;
  onChange: (val: string) => void;
}) {
  const isPreset = presets.includes(value);
  return (
    <div className="space-y-1">
      <select
        value={isPreset ? value : "__other__"}
        onChange={(e) => {
          if (e.target.value === "__other__") {
            onChange(isPreset ? "" : value);
          } else {
            onChange(e.target.value);
          }
        }}
        className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
      >
        {presets.map((p) => (
          <option key={p} value={p}>
            {p}
          </option>
        ))}
        <option value="__other__">Other (Custom)</option>
      </select>
      {!isPreset && (
        <input
          type="text"
          placeholder={placeholder}
          value={value}
          onChange={(e) => onChange(e.target.value)}
          className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
        />
      )}
    </div>
  );
}

export function HomepageStudioTab() {
  const [studio, setStudio] = useState<HomepageStudioData | null>(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [previewToken, setPreviewToken] = useState<string>("");
  const [editingIndex, setEditingIndex] = useState<number | null>(null);
  const [sectionFilter, setSectionFilter] = useState<"all" | "visible" | "hidden" | "custom">("all");
  const [sectionSearch, setSectionSearch] = useState("");
  const [hasUnsavedChanges, setHasUnsavedChanges] = useState(false);
  const storeUrl = getPublicStoreUrl();

  async function loadStudio() {
    setLoading(true);
    try {
      const res = await fetch("/api/store/api/ui-config/homepage", {
        credentials: "include",
        cache: "no-store",
      });
      const data = await res.json();
      if (data?.homepageStudio) {
        setStudio(data.homepageStudio);
        if (data.previewToken) setPreviewToken(data.previewToken);
      } else {
        toast.error(data?.error || "Failed to load Homepage Studio");
      }
    } catch {
      toast.error("Could not reach Homepage Studio API");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadStudio();
  }, []);

  async function runAction(
    action: "save_draft" | "publish" | "restore",
    payloadDraft?: StudioState
  ) {
    setSaving(true);
    try {
      const res = await fetch("/api/store/api/ui-config/homepage", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        credentials: "include",
        body: JSON.stringify(
          action === "restore"
            ? { action }
            : { action, draft: payloadDraft || studio?.draft }
        ),
      });
      const data = await res.json();
      if (!res.ok || !data?.homepageStudio) {
        toast.error(data?.error || `Failed to ${action}`);
        return;
      }
      setStudio(data.homepageStudio);
      setHasUnsavedChanges(false);
      toast.success(
        action === "save_draft"
          ? "Draft saved"
          : action === "publish"
          ? "Homepage published live!"
          : "Restored previous published homepage"
      );
    } catch {
      toast.error("Network error while saving Homepage Studio");
    } finally {
      setSaving(false);
    }
  }

  if (loading || !studio) {
    return (
      <div className="glass-card p-6 text-sm text-slate-500">
        Loading Homepage Studio...
      </div>
    );
  }

  const draft = studio.draft;
  const activeTemplate = draft.activeTemplate;
  const templateCfg = draft.templates[activeTemplate];

  function updateDraft(updater: (prev: StudioState) => StudioState) {
    setHasUnsavedChanges(true);
    setStudio((prev) => (prev ? { ...prev, draft: updater(prev.draft) } : prev));
  }

  function moveSection(index: number, dir: -1 | 1) {
    const target = index + dir;
    if (target < 0 || target >= templateCfg.sections.length) return;
    updateDraft((prev) => {
      const list = [...prev.templates[activeTemplate].sections];
      const [item] = list.splice(index, 1);
      list.splice(target, 0, item);
      return {
        ...prev,
        templates: {
          ...prev.templates,
          [activeTemplate]: { ...prev.templates[activeTemplate], sections: list },
        },
      };
    });
  }

  function toggleSection(index: number) {
    updateDraft((prev) => {
      const list = prev.templates[activeTemplate].sections.map((s, i) =>
        i === index ? { ...s, enabled: !s.enabled } : s
      );
      return {
        ...prev,
        templates: {
          ...prev.templates,
          [activeTemplate]: { ...prev.templates[activeTemplate], sections: list },
        },
      };
    });
  }

  function addCustomSection() {
    const newSection: SectionConfig = {
      id: `custom_${Date.now()}`,
      label: "New Custom Section",
      enabled: true,
      layoutVariant: "text_only",
      spacing: "normal",
      isCustom: true,
      content: {
        badge: "SPECIAL",
        title: "New Custom Section",
        subtitle: "Add your custom message or promotion here.",
        buttonText: "Explore",
        buttonUrl: "/shop",
        imageUrl: "",
        imageAlt: "",
        bgStyle: activeTemplate === "warm-cream" ? "cream" : "navy",
        textColor: activeTemplate === "warm-cream" ? "dark" : "light",
        position: "after_hero",
      },
    };
    updateDraft((prev) => ({
      ...prev,
      templates: {
        ...prev.templates,
        [activeTemplate]: {
          ...prev.templates[activeTemplate],
          sections: [...prev.templates[activeTemplate].sections, newSection],
        },
      },
    }));
    setEditingIndex(templateCfg.sections.length);
  }

  function duplicateSection(index: number) {
    const src = templateCfg.sections[index];
    if (!src) return;
    const copy: SectionConfig = {
      ...structuredClone(src),
      id: `custom_${Date.now()}`,
      label: `${src.label} (Copy)`,
      isCustom: true,
      content: {
        ...(src.content ? structuredClone(src.content) : {}),
        title: src.content?.title ? `${src.content.title} (Copy)` : `${src.label} (Copy)`,
      },
    };
    updateDraft((prev) => {
      const list = [...prev.templates[activeTemplate].sections];
      list.splice(index + 1, 0, copy);
      return {
        ...prev,
        templates: {
          ...prev.templates,
          [activeTemplate]: { ...prev.templates[activeTemplate], sections: list },
        },
      };
    });
    setEditingIndex(index + 1);
  }

  async function handleImageUpload(
    index: number,
    file: File,
    field: "imageUrl" | "imageUrl2" | "imageUrl3" = "imageUrl"
  ) {
    const formData = new FormData();
    formData.append("file", file);
    try {
      const res = await fetch("/api/store/api/upload", {
        method: "POST",
        credentials: "include",
        body: formData,
      });
      const data = await res.json();
      if (!res.ok || !data?.url) {
        toast.error(data?.error || "Image upload failed");
        return;
      }
      updateSectionContent(index, { [field]: data.url });
      toast.success("Image uploaded");
    } catch {
      toast.error("Network error during image upload");
    }
  }

  function copyToOtherTemplate(index: number) {
    const src = templateCfg.sections[index];
    if (!src) return;
    const other: TemplateId =
      activeTemplate === "warm-cream" ? "classic-royal-navy" : "warm-cream";
    const copy: SectionConfig = {
      ...structuredClone(src),
      id: `custom_${Date.now()}`,
    };
    updateDraft((prev) => ({
      ...prev,
      templates: {
        ...prev.templates,
        [other]: {
          ...prev.templates[other],
          sections: [...prev.templates[other].sections, copy],
        },
      },
    }));
    toast.success(
      `Copied to ${other === "warm-cream" ? "2026 Warm Cream" : "Classic Royal Navy"}`
    );
  }

  function setAllSectionsVisible(enabled: boolean) {
    updateDraft((prev) => ({
      ...prev,
      templates: {
        ...prev.templates,
        [activeTemplate]: {
          ...prev.templates[activeTemplate],
          sections: prev.templates[activeTemplate].sections.map((s) => ({
            ...s,
            enabled,
          })),
        },
      },
    }));
  }

  function resetTemplateToDefault() {
    if (
      typeof window !== "undefined" &&
      !window.confirm(
        `Reset ${activeTemplate === "warm-cream" ? "2026 Warm Cream" : "Classic Royal Navy"} sections & appearance to defaults?`
      )
    ) {
      return;
    }
    updateDraft((prev) => ({
      ...prev,
      templates: {
        ...prev.templates,
        [activeTemplate]: {
          sections: prev.templates[activeTemplate].sections
            .filter((s) => !s.isCustom)
            .map((s) => ({
              ...s,
              enabled: true,
              layoutVariant:
                s.id === "hero"
                  ? activeTemplate === "warm-cream"
                    ? "classic-heritage"
                    : "luxury-carousel"
                  : "default",
            })),
          appearance:
            activeTemplate === "warm-cream"
              ? {
                  backgroundColor: "#fdfcfa",
                  surfaceColor: "#ffffff",
                  accentColor: "#dfb755",
                  textColor: "#182230",
                  fontHeading: "Cormorant Garamond",
                  fontBody: "Outfit",
                  sectionSpacing: "normal",
                  headerStyle: "shared",
                }
              : {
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
    }));
    setEditingIndex(null);
    toast.success("Template reset to defaults (save draft or publish to apply)");
  }

  function removeSection(index: number) {
    if (
      typeof window !== "undefined" &&
      !window.confirm("Remove this section? Its content will be permanently deleted.")
    ) {
      return;
    }
    updateDraft((prev) => {
      const list = prev.templates[activeTemplate].sections.filter((_, i) => i !== index);
      return {
        ...prev,
        templates: {
          ...prev.templates,
          [activeTemplate]: { ...prev.templates[activeTemplate], sections: list },
        },
      };
    });
    if (editingIndex === index) setEditingIndex(null);
  }

  function updateSectionContent(index: number, patch: Partial<SectionContent>) {
    updateDraft((prev) => {
      const list = prev.templates[activeTemplate].sections.map((s, i) =>
        i === index ? { ...s, content: { ...(s.content || {}), ...patch } } : s
      );
      return {
        ...prev,
        templates: {
          ...prev.templates,
          [activeTemplate]: { ...prev.templates[activeTemplate], sections: list },
        },
      };
    });
  }

  function updateSectionLayout(index: number, layoutVariant: string) {
    updateDraft((prev) => {
      const list = prev.templates[activeTemplate].sections.map((s, i) =>
        i === index ? { ...s, layoutVariant } : s
      );
      return {
        ...prev,
        templates: {
          ...prev.templates,
          [activeTemplate]: { ...prev.templates[activeTemplate], sections: list },
        },
      };
    });
  }

  function updateAppearance(patch: Partial<AppearanceConfig>) {
    updateDraft((prev) => ({
      ...prev,
      templates: {
        ...prev.templates,
        [activeTemplate]: {
          ...prev.templates[activeTemplate],
          appearance: {
            ...prev.templates[activeTemplate].appearance,
            ...patch,
          },
        },
      },
    }));
  }

  return (
    <div className="space-y-6">
      {/* Top Action Bar */}
      <div className="glass-card p-5 flex flex-wrap items-center justify-between gap-4">
        <div>
          <div className="flex items-center gap-2">
            <h2 className="text-lg font-bold text-[#0b2f8a]">
              Homepage Template Studio
            </h2>
            {hasUnsavedChanges && (
              <span className="px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-100 text-amber-800">
                Unsaved Draft Changes
              </span>
            )}
          </div>
          <p className="text-xs text-slate-500">
            Published:{" "}
            <span className="font-semibold text-slate-700">
              {studio.published.activeTemplate === "warm-cream"
                ? "2026 Warm Cream"
                : "Classic Royal Navy"}
            </span>
            {studio.published.publishedAt && (
              <> · {new Date(studio.published.publishedAt).toLocaleString()}</>
            )}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            type="button"
            disabled={saving}
            onClick={() => {
              const blob = new Blob([JSON.stringify(studio.draft, null, 2)], {
                type: "application/json",
              });
              const a = document.createElement("a");
              a.href = URL.createObjectURL(blob);
              a.download = `homepage-draft-${activeTemplate}.json`;
              a.click();
              URL.revokeObjectURL(a.href);
            }}
            className="px-3 py-2 rounded-xl border border-slate-200 text-slate-700 text-xs font-bold hover:bg-slate-50"
          >
            Export JSON
          </button>
          <label className="px-3 py-2 rounded-xl border border-slate-200 text-slate-700 text-xs font-bold hover:bg-slate-50 cursor-pointer">
            Import JSON
            <input
              type="file"
              accept="application/json"
              className="hidden"
              onChange={async (e) => {
                const file = e.target.files?.[0];
                if (!file) return;
                try {
                  const parsed = JSON.parse(await file.text());
                  if (parsed?.activeTemplate && parsed?.templates) {
                    updateDraft(() => parsed);
                    toast.success("Draft imported (click Save Draft or Publish Live)");
                  } else {
                    toast.error("Invalid homepage draft JSON");
                  }
                } catch {
                  toast.error("Could not parse JSON file");
                }
                e.target.value = "";
              }}
            />
          </label>
          <button
            type="button"
            disabled={saving}
            onClick={() => runAction("save_draft")}
            className="px-4 py-2 rounded-xl border border-[#0b2f8a]/25 text-[#0b2f8a] text-xs font-bold hover:bg-[#0b2f8a]/5 disabled:opacity-50"
          >
            Save Draft
          </button>
          <button
            type="button"
            disabled={saving}
            onClick={async () => {
              await runAction("save_draft");
              const url = `${storeUrl}/?preview=draft${previewToken ? `&previewToken=${encodeURIComponent(previewToken)}` : ""}`;
              window.open(url, "_blank", "noopener,noreferrer");
            }}
            className="px-4 py-2 rounded-xl border border-emerald-300 bg-emerald-50 text-emerald-800 text-xs font-bold hover:bg-emerald-100 disabled:opacity-50"
          >
            Preview Site ↗
          </button>
          <button
            type="button"
            disabled={saving || !studio.previousPublished}
            onClick={() => runAction("restore")}
            className="px-4 py-2 rounded-xl border border-amber-300 text-amber-800 text-xs font-bold hover:bg-amber-50 disabled:opacity-40"
          >
            Restore Previous
          </button>
          <button
            type="button"
            disabled={saving}
            onClick={() => runAction("publish")}
            className="btn-primary px-4 py-2 rounded-xl text-xs"
          >
            Publish Live
          </button>
        </div>
      </div>

      {/* Template Selector */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
        {(
          [
            {
              id: "warm-cream" as TemplateId,
              title: "2026 Warm Cream",
              desc: "Luxury warm-cream canvas (#fdfcfa), saffron gold accents, carousel hero & festival collections.",
            },
            {
              id: "classic-royal-navy" as TemplateId,
              title: "Classic Royal Navy",
              desc: "Traditional royal-blue (#0b2f8a) heritage layout with classic category grid & festive banner.",
            },
          ] as const
        ).map((tpl) => {
          const isSelected = activeTemplate === tpl.id;
          return (
            <button
              key={tpl.id}
              type="button"
              onClick={() =>
                updateDraft((prev) => ({ ...prev, activeTemplate: tpl.id }))
              }
              className={`text-left p-5 rounded-2xl border-2 transition ${
                isSelected
                  ? "border-[#0b2f8a] bg-[#0b2f8a]/5 shadow-sm"
                  : "border-slate-200 bg-white hover:border-slate-300"
              }`}
            >
              <div className="flex items-center justify-between">
                <span className="font-bold text-sm text-[#0b2f8a]">
                  {tpl.title}
                </span>
                {isSelected && (
                  <span className="px-2 py-0.5 rounded-full text-[10px] font-bold bg-[#0b2f8a] text-white">
                    Selected in Draft
                  </span>
                )}
              </div>
              <p className="text-xs text-slate-500 mt-1">{tpl.desc}</p>
            </button>
          );
        })}
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6">
        {/* Sections Order & Visibility */}
        <div className="xl:col-span-6 glass-card p-5 space-y-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h3 className="text-sm font-bold text-[#0b2f8a]">
              Sections ({activeTemplate === "warm-cream" ? "2026 Warm Cream" : "Classic Royal Navy"})
            </h3>
            <div className="flex flex-wrap items-center gap-1.5">
              <button
                type="button"
                onClick={() => setAllSectionsVisible(true)}
                className="px-2.5 py-1 rounded-lg border border-slate-200 text-[11px] font-semibold text-slate-700 hover:bg-slate-50"
              >
                Show All
              </button>
              <button
                type="button"
                onClick={() => setAllSectionsVisible(false)}
                className="px-2.5 py-1 rounded-lg border border-slate-200 text-[11px] font-semibold text-slate-700 hover:bg-slate-50"
              >
                Hide All
              </button>
              <button
                type="button"
                onClick={resetTemplateToDefault}
                className="px-2.5 py-1 rounded-lg border border-amber-200 text-[11px] font-semibold text-amber-800 hover:bg-amber-50"
              >
                Reset
              </button>
              <button
                type="button"
                onClick={addCustomSection}
                className="px-3 py-1.5 rounded-lg bg-[#0b2f8a] text-white text-xs font-bold hover:opacity-90"
              >
                + Add Section
              </button>
            </div>
          </div>
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex flex-wrap gap-1.5">
              {(["all", "visible", "hidden", "custom"] as const).map((f) => (
                <button
                  key={f}
                  type="button"
                  onClick={() => setSectionFilter(f)}
                  className={`px-2.5 py-1 rounded-full text-[11px] font-bold capitalize ${
                    sectionFilter === f
                      ? "bg-[#0b2f8a] text-white"
                      : "bg-slate-100 text-slate-600 hover:bg-slate-200"
                  }`}
                >
                  {f}
                </button>
              ))}
            </div>
            <input
              type="text"
              placeholder="Search sections..."
              value={sectionSearch}
              onChange={(e) => setSectionSearch(e.target.value)}
              className="text-xs border border-slate-200 rounded-lg px-2.5 py-1 w-44"
            />
          </div>
          <div className="space-y-2">
            {templateCfg.sections.map((sec, idx) => {
              if (sectionFilter === "visible" && !sec.enabled) return null;
              if (sectionFilter === "hidden" && sec.enabled) return null;
              if (sectionFilter === "custom" && !sec.isCustom) return null;
              const q = sectionSearch.trim().toLowerCase();
              if (
                q &&
                !sec.label.toLowerCase().includes(q) &&
                !(sec.content?.title || "").toLowerCase().includes(q)
              ) {
                return null;
              }
              return (
              <div
                key={sec.id}
                className="p-3 rounded-xl border border-slate-200 bg-white space-y-2"
              >
                <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2.5">
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-xs font-semibold text-slate-800">
                        {sec.content?.title || sec.label}
                      </span>
                      {sec.onlyInTemplate && (
                        <span className="px-1.5 py-0.5 rounded text-[10px] font-semibold bg-amber-100 text-amber-800">
                          Only in {sec.onlyInTemplate === "warm-cream" ? "Warm Cream" : "Royal Navy"}
                        </span>
                      )}
                    </div>
                  </div>

                  <div className="flex flex-wrap items-center gap-1.5">
                    <select
                      value={sec.layoutVariant || "default"}
                      onChange={(e) => updateSectionLayout(idx, e.target.value)}
                      className="text-[11px] border border-slate-200 rounded-lg px-2 py-1"
                      aria-label={`${sec.label} layout`}
                    >
                      {sec.id === "hero" ? (
                        <>
                          <option value="classic-heritage">Classic Heritage Hero</option>
                          <option value="luxury-carousel">Luxury Hero Carousel</option>
                        </>
                      ) : sec.isCustom ? (
                        <>
                          <option value="text_only">Text Only</option>
                          <option value="image_with_text">Image + Text</option>
                          <option value="banner">Banner</option>
                          <option value="cards">Cards</option>
                        </>
                      ) : (
                        <>
                          <option value="default">Default</option>
                          <option value="grid">Grid</option>
                          <option value="carousel">Carousel</option>
                          <option value="split">Split</option>
                          <option value="strip">Strip</option>
                        </>
                      )}
                    </select>
                    <button
                      type="button"
                      onClick={() => setEditingIndex(editingIndex === idx ? null : idx)}
                      className="px-2 py-1 text-[11px] font-semibold rounded border border-slate-200 text-[#0b2f8a]"
                    >
                      {editingIndex === idx ? "Close" : "Edit"}
                    </button>
                    <button
                      type="button"
                      onClick={() => moveSection(idx, -1)}
                      disabled={idx === 0}
                      className="px-2 py-1 text-xs rounded border border-slate-200 disabled:opacity-30"
                      title="Move up"
                    >
                      ↑
                    </button>
                    <button
                      type="button"
                      onClick={() => moveSection(idx, 1)}
                      disabled={idx === templateCfg.sections.length - 1}
                      className="px-2 py-1 text-xs rounded border border-slate-200 disabled:opacity-30"
                      title="Move down"
                    >
                      ↓
                    </button>
                    <button
                      type="button"
                      onClick={() => toggleSection(idx)}
                      className={`px-2.5 py-1 rounded-lg text-[11px] font-bold ${
                        sec.enabled
                          ? "bg-emerald-100 text-emerald-800"
                          : "bg-slate-100 text-slate-500"
                      }`}
                    >
                      {sec.enabled ? "Visible" : "Hidden"}
                    </button>
                    {sec.isCustom && (
                      <>
                        <button
                          type="button"
                          onClick={() => copyToOtherTemplate(idx)}
                          className="px-2 py-1 rounded-lg text-[11px] font-bold bg-indigo-50 text-indigo-700 border border-indigo-200"
                          title="Copy to other template"
                        >
                          {activeTemplate === "warm-cream" ? "→ Navy" : "→ Cream"}
                        </button>
                        <button
                          type="button"
                          onClick={() => duplicateSection(idx)}
                          className="px-2 py-1 rounded-lg text-[11px] font-bold bg-slate-50 text-slate-700 border border-slate-200"
                          title="Duplicate section"
                        >
                          Clone
                        </button>
                        <button
                          type="button"
                          onClick={() => removeSection(idx)}
                          className="px-2 py-1 rounded-lg text-[11px] font-bold bg-rose-50 text-rose-700 border border-rose-200"
                          title="Remove section"
                        >
                          ✕
                        </button>
                      </>
                    )}
                  </div>
                </div>

                {editingIndex === idx && (
                  <div className="pt-2 border-t border-slate-100 grid grid-cols-2 gap-2 text-xs">
                    <PresetOrOtherField
                      value={sec.content?.badge || ""}
                      presets={BADGE_PRESETS}
                      placeholder="Custom Badge"
                      onChange={(val) => updateSectionContent(idx, { badge: val })}
                    />
                    <input
                      type="text"
                      placeholder="Heading / Title"
                      value={sec.content?.title || ""}
                      onChange={(e) => updateSectionContent(idx, { title: e.target.value })}
                      className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                    />
                    <input
                      type="text"
                      placeholder="Subtitle / Description"
                      value={sec.content?.subtitle || ""}
                      onChange={(e) => updateSectionContent(idx, { subtitle: e.target.value })}
                      className="col-span-2 border border-slate-200 rounded-lg px-2.5 py-1.5"
                    />
                    <input
                      type="text"
                      placeholder="Button Text"
                      value={sec.content?.buttonText || ""}
                      onChange={(e) => updateSectionContent(idx, { buttonText: e.target.value })}
                      className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                    />
                    <PresetOrOtherField
                      value={sec.content?.buttonUrl || ""}
                      presets={LINK_PRESETS}
                      placeholder="Custom Link (e.g. /shop)"
                      onChange={(val) => updateSectionContent(idx, { buttonUrl: val })}
                    />
                    <PresetOrOtherField
                      value={sec.content?.imageUrl || ""}
                      presets={IMAGE_PRESETS}
                      placeholder="Custom Image URL"
                      onChange={(val) => updateSectionContent(idx, { imageUrl: val })}
                    />
                    <input
                      type="text"
                      placeholder="Image Alt Text"
                      value={sec.content?.imageAlt || ""}
                      onChange={(e) => updateSectionContent(idx, { imageAlt: e.target.value })}
                      className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                    />
                    <select
                      value={sec.content?.bgStyle || "cream"}
                      onChange={(e) =>
                        updateSectionContent(idx, {
                          bgStyle: e.target.value as "cream" | "navy" | "gold" | "white",
                        })
                      }
                      className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                    >
                      <option value="cream">Warm Cream Background</option>
                      <option value="navy">Royal Navy Background</option>
                      <option value="gold">Saffron Gold Background</option>
                      <option value="white">Clean White Background</option>
                    </select>
                    <select
                      value={sec.content?.textColor || "dark"}
                      onChange={(e) =>
                        updateSectionContent(idx, {
                          textColor: e.target.value as "dark" | "light" | "navy",
                        })
                      }
                      className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                    >
                      <option value="dark">Dark Charcoal Text</option>
                      <option value="light">White Text (for Navy)</option>
                      <option value="navy">Royal Navy Text</option>
                    </select>
                    <label className="col-span-2 flex items-center justify-between gap-2 border border-dashed border-slate-300 rounded-lg px-2.5 py-1.5 bg-slate-50 cursor-pointer">
                      <span className="text-slate-600 font-medium">Upload Image</span>
                      <input
                        type="file"
                        accept="image/*"
                        onChange={(e) => {
                          const f = e.target.files?.[0];
                          if (f) handleImageUpload(idx, f);
                        }}
                        className="text-[11px]"
                      />
                    </label>
                    <label className="space-y-1">
                      <span className="text-[11px] text-slate-500">Start Date (optional)</span>
                      <input
                        type="datetime-local"
                        value={sec.content?.startAt || ""}
                        onChange={(e) => updateSectionContent(idx, { startAt: e.target.value })}
                        className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
                      />
                    </label>
                    <label className="space-y-1">
                      <span className="text-[11px] text-slate-500">End Date (optional)</span>
                      <input
                        type="datetime-local"
                        value={sec.content?.endAt || ""}
                        onChange={(e) => updateSectionContent(idx, { endAt: e.target.value })}
                        className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
                      />
                    </label>
                    {sec.isCustom && sec.layoutVariant === "cards" && (
                      <div className="col-span-2 grid grid-cols-2 gap-2 pt-2 border-t border-slate-100">
                        <span className="col-span-2 text-[11px] font-bold text-[#0b2f8a]">
                          Card 2 & Card 3 Images / Text
                        </span>
                        <PresetOrOtherField
                          value={sec.content?.imageUrl2 || ""}
                          presets={IMAGE_PRESETS}
                          placeholder="Card 2 Image URL"
                          onChange={(val) => updateSectionContent(idx, { imageUrl2: val })}
                        />
                        <input
                          type="text"
                          placeholder="Card 2 Title (optional)"
                          value={sec.content?.title2 || ""}
                          onChange={(e) => updateSectionContent(idx, { title2: e.target.value })}
                          className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                        />
                        <PresetOrOtherField
                          value={sec.content?.imageUrl3 || ""}
                          presets={IMAGE_PRESETS}
                          placeholder="Card 3 Image URL"
                          onChange={(val) => updateSectionContent(idx, { imageUrl3: val })}
                        />
                        <input
                          type="text"
                          placeholder="Card 3 Title (optional)"
                          value={sec.content?.title3 || ""}
                          onChange={(e) => updateSectionContent(idx, { title3: e.target.value })}
                          className="border border-slate-200 rounded-lg px-2.5 py-1.5"
                        />
                      </div>
                    )}
                    {sec.isCustom && (
                      <select
                        value={sec.content?.position || "after_hero"}
                        onChange={(e) =>
                          updateSectionContent(idx, {
                            position: e.target.value as "after_hero" | "middle" | "bottom",
                          })
                        }
                        className="col-span-2 border border-slate-200 rounded-lg px-2.5 py-1.5"
                      >
                        <option value="after_hero">Position: After Hero</option>
                        <option value="middle">Position: Middle</option>
                        <option value="bottom">Position: Bottom</option>
                      </select>
                    )}
                    <div
                      className={`col-span-2 rounded-xl p-4 border border-slate-200 flex items-center justify-between gap-3 ${
                        sec.content?.bgStyle === "navy"
                          ? "bg-[#0b2f8a] text-white"
                          : sec.content?.bgStyle === "gold"
                          ? "bg-[#fbf3db] text-[#182230]"
                          : sec.content?.bgStyle === "white"
                          ? "bg-white text-[#182230]"
                          : "bg-[#faf6ee] text-[#182230]"
                      }`}
                    >
                      <div className="min-w-0 space-y-1">
                        {sec.content?.badge && (
                          <span className="inline-block px-2 py-0.5 rounded-full text-[10px] font-bold bg-[#dfb755] text-[#071c54]">
                            {sec.content.badge}
                          </span>
                        )}
                        <p className="font-bold text-sm truncate">
                          {sec.content?.title || sec.label}
                        </p>
                        {sec.content?.subtitle && (
                          <p className="text-[11px] opacity-80 truncate">
                            {sec.content.subtitle}
                          </p>
                        )}
                      </div>
                      {sec.content?.buttonText && (
                        <span className="shrink-0 px-3 py-1.5 rounded-lg text-[11px] font-bold bg-[#dfb755] text-[#071c54]">
                          {sec.content.buttonText}
                        </span>
                      )}
                    </div>
                  </div>
                )}
              </div>
              );
            })}
          </div>
        </div>

        {/* Appearance & Live Preview */}
        <div className="xl:col-span-6 space-y-6">
          <div className="glass-card p-5 space-y-3">
            <h3 className="text-sm font-bold text-[#0b2f8a]">
              Scoped Homepage Appearance
            </h3>
            <div className="grid grid-cols-2 gap-3 text-xs">
              <label className="space-y-1">
                <span className="text-slate-600 font-medium">Background</span>
                <select
                  value={templateCfg.appearance.backgroundColor}
                  onChange={(e) => updateAppearance({ backgroundColor: e.target.value })}
                  className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
                >
                  <option value="#fdfcfa">Warm Cream (#fdfcfa)</option>
                  <option value="#faf6ee">Ivory Gold (#faf6ee)</option>
                  <option value="#f8fafc">Soft Slate (#f8fafc)</option>
                  <option value="#ffffff">Pure White (#ffffff)</option>
                  <option value="#071c54">Deep Royal Navy (#071c54)</option>
                </select>
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium">Accent</span>
                <select
                  value={templateCfg.appearance.accentColor}
                  onChange={(e) => updateAppearance({ accentColor: e.target.value })}
                  className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
                >
                  <option value="#dfb755">Saffron Gold (#dfb755)</option>
                  <option value="#0b2f8a">Royal Blue (#0b2f8a)</option>
                  <option value="#b89130">Antique Gold (#b89130)</option>
                  <option value="#92400e">Warm Amber (#92400e)</option>
                </select>
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium">Spacing</span>
                <select
                  value={templateCfg.appearance.sectionSpacing}
                  onChange={(e) =>
                    updateAppearance({
                      sectionSpacing: e.target.value as "compact" | "normal" | "spacious",
                    })
                  }
                  className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
                >
                  <option value="compact">Compact</option>
                  <option value="normal">Normal</option>
                  <option value="spacious">Spacious</option>
                </select>
              </label>
              <label className="space-y-1">
                <span className="text-slate-600 font-medium">Header on /</span>
                <select
                  value={templateCfg.appearance.headerStyle || "shared"}
                  onChange={(e) =>
                    updateAppearance({
                      headerStyle: e.target.value as "shared" | "template-matched",
                    })
                  }
                  className="w-full border border-slate-200 rounded-lg px-2.5 py-1.5"
                >
                  <option value="shared">Shared Site Header</option>
                  <option value="template-matched">Template-Matched</option>
                </select>
              </label>
            </div>
            </div>
        </div>
      </div>
    </div>
  );
}
