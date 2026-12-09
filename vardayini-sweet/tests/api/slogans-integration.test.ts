import { describe, it, expect, beforeEach } from "vitest";
import { GET as getCurrentSlogan } from "@/app/api/slogans/current/route";
import { GET as getSloganArchive } from "@/app/api/slogans/archive/route";
import { GET as getAdminSlogans } from "@/app/api/admin/slogans/route";
import { loginAs, logout, getTestFixtures, buildRequest } from "../helpers";

describe("Weekly Slogan Integration Tests", () => {
  beforeEach(async () => {
    await logout();
  });

  it("GET /api/slogans/current returns active weekly slogan", async () => {
    const res = await getCurrentSlogan();
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.ok).toBe(true);
    expect(json.data).toBeDefined();
    expect(typeof json.data.text).toBe("string");
    expect(json.data.settings).toBeDefined();
  });

  it("GET /api/slogans/archive returns past slogans", async () => {
    const res = await getSloganArchive();
    expect(res.status).toBe(200);
    const json = await res.json();
    expect(json.ok).toBe(true);
  });

  it("GET /api/admin/slogans enforces admin auth", async () => {
    const unauthRes = await getAdminSlogans(
      buildRequest({ url: "http://localhost:9449/api/admin/slogans" })
    );
    expect(unauthRes.status).toBe(401);

    const fixtures = await getTestFixtures();
    await loginAs(fixtures.admin.id);
    const authRes = await getAdminSlogans(
      buildRequest({ url: "http://localhost:9449/api/admin/slogans" })
    );
    expect(authRes.status).toBe(200);
  });
});
