# Clean Output Schema

`owly clean --json` emits a standalone, versioned JSON document. Version 1 creates a conservative
cleanup plan from one immutable `StorageAnalysis`. The default and explicit `--dry-run` modes never
remove files. `--apply` performs a second analysis before attempting any deletion.

## Versioning

- `schemaVersion` is `1`.
- `command` is always `"clean"`.
- Future compatible additions may introduce optional fields.
- Existing version-one fields and enum values will not be renamed or reinterpreted.
- A breaking change requires a new schema version.

## Dry-run example

```json
{
  "command": "clean",
  "mode": "dry-run",
  "path": "/Users/test",
  "plan": {
    "estimatedRecoverableBytes": 4096,
    "itemCount": 1,
    "items": [
      {
        "estimatedRecoverableBytes": 4096,
        "path": "/Users/test/Library/Caches/Example",
        "reason": "Example generated this reproducible cache.",
        "risk": "safe"
      }
    ]
  },
  "recommendation": "safe",
  "schemaVersion": 1
}
```

The `execution` field is absent in dry-run mode.

## Apply example

```json
{
  "command": "clean",
  "execution": {
    "deletedCount": 1,
    "deletedItems": [
      {
        "path": "/Users/test/Library/Caches/Example",
        "recoveredBytes": 4096
      }
    ],
    "failedCount": 1,
    "failedItems": [
      {
        "path": "/Users/test/Library/Caches/Locked",
        "reason": "deletion-failed"
      }
    ],
    "recoveredBytes": 4096,
    "skippedCount": 1,
    "skippedItems": [
      {
        "path": "/Users/test/Library/Caches/Stale",
        "reason": "no-longer-qualifies"
      }
    ]
  },
  "mode": "apply",
  "path": "/Users/test",
  "plan": {
    "estimatedRecoverableBytes": 12288,
    "itemCount": 3,
    "items": [
      {
        "estimatedRecoverableBytes": 4096,
        "path": "/Users/test/Library/Caches/Example",
        "reason": "Example generated this reproducible cache.",
        "risk": "safe"
      },
      {
        "estimatedRecoverableBytes": 4096,
        "path": "/Users/test/Library/Caches/Locked",
        "reason": "Locked generated this reproducible cache.",
        "risk": "safe"
      },
      {
        "estimatedRecoverableBytes": 4096,
        "path": "/Users/test/Library/Caches/Stale",
        "reason": "Stale generated this reproducible cache.",
        "risk": "safe"
      }
    ]
  },
  "recommendation": "safe",
  "schemaVersion": 1
}
```

## Top-level fields

| Field | Type | Meaning |
| --- | --- | --- |
| `schemaVersion` | integer | Clean schema version; `1` in this release. |
| `command` | string | Stable discriminator, always `clean`. |
| `mode` | string | `dry-run` or `apply`. |
| `path` | string | Root path returned by the initial analysis. |
| `recommendation` | string | Selection policy; only `safe` is supported in version 1. |
| `plan` | object | Immutable plan produced from the initial analysis. |
| `execution` | object, optional | Per-item apply results; omitted for dry runs. |

## Plan fields

| Field | Type | Meaning |
| --- | --- | --- |
| `itemCount` | integer | Number of nonoverlapping planned deletions. |
| `estimatedRecoverableBytes` | integer | Saturating sum of the planned recovery estimates. |
| `items` | array | Planned items ordered by full path, then stable item identifier. |

Each planned item contains:

| Field | Type | Meaning |
| --- | --- | --- |
| `path` | string | Existing immutable matched path proposed for deletion. |
| `reason` | string | Existing rule-authored recommendation details. |
| `risk` | string | Existing risk; always `safe` under the version-one policy. |
| `estimatedRecoverableBytes` | integer | Existing deterministic recovery estimate. |

## Execution fields

| Field | Type | Meaning |
| --- | --- | --- |
| `recoveredBytes` | integer | Saturating sum of refreshed estimates for successful deletions. |
| `deletedCount` | integer | Number of successful deletions. |
| `skippedCount` | integer | Number of stale items skipped before deletion. |
| `failedCount` | integer | Number of isolated deletion failures. |
| `deletedItems` | array | Successful items in original plan order. |
| `skippedItems` | array | Stale items in original plan order. |
| `failedItems` | array | Failed items in original plan order. |

Deleted items contain `path` and `recoveredBytes`. Skipped items contain `path` and one of:

- `no-longer-exists`: the path was absent immediately before its deletion attempt.
- `no-longer-qualifies`: refreshed analysis no longer selected the path.

Failed items contain `path` and the stable public reason `deletion-failed`. Raw Foundation and
filesystem errors are never serialized.

## Planning policy

Version 1 plans a node only when all of the following are true in the existing intelligence:

- at least one recommendation is `safe-to-clean`;
- no recommendation is `keep`, `review`, `requires-manual-verification`, or `system-managed`;
- `safeToDelete` is true;
- risk is `safe`;
- category is not `system`; and
- ownership is known.

When an eligible directory is selected, its descendants are not added separately. This makes the
plan nonoverlapping and prevents duplicate recovery estimates. Planning never scans, matches rules,
or creates new intelligence.

## Apply safety and determinism

- Dry run is the default; deletion requires the explicit `--apply` flag.
- `--dry-run` and `--apply` are mutually exclusive.
- Apply calls `StorageEngine.analyze(path:)` a second time.
- Every initially planned path must still exist and appear in the refreshed safe plan.
- Only the stale item is skipped; remaining safe items continue.
- One deletion failure is recorded without aborting the other items.
- Apply never retries a failed deletion.
- JSON keys are encoded in sorted order.
- Plan and result arrays preserve deterministic plan order.

Analysis failures use the existing typed CLI error document and deterministic exit code. Per-item
deletion failures are successful command results with failure entries because the remaining safe
items were still processed.
