import { spawnSync } from "node:child_process";
import { describe, expect, it } from "vitest";
import { parseSafeYaml } from "../../src/lib/safe-yaml";

const resourceError = {
  success: false,
  error: "YAML_RESOURCE_LIMIT_EXCEEDED",
  message: "YAML document exceeds the permitted processing limits.",
};

describe("bounded YAML parsing", () => {
  it("accepts normal YAML", () => {
    expect(parseSafeYaml("name: Vardayini\nitems:\n  - one\n  - two\n")).toEqual({
      success: true,
      data: { name: "Vardayini", items: ["one", "two"] },
    });
  });

  it("accepts a large document that remains within limits", () => {
    const source = Array.from({ length: 1_000 }, (_, index) => `key${index}: value`).join("\n");
    const result = parseSafeYaml(source);
    expect(result.success).toBe(true);
  });

  it("rejects documents with too many mapping entries", () => {
    const source = Array.from({ length: 5_001 }, (_, index) => `key${index}: value`).join("\n");
    expect(parseSafeYaml(source)).toEqual(resourceError);
  });

  it("rejects nesting beyond the configured depth", () => {
    const source = `anchor: &value scalar\nnested: ${"[".repeat(65)}*value${"]".repeat(65)}`;
    expect(parseSafeYaml(source)).toEqual(resourceError);
  });

  it("rejects repeated aliases in flat sequence mapping keys in a memory-limited child", () => {
    const scalar = "x".repeat(64 * 1024);
    const aliases = Array.from({ length: 1_024 }, () => "*anchor").join(", ");
    const source = `base: &anchor "${scalar}"\n? [${aliases}]\n: value\n`;
    const child = spawnSync(
      process.execPath,
      [
        "--max-old-space-size=48",
        "-e",
        `const fs=require("node:fs");const yaml=require("js-yaml");const input=fs.readFileSync(0,"utf8");try{yaml.load(input);process.stdout.write("accepted");process.exitCode=2}catch(error){process.stdout.write(JSON.stringify({name:error.name,reason:error.reason}))}`,
      ],
      { input: source, encoding: "utf8", timeout: 5_000, maxBuffer: 8_192 }
    );

    expect(child.error).toBeUndefined();
    expect(child.status).toBe(0);
    expect(child.stdout).toContain('"name":"YAMLException"');
  });

  it("rejects multiple unique complex mapping keys", () => {
    expect(parseSafeYaml("? [first, key]\n: one\n? [second, key]\n: two\n")).toEqual(resourceError);
  });

  it("rejects duplicate mapping keys", () => {
    expect(parseSafeYaml("name: first\nname: second\n")).toEqual({
      success: false,
      error: "INVALID_YAML",
      message: "YAML document is invalid.",
    });
  });

  it("rejects overlong normalized mapping keys", () => {
    expect(parseSafeYaml(`${"k".repeat(4_097)}: value\n`)).toEqual(resourceError);
  });

  it("rejects documents above the input-size limit before parsing", () => {
    expect(parseSafeYaml(`value: ${"x".repeat(128 * 1024)}\n`)).toEqual(resourceError);
  });

  it("rejects excessive alias references", () => {
    const aliases = Array.from({ length: 129 }, () => "  - *value").join("\n");
    expect(parseSafeYaml(`anchor: &value scalar\nitems:\n${aliases}\n`)).toEqual(resourceError);
  });

  it("rejects malformed YAML with a controlled error", () => {
    expect(parseSafeYaml("key: [unterminated\n")).toEqual({
      success: false,
      error: "INVALID_YAML",
      message: "YAML document is invalid.",
    });
  });
});
