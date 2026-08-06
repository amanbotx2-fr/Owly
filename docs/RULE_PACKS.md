# Rule Pack Author Guide

Rule Packs are curated, versioned collections of Owly rules for a defined ecosystem. They extend
the runtime registry without changing Owly or introducing another matching engine.

Rule Packs are local, declarative, and offline. Owly does not download, update, or execute them.
Authors publish ordinary files; users choose how those files reach the installed pack directory.

This guide defines the pack layout, manifest, compatibility policy, validation workflow, and
distribution expectations. Rule semantics are covered by the
[Rule Authoring Guide](RULE_AUTHORING.md), and the overlay document format used inside a pack is
covered by [Custom Rules](CUSTOM_RULES.md).

## When to create a Rule Pack

Use a Rule Pack when the collection is:

- curated for use by multiple people;
- versioned and maintained independently of Owly;
- focused on an ecosystem, vendor, workflow, or organization; and
- safe to load as an atomic unit.

Use a Custom Rule instead for one user's local path or policy override. Propose a bundled rule
when the knowledge is broadly applicable, stable, and suitable for Owly's maintained built-in
registry.

## Installed location

Owly discovers direct pack directories beneath:

```text
~/.local/share/owly/packs/
```

A missing root directory means no packs are installed. Hidden directories, symbolic links, and
nested containers are ignored. Pack directories are processed in literal name order and then
standardized full-path order.

## Required layout

Every pack has exactly one manifest at its root and one direct rules directory:

```text
example-pack/
├── manifest.json
└── rules/
    ├── 10-example-cache.yaml
    ├── 20-example-downloads.json
    └── 30-example-credentials.yml
```

The `rules/` directory is required but may be empty. It accepts direct `.json`, `.yaml`, and
`.yml` files. Hidden files, symbolic links, subdirectories, and other extensions are ignored.
Files are processed in literal filename order.

Keep documentation, licenses, checksums, and release notes outside the installed directory or in
the pack root. Owly reads only `manifest.json` and supported direct children of `rules/`.

## Manifest specification

The manifest is UTF-8 JSON named exactly `manifest.json`.

```json
{
  "schemaVersion": 1,
  "id": "owly-rules-example",
  "name": "Example Developer Tools",
  "version": "1.2.0",
  "description": "Curated storage knowledge for Example developer tooling.",
  "author": "Example Rule Pack Maintainers",
  "license": "MIT",
  "homepage": "https://example.com/owly-rules-example",
  "minimumOwlyVersion": "2.0.0"
}
```

All version 1 manifest fields are required.

| Field | Type | Validation | Meaning |
| --- | --- | --- | --- |
| `schemaVersion` | integer | Must be `1` | Manifest contract version |
| `id` | string | Nonempty; unique across installed packs | Stable global pack identity |
| `name` | string | Nonempty | Human-readable pack name |
| `version` | string | Valid semantic version | Pack content release |
| `description` | string | Nonempty | Concise scope statement |
| `author` | string | Nonempty | Maintainer or organization |
| `license` | string | Nonempty | SPDX-compatible license identifier |
| `homepage` | string | Absolute HTTP or HTTPS URL | Project, source, or documentation page |
| `minimumOwlyVersion` | string | Valid semantic version | Oldest compatible Owly release |

Unknown top-level fields generate warnings and are ignored. This allows older Owly releases to
inspect a manifest containing newer descriptive metadata without silently accepting new behavior.
Missing fields, wrong JSON types, or malformed JSON make the pack invalid.

## Identifiers

Choose a globally stable identifier, conventionally prefixed with `owly-rules-`:

```text
owly-rules-ai
owly-rules-design
owly-rules-example-company
```

The identifier is not the installation directory name. It appears in provenance, diagnostics,
pack inventory, and user policy. Do not rename it after publishing.

Rule identifiers inside a pack must also be unique across built-ins, earlier compatible packs,
and the pack itself. Prefix application-specific identifiers when collision is plausible.

## Semantic versioning

`version` and `minimumOwlyVersion` use Semantic Versioning with exactly three numeric core
components:

```text
1.0.0
1.3.2
2.0.0-beta.1
2.1.0+build.4
```

Follow these release guidelines:

| Change | Suggested increment |
| --- | --- |
| Correct explanation, reference, or other nonbehavioral metadata | Patch |
| Add compatible rules or narrow a pattern safely | Minor |
| Remove or rename rule identifiers, broaden classification materially, or change pack policy | Major |

A pattern, risk, or recommendation change can affect user decisions even when the file format is
compatible. Describe those changes clearly in the pack changelog.

`minimumOwlyVersion` should be the oldest Owly release that understands every schema feature used
by the pack. Do not raise it merely because the pack was authored with a newer toolchain.

## Version compatibility

Owly compares the current application version with `minimumOwlyVersion` using deterministic
semantic-version ordering.

```text
current Owly >= minimumOwlyVersion  -> compatible
current Owly <  minimumOwlyVersion  -> incompatible
```

An incompatible pack contributes no rules. Owly continues loading independent compatible packs.
Pre-release identifiers follow semantic-version precedence; build metadata does not make a release
newer.

## Rules inside a pack

Pack rule files use the JSON/YAML overlay document format documented in
[Custom Rules](CUSTOM_RULES.md#additions). A pack may:

- add a new rule with `id`; or
- create a new rule with `id` and `extends`.

A pack may not contain user-policy operations:

- an override using `extends` without `id`; or
- a `disable` operation.

Those operations make the entire pack invalid. Users may override or disable a pack rule from
`~/.config/owly/rules/`, keeping distributed knowledge separate from local policy.

### Example pack rule

```yaml
schemaVersion: 2
id: example-tool-cache
displayName: Example Tool Cache
application: Example Tool
version: 1.0.0
author: Example Rule Pack Maintainers
owner: Example Tool
category: cache
description: Reproducible cache data created by Example Tool.
purpose: Speeds up retrieval of package metadata.
reason: Example Tool recreates these entries when they are needed.
cleanupStrategy: Remove the cache and allow Example Tool to download it again.
recommendation: safe
confidence: 97
priority: 100
supportedMacOSVersions:
  minimum: 13.0
  maximum: null
match:
  path: ~/Library/Caches/com.example.tool/
references:
  - https://example.com/tool/cache-documentation
```

### Example inherited pack rule

```yaml
id: example-tool-gpu-cache
extends: example-tool-cache
displayName: Example Tool GPU Cache
description: Reproducible graphics cache created by Example Tool.
purpose: Stores compiled graphics resources used by the interface.
reason: Example Tool recompiles these graphics resources when required.
match:
  path: ~/Library/Application Support/Example Tool/GPUCache/
```

Inheritance must remain acyclic. A copied parent path must be replaced because raw patterns are
unique across the active registry.

## Atomic validation

A Rule Pack is atomic. Any error means none of its rules become active. Warnings do not reject a
pack.

Pack-level validation includes:

- required `manifest.json`;
- supported manifest schema;
- all required manifest fields and types;
- valid semantic versions;
- absolute HTTP or HTTPS homepage;
- unique pack identifier;
- compatible minimum Owly version;
- required `rules/` directory;
- readable, supported rule documents;
- permitted add and inheritance operations only;
- valid fields, recommendations, confidence, risk, priority, and patterns;
- unique rule identifiers and raw path patterns; and
- valid, acyclic inheritance.

An invalid or incompatible pack does not prevent later independent packs from being inspected and
loaded.

## Runtime loading order

```text
Built-in rules
      |
      v
Pack directory A
      |
      v
Pack directory B
      |
      v
User custom additions and overrides
      |
      v
User disables
      |
      v
Immutable compiled registry
```

Earlier compatible packs become part of the base registry for later packs. Duplicate identifiers
or patterns in a later pack reject that later pack. Once all packs load, Custom Rules may override
or disable built-in and pack rules.

The first decoded manifest in deterministic directory order reserves its pack identifier, even if
that pack is invalid or incompatible. A later manifest cannot silently reuse that identity.

Rule-source order does not replace match precedence. All active patterns still resolve by path
specificity, exact/prefix kind, stable registry order, and stable pattern order.

## Local validation workflow

### 1. Validate rule documents

Use the production Custom Rule validator on the pack's `rules/` directory:

```bash
owly validate-rules ./example-pack/rules
owly validate-rules ./example-pack/rules --verbose
owly validate-rules ./example-pack/rules --json --pretty
```

This validates rule syntax, inheritance, fields, patterns, duplicates, and merge behavior against
the bundled registry. It does not validate `manifest.json` or the pack's atomic installation
status.

### 2. Run production Rule Pack fixtures

Keep synthetic fixtures in the pack's direct `fixtures/` directory and validate the complete pack:

```bash
owly validate-rules ./example-pack --run-tests
owly validate-rules ./example-pack --run-tests --json
```

This validates the manifest and atomic pack, compiles the bundled and pack rules once, and runs
every candidate through production precedence, recommendation, risk, confidence, explanation,
and provenance behavior. See the [Rule Fixture Harness](v2.1/RULE_FIXTURES.md) and
[v2.1 Rule Pack Foundation](v2.1/RULE_PACKS.md).

### 3. Stage the complete pack

```bash
mkdir -p ~/.local/share/owly/packs
cp -R ./example-pack ~/.local/share/owly/packs/example-pack
```

### 4. Validate installed inventory

```bash
owly packs --verbose
owly packs --json --pretty
```

Confirm that the staged pack is `Compatible`, every expected file loaded, the rule count is
correct, and no error diagnostics exist.

### 5. Validate behavior

Use sanitized fixture paths where practical:

```bash
owly rules --verbose
owly explain ~/Library/Caches/com.example.tool
```

Test positive matches, lookalike nonmatches, protected fallbacks, recommendation metadata,
explanation provenance, and deterministic ordering. Rule Pack provenance should include the pack
identifier.

## Installation

Owly currently treats installation as a local file operation. It does not fetch packs from a
network or execute an installer.

From an unpacked release:

```bash
mkdir -p ~/.local/share/owly/packs
cp -R owly-rules-example ~/.local/share/owly/packs/example
owly packs
```

To update atomically, prepare the replacement outside the installed root, validate it, then replace
the complete pack directory using the package manager or deployment tool responsible for the
installation. Do not merge a new release into an old `rules/` directory; removed files could
remain active.

To uninstall:

```bash
rm -R ~/.local/share/owly/packs/example
owly packs
```

Review local Custom Rules before uninstalling because they may extend, override, or disable rules
from that pack.

Rule Pack discovery is enabled by default and can be disabled without deleting installed files:

```bash
owly config set packs.enabled false
```

The setting applies on the next invocation.

## Publishing

A release artifact should contain one top-level pack directory with:

- `manifest.json`;
- `rules/`;
- a human-readable README;
- the full license text identified by the manifest;
- a changelog; and
- a checksum file when archives are distributed.

Recommended archive layout:

```text
owly-rules-example-1.2.0/
├── CHANGELOG.md
├── LICENSE
├── README.md
└── owly-rules-example/
    ├── manifest.json
    └── rules/
```

Publish immutable, versioned archives and checksums. Document the exact copy destination and the
Owly versions tested. Do not require post-install scripts, network access, generated rules, or
executable code.

If distributing through a package manager, the package manager may perform the copy, upgrade, and
uninstall operations, but the resulting on-disk layout must remain identical.

## Provenance and explainability

Every accepted pack rule retains:

- source: `Rule Pack`; and
- pack: the manifest `id`.

The source appears in terminal explainability and pack-aware analytics without changing existing
scan JSON schemas. If a user overrides the rule, provenance becomes `Custom Override` because the
effective metadata now reflects local policy.

## Best practices

- Define one ecosystem and maintenance boundary per pack.
- Keep manifest and rule identifiers stable.
- Use complete metadata for every distributed rule.
- Prefer vendor-documented, deterministic paths.
- Protect application roots and classify homogeneous children narrowly.
- Keep user-specific overrides and disables out of the pack.
- Use sortable filenames and review their effective registry order.
- Treat downloaded models, SDKs, archives, images, and shared stores as Review by default.
- Never classify credentials, configuration, licenses, profiles, projects, or user content as safe.
- Leave custom paths, datasets, workspaces, projects, and other uncertain storage unknown.
- Include positive, negative, precedence, metadata, and compatibility tests.
- Validate both the rules directory and the staged atomic pack.
- Publish checksums and release notes with immutable artifacts.

## Release checklist

- [ ] Manifest JSON decodes and contains only intentional fields.
- [ ] Pack and minimum Owly versions are valid semantic versions.
- [ ] Homepage is an absolute HTTP or HTTPS URL.
- [ ] Pack identifier is globally unique and stable.
- [ ] `rules/` exists and contains only direct supported documents.
- [ ] Rules use only add or inheritance operations.
- [ ] Rule identifiers and patterns are unique across the intended base registry.
- [ ] Every rule follows the Rule Authoring review checklist.
- [ ] `owly validate-rules <pack>/rules` succeeds.
- [ ] `owly validate-rules <pack> --run-tests` succeeds in terminal and JSON modes.
- [ ] A staged `owly packs --verbose` reports `Compatible`.
- [ ] Explainability shows the correct pack provenance.
- [ ] Installation, upgrade, and uninstall instructions were tested.
- [ ] Archive checksums and license files are present.
- [ ] Changelog documents safety-relevant metadata changes.

## Related documentation

- [Rule Authoring Guide](RULE_AUTHORING.md)
- [Custom Rules](CUSTOM_RULES.md)
- [Rule Schema](RULE_SCHEMA.md)
- [Rule Validation Output Schema](RULE_VALIDATION_SCHEMA.md)
- [Rule Packs Output Schema](PACKS_OUTPUT_SCHEMA.md)
- [Rule Fixture Harness](v2.1/RULE_FIXTURES.md)
- [v2.1 Rule Pack Foundation](v2.1/RULE_PACKS.md)
- [Architecture](ARCHITECTURE.md)
- [Persistent Configuration](CONFIGURATION.md)
