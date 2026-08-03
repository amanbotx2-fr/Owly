# Owly Deterministic Examples

These artifacts demonstrate Owly v2 presentation using one synthetic, privacy-safe fixture. They
are documentation samples, not captured personal scans and not normative JSON-schema fixtures.

## Fixture contract

| Field | Value |
| --- | --- |
| Scan path | `/Users/developer/Library` |
| Generation time | `2026-01-01T00:00:00Z` |
| Owly version | `2.0.0` |
| Total logical size | 17.00 GiB |
| Recoverable size | 5.00 GiB |
| Recognized applications | Xcode, Docker Desktop, Google Chrome |
| Recognized nodes | 960 |
| Unknown nodes | 40 |
| Node coverage | 96.00% |

The fixed timestamp and neutral username make review diffs deterministic. Values are internally
consistent but intentionally small enough to understand without a real scan.

The Markdown, HTML, applications, explain, and analytics samples summarize the full synthetic
fixture. The CSV is an explicitly abbreviated excerpt; a production CSV contains one row for every
analyzed node.

## Files

| Example | Demonstrates |
| --- | --- |
| [Markdown report](sample-report.md) | Portable human-readable report structure |
| [HTML report](sample-report.html) | Standalone, offline, responsive report artifact |
| [CSV report](sample-report.csv) | Deterministic 11-row excerpt showing RFC 4180 row and escaping conventions |
| [Applications output](sample-applications.txt) | Application attribution list and detail |
| [Explain output](sample-explain.txt) | One deterministic rule-backed explanation |
| [Analytics output](sample-analytics.txt) | Terminal-only coverage and aggregation summary |

Use these files in documentation, issues, and release QA. Do not replace them with output that
contains a real username, organization name, credential path, or private volume name.
