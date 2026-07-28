# Owly Scan JSON Schema

Version: 1

The `owly scan --json` response is a standalone, versioned JSON document. It is rendered through
the shared `OutputWriter` abstraction with deterministic key ordering.

## Versioning

`schemaVersion` identifies the payload contract. Adding optional fields is backward compatible.
Renaming fields, changing field types, or removing fields requires a new schema version.

## Schema

```json
{
  "command": "scan",
  "durations": {
    "analysisSeconds": 1.25,
    "scanSeconds": 0.75
  },
  "highestRisk": "safe",
  "nodes": {
    "analyzed": 1,
    "files": 2,
    "folders": 2,
    "total": 4,
    "unexplained": 3
  },
  "path": "/example",
  "recommendations": {
    "keep": 0,
    "requiresManualVerification": 0,
    "review": 0,
    "safeToClean": 1,
    "systemManaged": 0,
    "total": 1
  },
  "schemaVersion": 1,
  "storage": {
    "logicalBytes": 150,
    "recoverableBytes": 100,
    "volumeCapacityBytes": 1000,
    "volumeFreeBytes": 250,
    "volumeUsedBytes": 750
  }
}
```

## Field Semantics

- `durations.analysisSeconds`: Entire StorageEngine analysis measured by the CLI, in seconds.
- `durations.scanSeconds`: Filesystem discovery duration reported by the scanner, in seconds.
- `highestRisk`: `none`, `safe`, `review`, or `critical`.
- `nodes.total`: Files plus folders represented by the immutable scan tree.
- `nodes.analyzed`: Nodes with deterministic Intelligence Engine output.
- `nodes.unexplained`: Nodes for which deterministic rule knowledge was unavailable.
- `recommendations`: Counts of each structured recommendation kind.
- `storage.logicalBytes`: Logical bytes represented by the scan.
- `storage.recoverableBytes`: Sum of deterministic per-node recovery estimates.
- `storage.volume*Bytes`: Capacity values reported for the scanned filesystem volume.

All byte fields are unsigned integer counts. Duration fields are raw seconds. Progress updates are
never included in JSON output.
