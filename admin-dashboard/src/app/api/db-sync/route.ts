import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { getStoreApiBase, STORE_URL_CONFIG_ERROR } from "@/lib/store-url";

export const dynamic = "force-dynamic";

export async function POST() {
  const storeApiBase = getStoreApiBase().replace(/\/api\/?$/, "");
  if (!storeApiBase) {
    return NextResponse.json({ error: STORE_URL_CONFIG_ERROR }, { status: 503 });
  }

  const cookieStore = await cookies();
  const sessionToken = cookieStore.get("vsm_admin_session")?.value;
  if (!sessionToken) {
    return NextResponse.json({ error: "Unauthorized admin session" }, { status: 401 });
  }

  const headers: Record<string, string> = {
    cookie: `vsm_session=${sessionToken}`,
  };
  const adminKey = process.env.ADMIN_API_KEY || process.env.STORE_ADMIN_KEY;
  if (adminKey) {
    headers["x-admin-key"] = adminKey;
  }

  const fetchListCount = async (path: string, key?: string): Promise<number> => {
    try {
      const res = await fetch(`${storeApiBase}${path}`, { headers, cache: "no-store" });
      if (!res.ok) return 0;
      const data = await res.json();
      if (Array.isArray(data)) return data.length;
      if (key && Array.isArray(data?.[key])) return data[key].length;
      if (Array.isArray(data?.items)) return data.items.length;
      return 0;
    } catch {
      return 0;
    }
  };

  // Trigger quiz auto-tagging for any newly added DB products without overwriting existing ones
  let newlyTagged = 0;
  try {
    const tagRes = await fetch(`${storeApiBase}/api/quiz/tags`, {
      method: "POST",
      headers,
      cache: "no-store",
    });
    if (tagRes.ok) {
      const tagData = await tagRes.json();
      newlyTagged = Number(tagData?.taggedCount || 0);
    }
  } catch {}

  const [products, categories, orders, customers, pages, stores] = await Promise.all([
    fetchListCount("/api/admin/products", "products"),
    fetchListCount("/api/admin/categories", "categories"),
    fetchListCount("/api/admin/orders", "orders"),
    fetchListCount("/api/admin/customers", "customers"),
    fetchListCount("/api/admin/pages", "pages"),
    fetchListCount("/api/admin/stores", "stores"),
  ]);

  return NextResponse.json({
    success: true,
    scannedAt: new Date().toISOString(),
    newlyTagged,
    counts: {
      products,
      categories,
      orders,
      customers,
      pages,
      stores,
    },
  });
}
