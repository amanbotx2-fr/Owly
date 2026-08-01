# Owly Report Output Schema

Version: 1

`owly report` creates one read-only `ReportDocument` from the immutable `StorageAnalysis` returned
by `StorageEngine.analyze(path:)` and an optional immutable `CleanupPlan`. `ReportBuilder` computes
the renderer-independent projection once. Markdown, JSON, and CSV renderers format that document;
the HTML renderer composes it with existing analytics, attribution, explainability, diagnostics,
and cached rule-runtime projections.

Reporting never rescans, rebuilds the tree, reruns rules, regenerates intelligence, or executes
cleanup.

## Command

```bash
owly report
owly report --markdown
owly report --json
owly report --json --pretty
owly report --csv
owly report --html reports/storage.html
owly report --html reports/storage.html --theme dark
owly report --html reports/storage.html --open
owly report --output reports/storage.md
owly report --markdown --verbose
owly report --no-color
```

Markdown is the default. `--markdown`, `--json`, `--csv`, and `--html <file>` are mutually
exclusive. `--pretty` is valid only with `--json`. Markdown, JSON, and CSV write to standard output
when `--output` is omitted. HTML always writes one standalone UTF-8 document to its supplied path.
`--theme auto|light|dark` and `--open` apply only to HTML. A supplied path receives one atomic file
write.

The command invokes `StorageEngine.analyze(path:)` once for the current directory and creates a
nonexecuting cleanup plan from that completed analysis. It does not execute cleanup.

## Versioning

`schemaVersion` identifies the JSON document contract. Adding optional fields is backward
compatible. Renaming or removing fields, changing field types, or changing existing field
semantics requires a new schema version.

## JSON Schema

The top-level version-one document is:

```json
{
  "analyses": [
    {
      "application": "Example App",
      "category": "cache",
      "confidence": 0.95,
      "deletionSafety": "safe-to-delete",
      "ownership": "Example Inc.",
      "path": "/workspace/cache",
      "recommendations": [
        "safe-to-clean"
      ],
      "recoverableBytes": 4096,
      "risk": "safe"
    }
  ],
  "cleanup": {
    "estimatedRecoverableBytes": 4096,
    "isDryRun": true,
    "itemCount": 1
  },
  "command": "report",
  "health": {
    "score": {
      "base": 100,
      "penalties": {
        "criticalRisk": 0,
        "diskFullness": 0,
        "lowConfidence": 0,
        "recoverableStorage": 5,
        "reviewRequired": 0,
        "unknownOwnership": 5
      },
      "value": 90
    },
    "status": "healthy",
    "warnings": []
  },
  "metadata": {
    "generatedAt": "2031-06-23T16:53:20Z",
    "scannedPath": "/workspace",
    "title": "Owly Storage Report"
  },
  "recommendations": {
    "keep": 0,
    "requiresReview": 0,
    "safeToClean": 1,
    "systemManaged": 0,
    "total": 1
  },
  "risks": {
    "critical": 0,
    "review": 0,
    "safe": 1,
    "total": 1
  },
  "schemaVersion": 1,
  "sections": [
    "metadata",
    "storage-summary",
    "health-summary",
    "recommendation-summary",
    "risk-summary",
    "cleanup-summary",
    "analysis-statistics",
    "analyzed-nodes"
  ],
  "statistics": {
    "analyzedNodes": 1,
    "confidence": {
      "high": 1,
      "low": 0,
      "lowPercent": 0,
      "medium": 0,
      "total": 1
    },
    "totalNodes": 2,
    "unknownNodes": 1
  },
  "storage": {
    "analyzedNodes": 1,
    "fileCount": 1,
    "folderCount": 1,
    "logicalBytes": 8192,
    "recoverableBytes": 4096,
    "recoverablePercent": 50,
    "unknownNodes": 1,
    "unknownPercent": 50,
    "volumeCapacityBytes": 1000000,
    "volumeFreeBytes": 250000,
    "volumeUsedBytes": 750000,
    "volumeUsedPercent": 75
  }
}
```

The `cleanup` object and its `cleanup-summary` section identifier are omitted when no
`CleanupPlan` is supplied. `storage.volumeUsedPercent` is omitted when volume capacity is zero.

### Field Semantics

- `metadata`: Stable title, ISO 8601 generation time, and source analysis root.
- `sections`: The renderer-independent section order selected by `ReportBuilder`.
- `storage`: The existing Doctor storage projection without recomputation.
- `health`: Existing deterministic Doctor status, complete score calculation, and aggregate
  warnings.
- `recommendations`: Existing recommendation counts grouped by the Doctor contract.
- `risks`: Existing risk counts grouped by the Doctor contract.
- `cleanup`: Item count, declared recovery estimate, and mode copied from the supplied cleanup
  plan.
- `statistics`: Classification coverage and existing confidence-band counts.
- `analyses`: One row per existing `IntelligenceAnalysis`, ordered by full path and then stable node
  identifier.

Recommendation row values are `keep`, `safe-to-clean`, `requires-review`, and `system-managed`.
Deletion-safety values are `safe-to-delete` and `not-declared-safe`. Risk, category, confidence,
ownership, application, and recovery values are copied from existing intelligence.

All byte and count fields are unsigned integers. JSON dates use UTC ISO 8601. Keys are encoded in
deterministic sorted order. `--pretty` changes whitespace only.

The embedded storage, health-score, warning, recommendation, risk, and confidence semantics are
the same version-one projections documented in `docs/DOCTOR_OUTPUT_SCHEMA.md`.

## Markdown Format

Markdown output is GitHub-compatible and uses this stable section order:

1. Title and metadata
2. Storage Summary
3. Health Summary and warnings
4. Recommendation Summary
5. Risk Summary
6. Cleanup Summary, when a plan is present
7. Analysis Statistics
8. Analyzed Nodes, only with `--verbose`

Summary sections use compact tables. Verbose per-node output uses the same prebuilt analysis rows
as JSON and CSV. Pipes, backslashes, and line breaks in values are escaped for Markdown tables.

## CSV Schema

CSV is UTF-8 and RFC 4180 compliant. Records use CRLF line endings and the file ends with a final
CRLF. The exact version-one header is:

```csv
path,application,category,ownership,recommendation,risk,confidence,recoverableBytes,deletionSafety
```

There is one row per analyzed node in `ReportDocument.analyses` order. Multiple recommendations
are joined with `|` inside the recommendation field. Fields containing commas, quotes, carriage
returns, or line feeds are quoted, and embedded quotes are doubled.

CSV intentionally contains only per-node data. Report-level summaries remain available in
Markdown and JSON.

## HTML Format

HTML is a standalone, offline presentation artifact. It embeds CSS, a small framework-free search
script, and accessible SVG charts without external assets, fonts, CDNs, telemetry, or network
requests. It reuses existing report, analytics, attribution, explainability, scanner-diagnostic,
and rule-runtime values; the renderer does not perform analysis or filesystem access.

The HTML report has its own presentation contract and does not alter the version-one JSON schema
above. Its stable sections, theme behavior, accessibility, print behavior, and deterministic
ordering are documented in `docs/HTML_REPORT.md`.

## Determinism

`ReportBuilder` establishes the portable document section and row ordering once. Markdown, JSON,
and CSV preserve it and never calculate summaries. The HTML builder uses existing dedicated
projection engines and establishes its own stable presentation order without rescanning or rule
evaluation. For identical source values and renderer options, repeated rendering produces
identical content.
