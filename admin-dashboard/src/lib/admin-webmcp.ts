export interface AdminPortalTool {
  name: string;
  description: string;
  inputSchema: Record<string, unknown>;
  execute: (input: Record<string, unknown>) => Promise<unknown>;
}

export interface ModelContext {
  registerTool?: (tool: AdminPortalTool) => void | Promise<void>;
}

export function registerAdminPortalTool(
  modelContext: ModelContext | undefined,
  origin: string
): void | Promise<void> {
  if (typeof modelContext?.registerTool !== "function") return;

  return modelContext.registerTool({
    name: "get_admin_portal_info",
    description: "Get public information about the Vardayini admin portal and its access requirements.",
    inputSchema: {
      type: "object",
      properties: {},
      additionalProperties: false,
    },
    execute: async () => ({
      name: "Vardayini Admin Desk",
      url: origin,
      purpose: "Management dashboard for authorized Vardayini Sweet Mart staff.",
      access: "Sign-in is required. This tool does not read or change customer, order, or admin data.",
    }),
  });
}
