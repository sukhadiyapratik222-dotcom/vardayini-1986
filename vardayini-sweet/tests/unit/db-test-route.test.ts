import { beforeEach, describe, expect, it, vi } from "vitest";

const { query, getMysqlConfigurationError } = vi.hoisted(() => ({
  query: vi.fn(),
  getMysqlConfigurationError: vi.fn(),
}));

vi.mock("@/lib/mysql", () => ({
  dbPool: { query },
  getMysqlConfigurationError,
}));

import { GET } from "../../src/app/api/db-test/route";

describe("GET /api/db-test", () => {
  beforeEach(() => {
    query.mockReset();
    getMysqlConfigurationError.mockReset().mockReturnValue(null);
  });

  it("runs a read-only connectivity query", async () => {
    query.mockResolvedValue([[{ connected: 1 }], []]);
    const response = await GET();

    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      success: true,
      database: "connected",
      result: [{ connected: 1 }],
    });
    expect(query).toHaveBeenCalledWith("SELECT 1 AS connected");
  });

  it("does not query or expose details when config is incomplete", async () => {
    getMysqlConfigurationError.mockReturnValue("internal config detail");
    const response = await GET();

    expect(response.status).toBe(503);
    expect(await response.json()).toEqual({
      success: false,
      error: "Database configuration is incomplete.",
    });
    expect(query).not.toHaveBeenCalled();
  });

  it("returns a generic error if MySQL is unreachable", async () => {
    query.mockRejectedValue(Object.assign(new Error("secret-bearing internal details"), { code: "ECONNREFUSED" }));
    const response = await GET();

    expect(response.status).toBe(500);
    expect(await response.json()).toEqual({
      success: false,
      error: "Database connection failed.",
    });
  });
});
