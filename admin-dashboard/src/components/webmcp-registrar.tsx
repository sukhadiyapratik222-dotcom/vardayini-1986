"use client";

import { useEffect } from "react";
import {
  registerAdminPortalTool,
  type ModelContext,
} from "@/lib/admin-webmcp";

export function WebMcpRegistrar() {
  useEffect(() => {
    const modelContext = (navigator as Navigator & { modelContext?: ModelContext }).modelContext;
    try {
      Promise.resolve(registerAdminPortalTool(modelContext, window.location.origin)).catch((error: unknown) => {
        console.error("[WebMCP] Could not register admin portal info tool:", error);
      });
    } catch (error) {
      console.error("[WebMCP] Could not register admin portal info tool:", error);
    }
  }, []);

  return null;
}
