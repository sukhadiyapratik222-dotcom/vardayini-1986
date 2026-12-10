import { describe, expect, it } from "vitest";
import { registerAdminPortalTool } from "../../../admin-dashboard/src/lib/admin-webmcp";

describe("admin WebMCP tool", () => {
  it("registers a read-only public portal info tool", async () => {
    const tools: Array<{
      name: string;
      execute: (input: Record<string, unknown>) => Promise<unknown>;
    }> = [];
    await registerAdminPortalTool(
      {
        registerTool: (tool) => {
          tools.push(tool);
        },
      },
      "https://admin.example.com"
    );

    expect(tools).toHaveLength(1);
    expect(tools[0].name).toBe("get_admin_portal_info");
    await expect(tools[0].execute({})).resolves.toMatchObject({
      url: "https://admin.example.com",
      access: expect.stringContaining("does not read or change"),
    });
  });

  it("does nothing when WebMCP is unavailable", () => {
    expect(registerAdminPortalTool(undefined, "https://admin.example.com")).toBeUndefined();
  });
});
