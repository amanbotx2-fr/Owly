# Rule Authoring Toolkit

Owly's Rule Authoring Toolkit provides an offline workflow for creating, validating, testing, and
debugging external Rule Packs. It is an additive developer surface: existing commands, output
schemas, matching, precedence, bundled rules, and runtime scanning behavior are unchanged.

The toolkit is available through the opt-in `author` namespace:

```bash
owly author --help
```

The namespace is intentionally omitted from the frozen v2.0 root help snapshot. This preserves
the v2.1 compatibility baseline while giving pack maintainers a documented, explicit authoring
surface.

## Design Principles

The toolkit follows the same rules as Owly's production analysis:

- deterministic input discovery and output ordering;
- offline operation with no downloads, registry, telemetry, or executable plugins;
- synthetic candidate paths rather than filesystem scans;
- one production parser, validator, merger, compiler, matcher, precedence resolver,
  recommendation engine, and explanation builder;
- immutable compiled registries;
- actionable diagnostics that retain file and rule context;
- no overwrite of existing author files; and
- independent schema versioning for new JSON output.

The toolkit does not implement a shadow matcher or calculate expected results independently. A
preview is trustworthy for the same reason a fixture is trustworthy: it runs through production
components.

## Commands

| Command | Purpose | Writes files |
| --- | --- | --- |
| `owly author rule-template` | Emit a complete Rule schema v2 JSON example | Only with `--file` |
| `owly author manifest-template` | Emit a complete manifest schema v1 JSON example | Only with `--file` |
| `owly author create-pack <directory>` | Create a manifest, rule, fixture, and README | Yes, unless `--dry-run` |
| `owly author validate-pack <directory>` | Validate one pack and run all direct fixtures | No |
| `owly author explain-rule <directory> <path>` | Preview match, precedence, recommendation, and explanation | No |

Every subcommand accepts the existing presentation options, including `--json`, `--pretty`,
`--verbose`, and `--no-color`. Existing Owly command behavior is not modified.

## Quick Start

Preview a complete pack without writing anything:

```bash
owly author create-pack ./owly-rules-example --dry-run
```

Create it:

```bash
owly author create-pack ./owly-rules-example \
  --identifier owly-rules-example \
  --name "Example Rule Pack"
```

Edit the generated example so its path, owner, safety metadata, explanations, and references are
accurate. Then validate and run its fixtures:

```bash
owly author validate-pack ./owly-rules-example --dry-run
```

Preview a synthetic candidate path:

```bash
owly author explain-rule \
  ./owly-rules-example \
  '~/Library/Caches/com.example.ExampleApp/'
```

No candidate path needs to exist. Neither command initializes `StorageEngine` or scans storage.

## Template Generation

### Rule schema v2

Print the default template:

```bash
owly author rule-template
```

Choose the example identity and application:

```bash
owly author rule-template \
  --identifier example-app-cache \
  --application "Example Application"
```

Write a new file:

```bash
owly author rule-template --file ./rules/example-cache.json
```

The generated document contains:

- schema version and stable identifier;
- display, application, owner, author, and content-version metadata;
- category, purpose, description, and explanation;
- recommendation, risk, deletion safety, and cleanup strategy;
- realistic confidence and validated priority;
- minimum macOS version;
- a deterministic directory-prefix pattern; and
- an evidence URL.

The example is structurally valid and immediately testable. Its example organization, path, and
reference are teaching values, not evidence for a real application. Replace them before
publishing.

### Manifest schema v1

Print a manifest:

```bash
owly author manifest-template
```

Write it to a pack root:

```bash
owly author manifest-template \
  --identifier owly-rules-team-tools \
  --name "Team Tools" \
  --file ./owly-rules-team-tools/manifest.json
```

The generated `minimumOwlyVersion` is the running Owly version. The template therefore validates
with the binary that produced it. See [Rule Pack Foundation](RULE_PACKS.md#manifest-schema-version-1)
for the normative field contract.

### Complete pack

`create-pack` produces paths in deterministic lexical order:

```text
owly-rules-example/
├── README.md
├── fixtures/
│   └── example.fixtures.json
├── manifest.json
└── rules/
    └── example-cache.json
```

The fixture file includes a positive case and a component-boundary negative case. The positive
case checks matching, category, recommendation, risk, confidence, pack provenance, and
explanation text through production code.

Owly refuses to replace an existing file or destination directory. Pack creation stages all
artifacts beside the destination and moves the complete directory into place. A failed write does
not intentionally publish a partial pack.

Use `--dry-run` to inspect paths and complete JSON artifact contents without creating the
destination:

```bash
owly author create-pack ./owly-rules-example --dry-run --json --pretty
```

## Pack Validation

Run the pack-specific validation workflow:

```bash
owly author validate-pack ./owly-rules-example
```

The command:

1. standardizes the explicit pack path;
2. discovers and decodes direct fixtures once;
3. loads bundled rules once;
4. decodes the pack manifest once;
5. discovers and parses direct rule files once;
6. validates manifest, rules, identity, paths, compatibility, and merge policy;
7. compiles one immutable bundled-plus-pack registry;
8. executes fixture cases through the production fixture harness;
9. checks fixture rule references against the merged registry;
10. previews structural overlap and reachability with production precedence; and
11. emits deterministic statistics and actionable diagnostics.

`--dry-run` is an explicit audit marker:

```bash
owly author validate-pack ./owly-rules-example --dry-run
```

Validation is always read-only; the flag records that intent in terminal and JSON output. It does
not weaken a check or create an alternate validation pipeline.

### Candidate previews

Add one or more synthetic paths to the validation report:

```bash
owly author validate-pack ./owly-rules-example \
  --candidate '~/Library/Caches/com.example.ExampleApp/' \
  '~/Library/Caches/com.example.ExampleApp/Cache2'
```

The preview lists every successful production match in registry and pattern order. The selected
match is marked separately. This makes conflicts and precedence visible without changing
precedence behavior.

### Validation statistics

The summary includes:

- accepted rule files;
- active pack rules;
- compiled path patterns;
- fixture files and cases;
- passed, failed, and skipped fixtures; and
- error, warning, and information diagnostics.

Errors fail validation with existing process code `2`. Warnings and information remain visible
but do not fail a valid pack. Missing or unreadable explicit targets keep the existing
rule-validation filesystem error behavior.

## Diagnostic Checks

Production diagnostics retain their established codes. Toolkit-only checks use independent,
stable codes.

| Check | Severity | Meaning | Typical correction |
| --- | --- | --- | --- |
| Invalid manifest or rule schema | Error | A production schema cannot decode or validate | Use a supported schema and field types |
| Duplicate identifier | Error | A pack rule conflicts with the bundled registry or another pack rule | Assign a globally stable unique ID |
| Duplicate path | Error | Two active rules declare the same raw pattern | Remove the duplicate or narrow one rule |
| Malformed metadata | Error | Required values, URL, version, enum, priority, or confidence are invalid | Correct the reported field |
| Incompatible version | Error | `minimumOwlyVersion` exceeds the running version | Raise the tool version or lower a justified minimum |
| `missing-manifest` | Error | The target is not one pack root | Add `manifest.json` at the target root |
| `empty-pack` | Error | A compatible pack contributes no active rules | Add at least one direct valid rule in `rules/` |
| `invalid-fixture-reference` | Error | `winningRule` is absent from the merged registry | Correct the ID or rule loading failure |
| `unreachable-rule` | Warning | A rule cannot win for any of its own canonical pattern candidates | Narrow or remove the conflicting pattern |
| `missing-fixtures` | Warning | No direct `*.fixtures.json` file was discovered | Add production fixtures |
| `precedence-conflict` | Info | Multiple compiled patterns match a canonical candidate | Review the production winner and add a fixture |
| Unsupported metadata | Warning or error | A field is ignored by a manifest or rejected by a rule schema | Remove it or use a supported field |

Structural reachability does not invent new match semantics. For each pack rule, the toolkit sends
each declared raw pattern through the production matcher and resolver as a synthetic candidate. A
rule is reported unreachable only when it cannot win any of those checks.

Unknown manifest fields are retained as warnings by the existing manifest validator. Unsupported
rule fields remain production validation errors. This is how the toolkit detects unused metadata
without silently accepting values that cannot affect runtime behavior.

## Explanation Preview

`explain-rule` provides the shortest debugging loop:

```bash
owly author explain-rule ./owly-rules-example '/synthetic/path'
```

It reports:

- candidate path;
- all compiled-pattern matches;
- production precedence winner;
- recommendation;
- risk;
- confidence;
- built-in, Rule Pack, Custom Rule, or override provenance;
- rule-authored reason; and
- rule-authored cleanup or retention rationale.

An unknown candidate succeeds with “No matching rule found.” A pack validation error prevents the
preview and returns validation code `2`. Fix the pack rather than interpreting a partial registry.

Verbose mode also lists every accepted pack rule and its path patterns:

```bash
owly author explain-rule ./owly-rules-example '/synthetic/path' --verbose
```

## JSON Output Schema

Toolkit JSON is independent from every existing Owly command schema:

```json
{
  "schemaVersion": 1,
  "command": "rule-authoring",
  "action": "validate-pack",
  "success": true,
  "target": "/synthetic/owly-rules-example",
  "dryRun": true,
  "summary": {},
  "artifacts": [],
  "rules": [],
  "diagnostics": [],
  "fixtures": [],
  "previews": []
}
```

| Field | Type | Meaning |
| --- | --- | --- |
| `schemaVersion` | integer | Toolkit output schema; currently `1` |
| `command` | string | Always `rule-authoring` |
| `action` | string | `rule-template`, `manifest-template`, `create-pack`, `validate-pack`, or `explain-rule` |
| `success` | boolean | No error diagnostics and no failed fixtures |
| `target` | string, optional | Standardized explicit target |
| `dryRun` | boolean | Invocation declared a no-write audit mode |
| `summary` | object, optional | Pack, rule, fixture, and diagnostic statistics |
| `artifacts` | array | Generated artifact path, complete content, and write state |
| `rules` | array | Pack rules in immutable registry order |
| `diagnostics` | array | Ordered code, severity, file, rule, line, message, and suggestion |
| `fixtures` | array | Existing fixture result records in declaration order |
| `previews` | array | Candidate previews in request order |

JSON keys are encoded in deterministic sorted order. Optional values are omitted when unavailable.
JSON contains no ANSI color, logs, terminal progress, or elapsed time.

Consumers should gate on `schemaVersion`, `success`, and the process exit code. Do not parse
terminal glyphs or sentence wording.

## CI Workflow

A pack repository can use this offline sequence:

```bash
swift build -c release
.build/release/owly author validate-pack . --dry-run --json > authoring-results.json
.build/release/owly validate-rules . --run-tests --json > fixture-results.json
```

The first command provides pack-specific diagnostics and previews. The second remains the minimal
production fixture gate. Both must pass. Archive the JSON only if the repository intentionally
versions validation evidence.

Owly does not access the network or candidate paths during either command. Reference URLs remain
rule-authored evidence strings; validation does not fetch them.

## Recommended Author Workflow

1. Generate a pack into a new directory.
2. Establish a globally stable manifest identity and Semantic Version.
3. Replace every example value with verified application knowledge.
4. Prefer exact roots and directory prefixes over broad ownership claims.
5. Treat source, credentials, settings, profiles, projects, and user data as protected.
6. Add a positive fixture for every pattern.
7. Add parent, descendant, component-boundary, and similarly named negatives.
8. Add protected-path and overlapping-pattern precedence cases.
9. Check recommendation, risk, confidence, provenance, and explanation fields.
10. Run pack validation with candidate previews.
11. Run the standalone fixture harness in terminal and JSON modes.
12. Repeat JSON execution and compare bytes.
13. Run the v2.1 compatibility and release-readiness pipelines.

## Best Practices

- Use synthetic paths in fixtures and documentation.
- Keep identifiers stable after publication.
- Use sortable, descriptive filenames.
- Keep path patterns deterministic and documented.
- Prefer Unknown over an unsafe classification.
- Use realistic confidence below absolute certainty.
- Match recommendation, risk, and deletion-safety metadata.
- Explain what data is, why it exists, and what deletion changes.
- Include an authoritative reference for every real rule.
- Review informational overlaps rather than suppressing them.
- Never change a fixture expectation solely to make a failure disappear.
- Never publish generated example ownership or URLs as real evidence.

## Troubleshooting

### The generated pack is incompatible

Generate with the same Owly binary used for validation. The manifest template records that
binary's version as `minimumOwlyVersion`. If a different binary validates the pack, review the
actual schema features used before editing the minimum.

### Fixtures are not discovered

Fixture filenames must end in `.fixtures.json` and be direct, non-symbolic-link files in
`fixtures/`. Discovery is intentionally nonrecursive.

### A rule is reported as unreachable

Run `explain-rule` for each declared pattern. Inspect every match and the selected rule. Then
narrow the pattern or remove an unintended overlap. Do not change precedence metadata; priority
does not participate in matching.

### Validation reports an overlap but fixtures pass

`precedence-conflict` is informational. Multiple rules may overlap intentionally. Keep an exact
winner fixture and protected boundary cases so later registry changes cannot silently alter the
decision.

### An expected winning rule is unavailable

Fix all production pack diagnostics first. Then confirm `winningRule` exactly matches an ID in
the merged bundled-plus-pack registry. Fixture references are case-sensitive.

### Template creation refuses the destination

Owly never overwrites author files. Choose a new path, move the existing file yourself after
review, or use `--dry-run` to inspect the generated content.

## Compatibility

The toolkit is additive and developer-only:

- existing top-level command behavior is unchanged;
- frozen root and existing command help snapshots are unchanged;
- existing JSON and report schemas are unchanged;
- existing exit-code values and mappings are unchanged;
- bundled rule resources are unchanged;
- Rule Pack manifest schema version 1 is unchanged;
- Rule schemas 1 and 2 are unchanged;
- matching and precedence are unchanged; and
- scan-time performance is unchanged.

Only explicit authoring commands read or write author-selected paths. Runtime registry startup and
storage scans do not invoke the toolkit.

## Related Documentation

- [Rule Pack Foundation](RULE_PACKS.md)
- [Rule Fixture Harness](RULE_FIXTURES.md)
- [Rule Fixture JSON Output](RULE_FIXTURE_OUTPUT_SCHEMA.md)
- [Rule Pack Author Guide](../RULE_PACKS.md)
- [Rule Authoring Guide](../RULE_AUTHORING.md)
- [Rule Schema](../RULE_SCHEMA.md)
- [Custom Rules](../CUSTOM_RULES.md)
- [Compatibility Baseline](BASELINE.md)
- [Compatibility Checklist](COMPATIBILITY_CHECKLIST.md)
