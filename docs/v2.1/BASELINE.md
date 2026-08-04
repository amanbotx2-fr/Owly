# Owly v2.1 Compatibility Baseline

Baseline release: `2.0.0`

Status: Frozen for the v2.1 development cycle

This document records the compatibility-sensitive behavior shipped by Owly
v2.0.0. Every v2.1 milestone must validate against this baseline before it is
accepted. The baseline does not prevent additive, reviewed v2.1 work; it makes
changes to existing contracts visible.

The machine-readable and byte snapshots live in
[`baselines/v2.0.0/`](baselines/v2.0.0/README.md). Run the validator from the
repository root:

```bash
Scripts/validate-v2.1-baselines.sh
```

## Baseline Scope

The baseline freezes:

- the public command tree and existing argument meanings;
- stable process exit codes;
- all version-one command JSON contracts;
- rule schemas 1 and 2 and pack manifest schema 1;
- path matching, rule merge, and precedence semantics;
- every v2.0 bundled rule resource;
- the public `StorageCore` API;
- deterministic report formats and example fixtures;
- supported deployment and release architectures; and
- the release-readiness and benchmark methodology.

It does not freeze wall-clock benchmark values as performance promises. Timing
values are comparison evidence only and are meaningful on equivalent hardware,
toolchains, build configurations, and fixture versions.

## Approved v2.1 Guardrails

Milestone 0 approves the success criteria and non-goals in
[`V2_1_ROADMAP.md`](../../V2_1_ROADMAP.md). In particular, v2.1 succeeds only
when existing schema snapshots, command defaults, exit behavior, rule
identifiers, and precedence outcomes remain compatible; new rules receive the
required positive and negative coverage; measured registry performance remains
within an evidence-based budget; and every release-validation gate passes.

The following remain outside v2.1:

- AI-generated classifications or recommendations;
- broader automatic-cleanup eligibility;
- duplicate-file detection or content hashing;
- APFS physical-block, clone, compression, or deduplication accounting;
- daemons, background watchers, scheduled scans, or telemetry;
- a remote pack marketplace or automatic pack updates;
- executable rule-pack plugins;
- a full-screen terminal UI or SwiftUI application;
- timeline or historical-comparison features; and
- network, account, or cloud-sync services.

These guardrails are scope decisions, not compatibility exemptions. Any future
proposal to change them belongs in a later roadmap and release-design review.

## Public CLI Commands

The v2.0.0 root usage is:

```text
owly <subcommand> [options]
```

The public top-level command set and existing purpose are:

| Command | Existing contract |
| --- | --- |
| `scan` | Analyze a supplied path or the current directory |
| `doctor` | Interpret one completed storage analysis as a health report |
| `explain` | Explain the classification of one required path |
| `search` | Search one completed analysis without another filesystem traversal |
| `applications` | Attribute completed analysis to rule-authored applications |
| `rules` | Inspect the effective built-in, pack, and custom rule registry |
| `packs` | Inspect installed rule packs |
| `validate-rules` | Validate one rule file or one nonrecursive rule directory |
| `clean` | Produce a dry-run plan by default or apply after revalidation |
| `report` | Render Markdown, JSON, CSV, or standalone HTML |
| `config` | Inspect or manage persistent CLI configuration |
| `version` | Print the installed semantic version |

`config` has the existing subcommands `show`, `path`, `edit`, `validate`,
`reset`, `get`, `set`, and `unset`. `show` remains its default subcommand.

The root command also accepts `--help` and `--version`. Existing analysis
commands retain terminal output by default. Existing `--json`, `--pretty`,
`--quiet`, `--verbose`, and `--no-color` meanings remain unchanged wherever
they are currently available.

The exact root and top-level help pages are frozen in
[`command-help.txt`](baselines/v2.0.0/command-help.txt). Additive options or
subcommands require explicit snapshot review. Existing lines may not be
removed, renamed, or reinterpreted during v2.1.

## Exit Codes

Owly uses these stable process codes:

| Code | Symbol | Contract |
| ---: | --- | --- |
| `0` | `success` | Command completed successfully |
| `1` | `generalFailure` | Unexpected validation-command failure |
| `2` | `validationFailed` | Rule validation completed with errors |
| `64` | `usage` | Invalid arguments or configuration |
| `65` | `dataError` | Invalid or unavailable analysis data |
| `66` | `noInput` | Requested input path is unavailable |
| `69` | `unavailable` | Command is unavailable in the current state |
| `70` | `software` | Internal application, encoding, rendering, or output failure |
| `77` | `noPermission` | macOS denied access to the requested input |

No v2.1 milestone may renumber an existing code, map an existing failure to a
different code, or expose a raw Foundation, Cocoa, POSIX, or Swift error in
place of the typed CLI error presentation.

## JSON Schema Versions

The following command-specific schemas are frozen at version `1`:

| Output | Schema | Normative documentation | Baseline fixture |
| --- | ---: | --- | --- |
| Scan | `1` | [Scan](../SCAN_OUTPUT_SCHEMA.md) | [`scan.json`](baselines/v2.0.0/json/scan.json) |
| Doctor | `1` | [Doctor](../DOCTOR_OUTPUT_SCHEMA.md) | [`doctor.json`](baselines/v2.0.0/json/doctor.json) |
| Explain | `1` | [Explain](../EXPLAIN_OUTPUT_SCHEMA.md) | [`explain.json`](baselines/v2.0.0/json/explain.json) |
| Search | `1` | [Search](../SEARCH_OUTPUT_SCHEMA.md) | [`search.json`](baselines/v2.0.0/json/search.json) |
| Applications | `1` | [Applications](../APPLICATIONS_OUTPUT_SCHEMA.md) | [`applications.json`](baselines/v2.0.0/json/applications.json) |
| Clean | `1` | [Clean](../CLEAN_OUTPUT_SCHEMA.md) | [`clean.json`](baselines/v2.0.0/json/clean.json) |
| Report | `1` | [Report](../REPORT_OUTPUT_SCHEMA.md) | [`report.json`](baselines/v2.0.0/json/report.json) |
| Packs | `1` | [Packs](../PACKS_OUTPUT_SCHEMA.md) | [`packs.json`](baselines/v2.0.0/json/packs.json) |
| Rule validation | `1` | [Rule validation](../RULE_VALIDATION_SCHEMA.md) | [`validate-rules.json`](baselines/v2.0.0/json/validate-rules.json) |

Performance reports also use internal schema version `1`. Version and generic
framework JSON do not claim one of the command-specific schemas; their existing
shape is nevertheless compatibility-sensitive and represented by
[`version.txt`](baselines/v2.0.0/version.txt).

For every schema above, v2.1 must preserve:

- existing field names and types;
- required versus optional status;
- enum raw values;
- units and numeric semantics;
- array ordering;
- deterministic sorted JSON keys; and
- the meaning of `schemaVersion`.

An optional additive field still requires compatibility review. A removal,
rename, type change, enum reinterpretation, or semantic change requires a new
schema version and is outside the v2.1 plan.

## Rule and Manifest Schema Versions

Owly accepts rule schema versions `1` and `2`:

- schema `1` remains supported with its documented compatibility defaults;
- schema `2` is the metadata-complete format required for new bundled rules;
  and
- unknown numeric versions decode for diagnostics but fail validation.

The rule-pack `manifest.json` schema remains version `1`. Path patterns remain
version-one exact-path and directory-prefix strings. v2.1 must not introduce a
new path syntax, silently normalize paths, expand `~` inside the matcher, or
change case-sensitive matching.

See [Rule Schema](../RULE_SCHEMA.md),
[Rule Authoring](../RULE_AUTHORING.md), and [Rule Packs](../RULE_PACKS.md).

## Rule Loading and Precedence Guarantees

Runtime loading order is frozen:

```text
Built-in rules
    ↓
Compatible installed rule packs
    ↓
User custom rules
    ↓
Overrides
    ↓
Disables
```

Within a collection, deterministic file discovery and declared rule order are
preserved. Invalid custom files or packs produce diagnostics without preventing
independent valid inputs from loading.

For multiple successful matches on one node, the winner is selected by:

1. greater path-component depth;
2. greater logical path length, excluding a prefix marker's trailing slash;
3. exact pattern over directory-prefix pattern;
4. earlier original rule order; and
5. earlier original pattern order.

Every discarded successful match remains attached to the resolution for
diagnostics. Matching is case-sensitive, string-only, boundary-aware, and
performs no filesystem access.

No v2.1 milestone may change these priorities, their tie-breaking direction,
or the built-in → pack → custom → override → disable merge order.

## Bundled Rule Registry Statistics

The v2.0.0 bundled registry contains:

| Family | Rules |
| --- | ---: |
| Browsers | 39 |
| Apple development | 12 |
| Third-party developer tools | 22 |
| Package managers | 29 |
| Containers and virtualization | 35 |
| AI and machine learning | 22 |
| **Total** | **159** |

The registry contains exactly `159` JSON files, `159` unique identifiers, and
`348` unique path patterns. The Package Managers coverage reuses three Gradle
rules counted in the third-party developer-tools family; the total remains the
physical-resource count above.

[`bundled-rules.tsv`](baselines/v2.0.0/bundled-rules.tsv) freezes the canonical
JSON SHA-256, rule identifier, and resource path for every v2.0 bundled rule.
Future milestones may add rules, but an existing baseline rule may not be
removed or changed without an explicit compatibility decision.

## Supported Platforms and Architectures

The package deployment target is macOS 13 Ventura or newer. Release artifacts
and CI support:

- Apple Silicon: `arm64`;
- 64-bit Intel: `x86_64`; and
- a universal binary containing both architectures.

The v2.0 CI baseline uses native `macos-26` Apple Silicon and
`macos-26-intel` runners. The Homebrew formula requires macOS Ventura and
installs the universal binary plus `Owly_StorageCore.bundle`.

Removing an architecture, increasing the deployment target, or omitting the
resource bundle is a compatibility break and is outside v2.1.

## Public API Freeze

`StorageCore` is the public library product. The CLI executable is frozen by
its command, help, exit-code, and output contracts rather than by treating
`StorageCLI` as a library product.

The v2.0 public `StorageCore` symbol graph contains `1,031` canonical public
symbols when generated with Apple Swift 6.3.3. The canonical symbol projection
has SHA-256:

```text
0a63a41a35193f5fec2856a94c390a6c8dfc5b725e00ca52aa42512952dd707a
```

The projection sorts each public symbol's kind identifier, path components,
and declaration-fragment spelling before hashing. Platform metadata and symbol
graph file ordering are excluded. See
[`public-api.txt`](baselines/v2.0.0/public-api.txt).

Removing, renaming, narrowing access to, or changing the declaration of an
existing public symbol is prohibited during v2.1. An additive public API still
requires an architecture note, symbol-graph review, documentation, and source
compatibility tests. The baseline validator deliberately reports any digest
change so additions cannot pass unnoticed.

## Schema Freeze

Compatibility-sensitive schema declarations include:

- command output models and their `currentSchemaVersion` constants;
- `ReportDocument` and performance-report schemas;
- `RuleVersion`, `RuleFile`, `Rule`, and schema-v1 defaults;
- `PackManifest.supportedSchemaVersion`;
- public enum raw values used in JSON; and
- sorted-key encoding and omission rules.

Schema documentation and the corresponding tests are part of the same
contract. Updating documentation alone does not authorize a behavioral schema
change.

## Report Format Baselines

The deterministic fixture reports are frozen copies of the v2.0 release
examples:

- [`report.md`](baselines/v2.0.0/reports/report.md);
- [`report.html`](baselines/v2.0.0/reports/report.html); and
- [`report.csv`](baselines/v2.0.0/reports/report.csv).

Their v2.0 byte hashes are frozen in
[`manifest.json`](baselines/v2.0.0/manifest.json). The source examples remain
unmodified release assets.

Markdown section order, CSV record ordering and escaping, and standalone HTML
offline behavior remain compatibility-sensitive. The version-one CSV contract
in [Report Output Schema](../REPORT_OUTPUT_SCHEMA.md) is normative if an
illustrative example and a schema statement ever disagree.

## Performance Baseline

[`performance.json`](baselines/v2.0.0/performance.json) records the v2.0
deterministic fixture sizes, iteration counts, debug timing sample, HTML sample,
registry loading sample, and match-heavy resolution sample. The source of truth
for methodology is [Performance](../PERFORMANCE.md).

The performance contract freezes:

- fixture construction and exact fixture sizes;
- target names and measured boundaries;
- stable consumed checksums;
- release-mode registry and resolution guards;
- the 120-second catastrophic-regression ceiling; and
- comparison only across equivalent environment metadata.

Absolute milliseconds are not a public service-level promise. Future results
must be compared on the same runner, architecture, toolchain, configuration,
and fixture revision.

## Release Validation Pipeline

`Scripts/validate-release-readiness.sh` runs these gates in fixed order:

1. version alignment;
2. debug build;
3. release build;
4. complete tests;
5. SwiftLint strict mode;
6. swift-format strict mode;
7. public symbol-graph generation;
8. Markdown and local-link validation;
9. JSON rule validation and duplicate identifier/path audit;
10. release-mode performance benchmarks;
11. `git diff --check`; and
12. the production and test `TODO`/`FIXME` audit.

CI runs the pipeline on native `arm64` and `x86_64` macOS runners. Release
publication separately verifies archives, checksums, signatures, universal
architecture, smoke tests, source contents, and the Homebrew formula checksum.

Milestone 0 adds `Scripts/validate-v2.1-baselines.sh` as a focused development
gate. It does not alter the v2.0 release pipeline or packaging.

## Compatibility-Sensitive Files

The following groups require explicit compatibility review during v2.1:

| Contract | Files |
| --- | --- |
| Command registration and help | `Sources/StorageCLI/OwlyCommand.swift`, `Sources/StorageCLI/App/CLIHelp.swift`, `Sources/StorageCLI/Commands/` |
| Exit behavior and errors | `Sources/StorageCLI/App/ExitCode.swift`, `CLIError.swift`, `CLIErrorPresentation.swift` |
| JSON encoding | `Sources/StorageCLI/Output/JSONPrinter.swift`, command output models, Applications, Packs, Validation, Reporting |
| Report formats | `Sources/StorageCLI/Reporting/`, `docs/*OUTPUT_SCHEMA.md`, `docs/HTML_REPORT.md` |
| Rule schema and matching | `Sources/StorageCore/Rules/`, `Sources/StorageCore/Models/Rule*` |
| Rule packs and custom rules | `Sources/StorageCore/RulePacks/`, `Sources/StorageCore/Rules/Custom/` |
| Bundled registry | `Resources/rules/` |
| Public API and deployment | `Package.swift`, public declarations under `Sources/StorageCore/` |
| Version and packaging | `VERSION`, `OwlyCore.swift`, workflows, release scripts, formula |
| Performance methodology | `Tests/Performance/`, `Sources/StorageCLI/Performance/`, `docs/PERFORMANCE.md` |

This list is a review map, not permission to edit frozen production behavior in
Milestone 0.

## Compatibility-Sensitive Tests

At minimum, future milestones must retain and run:

- `CLIHelpSnapshotTests` and command-registration tests;
- `CLIErrorPresentationTests` and validation exit-code tests;
- Scan, Doctor, Explain, Search, Clean, Applications, Packs, validation, and
  report output tests;
- Markdown, JSON, CSV, and HTML renderer tests;
- `RuleCompatibilityTests`, `RuleSchemaTests`, `RuleValidatorTests`, and
  `RuleLoaderTests`;
- `PathPatternTests`, `PathPatternParserTests`, and `PathMatcherTests`;
- `RuleConflictResolverTests`, `RuleResolutionTests`, and registry tests;
- custom-rule and rule-pack merge, provenance, compatibility, and CLI tests;
- scanner determinism, permission, cancellation, and aggregation tests;
- all `PerformanceTests`; and
- public symbol-graph generation.

Assertions may be strengthened. They must not be deleted, skipped, loosened, or
updated merely to make an unintended contract change pass.

## Contracts That Must Not Change During v2.1

- Existing commands and arguments continue to parse with their current meaning.
- Default command behavior remains byte-for-byte compatible where output is
  deterministic.
- Existing exit codes retain their values and error mappings.
- Existing schema-v1 fields, enum values, ordering, and semantics remain valid.
- Rule schemas 1 and 2 remain accepted with current defaults and validation.
- Pack manifest schema 1 remains accepted.
- Path matching remains case-sensitive, string-only, and boundary-aware.
- Rule and custom-source precedence remains unchanged.
- Existing bundled rule identifiers and resources remain intact.
- Existing public `StorageCore` declarations remain source compatible.
- Cleanup remains dry-run by default and revalidates before deletion.
- Analysis remains deterministic, offline, local, and telemetry-free.
- macOS 13, `arm64`, and `x86_64` support remain intact.
- Existing report formats and release validation gates remain available.

Use the [Compatibility Checklist](COMPATIBILITY_CHECKLIST.md) for every future
v2.1 milestone.

## Milestone 0 Exit Status

- Baseline command, schema, symbol-graph, registry, report, and performance
  fixtures are recorded and reproducible.
- Compatibility-sensitive files and tests are explicitly listed.
- Supported macOS and architecture coverage is recorded.
- v2.1 success criteria and non-goals are approved above.
- No unresolved design question blocks Milestone 1, the Rule Fixture Harness.
