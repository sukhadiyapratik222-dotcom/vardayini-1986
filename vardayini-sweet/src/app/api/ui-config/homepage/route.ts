import { NextResponse } from "next/server";
import { revalidatePath } from "next/cache";
import { z } from "zod";
import { requireAdmin } from "@/lib/auth";
import { readJsonSafe } from "@/lib/validation";
import { getUiConfigSafe, writeUiConfigSafe } from "@/lib/ui-config";
import { isSafeSectionUrl, resolveHomepageStudio } from "@/lib/homepage-studio";
import { createPreviewToken } from "@/lib/homepage-preview-token";

export const dynamic = "force-dynamic";

const TemplateIdSchema = z.enum(["warm-cream", "classic-royal-navy"]);

const SectionContentSchema = z.object({
  badge: z.string().max(80).optional(),
  title: z.string().max(160).optional(),
  subtitle: z.string().max(600).optional(),
  buttonText: z.string().max(60).optional(),
  buttonUrl: z
    .string()
    .max(500)
    .refine((val) => isSafeSectionUrl(val), { message: "Unsafe button URL" })
    .optional(),
  imageUrl: z
    .string()
    .max(500)
    .refine((val) => isSafeSectionUrl(val), { message: "Unsafe image URL" })
    .optional(),
  imageAlt: z.string().max(200).optional(),
  imageUrl2: z
    .string()
    .max(500)
    .refine((val) => isSafeSectionUrl(val), { message: "Unsafe image URL" })
    .optional(),
  imageAlt2: z.string().max(200).optional(),
  title2: z.string().max(160).optional(),
  subtitle2: z.string().max(400).optional(),
  imageUrl3: z
    .string()
    .max(500)
    .refine((val) => isSafeSectionUrl(val), { message: "Unsafe image URL" })
    .optional(),
  imageAlt3: z.string().max(200).optional(),
  title3: z.string().max(160).optional(),
  subtitle3: z.string().max(400).optional(),
  bgStyle: z.enum(["cream", "navy", "gold", "white"]).optional(),
  textColor: z.enum(["dark", "light", "navy"]).optional(),
  position: z.enum(["after_hero", "middle", "bottom"]).optional(),
  startAt: z.string().max(40).optional(),
  endAt: z.string().max(40).optional(),
});

const SectionSchema = z.object({
  id: z.string().min(1),
  label: z.string().min(1),
  enabled: z.boolean(),
  layoutVariant: z.string().optional(),
  spacing: z.enum(["compact", "normal", "spacious"]).optional(),
  onlyInTemplate: TemplateIdSchema.optional(),
  isCustom: z.boolean().optional(),
  content: SectionContentSchema.optional(),
});

const AppearanceSchema = z.object({
  backgroundColor: z.string().min(1),
  surfaceColor: z.string().min(1),
  accentColor: z.string().min(1),
  textColor: z.string().min(1),
  fontHeading: z.string().min(1),
  fontBody: z.string().min(1),
  sectionSpacing: z.enum(["compact", "normal", "spacious"]),
  headerStyle: z.enum(["shared", "template-matched"]).optional(),
});

const TemplateConfigSchema = z.object({
  sections: z.array(SectionSchema),
  appearance: AppearanceSchema,
});

const StudioStateSchema = z.object({
  activeTemplate: TemplateIdSchema,
  templates: z.object({
    "warm-cream": TemplateConfigSchema,
    "classic-royal-navy": TemplateConfigSchema,
  }),
  publishedAt: z.string().optional(),
  publishedBy: z.string().optional(),
  updatedAt: z.string().optional(),
});

const ActionSchema = z.discriminatedUnion("action", [
  z.object({ action: z.literal("save_draft"), draft: StudioStateSchema }),
  z.object({ action: z.literal("publish"), draft: StudioStateSchema.optional() }),
  z.object({ action: z.literal("restore") }),
]);

async function syncUiConfigToMongo(updated: Record<string, any>) {
  try {
    const { getMongoDb } = await import("@/lib/mongodb");
    const db = await getMongoDb();
    if (db) {
      await db.collection("settings").updateOne(
        { key: "ui_config" },
        { $set: { key: "ui_config", value: updated, updatedAt: new Date() } },
        { upsert: true }
      );
    }
  } catch (err) {
    console.warn("[Homepage Studio] MongoDB sync notice:", err);
  }
}

export async function GET(req: Request) {
  const adminCheck = await requireAdmin(req);
  const current = getUiConfigSafe() || {};
  const studio = resolveHomepageStudio(current);

  if (adminCheck.error) {
    return NextResponse.json({ published: studio.published }, { status: 200 });
  }
  return NextResponse.json(
    { homepageStudio: studio, previewToken: createPreviewToken() },
    { status: 200 }
  );
}

export async function POST(req: Request) {
  const auth = await requireAdmin(req);
  if (auth.error) {
    return auth.error;
  }

  const body = await readJsonSafe<Record<string, unknown>>(req);
  const parsed = ActionSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { error: "Invalid homepage studio payload", issues: parsed.error.issues },
      { status: 400 }
    );
  }

  const currentConfig = getUiConfigSafe() || {};
  const studio = resolveHomepageStudio(currentConfig);
  const now = new Date().toISOString();

  if (parsed.data.action === "save_draft") {
    studio.draft = { ...parsed.data.draft, updatedAt: now };
  } else if (parsed.data.action === "publish") {
    const nextPublished = parsed.data.draft ? parsed.data.draft : studio.draft;
    studio.previousPublished = structuredClone(studio.published);
    studio.published = {
      ...structuredClone(nextPublished),
      publishedAt: now,
      publishedBy: auth.user?.email || "admin",
    };
    studio.draft = structuredClone(studio.published);
  } else if (parsed.data.action === "restore") {
    if (!studio.previousPublished) {
      return NextResponse.json(
        { error: "No previous published configuration available to restore." },
        { status: 400 }
      );
    }
    const prev = structuredClone(studio.previousPublished);
    studio.previousPublished = structuredClone(studio.published);
    studio.published = {
      ...prev,
      publishedAt: now,
      publishedBy: auth.user?.email || "admin",
    };
    studio.draft = structuredClone(studio.published);
  }

  const updatedConfig = { ...currentConfig, homepageStudio: studio };
  writeUiConfigSafe(updatedConfig);
  await syncUiConfigToMongo(updatedConfig);

  if (parsed.data.action === "publish" || parsed.data.action === "restore") {
    try {
      revalidatePath("/");
    } catch {}
  }

  return NextResponse.json({ success: true, homepageStudio: studio }, { status: 200 });
}
