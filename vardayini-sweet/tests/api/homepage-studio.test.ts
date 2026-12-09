import { describe, it, expect, beforeEach } from "vitest";
import { GET, POST } from "@/app/api/ui-config/homepage/route";
import { loginAs, logout, getTestFixtures, buildRequest } from "../helpers";

describe("Homepage Studio API (/api/ui-config/homepage)", () => {
  beforeEach(async () => {
    await logout();
  });

  it("returns published config only for unauthenticated GET", async () => {
    const req = buildRequest({ url: "http://localhost:9449/api/ui-config/homepage" });
    const res = await GET(req);
    expect(res.status).toBe(200);
    const data = await res.json();
    expect(data.published).toBeDefined();
    expect(data.homepageStudio).toBeUndefined();
  });

  it("rejects unauthenticated POST with 401", async () => {
    const req = buildRequest({
      url: "http://localhost:9449/api/ui-config/homepage",
      method: "POST",
      body: { action: "restore" },
    });
    const res = await POST(req);
    expect(res.status).toBe(401);
  });

  it("supports admin GET, save_draft, publish, and restore", async () => {
    const fixtures = await getTestFixtures();
    await loginAs(fixtures.admin.id);

    const getRes = await GET(buildRequest({ url: "http://localhost:9449/api/ui-config/homepage" }));
    expect(getRes.status).toBe(200);
    const getData = await getRes.json();
    expect(getData.homepageStudio).toBeDefined();
    expect(getData.previewToken).toBeTruthy();

    const originalPublishedTemplate = getData.homepageStudio.published.activeTemplate;
    const nextTemplate = originalPublishedTemplate === "warm-cream" ? "classic-royal-navy" : "warm-cream";

    const draft = structuredClone(getData.homepageStudio.draft);
    draft.activeTemplate = nextTemplate;
    draft.templates[nextTemplate].sections.push({
      id: "custom_test_1",
      label: "Test Custom Section",
      enabled: true,
      layoutVariant: "default",
      spacing: "normal",
      isCustom: true,
      content: { title: "Festival Offer", bgStyle: "gold" },
    });

    const saveRes = await POST(
      buildRequest({
        url: "http://localhost:9449/api/ui-config/homepage",
        method: "POST",
        body: { action: "save_draft", draft },
      })
    );
    expect(saveRes.status).toBe(200);
    const saveData = await saveRes.json();
    expect(saveData.homepageStudio.draft.activeTemplate).toBe(nextTemplate);
    expect(saveData.homepageStudio.published.activeTemplate).toBe(originalPublishedTemplate);

    const pubRes = await POST(
      buildRequest({
        url: "http://localhost:9449/api/ui-config/homepage",
        method: "POST",
        body: { action: "publish" },
      })
    );
    expect(pubRes.status).toBe(200);
    const pubData = await pubRes.json();
    expect(pubData.homepageStudio.published.activeTemplate).toBe(nextTemplate);

    const restoreRes = await POST(
      buildRequest({
        url: "http://localhost:9449/api/ui-config/homepage",
        method: "POST",
        body: { action: "restore" },
      })
    );
    expect(restoreRes.status).toBe(200);
    const restoreData = await restoreRes.json();
    expect(restoreData.homepageStudio.published.activeTemplate).toBe(originalPublishedTemplate);
  });
});
