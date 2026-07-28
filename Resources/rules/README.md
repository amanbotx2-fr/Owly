# Owly Rules

This directory contains Owly's built-in storage intelligence rules.

Each rule describes a known application, tool, or system component so Owly can explain storage usage and make safe recommendations.

## Directory Structure

```
Resources/
└── rules/
    ├── README.md
    ├── xcode.json
    ├── docker.json
    ├── node.json
    ├── flutter.json
    ├── cursor.json
    └── ...
```

## One Rule File Per Application

Each application or technology should have its own JSON file.

Examples:

- xcode.json
- docker.json
- node.json
- flutter.json
- whatsapp.json
- spotify.json

## Rule Principles

Rules are:

- Declarative
- Versioned
- Human-readable
- Immutable
- Independent of the filesystem

Rules never scan the disk.

They only describe known paths and their meaning.

## Schema Version

Every rule file must contain:

```json
{
  "schemaVersion": 1
}
```

Future schema changes must increment this version.

## Version 1 Schema

Version 1 uses one flat JSON document per rule:

```json
{
  "id": "xcode-derived-data",
  "schemaVersion": 1,
  "application": "Xcode",
  "owner": "Apple",
  "category": "build-artifact",
  "purpose": "Stores intermediate build products.",
  "explanation": "Xcode recreates Derived Data while building projects.",
  "riskLevel": "safe",
  "cleanupStrategy": "Remove selected Derived Data directories.",
  "confidence": 0.98,
  "safeToDelete": true,
  "pathPatterns": [
    "~/Library/Developer/Xcode/DerivedData/"
  ],
  "references": [
    "https://developer.apple.com/documentation/xcode"
  ]
}
```

`references` is optional. Every other version 1 field is required.

Supported categories:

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

Supported risk levels:

- `safe`
- `review`
- `critical`

`confidence` must be between `0` and `1`, inclusive.

`cleanupStrategy` is descriptive metadata only. It does not execute cleanup.

## Version 1 Path Patterns

Version 1 supports two pattern kinds:

- Exact paths, such as `~/Library/Application Support/Docker`
- Directory prefixes, such as `~/Library/Developer/Xcode/`

A trailing slash identifies a directory prefix. Without a trailing slash, the pattern describes one
exact path.

Patterns must begin with `/` or `~/`. They cannot contain duplicated separators, `.` or `..` path
components, control characters, or syntax reserved for future matching features.

Version 1 does not support wildcards, glob syntax, regular expressions, or exclusions. It also does
not normalize paths, expand `~`, resolve symbolic links, or access the filesystem. Rule-matching
semantics belong to a later milestone.

## Version 1 Path Matching

Path matching is case-sensitive and purely lexical.

- Exact patterns match only an identical candidate string.
- Directory-prefix patterns match the prefix directory itself and paths beneath it.
- The trailing `/` in a directory-prefix pattern enforces the component boundary, so `/foo/`
  matches `/foo/bar` but not `/foobar` or `/foo-bar`.

The matcher does not validate or modify candidate paths. It does not normalize paths, expand `~`,
resolve symbolic links, change separators, use regular expressions, or access the filesystem.

## Version 1 Raw Rule Resolution

Validated rules are compiled before resolution. Compilation parses every path pattern once and
retains its zero-based position for diagnostics. The resulting compiled rules can be reused across
multiple immutable trees without reparsing their raw JSON strings.

Resolution visits the Tree Engine's deterministic pre-order depth-first traversal and preserves:

1. Tree-node order
2. Supplied rule order
3. Original pattern order

Every successful comparison is returned without filtering or deduplication.

## Version 1 Final Rule Resolution

Final resolution groups the complete raw match output by tree node and selects one authoritative
rule. Precedence is deterministic:

1. Greater path-component depth
2. Longer logical path
3. Exact pattern over directory prefix
4. Earlier original rule order
5. Earlier original pattern order

The trailing slash that identifies a directory prefix is not counted toward logical path length.
Every nonselected match is retained internally for diagnostics.

Confidence, risk level, category, and `safeToDelete` are copied directly from the selected validated
rule. Version 1 does not calculate, clamp, infer, or adjust these values. Final resolution does not
generate explanations, recommendations, cleanup plans, reports, or other intelligence, and it
never accesses the filesystem.

## Naming

Use lowercase filenames.

Examples:

- xcode.json
- docker.json
- flutter.json

Avoid spaces.

## Ownership

Rules are bundled with Owly.

Future releases may support third-party rule packs, but built-in rules remain the source of truth.

## Validation

Every rule must pass validation before it can be loaded.

Validation includes:

- Supported schema version
- Required fields
- Unique rule IDs
- Valid enum values
- Nonempty path patterns
- Duplicate path patterns
- Confidence range

## Design Goal

Rules should explain storage, not execute actions.

The Rule Engine consumes these files and produces structured intelligence used by:

- doctor
- explain
- clean
