# Rule Fixture Output Schema

Schema version: `1`

Command discriminator: `validate-rules-tests`

This schema is emitted only by:

```bash
owly validate-rules <path> --run-tests --json
```

It is independent of the frozen version-one
[rule validation output](../RULE_VALIDATION_SCHEMA.md). Running `validate-rules` without
`--run-tests` continues to emit that existing schema byte-for-byte.

## Top-Level Object

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `schemaVersion` | integer | Yes | Always `1` |
| `command` | string | Yes | Always `validate-rules-tests` |
| `success` | boolean | Yes | No error diagnostic and no failed case |
| `target` | string | Yes | Standardized rule target path |
| `ruleFiles` | integer | Yes | Rule files supplied by the target |
| `loadedRules` | integer | Yes | Complete compiled registry size, including bundled rules |
| `fixtureFiles` | array of strings | Yes | Fixture files in discovery order |
| `fixtures` | integer | Yes | Successfully decoded case count |
| `passed` | integer | Yes | Passed case count |
| `failed` | integer | Yes | Failed case count |
| `skipped` | integer | Yes | Explicitly or validation-skipped case count |
| `results` | array | Yes | Case results in file and declaration order |
| `diagnostics` | array | Yes | File-level and rule-validation diagnostics |

The output omits elapsed time because execution duration is not deterministic.

## Result Object

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `file` | string | Yes | Fixture path relative to the target |
| `index` | integer | Yes | Zero-based declaration index |
| `name` | string | No | Author-supplied label |
| `path` | string | Yes | Synthetic candidate path |
| `status` | string | Yes | `passed`, `failed`, or `skipped` |
| `winningRule` | string | No | Production precedence winner |
| `diagnostics` | array | Yes | Ordered validation or mismatch diagnostics |
| `skipReason` | string | No | Explicit reason or rule-validation failure explanation |

Optional fields are omitted rather than encoded as `null`.

## Diagnostic Object

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `file` | string | Yes | Fixture or rule source filename |
| `fixtureIndex` | integer | No | Zero-based case index |
| `fixtureName` | string | No | Case label or associated rule identifier |
| `path` | string | No | Candidate path |
| `severity` | string | Yes | `error`, `warning`, or `info` |
| `code` | string | Yes | Stable kebab-case diagnostic code |
| `message` | string | Yes | Deterministic human-readable explanation |
| `expected` | string | No | Expected mismatch value |
| `actual` | string | No | Production value observed |

## Ordering

Owly guarantees:

1. `fixtureFiles` use literal filename order.
2. `results` use fixture-file order, then declaration order.
3. Diagnostics attached to a result use expectation-field order.
4. Rule diagnostics retain the production validator's deterministic ordering.
5. JSON object keys are sorted by the shared JSON writer.

## Compatibility

Version 1 field names, types, status values, diagnostic severities, and ordering are stable for
the v2.1 line. A future incompatible change requires a new `schemaVersion`; it must not silently
reinterpret this document.

See [Rule Fixture Harness](RULE_FIXTURES.md) for authoring and CI guidance.
