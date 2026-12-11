import {
  CORE_SCHEMA,
  constructFromEvents,
  EVENT_ID,
  getScalarValue,
  parseEvents,
  type Event,
  type ScalarEvent,
} from "js-yaml";

const limits = {
  maxDocumentBytes: 128 * 1024,
  maxAliases: 128,
  maxDepth: 64,
  maxMappingEntries: 5_000,
  maxMappingKeyBytes: 4_096,
  maxTotalMergeKeys: 1_000,
} as const;

export type SafeYamlResult =
  | { success: true; data: unknown }
  | {
      success: false;
      error: "YAML_RESOURCE_LIMIT_EXCEEDED" | "INVALID_YAML";
      message: string;
    };

type Frame = { kind: "sequence" } | { kind: "mapping"; expectingKey: boolean };
type Anchor = { kind: "scalar"; keyBytes: number } | { kind: "complex" };

const resourceFailure: SafeYamlResult = {
  success: false,
  error: "YAML_RESOURCE_LIMIT_EXCEEDED",
  message: "YAML document exceeds the permitted processing limits.",
};

const invalidFailure: SafeYamlResult = {
  success: false,
  error: "INVALID_YAML",
  message: "YAML document is invalid.",
};

function isResourceLimitError(error: unknown): boolean {
  return (
    error instanceof Error &&
    /exceeded maxDepth|exceeded maxAliases|exceeded maxTotalMergeKeys/i.test(error.message)
  );
}

function validateEvents(source: string, events: Event[]): boolean {
  const frames: Frame[] = [];
  const anchors = new Map<string, Anchor>();
  let aliases = 0;
  let mappingEntries = 0;

  const beginNode = (kind: Anchor["kind"], keyBytes?: number): boolean => {
    const parent = frames[frames.length - 1];
    if (parent?.kind !== "mapping") return true;

    if (parent.expectingKey) {
      mappingEntries += 1;
      if (mappingEntries > limits.maxMappingEntries) return false;
      if (kind !== "scalar" || keyBytes === undefined || keyBytes > limits.maxMappingKeyBytes) {
        return false;
      }
      parent.expectingKey = false;
      return true;
    }

    if (kind === "scalar") parent.expectingKey = true;
    return true;
  };

  for (const event of events) {
    switch (event.type) {
      case EVENT_ID.DOCUMENT:
        anchors.clear();
        break;
      case EVENT_ID.MAPPING:
      case EVENT_ID.SEQUENCE: {
        const kind = event.type === EVENT_ID.MAPPING ? "mapping" : "sequence";
        if (!beginNode("complex")) return false;
        if (event.anchorStart >= 0 && event.anchorEnd > event.anchorStart) {
          anchors.set(source.slice(event.anchorStart, event.anchorEnd), { kind: "complex" });
        }
        frames.push(kind === "mapping" ? { kind, expectingKey: true } : { kind });
        break;
      }
      case EVENT_ID.SCALAR: {
        const rawScalar = source.slice(event.valueStart, event.valueEnd);
        if (Buffer.byteLength(rawScalar, "utf8") > limits.maxMappingKeyBytes) {
          const parent = frames[frames.length - 1];
          if (parent?.kind === "mapping" && parent.expectingKey) return false;
        }
        const keyBytes = Buffer.byteLength(getScalarValue(source, event as ScalarEvent), "utf8");
        if (!beginNode("scalar", keyBytes)) return false;
        if (event.anchorStart >= 0 && event.anchorEnd > event.anchorStart) {
          anchors.set(source.slice(event.anchorStart, event.anchorEnd), { kind: "scalar", keyBytes });
        }
        break;
      }
      case EVENT_ID.ALIAS: {
        aliases += 1;
        if (aliases > limits.maxAliases) return false;
        const anchor = anchors.get(source.slice(event.anchorStart, event.anchorEnd));
        if (anchor?.kind === "complex") {
          const parent = frames[frames.length - 1];
          if (parent?.kind === "mapping" && parent.expectingKey) return false;
        }
        if (!beginNode("scalar", anchor?.kind === "scalar" ? anchor.keyBytes : undefined)) {
          const parent = frames[frames.length - 1];
          if (parent?.kind !== "mapping" || !parent.expectingKey || anchor) return false;
        }
        break;
      }
      case EVENT_ID.POP: {
        frames.pop();
        const parent = frames[frames.length - 1];
        if (parent?.kind === "mapping" && !parent.expectingKey) parent.expectingKey = true;
        break;
      }
    }
  }

  return true;
}

export function parseSafeYaml(source: string): SafeYamlResult {
  if (Buffer.byteLength(source, "utf8") > limits.maxDocumentBytes) return resourceFailure;

  try {
    const events = parseEvents(source, { maxDepth: limits.maxDepth });
    if (!validateEvents(source, events)) return resourceFailure;

    const documents = constructFromEvents(events, {
      source,
      schema: CORE_SCHEMA,
      maxAliases: limits.maxAliases,
      maxTotalMergeKeys: limits.maxTotalMergeKeys,
    });

    if (documents.length !== 1 || documents[0] === undefined) return invalidFailure;
    return { success: true, data: documents[0] };
  } catch (error) {
    return isResourceLimitError(error) ? resourceFailure : invalidFailure;
  }
}
