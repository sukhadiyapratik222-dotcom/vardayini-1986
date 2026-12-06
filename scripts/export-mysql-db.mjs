import fs from "node:fs";
import { DatabaseSync } from "node:sqlite";

const db = new DatabaseSync("vardayini-sweet/.data/vardayini_local.db");
const tables = db
  .prepare("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
  .all()
  .map((r) => r.name);

const mapType = (t) => {
  const up = (t || "TEXT").toUpperCase();
  if (up.includes("INT")) return "INT";
  if (up.includes("REAL") || up.includes("FLOAT") || up.includes("DOUBLE")) return "DOUBLE";
  return "LONGTEXT";
};

const esc = (v) => {
  if (v === null || v === undefined) return "NULL";
  if (typeof v === "number") return String(v);
  return "'" + String(v).replace(/\\/g, "\\\\").replace(/'/g, "\\'") + "'";
};

let out = "-- Vardayini Sweet Mart Complete MySQL Export\nSET FOREIGN_KEY_CHECKS=0;\n\n";

for (const t of tables) {
  const colsInfo = db.prepare(`PRAGMA table_info(\`${t}\`)`).all();
  if (!colsInfo.length) continue;

  const colDefs = colsInfo.map((c) => {
    const type = mapType(c.type);
    const pk = c.pk ? " PRIMARY KEY" : "";
    return `  \`${c.name}\` ${type}${pk}`;
  });
  out += `CREATE TABLE IF NOT EXISTS \`${t}\` (\n${colDefs.join(",\n")}\n);\n`;

  const rows = db.prepare(`SELECT * FROM \`${t}\``).all();
  if (rows.length) {
    const cols = colsInfo.map((c) => c.name);
    out += `-- Table: ${t} (${rows.length} rows)\n`;
    for (const r of rows) {
      out += `INSERT IGNORE INTO \`${t}\` (${cols.map((c) => `\`${c}\``).join(", ")}) VALUES (${cols.map((c) => esc(r[c])).join(", ")});\n`;
    }
  }
  out += "\n";
}

out += "SET FOREIGN_KEY_CHECKS=1;\n";

fs.writeFileSync("mysql.db", out, "utf8");
console.log(`Exported ${tables.length} tables to mysql.db (${out.length} bytes):`);
console.log(tables.join(", "));
