import { NextResponse } from "next/server";
import { dbPool, getMysqlConfigurationError } from "@/lib/mysql";

export const dynamic = "force-dynamic";

export async function GET() {
  const configurationError = getMysqlConfigurationError();
  if (configurationError) {
    return NextResponse.json(
      { success: false, error: "Database configuration is incomplete." },
      { status: 503, headers: { "Cache-Control": "no-store" } }
    );
  }

  try {
    const [rows] = await dbPool.query("SELECT 1 AS connected");
    return NextResponse.json(
      { success: true, database: "connected", result: rows },
      { headers: { "Cache-Control": "no-store" } }
    );
  } catch (error) {
    const code = (error as { code?: string })?.code;
    console.error("[Database test] MySQL connection failed:", { code });
    return NextResponse.json(
      { success: false, error: "Database connection failed." },
      { status: 500, headers: { "Cache-Control": "no-store" } }
    );
  }
}
