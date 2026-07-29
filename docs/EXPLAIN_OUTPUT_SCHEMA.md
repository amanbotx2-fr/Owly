# Explain Output Schema

`owly explain <path> --json` emits a standalone, versioned JSON document. Version 1 is a
presentation of the requested scan root's existing `IntelligenceAnalysis`; it does not run a second
scan, perform rule matching, or infer missing metadata.

## Versioning

- `schemaVersion` is `1`.
- `command` is always `"explain"`.
- Future compatible additions may introduce optional fields.
- Existing version-one fields and enum values will not be renamed or reinterpreted.
- A breaking change requires a new schema version.

## Classified-path example

```json
{
  "classification": {
    "application": "Xcode",
    "category": "build-artifact",
    "deletionSafety": "safe-to-delete",
    "ownership": "Apple"
  },
  "command": "explain",
  "confidence": {
    "level": "high",
    "value": 0.95
  },
  "explanation": {
    "cleanupStrategy": "Remove it when Xcode is not building.",
    "purpose": "Stores reproducible Xcode build products.",
    "source": "rule-metadata",
    "summary": "Xcode generated this derived build data."
  },
  "matchedRule": {
    "identifier": "xcode-derived-data",
    "source": "declarative-rule"
  },
  "path": "/Users/test/Library/Developer/Xcode/DerivedData",
  "recommendations": [
    {
      "kind": "safe-to-clean",
      "title": "Safe to clean"
    }
  ],
  "recoverableStorage": {
    "availability": "available",
    "bytes": 4096
  },
  "risk": "safe",
  "schemaVersion": 1,
  "status": "classified"
}
```

## Unknown-path example

An existing path with no rule-backed analysis is successful and explicitly unknown:

```json
{
  "command": "explain",
  "explanation": {
    "source": "classification-status",
    "summary": "No matching rule was found for the requested path."
  },
  "path": "/Users/test/Mystery",
  "recommendations": [],
  "recoverableStorage": {
    "availability": "unavailable"
  },
  "schemaVersion": 1,
  "status": "unknown",
  "unknownReason": "No matching rule was found for the requested path."
}
```

Unknown output omits `classification`, `confidence`, `risk`, and `matchedRule`. It also omits
`recoverableStorage.bytes`: an unavailable estimate is not represented as a zero-byte estimate.

## Fields

| Field | Type | Meaning |
| --- | --- | --- |
| `schemaVersion` | integer | Explain schema version; `1` in this release. |
| `command` | string | Stable discriminator, always `explain`. |
| `path` | string | Standardized path returned as the scan root. |
| `status` | string | `classified` or `unknown`. |
| `classification` | object, optional | Existing application, category, ownership, and deletion-safety metadata. |
| `explanation` | object | Deterministic text and its public provenance. |
| `confidence` | object, optional | Original rule confidence plus its display band. |
| `risk` | string, optional | `safe`, `review`, or `critical`. |
| `recommendations` | array | Structured outcomes for the requested path only. |
| `recoverableStorage` | object | Availability plus logical bytes when available. |
| `matchedRule` | object, optional | Stable rule identifier and source category. |
| `unknownReason` | string, optional | Present only when `status` is `unknown`. |

### Classification

`deletionSafety` is one of:

- `safe-to-delete`: the authoritative rule explicitly sets `safeToDelete`.
- `not-declared-safe`: rule metadata does not authorize deletion.

The latter is deliberately not described as unsafe; Explain does not infer beyond existing rule
metadata.

### Confidence

`confidence.value` is copied unchanged from validated rule metadata. Its deterministic band is:

- `high`: value greater than or equal to `0.9`
- `medium`: value greater than or equal to `0.75` and less than `0.9`
- `low`: value less than `0.75`

### Recommendations

Version 1 emits the existing Intelligence Engine recommendation order and maps outcomes to:

- `keep`
- `safe-to-clean`
- `requires-review`
- `system-managed`

The Intelligence Engine's `review` and `requires-manual-verification` outcomes are both presented as
`requires-review`; this is presentation grouping, not new analysis.

### Matched rule

`matchedRule.source` is `declarative-rule`. An optional `matchType` field is reserved for a future
`StorageAnalysis` contract that exposes this public metadata. Version 1 does not reconstruct it from
raw patterns, so the field is omitted.

## Determinism and scope

- The command calls `StorageEngine.analyze(path:)` once.
- Only the scan root with the same node identifier and path is eligible for output.
- Descendant classifications are never substituted for an unknown requested root.
- JSON keys are encoded in sorted order.
- Recommendation order is inherited unchanged from existing intelligence.
- No filesystem path other than the requested root is disclosed.

Missing paths and permission failures remain typed command errors and therefore use the existing
generic JSON error document rather than this success schema.
