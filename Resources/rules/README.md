# Owly Rules

This directory contains Owly's built-in storage intelligence rules.

Each rule describes a known application, tool, or system component so Owly can explain storage usage and make safe recommendations.

Authoring documentation:

| Guide | Use it for |
| --- | --- |
| [Rule Authoring](../../docs/RULE_AUTHORING.md) | Philosophy, safety decisions, examples, tests, and review |
| [Rule Schema](../../docs/RULE_SCHEMA.md) | Canonical schema v1/v2 fields, validation, defaults, and compatibility |
| [Custom Rules](../../docs/CUSTOM_RULES.md) | Per-user additions, inheritance, overrides, disables, and troubleshooting |
| [Rule Packs](../../docs/RULE_PACKS.md) | Pack manifests, compatibility, publishing, installation, and distribution |
| [Rule Fixtures](../../docs/v2.1/RULE_FIXTURES.md) | Production-backed synthetic match and safety validation |
| [Documentation Index](../../docs/README.md) | All user, contributor, schema, and architecture documentation |

## Directory Structure

```
Resources/
└── rules/
    ├── README.md
    ├── browsers/
    ├── developer-ecosystems/
    ├── developer-tools/
    ├── package-managers/
    ├── media/
    └── ...
```

## One Rule File Per Classification

Each independently classified storage location should have its own JSON file. Keeping cache,
session, authentication, and profile data separate lets precedence select the most specific safe
classification while a protected profile-root rule remains as a conservative fallback.

Examples:

- chrome-cache.json
- chrome-session-storage.json
- chrome-authentication-data.json
- chrome-profile-data.json

## Rule Principles

Rules are:

- Declarative
- Versioned
- Human-readable
- Immutable
- Independent of the filesystem

Rules never scan the disk.

They only describe known paths and their meaning.

## Schema Versions

The canonical field-by-field contract is maintained in
[Rule Schema](../../docs/RULE_SCHEMA.md). The summary below describes how bundled resources use
that contract.

Every rule file must contain:

```json
{
  "schemaVersion": 2
}
```

Schema version 2 is current. Schema version 1 remains fully supported and is adapted to complete
metadata in memory, so existing rule files do not need to change immediately.

## Version 2 Schema

Version 2 adds explicit knowledge-base metadata while retaining the version-one matching fields:

```json
{
  "id": "example-developer-cache",
  "schemaVersion": 2,
  "displayName": "Example Developer Cache",
  "application": "Example Developer Tool",
  "version": "1.0.0",
  "author": "Owly contributors",
  "owner": "Example Developer Tool",
  "category": "cache",
  "description": "Reproducible cache data created by an example developer tool.",
  "purpose": "Stores reusable development cache entries.",
  "explanation": "The owning tool recreates this cache when required.",
  "riskLevel": "safe",
  "cleanupStrategy": "Remove selected cache entries.",
  "confidence": 0.98,
  "safeToDelete": true,
  "priority": 100,
  "supportedMacOSVersions": {
    "minimum": "13.0",
    "maximum": null
  },
  "pathPatterns": [
    "~/Library/Caches/com.example.developer-tool/"
  ]
}
```

`references` remains optional. All other version-two fields are required.

Metadata semantics:

| Field | Meaning |
| --- | --- |
| `id` | Stable rule identifier, unique across the complete registry |
| `displayName` | Human-readable rule name |
| `application` | Application or technology represented by the rule |
| `version` | Independent content version of the rule |
| `author` | Person or organization maintaining the rule |
| `category` | Stable Owly storage category |
| `description` | Concise description for rule inspection |
| `confidence` | Deterministic author declaration from `0...1` |
| `riskLevel` | `safe`, `review`, or `critical` |
| `supportedMacOSVersions` | Optional lower and upper compatibility boundaries |
| `priority` | Metadata priority from `0...1000`; it does not change v2 precedence |

macOS version boundaries use one to three numeric components, for example `13`, `14.4`, or
`15.0.1`. A `null` boundary is open-ended.

## Version 1 Compatibility

Version-one documents retain their original flat schema and encoded representation. When loaded,
Owly exposes complete metadata using deterministic compatibility values:

| Metadata | Version-one adaptation |
| --- | --- |
| Display name | `application` |
| Rule version | `1.0.0` |
| Author | `owner` |
| Supported macOS versions | Open-ended |
| Description | `explanation` |
| Priority | `0` |

Version-one files continue to decode, validate, compile, match, and resolve with their original
behavior. New rules should use schema version 2.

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

## Supported Path Patterns

Both supported schemas use the same two pattern kinds:

- Exact paths, such as `~/Library/Application Support/Docker`
- Directory prefixes, such as `~/Library/Developer/Xcode/`

A trailing slash identifies a directory prefix. Without a trailing slash, the pattern describes one
exact path.

Patterns must begin with `/` or `~/`. They cannot contain duplicated separators, `.` or `..` path
components, control characters, or syntax reserved for future matching features.

The current pattern engine does not support wildcards, glob syntax, regular expressions, or
exclusions. It also does not normalize paths, expand `~`, resolve symbolic links, or access the
filesystem. Rule-matching remains purely lexical.

## Path Matching

Path matching is case-sensitive and purely lexical.

- Exact patterns match only an identical candidate string.
- Directory-prefix patterns match the prefix directory itself and paths beneath it.
- The trailing `/` in a directory-prefix pattern enforces the component boundary, so `/foo/`
  matches `/foo/bar` but not `/foobar` or `/foo-bar`.

The matcher does not validate or modify candidate paths. It does not normalize paths, expand `~`,
resolve symbolic links, change separators, use regular expressions, or access the filesystem.

Bundled resolution may additionally compare a scanned absolute path with a lexical `~/` alias when
the path is inside the current user's home directory. The standalone pattern parser and matcher
remain environment-independent: they neither query the home directory nor expand a pattern.

## Browser Rule Pack

The bundled browser pack contains 39 schema-version-two rules covering:

- Google Chrome
- Chromium
- Microsoft Edge
- Brave
- Firefox
- Safari
- Arc

The pack uses stable macOS storage roots and exact or directory-prefix patterns only:

| Browser | Principal recognized roots |
| --- | --- |
| Chrome | `~/Library/Application Support/Google/Chrome/`, `~/Library/Caches/Google/Chrome/` |
| Chromium | `~/Library/Application Support/Chromium/`, `~/Library/Caches/Chromium/` |
| Edge | `~/Library/Application Support/Microsoft Edge/`, `~/Library/Caches/Microsoft Edge/` |
| Brave | `~/Library/Application Support/BraveSoftware/Brave-Browser/`, `~/Library/Caches/BraveSoftware/Brave-Browser/` |
| Firefox | `~/Library/Application Support/Firefox/`, `~/Library/Caches/Firefox/` |
| Safari | `~/Library/Safari/`, `~/Library/Containers/com.apple.Safari/` |
| Arc | `~/Library/Application Support/Arc/User Data/`, `~/Library/Caches/company.thebrowser.Browser/` |

Safety is deliberately conservative:

| Storage class | Risk | Cleanup recommendation |
| --- | --- | --- |
| Reproducible cache, GPU cache, and browser crash data | `safe` | Safe to clean |
| Session data and `~/Downloads/` | `review` | Requires review |
| Cookies, authentication databases, profiles, preferences, extensions, bookmarks, and history | `critical` | Keep |

Chromium-family profile names and Firefox profile directory names can be user-generated. Version
one path patterns intentionally do not use wildcards, so broad profile roots are protected as
`Keep`; only stable, more-specific cache, session, authentication, and crash paths receive a
narrower classification. The shared Downloads rule cannot prove which browser created a file and
therefore never recommends automatic cleanup.

## Apple Development Rule Pack

The bundled Apple Development pack contains 12 schema-version-two rules covering:

- Xcode
- iOS, watchOS, tvOS, and visionOS Simulator
- Swift Package Manager
- Xcode Archives
- Device and platform support
- Developer documentation caches
- Provisioning profiles and signing assets

The pack uses stable macOS developer-tool roots and the same exact or directory-prefix patterns as
the browser pack:

| Storage class | Principal recognized roots | Risk | Recommendation |
| --- | --- | --- | --- |
| Xcode DerivedData | `~/Library/Developer/Xcode/DerivedData/` | `safe` | Safe to clean |
| SwiftPM shared cache | `~/Library/Caches/org.swift.swiftpm/`, `~/.swiftpm/cache/` | `safe` | Safe to clean |
| Xcode documentation cache and index | Xcode and shared developer-documentation cache roots | `safe` | Safe to clean |
| Xcode Archives | `~/Library/Developer/Xcode/Archives/` | `review` | Review |
| Device and platform support | Xcode DeviceSupport and `~/Library/Developer/Packages/` | `review` | Review |
| Simulator devices, runtimes, caches, and logs | CoreSimulator device, runtime, cache, and log roots | `review` | Review |
| Other Xcode-managed data | `~/Library/Developer/Xcode/` | `critical` | Keep |
| Provisioning profiles and keychains | Current and legacy profile roots and keychain roots | `critical` | Keep |

The Xcode-managed-data rule is an intentionally broad protected fallback. More-specific rules win
under the existing component-depth precedence policy, so DerivedData can be classified as safe
without making Xcode settings, templates, account state, or unknown developer data removable.
Archives and device support always require review.

Simulator device state remains review-only even when it contains cache or temporary data. Owly
cannot determine whether a simulator is active from immutable path metadata, so cleanup is never
authorized automatically. Apple supports iOS, watchOS, tvOS, and visionOS runtimes through the
same CoreSimulator storage roots.

Project and workspace locations are user-selected. The current exact/prefix pattern contract
cannot safely identify `.xcodeproj`, `.xcworkspace`, source files, or project-local `.build`
directories at arbitrary depths without wildcard matching. They therefore remain unknown unless
they are under an explicitly protected root. Unknown nodes are never cleanup-eligible. Owly does
not broaden a cache rule or guess at a project location merely to increase recognition coverage.

## Developer Tools Rule Pack

The bundled third-party Developer Tools pack contains 22 schema-version-two rules covering:

- Visual Studio Code
- Cursor
- Windsurf
- Android Studio and the Android Emulator
- Gradle
- IntelliJ IDEA
- PyCharm
- WebStorm
- CLion
- GoLand
- PhpStorm
- Rider
- RubyMine
- DataGrip
- Fleet
- Eclipse

The pack uses only stable application-owned roots and exact or directory-prefix patterns:

| Storage class | Principal recognized roots | Risk | Recommendation |
| --- | --- | --- | --- |
| VS Code caches, logs, and crash reports | `~/Library/Application Support/Code/`, `~/Library/Caches/com.microsoft.VSCode/` | `safe` | Safe to clean |
| Cursor caches, logs, and crash reports | `~/Library/Application Support/Cursor/` | `safe` | Safe to clean |
| Windsurf caches, logs, and crash reports | `~/Library/Application Support/Windsurf/` | `safe` | Safe to clean |
| Cached editor extension packages | Stable `CachedExtensions` and `CachedExtensionVSIXs` roots | `review` | Review |
| Gradle shared caches and daemon logs | `~/.gradle/caches/`, `~/.gradle/daemon/` | `safe` | Safe to clean |
| Android SDK and emulator artifacts | `~/Library/Android/sdk/`, `~/.android/avd/` | `review` | Review |
| JetBrains IDE logs | `~/Library/Logs/JetBrains/` | `safe` | Safe to clean |
| JetBrains system data | `~/Library/Caches/JetBrains/` | `review` | Review |
| Editor and IDE configuration | Application Support, dot-directory, and provisioning roots | `critical` | Keep |
| Eclipse installation and p2 state | `~/.eclipse/`, `~/.p2/` | `critical` | Keep |

VS Code, Cursor, and Windsurf use protected user-data fallbacks. More-specific cache, log, crash,
and download-cache rules win by component depth, while settings, keybindings, snippets, profiles,
backups, installed extensions, authentication state, workflows, skills, and hooks remain Keep.
Cached extension packages require review and are never planned for automatic cleanup.

JetBrains uses product-and-version directory names beneath stable macOS roots. Its system
directory contains caches and indexes, but it also contains Local History that can recover recent
edits. Because the current exact/prefix pattern engine cannot safely select a versioned cache
subtree while excluding its Local History sibling, the complete JetBrains system root is
review-only. Configuration, plugins, scratches, and other persistent state remain Keep. This
policy covers IntelliJ IDEA, PyCharm, WebStorm, CLion, GoLand, PhpStorm, Rider, RubyMine,
DataGrip, and Fleet without guessing a product version.

Android Virtual Devices contain writable device images, installed applications, snapshots, and
test data. Android SDK roots contain tools, package licenses, platforms, and system images.
Both remain review-only. Gradle's documented `caches` and daemon-log subdirectories are narrower
safe classifications beneath a protected `~/.gradle/` fallback, which can contain properties,
initialization scripts, credentials, and encryption material.

Eclipse workspace paths are user-selected. Eclipse documents `.metadata` as internal workspace
state and stores Local History beneath a workspace, so Owly does not search for or classify
arbitrary `.metadata` directories. The stable Eclipse and p2 user roots are protected, while
workspace projects, source, local history, indexes, and logs remain unknown unless a future
version can express a safe application-owned location. Unknown nodes cannot enter cleanup
planning.

All references in the bundled documents point to vendor documentation. Confidence is declarative,
deterministic, and intentionally below `1.0`; it reflects path certainty rather than a filesystem
inspection.

## Package Managers Rule Pack

The bundled Package Managers pack adds 29 schema-version-two rules and reuses the three existing
Gradle rules. It covers:

- Homebrew
- npm
- pnpm
- Yarn
- Bun
- pip
- uv
- Poetry
- Conda
- Cargo
- Maven
- Gradle

Only dedicated, vendor-defined storage roots are matched:

| Package manager | Recognized storage | Risk | Recommendation |
| --- | --- | --- | --- |
| Homebrew | `~/Library/Caches/Homebrew/` and `~/Library/Logs/Homebrew/` | `safe` | Safe to clean |
| npm | `~/.npm/` | `safe` | Safe to clean |
| pnpm | `~/Library/Caches/pnpm/` and `~/Library/pnpm/store/` | `safe` | Safe to clean |
| Yarn | Classic and modern home-level global caches | `safe` | Safe to clean |
| Bun | `~/.bun/install/cache/` | `safe` | Safe to clean |
| pip | `~/Library/Caches/pip/` | `safe` | Safe to clean |
| uv | `~/.cache/uv/` | `safe` | Safe to clean |
| Poetry | `~/Library/Caches/pypoetry/`, excluding virtual environments | `safe` | Safe to clean |
| Cargo | Registry archives, extracted sources, and Git dependency caches | `safe` | Safe to clean |
| Gradle | Shared caches and daemon logs | `safe` | Safe to clean |
| Conda | Package caches shared with environments | `review` | Review |
| Cargo | Registry metadata index | `review` | Review |
| Maven | Mixed local repository | `review` | Review |

Review is intentional for shared or mixed repositories. Conda can hard-link package-cache content
into environments. Maven's local repository contains both remote downloads and locally built or
installed artifacts. Cargo's registry index is recoverable, but removing it can disrupt offline
or private-registry workflows. None of these locations is automatically eligible for cleanup.

Persistent state is protected:

- Homebrew Cellar, Caskroom, installation metadata, and user bundle configuration
- globally installed npm, pnpm, Yarn, and Bun packages or executables
- npm-compatible registry configuration and authentication tokens
- pip, uv, Poetry, Cargo, Maven, Gradle, and Conda configuration or credentials
- uv-managed Python installations and tools
- Poetry virtual environments
- Conda installations, environments, and toolchains
- Cargo-installed binaries

The Poetry cache root is a safe fallback, but its documented `virtualenvs` child has a deeper Keep
rule and therefore wins precedence. The same protected-fallback model allows Bun, Cargo, Maven,
Yarn, Conda, and Gradle to classify only narrower known cache or repository children without
making their persistent user roots removable.

Project paths remain outside this knowledge pack. Owly does not match arbitrary `node_modules`,
`vendor`, `Pods`, `.build`, `target`, `dist`, `build`, `.venv`, project `.yarn`, or project
`.cargo` directories. Exact and directory-prefix patterns cannot safely prove ownership for those
names at arbitrary locations, so they remain unknown and cannot enter cleanup planning.

## Developer Ecosystem Expansion

The v2.1 Developer Ecosystem expansion contains 23 schema-version-two rules covering:

- Flutter and Dart
- Go
- Ruby, Bundler, and RubyGems
- CocoaPods and Carthage
- Unity, Unreal Engine, and Godot

The rules classify only stable, globally namespaced paths:

| Ecosystem | Recognized storage | Risk | Recommendation |
| --- | --- | --- | --- |
| Dart Pub | Hosted, Git, and temporary package-cache children | `safe` | Safe to clean |
| Dart Pub | Other shared data, including globally activated tools | `review` | Review |
| Go | macOS build cache and default GOPATH module cache | `safe` | Safe to clean |
| Bundler | Default user cache | `safe` | Safe to clean |
| CocoaPods and Carthage | Download and shared dependency caches | `safe` | Safe to clean |
| CocoaPods | Local public or private specification repositories | `review` | Review |
| Unity | Package Manager cache and diagnostic logs | `safe` | Safe to clean |
| Unity | Asset Store downloads | `review` | Review |
| Unreal Engine | Global Derived Data Cache | `safe` | Safe to clean |
| Godot | macOS editor cache | `safe` | Safe to clean |

Configuration, credentials, installed Go and Ruby tools, user-installed gems, Unity licensing,
Godot export templates, and durable editor state resolve to Keep. Narrow cache and review rules
win over broad protected roots using the unchanged component-depth precedence policy.

Project-local `.dart_tool`, `.bundle`, `vendor/bundle`, `Pods`, `Carthage`, `.godot`, Unity
`Assets`, and Unreal `Content` paths remain unknown. The registry also avoids user-selected
Flutter SDKs, game projects, custom Derived Data Caches, and nondefault language workspaces.
Cargo already has bundled rules for its stable global cache, registry index, credentials,
configuration, and installed tools; no duplicate Cargo paths were introduced.

All 23 rules have production-pipeline fixtures. See the
[Developer Ecosystem Expansion](../../docs/v2.1/DEVELOPER_ECOSYSTEMS.md) for the rule matrix,
safety rationale, exclusions, and fixture command.

## Containers & Virtualization Rule Pack

The bundled Containers & Virtualization pack contains 35 schema-version-two rules covering:

- Docker Desktop and Docker Engine
- Podman
- Colima and Lima
- Rancher Desktop and OrbStack
- Multipass and UTM
- VMware Fusion and Parallels Desktop

Only dedicated, vendor-defined storage roots are matched:

| Platform | Recognized storage | Risk | Recommendation |
| --- | --- | --- | --- |
| Docker and BuildKit | Standalone builder cache and Docker Desktop logs | `safe` | Safe to clean |
| Podman | Short-name cache | `safe` | Safe to clean |
| Colima and Lima | Application caches and logs | `safe` | Safe to clean |
| Rancher Desktop | Application caches and logs | `safe` | Safe to clean |
| Multipass | Network cache and logs | `safe` | Safe to clean |
| Docker Desktop and Docker Engine | Combined container storage | `review` | Review |
| Podman and Rancher Desktop | Images, containers, volumes, or VM data | `review` | Review |
| Colima and Lima | Managed VM disks and additional disks | `review` | Review |
| OrbStack, Multipass, and UTM | Managed VM storage | `review` | Review |
| VMware Fusion and Parallels Desktop | Default managed VM bundles | `review` | Review |

Docker Desktop, Docker Engine, Podman, and Rancher Desktop can colocate build cache with images,
containers, networks, and persistent volumes. Their combined stores are therefore Review even
though a runtime command may be able to prune selected cache later. Owly never treats a mixed
container data disk as a directly removable cache.

Persistent state is protected:

- Docker and Podman configuration, authentication files, and credentials
- Colima and Lima profile configuration
- Rancher Desktop and OrbStack preferences and settings
- Multipass daemon configuration
- UTM, VMware Fusion, and Parallels application configuration
- licensing, hypervisor preferences, and user-managed VM settings

The rules deliberately cover only documented default managed locations. User-selected VMware,
Parallels, UTM, Lima, and other virtual disks can live anywhere, so arbitrary `.vmdk`, `.pvm`,
`.utm`, `.qcow2`, and raw disk files remain unknown. Filename guessing would risk classifying a
user's only VM or database volume as disposable.

Protected application roots are broad Keep fallbacks. More-specific managed data roots resolve
to Review, while dedicated cache or log children resolve to Safe through the existing
component-depth precedence algorithm. This adds no wildcard behavior, filesystem traversal, or
runtime-state inspection.

## AI & Machine Learning Rule Pack

The bundled AI & Machine Learning pack contains 22 schema-version-two rules covering:

- Ollama and LM Studio
- ComfyUI Desktop and Stable Diffusion WebUI (AUTOMATIC1111)
- InvokeAI
- Hugging Face Hub and Transformers
- PyTorch Hub and TensorFlow Hub
- Whisper
- Open WebUI

Only documented defaults and stable application-owned locations are matched:

| Tool | Recognized storage | Risk | Recommendation |
| --- | --- | --- | --- |
| Ollama | macOS application caches and diagnostic logs | `safe` | Safe to clean |
| Hugging Face Hub | Dedicated Xet chunk and shard cache | `safe` | Safe to clean |
| Ollama and LM Studio | Downloaded model stores | `review` | Review |
| AUTOMATIC1111 | Checkpoints, LoRAs, and textual-inversion embeddings | `review` | Review |
| InvokeAI | Dedicated model download cache | `safe` | Safe to clean |
| InvokeAI | Managed models | `review` | Review |
| Transformers | Legacy downloaded-model caches | `review` | Review |
| PyTorch Hub and TensorFlow Hub | Downloaded repositories, checkpoints, and modules | `review` | Review |
| Whisper | Downloaded speech-recognition checkpoints | `review` | Review |
| All supported tools | Configuration, credentials, preferences, extensions, and databases | `critical` | Keep |
| Open WebUI | Chats, accounts, settings, uploads, and persistent data | `critical` | Keep |

Downloaded models always require review. They can be large, needed for offline work, expensive to
retrieve again, or created by the user. No model, checkpoint, LoRA, embedding, or module rule sets
`safeToDelete` to `true`.

The pack intentionally leaves configurable and mixed locations unknown:

- ComfyUI Desktop lets the user choose model and custom-node roots. Owly recognizes the documented
  macOS configuration root but does not follow or guess the configured paths.
- AUTOMATIC1111 and InvokeAI rules cover only their documented standard home-directory layouts.
  Custom checkouts, relocated data directories, and custom model roots remain unknown.
- The modern Hugging Face Hub root stores `models--`, `datasets--`, and `spaces--` repositories
  together. Exact and directory-prefix patterns cannot distinguish those kinds without filename
  heuristics or wildcards, so the mixed `hub` root remains unknown. Dedicated Xet cache and token
  files remain independently recognizable.
- Open WebUI's data directory combines chats, accounts, uploads, databases, settings, and cache.
  The documented default is therefore a protected Keep root, not a cache cleanup target.
- notebooks, datasets, training outputs, experiments, Python projects, arbitrary model
  directories, custom repositories, and research data remain unknown.

Protected Ollama and LM Studio roots are broad Keep fallbacks. Their more-specific documented
model children resolve to Review, and Ollama's dedicated cache and log children resolve to Safe
through the unchanged component-depth precedence algorithm. The pack adds no filesystem pass,
wildcard, regular expression, filename heuristic, runtime parsing, or precedence branch.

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

Rule files may be organized in nested category directories. Discovery is recursive and returns
regular `.json` files in standardized full-path order. Hidden entries, symbolic links, and
non-JSON files are ignored.

## Registry and Indexing

`RuleLoader.loadRegistry(in:)` performs one atomic pipeline:

1. Recursively discover rule files
2. Decode each JSON document
3. Validate schema, metadata, patterns, and collection-wide uniqueness
4. Reuse validated parsed patterns during compilation
5. Build immutable indexes

The registry retains both domain rules and compiled rules in discovery order. It provides
constant-time identifier lookup and prebuilt indexes for application, author, category, and raw
path pattern. Each rule receives a stable typed index based on deterministic registry order.

Patterns are parsed once while a registry is loaded and are retained for repeated resolution.

## Diagnostics

The fail-fast loading APIs continue to throw strongly typed `RuleError` values for backward
compatibility. Validation tooling can instead request a `RuleValidationReport`, which collects
ordered per-file diagnostics without crashing or exposing raw decoder failures.

Diagnostics include a stable code, source resource, rule identifier when available, typed error,
and deterministic message.

## Ownership

Built-in rules ship with Owly and remain the source of truth. Users may install declarative
overlays without recompiling Owly.

## Installable Rule Packs

The complete maintainer workflow is documented in the
[Rule Pack Author Guide](../../docs/RULE_PACKS.md). This section records the runtime resource
contract alongside the bundled knowledge inventory.

Rule Packs are curated, versioned collections built on the same JSON/YAML document format,
parser, validator, and merger as custom rules. Install each pack as one direct child of:

```text
~/.local/share/owly/packs/
```

Required layout:

```text
packs/
└── ai/
    ├── manifest.json
    └── rules/
        ├── lmstudio.yaml
        └── ollama.yaml
```

The `rules/` directory may be empty. Its supported direct `.json`, `.yaml`, and `.yml` files are
processed in literal filename order. Hidden files, symbolic links, nested directories, and other
extensions are ignored.

### Manifest schema version 1

```json
{
  "schemaVersion": 1,
  "id": "owly-rules-ai",
  "name": "AI & Machine Learning",
  "version": "1.0.0",
  "description": "Curated storage knowledge for local AI tooling.",
  "author": "Owly contributors",
  "license": "MIT",
  "homepage": "https://example.com/owly-rules-ai",
  "minimumOwlyVersion": "1.0.0"
}
```

All fields are required. `version` and `minimumOwlyVersion` use semantic versioning. The homepage
must be an absolute HTTP or HTTPS URL. Unknown top-level manifest fields produce warnings rather
than errors, which allows older Owly releases to inspect metadata introduced by newer tooling.

Owly rejects a pack requiring a newer application version and continues loading compatible packs.
A missing or malformed manifest, unsupported manifest schema, duplicate pack identifier, missing
`rules/` directory, malformed rule, duplicate identifier or pattern, or other rule validation
error makes that pack invalid. Packs are atomic: no rules from an invalid pack become active.

Pack documents may add or inherit rules. Override and disable documents belong in the user's
custom-rule directory, keeping distributed packs self-contained and local policy visibly separate.
The runtime order is:

1. Built-in rules
2. Compatible Rule Packs, ordered by installed directory name
3. User custom additions
4. User overrides
5. User disables

User overrides and disables may target either a built-in or a pack rule. Rule matching and final
precedence do not change. Pack rules retain `Rule Pack` provenance plus the manifest identifier;
custom overrides retain `Custom Override` provenance.

Inspect the cached startup result without scanning storage:

```bash
owly packs
owly packs --verbose
owly packs --json --pretty
```

The JSON contract is documented in `docs/PACKS_OUTPUT_SCHEMA.md`. Pack discovery, manifest and
rule parsing, validation, merging, and compilation finish during `StorageEngine` initialization.
No pack directory is accessed during matching or scanning.

## Custom Rules

See [Custom Rules](../../docs/CUSTOM_RULES.md) for the complete additions, inheritance, override,
disable, precedence, validation, JSON/YAML, and troubleshooting guide.

Owly discovers direct files in this per-user directory:

```text
~/.config/owly/rules/
```

Supported extensions are `.json`, `.yaml`, and `.yml`. Hidden files, symbolic links,
subdirectories, and other extensions are ignored. Files are processed once at `StorageEngine`
initialization in literal alphabetical filename order; matching performs no later file access.

### Add

A new rule requires an identifier, one or more paths, and a recommendation:

```yaml
id: mycompany_cache
match:
  path: ~/Library/Application Support/MyCompany/Cache
recommendation: safe
confidence: 97
reason: MyCompany recreates this cache when needed.
```

`match.paths` and the existing `pathPatterns` array are also accepted. New custom rules receive
deterministic compatibility metadata when optional descriptive fields are omitted: the identifier
becomes the display name, confidence defaults to `90%`, macOS support is open-ended, and the
author is `Owly user`. Authors should supply `displayName`, `application`, `owner`, `category`,
`description`, `purpose`, `version`, `author`, and `supportedMacOSVersions` for shareable rule
packs.

### Override

An in-place override identifies one existing built-in or Rule Pack rule with `extends`. Only
declared fields replace the inherited values:

```yaml
extends: chrome-cache
confidence: 95
reason: Company policy permits removing Chrome cache.
```

The stable identifier and registry position are preserved. Explainability labels the result
`Custom Override`. An inherited custom rule may declare both a new `id` and `extends`; inheritance
is resolved before compilation and circular chains are rejected.

### Disable

Disable is applied after valid overrides and additions:

```yaml
disable: chrome-cache
```

Built-in and Rule Pack rules may be disabled. A disable document cannot contain rule fields.
Disabled rules are absent from the final compiled registry and never participate in matching.

### Recommendations

Custom documents accept these deterministic values:

| Value | Risk | Cleanup eligibility |
| --- | --- | --- |
| `safe` | Low | May become a Safe to Clean recommendation |
| `review` | Medium | Never automatically cleaned |
| `keep` | High | Never a cleanup candidate |

Confidence accepts the normalized `0...1` form or an integer-style percentage from `0...100`.
Paths use the same exact and directory-prefix parser as bundled rules. No custom syntax enables
glob, regular-expression, path normalization, home expansion, or filesystem inference.

Custom YAML is intentionally declarative: root mappings, `match` and
`supportedMacOSVersions` nested mappings, block or inline scalar lists, quoted strings, comments,
numbers, and booleans are supported. Multiple YAML documents, anchors, executable tags, and
multiline scalar operators are rejected. JSON uses the same fields and value semantics.

### Validation and diagnostics

Each file is isolated. Owly reports malformed documents, unsupported schema versions, missing
fields or parents, duplicate identifiers or overrides, circular inheritance, invalid categories,
priorities, recommendations, confidence, and path patterns. YAML diagnostics retain the one-based
line when available. A failing document is skipped while independent valid files continue to
load.

```bash
owly rules
owly validate-rules
owly validate-rules ./rules
owly validate-rules ./company.yaml --verbose
owly validate-rules ./rules --json
```

The command shows built-in, custom, override, and disabled counts; successfully loaded filenames;
and validation warnings. Custom provenance also appears in terminal explanations and scan
analytics. Existing versioned JSON command schemas remain unchanged.

`validate-rules` is the authoring and CI entrypoint. It accepts one supported file or the direct
supported children of a directory, uses the same production parser, validator, and merger as
startup, and never scans storage. Diagnostics are ordered by source file, rule identifier, line,
and severity. Error diagnostics exit `2`; warnings and information remain successful. Unreadable or
missing explicit inputs exit `77`. See `docs/RULE_VALIDATION_SCHEMA.md` for the stable JSON schema.

Unsupported document fields are errors. This prevents misspelled fields from being silently
ignored while preserving schema-version compatibility for fields explicitly supported by Owly.

## Validation

Every rule must pass validation before it can be loaded.

Validation includes:

- Supported schema version
- Required fields
- Complete version-two metadata
- Unique rule IDs
- Valid enum values
- Nonempty path patterns
- Duplicate path patterns
- Malformed or unsupported path syntax
- Confidence range
- Priority range
- macOS version syntax and range ordering

## Design Goal

Rules should explain storage, not execute actions.

The Rule Engine consumes these files and produces structured intelligence used by:

- doctor
- explain
- clean
