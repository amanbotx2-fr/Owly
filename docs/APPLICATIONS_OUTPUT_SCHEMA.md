# Applications Output Schema

`owly applications --json` emits schema version `1`. This schema belongs only to the Applications
command and does not alter Scan, Doctor, Explain, Search, Clean, Report, Packs, or validation JSON.

## Example

```json
{
  "applications": [
    {
      "coveragePercentage": 99.25,
      "id": "Google Chrome",
      "keepBytes": 3661451264,
      "matchedNodes": 287,
      "matchedRules": [
        "chrome-cache",
        "chrome-gpu-cache",
        "chrome-profile-data"
      ],
      "name": "Google Chrome",
      "recoverableBytes": 1513975972,
      "reviewBytes": 0,
      "safeBytes": 1513975972,
      "storageCategories": [
        {
          "category": "application-data",
          "id": "application-data",
          "logicalBytes": 3661451264,
          "matchedNodes": 91,
          "name": "Application Data"
        },
        {
          "category": "cache",
          "id": "cache",
          "logicalBytes": 1513975972,
          "matchedNodes": 196,
          "name": "Cache"
        }
      ],
      "totalBytes": 5175427236,
      "unknownBytes": 0,
      "unknownNodes": 2
    }
  ],
  "command": "applications",
  "detectedApplications": 1,
  "query": null,
  "rootPath": "/Users/example",
  "schemaVersion": 1,
  "totalBytes": 5175427236,
  "unattributedBytes": 0,
  "unattributedNodes": 0
}
```

## Top-level fields

| Field | Type | Meaning |
| --- | --- | --- |
| `schemaVersion` | integer | Applications schema version; currently `1` |
| `command` | string | Always `applications` |
| `rootPath` | string | Standardized analyzed root path |
| `query` | string or null | Optional trimmed application lookup text |
| `detectedApplications` | integer | Applications detected before detail filtering |
| `totalBytes` | integer | Nonoverlapping logical bytes in the scan |
| `unattributedBytes` | integer | Bytes outside any matched application context |
| `unattributedNodes` | integer | Nodes outside any matched application context |
| `applications` | array | All applications, one selected application, or an empty result |

## Application fields

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | string | Exact stable application identifier supplied by rule metadata |
| `name` | string | Rule-authored application name |
| `totalBytes` | integer | Safe + Review + Keep + Unknown attributed bytes |
| `recoverableBytes` | integer | Existing recovery estimates capped to nonoverlapping bytes |
| `safeBytes` | integer | Bytes with Safe to Clean recommendations |
| `reviewBytes` | integer | Bytes requiring review or manual verification |
| `keepBytes` | integer | Bytes with Keep or System Managed recommendations |
| `unknownBytes` | integer | Unclassified bytes beneath the application's matched hierarchy |
| `matchedRules` | string array | Distinct alphabetical authoritative rule identifiers |
| `matchedNodes` | integer | Rule-matched nodes attributed to the application |
| `unknownNodes` | integer | Unmatched descendant nodes within the application context |
| `storageCategories` | array | Rule-category buckets ordered by bytes and name |
| `coveragePercentage` | number | `matchedNodes / (matchedNodes + unknownNodes) × 100` |

## Determinism

Applications sort by total bytes descending and then application name. Categories sort by logical
bytes descending and then category name. JSON keys are sorted by Owly's shared JSON writer. Exact,
prefix, and substring lookup relevance is deterministic and case-insensitive.

All byte values are unsigned logical-byte counts. No ANSI styling, progress output, logging, or
terminal explanations appear in JSON.
