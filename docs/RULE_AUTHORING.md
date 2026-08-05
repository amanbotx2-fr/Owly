# Rule Authoring Guide

Owly rules are reviewed storage knowledge. A rule connects one stable lexical path to an
application, a storage purpose, a risk declaration, and an explanation. It does not inspect the
filesystem, run code, or make a probabilistic guess.

This guide explains how to design production-quality rules for Owly's bundled knowledge base.
The canonical types, required fields, and validation constraints are in the
[Rule Schema](RULE_SCHEMA.md). For local policy, use [Custom Rules](CUSTOM_RULES.md). For a
curated external collection, use a [Rule Pack](RULE_PACKS.md).

## Philosophy

Owly prefers an unknown result to an unsafe classification. A useful rule is not the broadest
pattern that can match; it is the narrowest stable claim that can be explained and defended.

Every rule should answer:

1. What storage is this?
2. Which application or system component owns it?
3. Why does it exist?
4. What happens if it is removed?
5. How certain is the path-to-purpose relationship?
6. What evidence supports the rule?

Rules describe. Intelligence interprets. Cleanup remains a separate, explicit workflow.

## Deterministic design principles

### Use stable paths

Prefer a location documented by the vendor or consistently established by maintained source code.
Do not infer ownership from a filename, extension, project name, process state, or nearby file.

### Make one classification per file

Cache, credentials, profiles, downloads, and logs have different risk. Put them in separate rule
files even when one application owns all of them. This lets a narrow safe path coexist with a
broad protected fallback.

### Keep matching lexical

Supported patterns are exact paths and directory prefixes. They are case-sensitive and are not
normalized. Wildcards, regular expressions, exclusions, symlink resolution, home expansion, and
filesystem probing are not available.

### Protect uncertainty

If a directory combines disposable and irreplaceable data, classify it as `review` or `critical`,
or leave it unknown. Never mark the whole directory safe because one child is a cache.

### Separate confidence from safety

Confidence expresses certainty about the rule's identification. Risk and `safeToDelete` express
the removal policy. A rule can confidently identify critical credentials, or have moderate
confidence about review-only storage.

### Preserve stable identities

Rule identifiers are consumed by overrides, disables, diagnostics, and explanations. Treat an
identifier as a public compatibility key.

## Rule lifecycle

```text
Research a stable path
        |
        v
Define ownership and one storage purpose
        |
        v
Choose category, risk, and deletion safety
        |
        v
Write a schema-v2 JSON document
        |
        v
Validate fields and collection-wide uniqueness
        |
        v
Test positive, negative, and precedence cases
        |
        v
Review evidence and safety wording
        |
        v
Merge into bundled resources
        |
        v
Load, compile, and index once at startup
```

At runtime, a validated pattern is parsed once, stored in the immutable registry, matched against
the completed tree, and resolved by deterministic precedence. Rule metadata then flows into
intelligence, analytics, attribution, explainability, and reports.

## Schema v1 and schema v2

Schema version 1 remains supported so existing rule collections continue to load unchanged.
Schema version 2 is the authoring standard for new bundled rules.

| Area | Version 1 | Version 2 |
| --- | --- | --- |
| Matching fields | Explicit | Explicit |
| Knowledge metadata | Compatibility defaults | Explicit and required |
| Path behavior | Exact and directory prefix | Exact and directory prefix |
| Precedence behavior | Current deterministic policy | Same policy |
| New contribution policy | Maintenance only | Use for all new rules |

The exact compatibility defaults are documented in
[Schema v1 compatibility defaults](RULE_SCHEMA.md#schema-v1-compatibility-defaults).

## Field authoring checklist

The [Rule Schema field reference](RULE_SCHEMA.md#field-reference) is authoritative. Use this table
as an authoring checklist.

| Field | Authoring question |
| --- | --- |
| `id` | Is this a stable, globally unique compatibility identifier? |
| `schemaVersion` | Is this `2` for a new bundled rule? |
| `displayName` | Does this name the specific storage classification? |
| `application` | Does this use the canonical application name used by related rules? |
| `version` | Does this identify the revision of the rule knowledge? |
| `author` | Is the maintainer clearly identified? |
| `owner` | Who creates or manages the matched data? |
| `category` | Is this the narrowest truthful supported category? |
| `description` | Does this concisely state what the rule recognizes? |
| `purpose` | Does this explain why the storage exists? |
| `explanation` | Does this justify the classification without inference? |
| `riskLevel` | Does this reflect the consequence of removal? |
| `cleanupStrategy` | Does this state the expected removal impact? |
| `confidence` | Does this reflect certainty in the identification, not deletion safety? |
| `safeToDelete` | Is automatic cleanup consideration explicitly justified? |
| `priority` | Is this valid metadata rather than an attempted precedence control? |
| `supportedMacOSVersions` | Is the documented compatibility range accurate? |
| `pathPatterns` | Are all patterns stable, narrow, lexical, and unique? |
| `references` | Do the optional citations support the path and semantics? |

## Recommendations

Bundled JSON rules do not store a `recommendation` string. The Intelligence Engine derives a
structured outcome from the resolved category, `riskLevel`, and `safeToDelete` values:

| Metadata | Result |
| --- | --- |
| `category: system` | System managed |
| `riskLevel: critical` | Keep |
| `riskLevel: review` | Review |
| `riskLevel: safe` and `safeToDelete: true` | Safe to Clean |
| `riskLevel: safe` and `safeToDelete: false` | Requires manual verification |

Use the conventional combinations unless a reviewed exception is necessary:

| Intended recommendation | `riskLevel` | `safeToDelete` |
| --- | --- | ---: |
| Safe to Clean | `safe` | `true` |
| Review | `review` | `false` |
| Keep | `critical` | `false` |

Custom Rules expose `recommendation: safe`, `review`, or `keep` as an authoring convenience. The
custom loader maps those values to the same metadata; it does not introduce a second intelligence
policy.

## Confidence

Confidence is a deterministic author declaration from `0.0` through `1.0`. Owly copies it without
calibration or runtime adjustment.

Ask: "How certain are we that this exact path belongs to this application and has the described
purpose?"

Suggested review bands are guidance, not engine thresholds:

| Range | Appropriate evidence |
| --- | --- |
| `0.98...0.99` | Vendor-documented, application-specific path with stable semantics |
| `0.94...0.97` | Stable maintained path with strong source or release evidence |
| `0.90...0.93` | Established path with some release or installation variability |
| Below `0.90` | Usually reconsider the pattern, narrow the claim, or prefer unknown |

Avoid `1.0` unless the identification contract is truly invariant. Do not lower confidence to
justify a dangerous safe classification; change the risk or leave the location unknown instead.

## Risk

Risk describes the consequence of removing the matched data:

- `safe`: reproducible data with a clear and limited regeneration cost;
- `review`: data whose removal can affect a workflow, require a large download, or discard useful
  state; and
- `critical`: credentials, configuration, user data, persistent application state, licenses, or
  other protected content.

When a directory contains mixed risk, choose the most protective truthful value for the broad
path. Add narrower child rules only when those children are independently stable and homogeneous.

## Categories

Categories describe storage type, not cleanup safety. For example, downloads may require review,
logs may be safe or protected, and application data may contain either caches or critical state.

Supported values are:

- `cache`
- `build-artifact`
- `application-data`
- `developer-tool`
- `downloads`
- `media`
- `logs`
- `system`
- `user-data`
- `other`

Detailed category meanings are maintained in the
[Rule Schema](RULE_SCHEMA.md#categories).

## Precedence

When several rules match one node, Owly selects one authoritative result in this order:

1. greater path-component depth;
2. longer logical path;
3. exact pattern over directory prefix;
4. earlier original registry order; and
5. earlier original pattern order.

The directory-prefix trailing slash is a kind marker and does not add to logical length.
`priority` does not participate in this algorithm.

Design precedence deliberately. A common safe structure is:

```text
Protected application root/         -> Keep fallback
Protected application root/Cache/   -> Safe, more-specific child
Protected application root/Models/  -> Review, more-specific child
```

Do not rely on filename ordering as the primary safety boundary. Path specificity should make the
intended result clear, while stable registry order handles only otherwise equal ties.

## Metadata and explanations

The three explanatory fields have distinct jobs:

| Field | Purpose |
| --- | --- |
| `description` | What this rule recognizes |
| `purpose` | Why the matching storage exists |
| `explanation` | Why Owly assigned this classification |
| `cleanupStrategy` | What removal means and how the data returns, if applicable |

Good wording is concrete and application-specific:

> Xcode stores derived build products and indexes in this directory.

> These artifacts are recreated when the project is rebuilt or reindexed.

Avoid unsupported guarantees:

> This folder is always useless and completely safe to delete.

Explainability must come entirely from declared metadata. Do not mention runtime observations,
current application state, user behavior, or files that the rule cannot inspect.

## Complete JSON examples

### Safe reproducible cache

```json
{
  "id": "example-ide-index-cache",
  "schemaVersion": 2,
  "displayName": "Example IDE Index Cache",
  "application": "Example IDE",
  "version": "1.0.0",
  "author": "Example Maintainers",
  "owner": "Example IDE",
  "category": "cache",
  "description": "Reproducible search and symbol indexes generated by Example IDE.",
  "purpose": "Accelerates project search, navigation, and symbol lookup.",
  "explanation": "Example IDE regenerates these indexes from project source when required.",
  "riskLevel": "safe",
  "cleanupStrategy": "Remove the cache while Example IDE is closed; indexing runs again later.",
  "confidence": 0.98,
  "safeToDelete": true,
  "priority": 100,
  "supportedMacOSVersions": {
    "minimum": "13.0",
    "maximum": null
  },
  "pathPatterns": [
    "~/Library/Caches/com.example.ide/Indexes/"
  ],
  "references": [
    "https://example.com/ide/docs/cache-layout"
  ]
}
```

### Review-only downloaded runtime

```json
{
  "id": "example-ide-runtime-images",
  "schemaVersion": 2,
  "displayName": "Example IDE Runtime Images",
  "application": "Example IDE",
  "version": "1.0.0",
  "author": "Example Maintainers",
  "owner": "Example IDE",
  "category": "developer-tool",
  "description": "Downloaded runtime images managed by Example IDE.",
  "purpose": "Provides local runtime environments for development and testing.",
  "explanation": "Removing an image may break a configured environment until it is downloaded again.",
  "riskLevel": "review",
  "cleanupStrategy": "Review installed runtimes in Example IDE before removing unused images.",
  "confidence": 0.96,
  "safeToDelete": false,
  "priority": 100,
  "supportedMacOSVersions": {
    "minimum": "13.0",
    "maximum": null
  },
  "pathPatterns": [
    "~/Library/Application Support/Example IDE/Runtimes/"
  ],
  "references": [
    "https://example.com/ide/docs/runtime-management"
  ]
}
```

### Protected credentials

```json
{
  "id": "example-cloud-authentication",
  "schemaVersion": 2,
  "displayName": "Example Cloud Authentication",
  "application": "Example Cloud CLI",
  "version": "1.0.0",
  "author": "Example Maintainers",
  "owner": "Example Cloud CLI",
  "category": "user-data",
  "description": "Authentication state and credentials used by Example Cloud CLI.",
  "purpose": "Authenticates the user to configured cloud accounts.",
  "explanation": "This directory contains persistent sign-in state rather than disposable cache data.",
  "riskLevel": "critical",
  "cleanupStrategy": "Keep this data unless account credentials are intentionally being reset.",
  "confidence": 0.99,
  "safeToDelete": false,
  "priority": 100,
  "supportedMacOSVersions": {
    "minimum": "13.0",
    "maximum": null
  },
  "pathPatterns": [
    "~/.config/example-cloud/credentials/"
  ],
  "references": [
    "https://example.com/cloud-cli/docs/authentication"
  ]
}
```

### Complete schema-v1 compatibility example

This form remains valid for existing rules but should not be copied for new contributions.

```json
{
  "id": "legacy-example-cache",
  "schemaVersion": 1,
  "application": "Legacy Example",
  "owner": "Legacy Example",
  "category": "cache",
  "purpose": "Stores reusable application cache entries.",
  "explanation": "The application recreates these entries when needed.",
  "riskLevel": "safe",
  "cleanupStrategy": "Remove the cache and allow the application to rebuild it.",
  "confidence": 0.95,
  "safeToDelete": true,
  "pathPatterns": [
    "~/Library/Caches/com.example.legacy/"
  ],
  "references": [
    "https://example.com/legacy/cache"
  ]
}
```

## Common mistakes

### Matching an application root as safe

Application roots commonly contain settings, databases, profiles, extensions, or credentials.
Protect the root and classify only documented homogeneous children more permissively.

### Using a broad prefix for dynamic names

A prefix such as `~/Projects/` identifies neither an owner nor a storage purpose. User-selected
project, model, dataset, workspace, and virtual-machine paths should remain unknown.

### Treating expensive regeneration as safe

A model, SDK, simulator runtime, package mirror, or VM image may be downloadable but costly or
essential to offline work. Use `review` unless removal has a low, predictable impact.

### Confusing risk and confidence

High confidence can describe critical data. Low confidence does not make a safe recommendation
acceptable.

### Assuming `priority` changes precedence

It does not. Make the intended path more specific or remove the overlap.

### Omitting a component-boundary slash

`/Example/Cache` is exact. `/Example/Cache/` includes descendants. Choose intentionally.

### Adding wildcard syntax

`*`, `**`, `?`, bracket expressions, `glob:`, `regex:`, and exclusions are rejected.

### Duplicating a path pattern

Only one active rule may own a raw pattern. Use a more-specific child path or revise the existing
rule rather than creating an ambiguous duplicate.

### Writing an unverifiable explanation

Do not claim the application is closed, a device is inactive, a file is unused, or a backup exists.
Rules do not observe runtime state.

## Best practices

- Start with vendor documentation and maintained source references.
- Use one JSON file for one risk and storage purpose.
- Use schema v2 for all new bundled rules.
- Choose conservative risk before optimizing coverage.
- Protect credentials, configuration, profiles, projects, databases, licenses, and user content.
- Prefer exact paths when only one node is known.
- Use directory prefixes only for homogeneous descendant trees.
- Test a near-miss path, not only the expected match.
- Test the broad protected fallback and the narrower exception together.
- Keep application names and ownership wording consistent across a pack.
- Use realistic confidence below `1.0` unless the evidence warrants certainty.
- Include stable references when they materially support review.
- Leave unsupported or mixed storage unknown.

## Testing recommendations

### Syntax and loader validation

For bundled JSON, first check syntax and then run the production loader tests:

```bash
jq empty Resources/rules/example/example-cache.json
swift test --filter RuleLoaderTests
swift test --filter RuleValidatorTests
```

Add focused tests for the relevant knowledge pack. The complete suite remains required:

```bash
swift test
swiftlint lint --strict
swift format lint --recursive --strict Sources Tests Package.swift
```

`owly validate-rules` validates the Custom Rule overlay format. Use it for user rules and the
`rules/` directory of an installable pack, not as a replacement for bundled `RuleFile` loader
tests.

Run the [Rule Fixture Harness](v2.1/RULE_FIXTURES.md) to validate synthetic candidate paths
through the production matcher, precedence resolver, recommendation engine, and explainability
projection without scanning:

```bash
owly validate-rules ./rules --run-tests
owly validate-rules ./rules --run-tests --json
```

Bundled rules can use a fixture-only target: place `*.fixtures.json` files in a direct `fixtures/`
child while leaving the target root free of Custom Rule documents. The harness then compiles the
complete bundled registry and tests the synthetic candidates against it. The v2.1
[Developer Ecosystem suite](../Tests/Fixtures/RuleFixtures/developer-ecosystems) is the canonical
example.

### Behavioral coverage

For every new classification, test:

- the documented path matches;
- a similar sibling path does not match;
- exact versus prefix behavior is intentional;
- the expected rule wins over broader fallbacks;
- protected parents and sibling data remain protected or unknown;
- category, risk, confidence, safety, and explanation metadata are preserved;
- deterministic loading order is unchanged across repeated runs;
- schema v1 compatibility remains intact; and
- the registry rejects duplicate identifiers and patterns.

For a large pack, add or update the rule-loading benchmark only when the existing performance
fixture no longer represents the collection. Do not optimize based on one local timing result.

## Review checklist

### Evidence

- [ ] The path is documented or demonstrably stable across supported releases.
- [ ] References are durable and directly support the rule.
- [ ] The rule does not depend on user project names or runtime state.

### Schema

- [ ] The document uses schema version 2.
- [ ] Every required field is present and nonempty.
- [ ] The identifier and raw patterns are globally unique.
- [ ] macOS bounds, confidence, priority, category, and risk validate.

### Safety

- [ ] Safe storage is homogeneous and reproducible.
- [ ] Credentials, configuration, user data, and persistent state are not safe.
- [ ] Expensive downloads, shared stores, archives, models, images, and runtimes require review.
- [ ] Mixed or uncertain storage remains review, keep, or unknown.
- [ ] `riskLevel`, `safeToDelete`, and `cleanupStrategy` agree.

### Matching and precedence

- [ ] Exact versus prefix matching is intentional.
- [ ] Component boundaries prevent lookalike matches.
- [ ] More-specific child rules win as expected.
- [ ] The design does not rely on `priority` or unsupported syntax.

### Quality

- [ ] Explanations answer what, why, and removal impact without guessing.
- [ ] Confidence reflects identification evidence.
- [ ] Positive, negative, precedence, metadata, and compatibility tests pass.
- [ ] The full build, test, lint, and format checks pass.

## Related documentation

- [Rule Schema](RULE_SCHEMA.md)
- [Custom Rules](CUSTOM_RULES.md)
- [Rule Packs](RULE_PACKS.md)
- [Rule Validation JSON Schema](RULE_VALIDATION_SCHEMA.md)
- [Rule Fixture Harness](v2.1/RULE_FIXTURES.md)
- [Architecture](ARCHITECTURE.md)
- [Contributing](../CONTRIBUTING.md)
