"use client";

import { useEffect } from "react";

export function WebMcpRegistrar() {
  useEffect(() => {
    const nav = navigator as Navigator & {
      modelContext?: {
        registerTool?: (tool: {
          name: string;
          description: string;
          inputSchema: Record<string, unknown>;
          execute: (input: Record<string, unknown>) => Promise<unknown>;
        }) => void;
      };
    };
    const reg = nav?.modelContext?.registerTool;
    if (typeof reg !== "function") return;

    try {
      reg.call(nav.modelContext, {
        name: "search_products",
        description: "Search Vardayini Sweet Mart sweets, farsan, and gift boxes.",
        inputSchema: {
          type: "object",
          properties: {
            query: { type: "string", description: "Search keyword (e.g. kaju katli)" },
          },
        },
        execute: async (input) => {
          const q = typeof input?.query === "string" ? input.query.trim() : "";
          const res = await fetch(`/api/products?search=${encodeURIComponent(q)}&limit=10`);
          return res.json();
        },
      });

      reg.call(nav.modelContext, {
        name: "get_stores",
        description: "Get Vardayini Sweet Mart store locations and hours.",
        inputSchema: { type: "object", properties: {} },
        execute: async () => {
          const res = await fetch("/api/stores");
          return res.json();
        },
      });
    } catch {
      // Ignore if browser modelContext rejects duplicate registration
    }
  }, []);

  return null;
}
