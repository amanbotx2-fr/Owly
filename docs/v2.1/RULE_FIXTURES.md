# Rule Fixture Harness

Owly's rule fixture harness checks declarative rule behavior against synthetic candidate paths.
It uses the production rule parser, validator, merger, compiler, matcher, precedence resolver,
recommendation engine, and explanation builder. It does not scan a filesystem, initialize
`StorageEngine`, or create the candidate paths.

Use fixtures when authoring Custom Rules, Rule Packs, or proposed bundled rules. They make the
expected safety boundary reviewable before the knowledge enters a scan.

## Quick Start

Store fixture files in a `fixtures` directory beside a custom-rule collection:

```text
my-rules/
├── browser-cache.yaml
└── fixtures/
    └── browser-cache.fixtures.json
```

Then run:

```bash
owly validate-rules ./my-rules --run-tests
owly validate-rules ./my-rules --run-tests --json
```

The first command prints a terminal summary. The second emits the independent, versioned
[fixture result schema](RULE_FIXTURE_OUTPUT_SCHEMA.md). Ordinary `owly validate-rules` output is
unchanged when `--run-tests` is absent.

The repository includes a runnable
[reference suite](rule-fixtures/reference/fixtures/10-reference-scope.fixtures.json):

```bash
swift run owly validate-rules docs/v2.1/rule-fixtures/reference --run-tests
```

Bundled-rule contributors should also follow the checked-in
[Developer Ecosystem suite](../../Tests/Fixtures/RuleFixtures/developer-ecosystems). Its target
contains fixtures but no Custom Rule documents, so the production loader compiles the bundled
registry and executes the cases without changing the runtime registry:

```bash
swift run owly validate-rules \
  Tests/Fixtures/RuleFixtures/developer-ecosystems \
  --run-tests
```

## Supported Targets

The command accepts the same explicit targets as rule validation, plus a Rule Pack root and a
multi-pack fixture suite:

| Target | Rules loaded | Fixtures discovered |
| --- | --- | --- |
| Custom-rule directory | Direct `.json`, `.yaml`, and `.yml` children | Direct `fixtures/*.fixtures.json` children |
| One custom-rule file | The selected file | `fixtures/<rule-basename>.fixtures.json` |
| Rule Pack directory | `manifest.json` and direct supported files under `rules/` | Direct `fixtures/*.fixtures.json` children |
| Multi-pack fixture suite | Bundled rules plus ordered packs under direct `packs/` | Direct `fixtures/*.fixtures.json` children |

Fixture discovery is nonrecursive. Hidden files, symbolic links, unrelated JSON files, and files
without the `.fixtures.json` suffix are ignored. Files are ordered by literal filename; cases
retain their declaration order within each file.

A multi-pack fixture suite uses this layout:

```text
pack-suite/
├── packs/
│   ├── 10-first/
│   │   ├── manifest.json
│   │   └── rules/
│   └── 20-second/
│       ├── manifest.json
│       └── rules/
└── fixtures/
    └── collection.fixtures.json
```

The suite loads the complete collection through the production `PackLoader`. If any manifest or
pack fails validation, no partial fixture registry is published and otherwise valid cases are
skipped behind the ordered production diagnostics. See the
[v2.1 Rule Pack Foundation](RULE_PACKS.md) for merge and identity guarantees.

## Fixture Schema Version 1

Every fixture document is one JSON object:

```json
{
  "schemaVersion": 1,
  "fixtures": [
    {
      "name": "cache is safe",
      "path": "/synthetic/MyApp/Cache",
      "metadata": {
        "kind": "folder",
        "logicalSizeBytes": 4096,
        "fileCount": 3,
        "folderCount": 0,
        "hidden": false,
        "symbolicLink": false
      },
      "expect": {
        "matches": true,
        "winningRule": "myapp-cache",
        "patternKind": "exact",
        "category": "cache",
        "recommendation": "safe-to-clean",
        "risk": "safe",
        "confidence": 0.95,
        "provenance": {
          "source": "custom"
        },
        "explanation": {
          "reason": "Regenerable cache maintained by MyApp.",
          "rationale": "MyApp recreates the cache when it starts.",
          "purpose": "Speeds up repeated application work."
        }
      },
      "notes": "Synthetic paths never need to exist."
    }
  ]
}
```

`schemaVersion` and `fixtures` are required. Owly currently accepts fixture schema version `1`.
An unknown version fails validation without attempting any cases from that document.

### Case Fields

| Field | Type | Required | Meaning |
| --- | --- | --- | --- |
| `name` | string | No | Human-readable case label; otherwise output uses its declaration index |
| `path` | string | Yes | Exact candidate string supplied to production matching |
| `metadata` | object | No | Synthetic node metadata used by intelligence components |
| `expect` | object | Yes | Match and optional production-output expectations |
| `skip` | string | No | Nonempty reason for deliberately skipping execution |
| `notes` | string | No | Reviewer context with no effect on execution |

Paths are not expanded, normalized, resolved, or read. A rule containing `~` should use a
fixture candidate containing the same lexical home prefix. Directory-prefix matching retains its
normal component-boundary behavior.

### Synthetic Metadata

All metadata fields are optional:

| Field | Type | Default |
| --- | --- | --- |
| `kind` | `file` or `folder` | `folder` |
| `logicalSizeBytes` | unsigned integer | `0` |
| `fileCount` | unsigned integer | `0`; folder only |
| `folderCount` | unsigned integer | `0`; folder only |
| `hidden` | boolean | `false` |
| `symbolicLink` | boolean | `false` |

Metadata creates an in-memory `ScanNode`; it never causes a filesystem lookup. Logical size is
available to the production recovery estimator, while matching continues to operate on the path
string.

### Match Expectations

`expect.matches` is required.

A positive fixture must also declare `winningRule`:

```json
{
  "path": "/synthetic/MyApp/Cache",
  "expect": {
    "matches": true,
    "winningRule": "myapp-cache"
  }
}
```

A negative fixture cannot declare matched-rule expectations:

```json
{
  "path": "/synthetic/MyApp/CacheBackup",
  "expect": {
    "matches": false
  }
}
```

Positive cases may additionally check:

| Field | Accepted values |
| --- | --- |
| `patternKind` | `exact`, `directory-prefix` |
| `category` | Any category in the [rule schema](../RULE_SCHEMA.md#categories) |
| `recommendation` | `keep`, `review`, `safe-to-clean`, `requires-manual-verification`, `system-managed` |
| `risk` | `safe`, `review`, `critical` |
| `confidence` | Number from `0` through `1` |
| `provenance` | Source expectation described below |
| `explanation` | Any exact subset of `reason`, `rationale`, and `purpose` |

Only supplied optional fields are compared. Values come from the same production result used by
Owly commands; the harness does not reconstruct or infer them.

### Provenance

Accepted source values are:

- `built-in`
- `custom`
- `custom-override`
- `rule-pack`

Rule Pack expectations must include the pack identifier:

```json
{
  "source": "rule-pack",
  "identifier": "owly-rules-design"
}
```

Other sources must not include `identifier`.

### Explanation Checks

Explanation checks use the existing explainability projection:

- `reason` is the selected rule's description;
- `rationale` is the production removal-impact wording; and
- `purpose` is the selected rule's declared purpose.

Each supplied value is compared exactly. An empty explanation expectation is invalid.

## Precedence Fixtures

When rules overlap, declare the authoritative winner and pattern kind:

```json
{
  "path": "/synthetic/MyApp/Cache",
  "expect": {
    "matches": true,
    "winningRule": "myapp-cache-exact",
    "patternKind": "exact"
  },
  "notes": "The exact cache rule must beat the broader MyApp prefix."
}
```

The harness passes all compiled rules to the production conflict resolver. It therefore observes
the frozen component-depth, path-length, exact-over-prefix, rule-order, and pattern-order policy.

## Terminal Output

Terminal output lists cases in deterministic order and concludes with passed, failed, skipped,
and elapsed values:

```text
Owly Rule Fixture Validation

Fixtures
✓ cache is safe
  /synthetic/MyApp/Cache
  Winning rule  myapp-cache
✓ cache boundary remains unknown
  /synthetic/MyApp/CacheBackup

Summary
  Fixtures  2
  Passed    2
  Failed    0
  Skipped   0
  Elapsed   18 ms
  Result    Fixture validation successful.
```

Elapsed time is presentation metadata and varies by machine. Case ordering, results, and
diagnostics are deterministic.

## JSON Output

`--json` uses schema version `1` and command discriminator `validate-rules-tests`. It deliberately
omits elapsed time so identical inputs produce byte-identical JSON:

```json
{
  "command": "validate-rules-tests",
  "diagnostics": [],
  "failed": 0,
  "fixtureFiles": [
    "fixtures/myapp.fixtures.json"
  ],
  "fixtures": 2,
  "loadedRules": 183,
  "passed": 2,
  "results": [
    {
      "diagnostics": [],
      "file": "fixtures/myapp.fixtures.json",
      "index": 0,
      "name": "cache is safe",
      "path": "/synthetic/MyApp/Cache",
      "status": "passed",
      "winningRule": "myapp-cache"
    },
    {
      "diagnostics": [],
      "file": "fixtures/myapp.fixtures.json",
      "index": 1,
      "name": "cache boundary remains unknown",
      "path": "/synthetic/MyApp/CacheBackup",
      "status": "passed"
    }
  ],
  "ruleFiles": 1,
  "schemaVersion": 1,
  "skipped": 0,
  "success": true,
  "target": "/synthetic/rules"
}
```

See [Rule Fixture Output Schema](RULE_FIXTURE_OUTPUT_SCHEMA.md) for the normative contract.

## Exit Behavior

The harness reuses existing process codes:

| Code | Meaning |
| ---: | --- |
| `0` | Rule loading and every runnable fixture succeeded |
| `2` | Rule validation, fixture parsing, fixture validation, or an expectation failed |
| `77` | The explicit rule target was missing or unreadable |
| `1` | An unexpected internal failure prevented validation |

Skipped cases do not fail the command, but they do not satisfy safety-review requirements.

## Contributor Workflow

For a new external pack, start with the deterministic templates and pack summary supplied by the
[Rule Authoring Toolkit](RULE_AUTHORING_TOOLKIT.md):

```bash
owly author create-pack ./example-pack
owly author validate-pack ./example-pack --dry-run
```

The toolkit calls this fixture harness with the already-loaded production registry, so rule files
are parsed and compiled once per validation command. The standalone `validate-rules --run-tests`
command remains the canonical minimal fixture gate.

1. Add or update a rule without changing an existing stable identifier.
2. Add a positive fixture for every path pattern.
3. Add boundary and similar-looking negative fixtures.
4. Add protected-data fixtures for neighboring settings, projects, credentials, and user data.
5. Add explicit winner checks for every overlap.
6. Check recommendation, risk, confidence, provenance, and explanation metadata.
7. Run ordinary rule validation to review document diagnostics.
8. Run the fixture harness in terminal and JSON modes.
9. Run the v2.1 compatibility baseline and full tests before requesting review.

```bash
swift run owly validate-rules ./rules
swift run owly validate-rules ./rules --run-tests
swift run owly validate-rules ./rules --run-tests --json
Scripts/validate-v2.1-baselines.sh
swift test
```

## CI Integration

The JSON mode is offline and suitable for CI or pre-commit hooks:

```bash
swift build -c release
.build/release/owly validate-rules ./rules --run-tests --json > fixture-results.json
```

Use the process exit code as the gate. Do not parse terminal symbols or elapsed time. Consumers
may archive the JSON document for diagnostics, but should tolerate future optional fields within
a new fixture-output schema version only after explicitly adopting that version.

## Best Practices

- Use synthetic paths that cannot contain personal information.
- Keep one fixture file focused on one rule family.
- Prefer exact expected values over vague presence checks.
- Test both the pattern root and descendants for directory prefixes.
- Test neighboring components such as `Cache2`, `CacheBackup`, and parent directories.
- Verify a Safe recommendation together with risk, confidence, explanation, and provenance.
- Treat source code, credentials, profiles, projects, and user-created content as protected
  negative cases.
- Keep skipped cases temporary, documented, and visible in review.
- Never generate expected winners by running a second matcher in test code.

## Common Failures

| Diagnostic | Typical cause | Correction |
| --- | --- | --- |
| `unsupported-schema-version` | Fixture file declares a version Owly does not support | Use `schemaVersion: 1` |
| `malformed-fixture-document` | Missing field, wrong JSON type, invalid enum, or malformed JSON | Validate JSON and compare fields with this guide |
| `invalid-expectation` | Positive case lacks `winningRule`, or a negative case declares match fields | Make the expectation internally consistent |
| `expected-match` | No production pattern matched the exact candidate string | Check path spelling and prefix markers |
| `expected-no-match` | A rule unexpectedly matched a protected boundary | Narrow the rule rather than weakening the fixture |
| `winning-rule-mismatch` | Production precedence selected another valid match | Inspect overlapping patterns and declared order |
| `recommendation-mismatch` | Rule metadata produces a different structured recommendation | Correct the rule metadata or expectation after safety review |
| `provenance-mismatch` | A built-in, pack, custom, or override source differed | Check the runtime merge layer being validated |
| `explanation-mismatch` | Rule-authored text changed | Review whether the knowledge change was intentional |
| `rule-validation-failed` | The production parser, validator, or merger rejected the rule set | Fix the original rule diagnostic before running fixtures |

Do not update an expected value only to silence a failure. Determine whether the rule, fixture,
or precedence assumption is wrong and preserve Unknown when a safe boundary cannot be proven.
