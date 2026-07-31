# Rule Validation Output Schema

`owly validate-rules --json` emits schema version `1`. JSON keys are encoded in deterministic
alphabetical order. The command performs no storage scan and writes no rule files.

## Top-level object

| Field | Type | Description |
| --- | --- | --- |
| `schemaVersion` | integer | Schema version; currently `1`. |
| `command` | string | Always `validate-rules`. |
| `success` | boolean | `true` when no error-severity diagnostics exist. |
| `target` | string | Standardized file or directory path. |
| `files` | integer | Supported files considered. |
| `rules` | integer | Rule documents successfully parsed. |
| `fileResults` | array | Per-file results in discovery order. |
| `errors` | array | Error diagnostics in deterministic order. |
| `warnings` | array | Warning diagnostics in deterministic order. |
| `information` | array | Informational diagnostics in deterministic order. |

## File result

Each `fileResults` entry contains `file`, `rules`, `valid`, `inheritanceChain`, and
`overriddenFields`. When available it also contains `rule`, `schemaVersion`, `operation`, and
`parent`. Supported operations are `add`, `inherit`, `override`, and `disable`.

## Diagnostic

```json
{
  "file": "company.yaml",
  "line": 18,
  "rule": "chrome-cache",
  "severity": "error",
  "code": "duplicate-identifier",
  "message": "Custom rule identifier 'chrome-cache' is duplicated."
}
```

`line` and `rule` are omitted when unavailable. Severity is one of `error`, `warning`, or `info`.
Only `error` makes `success` false. Diagnostics are ordered by file, rule identifier, source line,
severity, and finally stable diagnostic code.

## Exit codes

| Code | Meaning |
| ---: | --- |
| `0` | Validation completed without errors. |
| `1` | An unexpected internal validation failure occurred. |
| `2` | One or more rule validation errors were found. |
| `64` | Command arguments were invalid. |
| `77` | The explicit file or directory could not be read. |

These codes and schema fields are suitable for CI systems, pre-commit hooks, and editor
integrations. Future compatible schema revisions will preserve version 1 fields and semantics.
