# Owly Doctor JSON Schema

Version: 1

The `owly doctor --json` response is a standalone, versioned JSON document produced through the
shared `OutputWriter` abstraction. It contains aggregate health information derived only from the
existing `StorageAnalysis` returned by `StorageEngine.analyze(path:)`.

Doctor never lists individual files, reruns analysis, or inspects the filesystem independently.

## Versioning

`schemaVersion` identifies the payload contract. Adding optional fields is backward compatible.
Renaming fields, changing field types, changing score semantics, or removing fields requires a new
schema version.

## Schema

```json
{
  "command": "doctor",
  "confidence": {
    "high": 1,
    "low": 1,
    "lowPercent": 50,
    "medium": 0,
    "total": 2
  },
  "durations": {
    "analysisSeconds": 1.25,
    "scanSeconds": 0.75
  },
  "healthScore": {
    "base": 100,
    "penalties": {
      "criticalRisk": 0,
      "diskFullness": 0,
      "lowConfidence": 10,
      "recoverableStorage": 10,
      "reviewRequired": 3,
      "unknownOwnership": 10
    },
    "value": 67
  },
  "overallHealth": "needs-attention",
  "path": "/developer",
  "recommendations": {
    "keep": 0,
    "requiresReview": 1,
    "safeToClean": 1,
    "systemManaged": 0,
    "total": 2
  },
  "risks": {
    "critical": 0,
    "review": 1,
    "safe": 1,
    "total": 2
  },
  "schemaVersion": 1,
  "storage": {
    "analyzedNodes": 2,
    "fileCount": 3,
    "folderCount": 1,
    "logicalBytes": 1000,
    "recoverableBytes": 400,
    "recoverablePercent": 40,
    "unknownNodes": 2,
    "unknownPercent": 50,
    "volumeCapacityBytes": 1000,
    "volumeFreeBytes": 250,
    "volumeUsedBytes": 750,
    "volumeUsedPercent": 75
  },
  "warnings": [
    {
      "code": "unknown-ownership",
      "message": "2 nodes have unknown ownership."
    }
  ]
}
```

## Health Score Version 1

The score starts at 100. Six independently calculated penalties are subtracted, and the final
value is clamped to the inclusive range `0...100`.

```text
score = clamp(
  100
  - criticalRisk
  - reviewRequired
  - unknownOwnership
  - lowConfidence
  - recoverableStorage
  - diskFullness,
  0...100
)
```

The penalty values are:

| Factor | Version-one penalty |
| --- | --- |
| Critical risk | 20 points per critical classification, capped at 40 |
| Review required | 3 points per `review` or `requires-manual-verification` recommendation, capped at 15 |
| Unknown ownership | 0 when none; 5 for more than 0% through 25%; 10 for more than 25% through 50%; 15 above 50% |
| Low confidence | 0 when none; 5 for more than 0% through 25%; 10 for more than 25% through 50%; 15 above 50% |
| Recoverable storage | 0 below 10%; 5 from 10% to below 25%; 10 from 25% to below 50%; 15 at or above 50% |
| Disk fullness | 0 below 80% or unavailable; 5 from 80% to below 90%; 15 from 90% to below 95%; 30 at or above 95% |

Percentages are calculated from immutable aggregate values already present in `StorageAnalysis`.
They are clamped from zero through 100 and rounded to two decimal places before scoring.

## Overall Health

Overall health is deterministic:

- `critical` when the score is below 50, any classification has critical risk, or volume use is at
  least 95%.
- `needs-attention` when the score is from 50 through 79 and no critical override applies.
- `healthy` when the score is from 80 through 100 and no critical override applies.

## Confidence Bands

Doctor groups rule-authored confidence without changing it:

- `low`: below 0.75
- `medium`: 0.75 up to, but not including, 0.9
- `high`: 0.9 or greater

## Recommendation Groups

- `safeToClean`: `safe-to-clean`
- `requiresReview`: `review` plus `requires-manual-verification`
- `keep`: `keep`
- `systemManaged`: `system-managed`

## Warnings

Warnings use a fixed order and never contain file paths:

1. `critical-risk`
2. `disk-nearly-full` at 90% volume use or higher
3. `unknown-ownership`
4. `low-confidence`
5. `large-recoverable-opportunity` at 25% recoverable logical storage or higher
6. `no-matching-rules` when a nonempty scan has no analyzed nodes

## Field Semantics

- `durations.analysisSeconds`: Entire StorageEngine analysis measured by the CLI, in seconds.
- `durations.scanSeconds`: Filesystem discovery duration reported by the scanner, in seconds.
- `storage.logicalBytes`: Logical bytes represented by the scan tree.
- `storage.recoverableBytes`: Sum of existing per-node deterministic recovery estimates.
- `storage.recoverablePercent`: Recoverable bytes divided by logical bytes.
- `storage.analyzedNodes`: Nodes carrying existing Intelligence Engine output.
- `storage.unknownNodes`: Nodes without deterministic rule ownership.
- `storage.volumeUsedPercent`: Used bytes divided by volume capacity; omitted when capacity is zero.
- `risks`: Counts of analyzed nodes by existing declared risk.
- `recommendations`: Counts of existing structured recommendation outcomes.
- `confidence`: Counts of analyzed nodes by rule-authored confidence.

All byte and count fields are unsigned integer values. Durations are raw seconds. JSON keys are
encoded in deterministic sorted order. `--pretty` changes indentation only.
