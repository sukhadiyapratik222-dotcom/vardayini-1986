import { NextRequest, NextResponse } from "next/server";

export function proxy(request: NextRequest) {
  // 1. Handle CORS OPTIONS preflight requests for API routes
  if (request.nextUrl.pathname.startsWith("/api/") && request.method === "OPTIONS") {
    return new NextResponse(null, {
      status: 204,
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, PATCH, OPTIONS, HEAD",
        "Access-Control-Allow-Headers":
          "Content-Type, Authorization, cookie, accept, x-cart-session-id, x-coupon-code, x-guest-token",
        "Access-Control-Max-Age": "86400",
      },
    });
  }

  // 2. Protected customer routes: redirect unauthenticated visitors to /login with returnTo
  // (Checkout remains accessible for guest checkout without forcing login prematurely)
  const pathname = request.nextUrl.pathname;
  if (pathname === "/account" || pathname.startsWith("/account/")) {
    const hasSessionCookie = Boolean(request.cookies.get("vs_session")?.value);
    if (!hasSessionCookie) {
      const loginUrl = new URL("/login", request.url);
      loginUrl.searchParams.set("returnTo", `${pathname}${request.nextUrl.search}`);
      return NextResponse.redirect(loginUrl);
    }
  }

  // 3. Ensure a persistent guest cart cookie (vs_cart) exists on all requests
  // Reuse any incoming x-cart-session-id header and forward newly generated IDs to the route handler
  const existingCartCookie = request.cookies.get("vs_cart")?.value;
  const headerSessionId = request.headers.get("x-cart-session-id")?.trim();
  let response: NextResponse;

  if (!existingCartCookie) {
    const cartSessionId = headerSessionId || crypto.randomUUID().replace(/-/g, "");
    const reqHeaders = new Headers(request.headers);
    if (!headerSessionId) {
      reqHeaders.set("x-cart-session-id", cartSessionId);
    }
    response = NextResponse.next({ request: { headers: reqHeaders } });
    response.cookies.set("vs_cart", cartSessionId, {
      httpOnly: true,
      sameSite: "lax",
      secure: process.env.NODE_ENV === "production",
      path: "/",
      maxAge: 60 * 60 * 24 * 30,
    });
  } else {
    response = NextResponse.next();
  }

  // 4. Attach CORS headers to all API route responses
  if (request.nextUrl.pathname.startsWith("/api/")) {
    response.headers.set("Access-Control-Allow-Origin", "*");
    response.headers.set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, PATCH, OPTIONS, HEAD");
    response.headers.set(
      "Access-Control-Allow-Headers",
      "Content-Type, Authorization, cookie, accept, x-cart-session-id, x-coupon-code, x-guest-token"
    );
  }

  return response;
}

export default proxy;

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|images/).*)"],
};
