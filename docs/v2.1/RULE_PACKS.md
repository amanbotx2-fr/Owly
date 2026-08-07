# Owly v2.1 Rule Pack Foundation

Rule Packs are curated, versioned collections of declarative Owly rules. They let maintainers
ship storage knowledge independently from the Owly binary while preserving the production rule
parser, validator, compiler, matcher, precedence resolver, recommendation engine, and
explainability pipeline.

Milestone 3 hardens the Rule Pack foundation already introduced in v2.0. It does not add a
network registry, downloader, installer, updater, executable plugin format, or new matching
behavior. Pack discovery and parsing happen once during startup. A completed registry is
immutable and performs no pack-directory access during a scan.

For the general publishing workflow, see the canonical [Rule Pack Author Guide](../RULE_PACKS.md).
For rule fields and safety policy, see [Rule Authoring](../RULE_AUTHORING.md) and
[Rule Schema](../RULE_SCHEMA.md).

## Foundation Guarantees

The v2.1 foundation guarantees:

- manifest schema version 1 remains compatible with v2.0;
- built-in rules remain the initial source of truth;
- every accepted external rule uses the production rule pipeline;
- a pack is accepted or rejected atomically;
- an invalid pack cannot partially modify the active registry;
- independent packs continue after another pack is rejected;
- pack directories and rule files have deterministic literal ordering;
- duplicate pack identities, rule identities, and raw path patterns are rejected;
- pack provenance survives compilation and resolution;
- external rules cannot override or disable another source;
- user Custom Rules still apply after packs; and
- no pack operation performs network access or executes pack content.

These guarantees supplement the frozen [v2.1 compatibility baseline](BASELINE.md). They do not
change any existing command JSON schema, exit code, match rule, precedence rule, or bundled rule.

## Architecture

The foundation extends the existing startup boundary rather than introducing a parallel engine:

```text
PackDiscovery
    │ direct, non-symbolic-link directories
    ▼
PackDirectoryLoader
    ├── decode manifest.json once
    ├── PackValidator
    ├── CustomRuleDiscovery
    ├── CustomRuleParser / CustomRuleValidator
    └── CustomRuleMerger with Rule Pack policy
            │
            ▼
PackLoader
    ├── deterministic pack order
    ├── atomic pack acceptance
    ├── identity and conflict tracking
    └── PackRuntimeReport
            │
            ▼
Custom Rule overlays
            │
            ▼
RuleRegistry (compiled once, immutable)
```

| Component | Responsibility |
| --- | --- |
| `PackManifest` | Immutable schema-v1 metadata and unknown-field capture |
| `PackCompatibility` | Deterministic Semantic Version comparison |
| `PackValidator` | Manifest field, schema, URL, version, and compatibility diagnostics |
| `PackDiscovery` | Direct pack directory discovery in stable order |
| `PackDirectoryLoader` | Atomic loading of one manifest and its direct rule files |
| `PackLoader` | Ordered multi-pack merge and collection-level reporting |
| `CustomRuleMerger` | Existing rule identity, pattern, inheritance, and source policy |
| `RuleRegistry` | One immutable compiled registry and stable indexes |
| `RuleFixtureRegistryLoader` | Fixture-only adapter over the same production loaders |

`StorageEngine` continues to consume the final `RuleRegistry`; it does not know how a pack was
authored or distributed.

## On-Disk Layout

Owly discovers installed packs as direct children of:

```text
~/.local/share/owly/packs/
```

Each child is one atomic pack:

```text
~/.local/share/owly/packs/
├── 10-team-tools/
│   ├── manifest.json
│   └── rules/
│       ├── 10-cache.yaml
│       └── 20-settings.json
└── 20-media-tools/
    ├── manifest.json
    └── rules/
        └── 10-render-cache.yml
```

Only direct `.json`, `.yaml`, and `.yml` children of `rules/` participate. Hidden entries,
symbolic links, nested directories, and unsupported extensions are ignored. A missing installed
root means that no packs are installed and is not an error.

Directory names are operational ordering keys, not identities. Renaming a directory can change
merge order, but it cannot change the manifest identity or rule provenance.

## Manifest Schema Version 1

Every pack contains UTF-8 JSON named exactly `manifest.json`:

```json
{
  "schemaVersion": 1,
  "id": "owly-rules-example",
  "name": "Example Developer Tools",
  "version": "1.2.0",
  "description": "Deterministic storage knowledge for Example developer tools.",
  "author": "Example Rule Pack Maintainers",
  "license": "MIT",
  "homepage": "https://example.com/owly-rules-example",
  "minimumOwlyVersion": "2.0.0"
}
```

All schema-v1 fields are required.

| Field | Type | Validation | Purpose |
| --- | --- | --- | --- |
| `schemaVersion` | integer | Exactly `1` | Selects the manifest contract |
| `id` | string | Nonempty and unique in the discovered collection | Stable pack identity and provenance identifier |
| `name` | string | Nonempty | Human-readable display name |
| `version` | string | Valid Semantic Version | Pack content version |
| `description` | string | Nonempty | Concise pack scope |
| `author` | string | Nonempty | Maintainer or organization |
| `license` | string | Nonempty | Declared SPDX-compatible license identifier |
| `homepage` | string | Absolute HTTP or HTTPS URL | Source, documentation, or project page |
| `minimumOwlyVersion` | string | Valid Semantic Version | Oldest Owly release allowed to load the pack |

The conceptual `packIdentifier` is represented by `id`. Compatibility is represented by
`minimumOwlyVersion`. These names are frozen by manifest schema version 1.

`createdWith` and a declared `ruleCount` are deliberately not schema-v1 fields. Unknown fields
produce warnings and are ignored. Owly derives the activated rule count from successfully
validated documents so a stale or untrusted manifest value cannot affect inventory, analytics,
or loading. A future manifest contract must use a new schema version rather than reinterpreting
version 1.

Malformed JSON, missing fields, and wrong JSON types fail decoding. Unknown fields are warnings;
they do not become executable behavior or enter the encoded manifest contract.

## Identity

Pack identity is the manifest `id`, not the directory name, display name, or homepage. Authors
should use a globally stable, namespaced value such as:

```text
owly-rules-example
com.example.owly-rules-team-tools
```

Identity rules are deterministic:

1. packs are inspected in directory order;
2. the first decoded manifest reserves its identifier;
3. a later manifest with that identifier is rejected; and
4. an earlier invalid or incompatible decoded manifest still reserves the identity.

Reserving decoded identities prevents a malformed, incompatible, or reordered directory from
silently selecting a different pack with the same claimed identity. A malformed manifest that
cannot be decoded cannot reserve an unknown identifier.

Rule identifiers must be unique across built-ins, all earlier compatible packs, and the current
pack. Keep identifiers stable after publication because fixtures, explanations, overrides, and
diagnostics refer to them.

## Semantic Version Compatibility

Both `version` and `minimumOwlyVersion` use Semantic Versioning with three numeric core
components. Empty prerelease/build identifiers, leading-zero numeric identifiers, and malformed
separators are invalid.

```text
current Owly >= minimumOwlyVersion  → compatible
current Owly <  minimumOwlyVersion  → incompatible
```

Examples:

| Minimum | Current | Result |
| --- | --- | --- |
| `2.0.0` | `2.1.0` | Compatible |
| `2.1.0-beta.1` | `2.1.0` | Compatible |
| `2.2.0` | `2.1.0` | Incompatible |
| `2.1` | `2.1.0` | Invalid manifest metadata |
| `2.1.0-` | `2.1.0` | Invalid manifest metadata |

An incompatible pack contributes no rules. Other independently valid packs continue loading.
Build metadata does not change Semantic Version precedence.

## Validation Pipeline

One pack passes through these gates in order:

1. required `manifest.json` exists and decodes;
2. manifest schema and required metadata validate;
3. pack identity is unique;
4. the current Owly version satisfies compatibility;
5. direct `rules/` exists and is readable;
6. supported rule files parse once;
7. schema-v1/v2 rule validation succeeds;
8. pack operations are restricted to additions and inheritance;
9. inheritance is complete and acyclic;
10. rule identifiers and raw path patterns are unique; and
11. the complete candidate registry compiles successfully.

Warnings remain visible but do not reject a pack. Any error rejects the complete pack. The loader
reports errors as typed, ordered diagnostics instead of exposing decoder or runtime failures.

Common diagnostic codes include:

| Code | Meaning |
| --- | --- |
| `missing-pack-manifest` | `manifest.json` is absent |
| `malformed-pack-manifest` | JSON cannot decode into schema-v1 fields |
| `unsupported-pack-schema-version` | `schemaVersion` is not supported |
| `invalid-pack-manifest` | Required metadata, URL, or version is invalid |
| `duplicate-pack-identifier` | A prior decoded manifest claimed the same pack identity |
| `incompatible-pack-version` | The pack requires a newer Owly version |
| `missing-pack-rules-directory` | The direct `rules/` directory is absent |
| `invalid-pack-operation` | A pack attempted a user-only override or disable |
| `duplicate-identifier` | A rule ID conflicts with the active registry or its pack |
| `duplicate-pattern` | A raw path pattern already belongs to an active rule |
| `unsupported-manifest-field` | Unknown manifest metadata was ignored with a warning |

Diagnostics retain their source file, rule identifier when known, line when available, severity,
stable code, and actionable reason.

## Atomic Merge Algorithm

Runtime construction preserves the frozen order:

```text
Bundled rules
    ↓
Pack directory 1
    ↓
Pack directory 2
    ↓
…
    ↓
User Custom Rule additions and overrides
    ↓
User disables
    ↓
Immutable compiled registry
```

For each pack, validation runs against the registry produced by every earlier compatible source.
If the candidate pack contains any error, the pre-pack registry remains unchanged. The next pack
is evaluated against that unchanged registry. There is no partial merge or rollback mutation.

Rule Packs may add a rule or define a new rule that inherits metadata. They cannot override or
disable existing rules. Those policy operations belong to the user Custom Rule layer, which runs
after pack loading.

Merge order only establishes stable registry order. It does not change match precedence. The
production resolver still selects a winning match by component depth, logical path length, exact
over prefix, earlier rule order, and earlier pattern order.

## Duplicate Detection

Three independent identities are protected:

- pack `id` across every decoded manifest in the collection;
- rule `id` across built-ins, earlier accepted packs, and the candidate pack; and
- exact raw path-pattern text across the active candidate registry.

Duplicate checks happen before the runtime registry is published. A conflict rejects the later
pack atomically and identifies the affected manifest or rule file. Patterns are compared exactly;
Owly does not normalize, expand `~`, resolve symlinks, or infer equivalence.

Two different prefix patterns may intentionally overlap. That is not a duplicate; it must have
fixtures proving the expected production precedence and protected boundaries.

## Deterministic Ordering

Ordering is independent of filesystem enumeration order:

1. direct pack directory name using literal POSIX comparison;
2. standardized full path when directory names tie;
3. direct rule filename using the same literal ordering; and
4. declaration order within each rule or fixture document.

Repeated loading of unchanged inputs produces equal rules, reports, diagnostics, provenance, and
fixture JSON. Human terminal output includes elapsed time, which is presentation metadata; its
sections, cases, and diagnostics retain stable ordering.

## Provenance

Every accepted rule stores:

```text
source            rule-pack
sourceIdentifier  <manifest id>
```

Compilation, matching, resolution, intelligence, and explainability preserve those values. A
fixture can assert them directly:

```json
{
  "path": "/synthetic/Example/Cache",
  "expect": {
    "matches": true,
    "winningRule": "example-cache",
    "provenance": {
      "source": "rule-pack",
      "identifier": "owly-rules-example"
    }
  }
}
```

If a user later overrides a pack rule, the effective source is `custom-override`; the pack loader
does not rewrite that user policy.

## Authoring a Pack

Start with a narrow ownership and maintenance boundary:

1. choose a stable pack identifier;
2. create the required layout and schema-v1 manifest;
3. author schema-v2 rules with complete metadata and evidence;
4. use sortable filenames;
5. add positive, boundary, protected-data, precedence, metadata, and provenance fixtures;
6. validate rules and execute fixtures through production code;
7. stage the pack beneath an isolated pack collection;
8. inspect typed pack diagnostics; and
9. test the collection repeatedly before distribution.

Example rule:

```yaml
schemaVersion: 2
id: example-cache
displayName: Example Cache
application: Example Tool
version: 1.0.0
author: Example Rule Pack Maintainers
owner: Example Tool
category: cache
description: Reproducible cache data generated by Example Tool.
purpose: Speeds up repeated Example Tool operations.
explanation: Example Tool recreates this cache when it is needed.
risk: safe
cleanupStrategy: Remove only this cache and allow Example Tool to rebuild it.
recommendation: safe
confidence: 96
priority: 100
safeToDelete: true
supportedMacOSVersions:
  minimum: 13.0
match:
  path: ~/Library/Caches/com.example.tool/
references:
  - https://example.com/tool/cache-documentation
```

Unknown is preferred over an unproven classification. Never use a pack to infer source-code,
project, credential, profile, license, message, dataset, or user-content locations.

## Production Fixture Workflow

One pack keeps fixtures beside its manifest:

```text
example-pack/
├── manifest.json
├── rules/
└── fixtures/
    └── 10-example.fixtures.json
```

Run:

```bash
swift run owly validate-rules ./example-pack --run-tests
swift run owly validate-rules ./example-pack --run-tests --json
```

For multiple packs, use a fixture-suite wrapper so `fixtures/` cannot be mistaken for an
installed pack:

```text
pack-suite/
├── packs/
│   ├── 10-example/
│   │   ├── manifest.json
│   │   └── rules/
│   └── 20-example-additions/
│       ├── manifest.json
│       └── rules/
└── fixtures/
    └── 10-collection.fixtures.json
```

```bash
swift run owly validate-rules ./pack-suite --run-tests
swift run owly validate-rules ./pack-suite --run-tests --json
```

The wrapper is a fixture-harness input convention. Production installation still uses direct
pack children beneath `~/.local/share/owly/packs/`.

The collection harness compiles bundled rules and all compatible packs once, then runs every
synthetic candidate through production resolution, recommendation, risk, confidence,
explainability, and provenance code. If any pack has an error, the fixture registry is withheld
and cases are skipped behind the validation failure. This prevents fixtures from passing against
a partial collection.

See [Rule Fixtures](RULE_FIXTURES.md) for the full schema and expected contributor workflow.

## Troubleshooting

| Symptom | Likely cause | Resolution |
| --- | --- | --- |
| Pack is `Invalid` | Manifest, rule, operation, ID, or pattern validation failed | Inspect the first error in `owly packs --verbose` |
| Pack is `Incompatible` | `minimumOwlyVersion` is newer than the current executable | Use a compatible pack release or update Owly explicitly |
| Later pack duplicates an invalid pack | Earlier decoded manifest reserved the same identity | Remove or rename one installed pack after verifying provenance |
| `duplicate-identifier` | Rule ID exists in built-ins or an earlier accepted pack | Use a stable globally unique rule ID |
| `duplicate-pattern` | Raw pattern already has an active owner | Remove the duplicate or narrow to a distinct documented boundary |
| Fixture cases are skipped | Pack validation prevented registry publication | Fix manifest/rule diagnostics before reviewing expectations |
| Rule matches but provenance differs | A Custom Rule override became authoritative | Inspect the runtime source and local overlays |
| Unknown manifest field warning | Field is outside schema version 1 | Remove it or accept that current Owly ignores it |
| Empty pack loads with zero rules | `rules/` exists but has no supported direct files | Add validated rules or treat the pack as an intentional placeholder outside release artifacts |

Do not resolve conflicts by weakening negative fixtures or broadening patterns. Correct the
manifest, identity, rule, or installation ordering that caused the diagnostic.

## Performance and Security

For `P` packs, `R` rule documents, and `K` path patterns, startup loading is linear in discovered
input plus registry construction. Rules and patterns are parsed and compiled during initialization;
candidate matching performs no manifest or pack filesystem lookup.

Pack input is data, never executable code. Owly:

- reads only local manifest and supported rule files;
- does not follow symbolic-link pack directories;
- does not fetch homepages or references;
- does not run scripts, hooks, or installers;
- does not retry or watch pack directories; and
- does not send pack metadata or diagnostics anywhere.

Pack authors should distribute immutable archives, checksums, a license, and release notes. Users
or offline package managers remain responsible for copying the verified directory into the
installed root.

## Validation Checklist

The Rule Authoring Toolkit provides the recommended pack-specific workflow:

```bash
owly author create-pack ./example-pack --dry-run
owly author validate-pack ./example-pack --dry-run
owly author explain-rule ./example-pack '/synthetic/candidate'
```

It reuses this foundation and the production fixture harness; it does not introduce a second
validator or matcher. See the [Rule Authoring Toolkit](RULE_AUTHORING_TOOLKIT.md) for templates,
diagnostic severities, conflict previews, JSON output, and troubleshooting.

- [ ] `manifest.json` uses schema version 1 and all required fields.
- [ ] Pack identity is stable and globally unique.
- [ ] Versions are valid Semantic Versions without empty identifiers.
- [ ] `minimumOwlyVersion` reflects actual schema requirements.
- [ ] `rules/` exists and contains only intended direct rule files.
- [ ] Rules use additions or inheritance, never override or disable.
- [ ] Every rule and raw path pattern is unique in the intended collection.
- [ ] Every rule has positive, negative, boundary, safety, metadata, and provenance fixtures.
- [ ] Overlapping patterns have explicit production precedence fixtures.
- [ ] Single-pack and collection fixtures pass in terminal and JSON modes.
- [ ] Repeated JSON execution is byte-identical.
- [ ] The v2.1 compatibility baseline passes.
- [ ] Full build, test, lint, format, Markdown, and rule validation passes.

Recommended repository validation:

```bash
swift build
swift build -c release
swift test
swift run owly validate-rules ./example-pack --run-tests
swift run owly validate-rules ./example-pack --run-tests --json
Scripts/validate-v2.1-baselines.sh
Scripts/validate-release-readiness.sh
git diff --check
```

## Compatibility Status

Milestone 3 adds no command, flag, exit code, report format, rule schema, manifest schema, matching
algorithm, precedence rule, bundled rule, or release-package change. Ordinary
`owly validate-rules` remains unchanged; only the already opt-in `--run-tests` fixture mode gains
the multi-pack suite input convention.

No migration is required for existing v2.0 packs. Valid manifests and rules keep their existing
meaning. The stricter malformed-SemVer check affects only strings that were never valid Semantic
Versions. Duplicate pack identities now produce deterministic conflicts even when the earlier
decoded manifest is invalid or incompatible.

## Related Documentation

- [Rule Pack Author Guide](../RULE_PACKS.md)
- [Rule Fixture Harness](RULE_FIXTURES.md)
- [Rule Authoring Toolkit](RULE_AUTHORING_TOOLKIT.md)
- [Rule Fixture Output Schema](RULE_FIXTURE_OUTPUT_SCHEMA.md)
- [Rule Authoring Guide](../RULE_AUTHORING.md)
- [Rule Schema](../RULE_SCHEMA.md)
- [Custom Rules](../CUSTOM_RULES.md)
- [Packs Output Schema](../PACKS_OUTPUT_SCHEMA.md)
- [Architecture](../ARCHITECTURE.md)
- [Performance](../PERFORMANCE.md)
- [Compatibility Baseline](BASELINE.md)
- [Compatibility Checklist](COMPATIBILITY_CHECKLIST.md)
