import { and, eq, or } from "drizzle-orm";
import { db } from "@/db";
import { wishlistItems } from "@/db/schema";
import { getAuthUser } from "@/lib/auth";

export async function DELETE(_request: Request, context: { params: Promise<{ id: string }> }) {
  const user = await getAuthUser(_request);
  if (!user) return Response.json({ error: "Please log in." }, { status: 401 });
  const { id } = await context.params;
  const targetId = Number(id);
  await db
    .delete(wishlistItems)
    .where(and(or(eq(wishlistItems.id, targetId), eq(wishlistItems.productId, targetId)), eq(wishlistItems.userId, user.id)));
  return Response.json({ ok: true });
}
