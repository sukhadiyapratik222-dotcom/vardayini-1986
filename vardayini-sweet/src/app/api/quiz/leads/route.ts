import { NextRequest } from "next/server";
import { db } from "@/db";
import { quizLeads } from "@/db/schema";
import { desc, lt } from "drizzle-orm";

export const dynamic = "force-dynamic";

function safeParseJson<T>(raw: string | null | undefined, fallback: T): T {
  if (!raw) return fallback;
  try {
    return JSON.parse(raw) as T;
  } catch {
    return fallback;
  }
}

export async function GET() {
  try {
    const cutoff = new Date(Date.now() - 24 * 60 * 60 * 1000);
    await db.delete(quizLeads).where(lt(quizLeads.createdAt, cutoff));

    const leads = await db
      .select()
      .from(quizLeads)
      .orderBy(desc(quizLeads.createdAt))
      .limit(100);

    return Response.json({
      success: true,
      leads: leads.map((l) => ({
        id: l.id,
        name: l.name || "Anonymous Sweet Lover",
        phone: l.phone || "-",
        email: l.email || "-",
        marketingConsent: Boolean(l.marketingConsent),
        personalitySlug: l.personalitySlug || "standard",
        answers: safeParseJson<Record<string, any>>(l.answers, {}),
        matchedProductIds: safeParseJson<number[]>(l.matchedProductIds, []),
        createdAt: l.createdAt ? new Date(l.createdAt).toISOString() : new Date().toISOString(),
      })),
      totalCount: leads.length,
    });
  } catch (err: any) {
    return Response.json({ error: err.message || "Failed to load leads" }, { status: 500 });
  }
}

