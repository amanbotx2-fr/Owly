# Owly Rule Schema

This document is the canonical field reference for declarative rules bundled with Owly.
It describes the JSON decoded by the production `RuleLoader`, the validation applied before a
rule enters the immutable registry, and the compatibility contract between schema versions 1 and
2.

For design and review guidance, read the [Rule Authoring Guide](RULE_AUTHORING.md). User-authored
overlay documents have a related but different contract documented in
[Custom Rules](CUSTOM_RULES.md). Installable collections are documented in
[Rule Packs](RULE_PACKS.md).

## Scope

A bundled rule file contains one JSON object and one classification. Rule files are immutable
knowledge: they describe storage but do not read paths, execute cleanup, or invoke application
code.

Owly currently supports:

- schema version `1`, retained for backward compatibility; and
- schema version `2`, required for new bundled rules.

Unknown numeric schema versions can be decoded for diagnostics, but validation rejects them.

## Version comparison

| Capability | Schema v1 | Schema v2 |
| --- | --- | --- |
| Matching and safety fields | Required | Required |
| Complete knowledge metadata | Derived from compatibility defaults | Required in the document |
| Registry behavior | Unchanged | Unchanged |
| Pattern language | Exact and directory prefix | Exact and directory prefix |
| Recommended for new rules | No | Yes |

Schema v2 adds `displayName`, `version`, `author`, `supportedMacOSVersions`, `description`, and
`priority`. It does not change path matching or precedence.

## Required and optional fields

| Field | JSON type | Schema v1 | Schema v2 |
| --- | --- | --- | --- |
| `id` | string | Required | Required |
| `schemaVersion` | integer | Required; `1` | Required; `2` |
| `displayName` | string | Optional | Required |
| `application` | string | Required | Required |
| `version` | string | Optional | Required |
| `author` | string | Optional | Required |
| `owner` | string | Required | Required |
| `category` | string enum | Required | Required |
| `description` | string | Optional | Required |
| `purpose` | string | Required | Required |
| `explanation` | string | Required | Required |
| `riskLevel` | string enum | Required | Required |
| `cleanupStrategy` | string | Required | Required |
| `confidence` | number | Required | Required |
| `safeToDelete` | boolean | Required | Required |
| `priority` | integer | Optional | Required |
| `supportedMacOSVersions` | object | Optional | Required |
| `pathPatterns` | array of strings | Required | Required |
| `references` | array of strings | Optional | Optional |

Every required string must remain nonempty after surrounding whitespace is ignored. Every
element of `pathPatterns` and `references` must also be nonempty.

## Field reference

### `id`

A stable identifier unique across the complete runtime registry.

- Type: string
- Validation: required, nonempty, collection-wide unique
- Recommended form: lowercase words separated by hyphens, such as `xcode-derived-data`
- Stability: do not rename an identifier after release; overrides and disables refer to it

The filename is not the identifier. Owly uses the `id` value for registry lookup, diagnostics,
explainability, and Custom Rule inheritance.

### `schemaVersion`

The integer version of the rule document.

- Type: integer
- Supported values: `1`, `2`
- Current authoring version: `2`
- Default: none

### `displayName`

A concise human-readable name for the classified storage, such as `Xcode DerivedData`.

- Type: string
- Schema v1: optional; defaults in memory to `application`
- Schema v2: required and nonempty

Use a storage-specific label. `application` names the owning product; `displayName` names this
particular classification.

### `application`

The product, tool, framework, or macOS component associated with the storage.

- Type: string
- Validation: required and nonempty
- Example: `Google Chrome`

Analytics and attribution group matches by this value. Use one canonical spelling across all
rules for the same application.

### `version`

The independent content version of this rule.

- Type: string
- Schema v1: optional; defaults in memory to `1.0.0`
- Schema v2: required and nonempty

Semantic versioning is recommended for maintainability, although the bundled-rule validator
currently requires only a nonempty value. Increment this version when the knowledge represented
by the rule changes.

### `author`

The person or organization maintaining the rule.

- Type: string
- Schema v1: optional; defaults in memory to `owner`
- Schema v2: required and nonempty

For repository-owned rules, use the maintainer identity established by the surrounding knowledge
pack.

### `owner`

The organization, project, application, or system component that owns the data.

- Type: string
- Validation: required and nonempty
- Example: `Apple` or `Google Chrome`

`owner` answers who manages the data. `application` answers which product Owly attributes it to.
They may be identical, but they are not interchangeable concepts.

### `category`

The normalized storage category used by intelligence, analytics, attribution, and presentation.

- Type: string enum
- Validation: required and one of the supported values
- Default: none in a rule file

See [Categories](#categories) for the complete value set.

### `description`

A concise registry description of the knowledge represented by the rule.

- Type: string
- Schema v1: optional; defaults in memory to `explanation`
- Schema v2: required and nonempty

Describe what the rule recognizes. Put the operational reason for a recommendation in
`explanation` and the effect of removal in `cleanupStrategy`.

### `purpose`

Why the matching storage exists.

- Type: string
- Validation: required and nonempty
- Example: `Stores reusable build indexes generated by Xcode.`

### `explanation`

The deterministic human-readable reason supporting the classification.

- Type: string
- Validation: required and nonempty

This text flows into intelligence and explainability. It must be factual, concise, and limited to
knowledge established by the rule metadata.

### `riskLevel`

The author-declared caution level.

- Type: string enum
- Supported values: `safe`, `review`, `critical`
- Validation: required

See [Risk levels](#risk-levels). Risk is copied directly into the resolved result; Owly does not
infer or adjust it.

### `cleanupStrategy`

A declarative explanation of how the storage may be handled and what removal means.

- Type: string
- Validation: required and nonempty
- Execution: none; this field never performs cleanup

State whether data is regenerated, redownloaded, lost, or requires application-specific review.

### `confidence`

The author's deterministic certainty that the documented path has the declared ownership and
meaning.

- Type: finite number
- Range: `0.0...1.0`, inclusive
- Validation: required and within range
- Inference: none

Confidence is not a probability that deletion will succeed and is not a substitute for risk.
See the [confidence guidance](RULE_AUTHORING.md#confidence) before selecting a value.

### `safeToDelete`

Whether the rule explicitly declares the matching storage eligible for safe cleanup
consideration.

- Type: boolean
- Validation: required
- Default: none in a rule file

This value does not delete anything. A `true` value can become `Safe to Clean` only when the
resolved category and risk permit it. Authors should keep it consistent with `riskLevel`.

### `priority`

A validated metadata hint reserved for future Rule Pack policy.

- Type: integer
- Range: `0...1000`
- Schema v1: optional; defaults in memory to `0`
- Schema v2: required
- Current precedence effect: none

Do not use `priority` to resolve overlapping paths. Specificity and stable registry order define
the current precedence policy.

### `supportedMacOSVersions`

The intended macOS compatibility range.

- Type: object
- Schema v1: optional; defaults to an open range
- Schema v2: object required; either boundary may be `null`

| Nested field | Type | Meaning |
| --- | --- | --- |
| `minimum` | string or `null` | Earliest supported macOS release |
| `maximum` | string or `null` | Latest supported macOS release |

Version strings contain one to three numeric components, for example `13`, `14.4`, or `15.0.1`.
When both boundaries exist, `minimum` must not be newer than `maximum`.

This metadata documents applicability. It is not a runtime path probe and does not inspect the
host operating system during matching.

### `pathPatterns`

The lexical filesystem paths recognized by the rule.

- Type: nonempty array of strings
- Validation: every pattern parses successfully and is unique across the rule collection
- Order: retained for deterministic diagnostics and final tie-breaking

Two pattern kinds are supported:

| Kind | Example | Behavior |
| --- | --- | --- |
| Exact | `~/Library/Caches/Example` | Matches only the identical path |
| Directory prefix | `~/Library/Caches/Example/` | Matches the directory and descendants |

The trailing slash is the directory-prefix marker. Patterns must begin with `/` or `~/` and must
not contain duplicated separators, `.` or `..` components, control characters, wildcards, glob
syntax, regular expressions, or exclusions.

Owly does not normalize patterns, expand `~`, resolve symbolic links, or query the filesystem.
Bundled resolution may compare an absolute home path with a lexical `~/` alias without changing
the stored path.

### `references`

Optional citations supporting the path or classification.

- Type: array of nonempty strings
- Validation: nonempty elements when present
- URL requirement: none enforced by the schema

Prefer stable vendor documentation, source-code references, or release documentation. Avoid
search-result URLs, personal filesystem observations without corroboration, and volatile support
threads.

## Categories

| Value | Use for |
| --- | --- |
| `cache` | Temporary or reproducible application and system caches |
| `build-artifact` | Derived build products, compiler output, and indexes |
| `application-data` | Persistent data managed by an application |
| `developer-tool` | SDK, simulator, IDE, or development-workflow data |
| `downloads` | Downloaded content requiring an explicit retention decision |
| `media` | Audio, video, image, and related media content |
| `logs` | Diagnostic and operational logs |
| `system` | Data managed by macOS or another system component |
| `user-data` | Documents and other user-created or user-controlled data |
| `other` | Storage that cannot be described by a more precise supported category |

Choose the narrowest truthful category. Category does not replace risk, ownership, or purpose.

## Risk levels

| Value | Intended meaning | Typical `safeToDelete` |
| --- | --- | ---: |
| `safe` | Reproducible data with a well-understood removal impact | `true` |
| `review` | Removal may affect workflows, downloads, shared state, or expensive regeneration | `false` |
| `critical` | User data, credentials, configuration, persistent state, or otherwise protected content | `false` |

The recommendation engine evaluates system ownership and risk before deletion safety. A system
category becomes `System managed`; critical risk becomes `Keep`; review risk becomes `Review`;
safe risk with `safeToDelete: true` may become `Safe to Clean`. Safe risk with
`safeToDelete: false` requires manual verification.

## Schema v1 compatibility defaults

When a valid version 1 rule is loaded, Owly supplies complete in-memory metadata deterministically:

| Metadata | Compatibility value |
| --- | --- |
| `displayName` | `application` |
| `version` | `1.0.0` |
| `author` | `owner` |
| `supportedMacOSVersions` | Open range (`minimum: null`, `maximum: null`) |
| `description` | `explanation` |
| `priority` | `0` |

The persisted version 1 representation is not rewritten. Matching and final resolution retain
their original behavior.

## Collection-wide validation

Before publication, the loader validates the complete discovered collection:

- every schema version is supported;
- required values are present and nonempty;
- version 2 metadata is complete;
- enum values are known;
- confidence and priority are within range;
- macOS version syntax and ordering are valid;
- each rule has at least one valid pattern;
- identifiers are unique; and
- raw path patterns are unique across active rules.

Rule files are discovered recursively under bundled resources. Only regular `.json` files are
considered; hidden entries, symbolic links, and other extensions are ignored. Discovery order is
the standardized full-path order.

## Compatibility policy

New schema versions must be introduced explicitly. A future loader may decode a new numeric
version for diagnostics, but the current release will reject it rather than guess at semantics.
Compatible schema evolution must preserve:

- stable identifiers;
- deterministic ordering;
- existing path matching and precedence unless separately versioned;
- explainability sourced only from declared metadata; and
- conservative cleanup behavior.

## Related documentation

- [Rule Authoring Guide](RULE_AUTHORING.md)
- [Custom Rules](CUSTOM_RULES.md)
- [Rule Packs](RULE_PACKS.md)
- [Rule Validation JSON Schema](RULE_VALIDATION_SCHEMA.md)
- [Rule resources](../Resources/rules/README.md)
- [Architecture](ARCHITECTURE.md)
