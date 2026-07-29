# Search Output Schema

`owly search <query> --json` emits a standalone, versioned JSON document. Version 1 filters one
immutable `StorageAnalysis` for the current working directory. Search does not perform a second
filesystem search, invoke rule matching, or generate new intelligence.

## Versioning

- `schemaVersion` is `1`.
- `command` is always `"search"`.
- Future compatible additions may introduce optional fields.
- Existing version-one fields and enum values will not be renamed or reinterpreted.
- A breaking change requires a new schema version.

## Example

```json
{
  "command": "search",
  "filters": {
    "category": "cache",
    "risk": "safe"
  },
  "query": "docker",
  "results": [
    {
      "application": "Docker Desktop",
      "category": "cache",
      "confidence": 0.95,
      "deletionSafety": "safe-to-delete",
      "explanation": "Docker generated this reproducible cache data.",
      "name": "Docker",
      "nodeKind": "folder",
      "ownership": "Docker Inc.",
      "path": "/Users/test/Library/Caches/Docker",
      "recommendations": [
        "safe-to-clean"
      ],
      "recoverableBytes": 4096,
      "relevance": "exact-name",
      "risk": "safe"
    }
  ],
  "rootPath": "/Users/test",
  "schemaVersion": 1,
  "totalResults": 1
}
```

An unknown query succeeds with `totalResults` set to `0` and an empty `results` array.

## Top-level fields

| Field | Type | Meaning |
| --- | --- | --- |
| `schemaVersion` | integer | Search schema version; `1` in this release. |
| `command` | string | Stable discriminator, always `search`. |
| `rootPath` | string | Root path of the analyzed `ScanNode` hierarchy. |
| `query` | string | Trimmed query, preserved with the caller's original case. |
| `filters` | object | Metadata filters applied with AND semantics. |
| `totalResults` | integer | Number of entries in `results`. |
| `results` | array | Matching nodes in deterministic relevance and path order. |

## Filters

Every filter is optional and omitted when it is not selected:

| Field | Values | Behavior |
| --- | --- | --- |
| `risk` | `safe`, `review`, `critical` | Requires identical existing risk metadata. |
| `recommendation` | `keep`, `safe-to-clean`, `requires-review`, `system-managed` | Requires the existing recommendations to contain the selected presentation group. |
| `owner` | string | Case-insensitive substring match against existing ownership metadata. |
| `category` | Rule category string | Requires identical existing category metadata. |

Nodes without the metadata required by a selected filter are excluded. When multiple filters are
provided, all of them must match.

## Result fields

| Field | Type | Meaning |
| --- | --- | --- |
| `path` | string | Full immutable path from the scan result. |
| `name` | string | File or directory name. |
| `nodeKind` | string | `file` or `folder`. |
| `relevance` | string | `exact-name`, `prefix`, or `substring`. |
| `application` | string, optional | Existing application classification. |
| `category` | string, optional | Existing rule category. |
| `ownership` | string, optional | Existing declared owner. |
| `recommendations` | array | Existing recommendations mapped to stable presentation groups. |
| `risk` | string, optional | Existing `safe`, `review`, or `critical` risk. |
| `recoverableBytes` | integer, optional | Existing deterministic recovery estimate, including a valid zero. |
| `explanation` | string, optional | Existing deterministic intelligence summary. |
| `confidence` | number, optional | Existing rule-authored confidence. |
| `deletionSafety` | string, optional | `safe-to-delete` or `not-declared-safe`. |

Unknown nodes remain searchable by path and name. Their unavailable classification fields are
omitted, their recommendations array is empty, and no metadata is invented.

Version 1 groups both Intelligence Engine `review` and `requires-manual-verification`
recommendations as `requires-review`. This is presentation grouping only.

## Matching and ordering

Matching is case-insensitive and uses fixed POSIX lowercasing. The query is compared with:

- full path
- complete file or directory name
- existing application name
- existing category in both its stable identifier and human-readable form

Results are ordered by:

1. complete node-name equality
2. a query prefix in any searchable field
3. a query substring in any searchable field
4. case-insensitive alphabetical path
5. original path as the final deterministic tie-breaker

The query does not match owner, risk, recommendation, explanation, confidence, or rule internals.
Those values are available only as result metadata or explicit filters.

## Determinism and scope

- The command calls `StorageEngine.analyze(path:)` exactly once for the injected current directory.
- Filtering occurs only over the returned immutable `StorageAnalysis`.
- Intelligence is joined to nodes by stable node identifier.
- JSON keys are encoded in sorted order.
- Result ordering and recommendation ordering are stable.
- No Scanner, Tree Engine, Rule Engine, or Intelligence Engine component is constructed by Search.

Missing permissions and other analysis failures use the existing typed CLI error document instead
of this success schema.
