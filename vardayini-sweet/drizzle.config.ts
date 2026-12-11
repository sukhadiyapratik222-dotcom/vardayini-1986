import { defineConfig } from "drizzle-kit";

export default defineConfig({
  dialect: "mysql",
  schema: "./src/db/schema.ts",
  out: "./drizzle-mysql",
  dbCredentials: {
    host: process.env.DB_HOST || process.env.MYSQL_HOST || "127.0.0.1",
    port: Number(process.env.DB_PORT || process.env.MYSQL_PORT || 3306),
    user: process.env.DB_USER || process.env.MYSQL_USER || "",
    password: process.env.DB_PASSWORD ?? process.env.MYSQL_PASSWORD ?? "",
    database: process.env.DB_NAME || process.env.MYSQL_DATABASE || "",
  },
});
