import { ensureSeeded } from "@/db/seed";
import { listProducts } from "@/lib/products";
import { NextResponse } from "next/server";

export const dynamic = "force-dynamic";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization",
};

export async function OPTIONS() {
  return new NextResponse(null, { status: 204, headers: CORS_HEADERS });
}

export async function GET(request: Request) {
  await ensureSeeded();
  const { searchParams } = new URL(request.url);
  const rawPage = searchParams.get("page");
  const rawLimit = searchParams.get("limit");
  const parsedPage = rawPage ? Math.max(1, parseInt(rawPage, 10) || 1) : undefined;
  const parsedLimit = rawLimit ? Math.max(1, parseInt(rawLimit, 10) || 20) : undefined;

  const allProducts = await listProducts({
    category: searchParams.get("category") || undefined,
    search: searchParams.get("search") || searchParams.get("q") || undefined,
    sort: searchParams.get("sort") || undefined,
    tag: searchParams.get("tag") || undefined,
    featured: searchParams.get("featured") === "true",
    ids: searchParams.get("ids")
      ? searchParams
          .get("ids")!
          .split(",")
          .map((id) => Number(id.trim()))
          .filter((n) => !isNaN(n) && n > 0)
      : undefined,
  });

  if (parsedPage || parsedLimit) {
    const limit = parsedLimit ?? 20;
    const page = parsedPage ?? 1;
    const total = allProducts.length;
    const totalPages = Math.max(1, Math.ceil(total / limit));
    const offset = (page - 1) * limit;
    const products = allProducts.slice(offset, offset + limit);
    return NextResponse.json(
      {
        products,
        pagination: {
          page,
          limit,
          total,
          totalPages,
          hasMore: page < totalPages,
        },
      },
      { headers: CORS_HEADERS }
    );
  }

  return NextResponse.json({ products: allProducts }, { headers: CORS_HEADERS });
}
