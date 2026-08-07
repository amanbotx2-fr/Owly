# Changelog

All notable changes to Owly are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- A 23-rule Developer Ecosystem expansion covering Flutter and Dart, Go, Ruby, Bundler,
  RubyGems, CocoaPods, Carthage, Unity, Unreal Engine, and Godot through 36 stable macOS path
  patterns.
- Conservative classifications for reproducible language and package caches, private or shared
  repositories, downloaded game-engine components, configuration, credentials, licensing,
  installed toolchains, and user data.
- A checked-in 58-case Rule Fixture Harness suite validating every new rule through production
  registry compilation, matching, conflict resolution, recommendation, provenance, and
  explainability behavior.
- Focused registry regression tests for schema-v2 metadata, safety policy, indexing, stable order,
  duplicate detection, and schema-v1 compatibility.
- A v2.1 Rule Pack foundation guide covering the frozen manifest contract, atomic multi-pack
  merging, compatibility, provenance, deterministic diagnostics, authoring, and troubleshooting.
- Multi-pack fixture-suite support in the opt-in Rule Fixture Harness, executing bundled and
  external rules together through the production loader and immutable registry.
- Rule Pack foundation regression tests for valid and malformed manifests, schema and version
  incompatibility, duplicate pack/rule/path conflicts, deterministic ordering, precedence,
  provenance, and repeatable terminal and JSON results.
- An opt-in Rule Authoring Toolkit with deterministic Rule schema v2, manifest schema v1, pack
  directory, README, and fixture templates; safe no-overwrite writes; read-only pack validation;
  actionable diagnostics and statistics; and production conflict, precedence, recommendation,
  provenance, and explanation previews.
- Independently versioned Rule Authoring JSON output plus regression tests for generated packs,
  malformed and empty inputs, duplicate identities and paths, compatibility, fixture references,
  preview determinism, overwrite safety, and frozen CLI help compatibility.

### Changed

- The bundled registry now contains 182 rules and 384 unique path patterns. Matching algorithms,
  precedence, command semantics, exit codes, and versioned output schemas are unchanged.
- Rule Pack identity conflicts now remain deterministic when an earlier decoded manifest is
  invalid or incompatible, and malformed Semantic Versions with empty identifiers are rejected.

## [2.0.0] - 2026-08-03

### Added

- Schema version 2 rule metadata with display name, content version, author, macOS compatibility,
  description, and validated priority.
- Immutable `RuleRegistry` indexes for stable identifier, application, author, category, and path
  pattern lookups.
- Recursive deterministic rule discovery and aggregate typed validation diagnostics.
- Compatibility adapters that expose complete metadata for existing schema version 1 rules without
  changing their persisted JSON representation.
- Release-mode benchmarks covering discovery, decoding, validation, compilation, and indexing for
  hundreds of rule files.
- A 39-rule browser knowledge pack covering Google Chrome, Chromium, Microsoft Edge, Brave,
  Firefox, Safari, Arc, and the shared Downloads directory.
- Conservative browser classifications for cache, GPU cache, crash data, sessions, downloads,
  authentication data, and protected profile data.
- Browser-pack regression tests covering every supported browser, all safety classes, metadata,
  schema-version compatibility, deterministic discovery, duplicate diagnostics, and end-to-end
  absolute-path analysis.
- Release-mode regression benchmarks for production browser-pack loading and 100,000-node
  resolution.
- A 12-rule Apple Development knowledge pack covering Xcode, iOS, watchOS, tvOS, and visionOS
  Simulator storage, SwiftPM caches, Archives, Device Support, and developer documentation.
- Conservative Keep protections for Xcode-managed data, current and legacy provisioning profiles,
  and signing keychains.
- Apple Development regression tests for metadata, every safety class, precedence, all supported
  simulator platforms, schema-version compatibility, unknown project safety, and end-to-end
  absolute-path analysis.
- A 22-rule Developer Tools knowledge pack covering Visual Studio Code, Cursor, Windsurf, Android
  Studio, Gradle, the JetBrains IDE family, Fleet, and Eclipse.
- Conservative classifications for editor caches, logs, crash reports, extension download caches,
  Android SDKs and virtual devices, Gradle caches, IDE configuration, plugins, profiles, and
  authentication state.
- Developer Tools regression tests covering all 15 requested applications, schema-version
  compatibility, complete metadata, confidence and risk policy, precedence, deterministic loading,
  protected user state, unknown project safety, registry indexes, and absolute-path analysis.
- A 29-rule Package Managers knowledge pack covering Homebrew, npm, pnpm, Yarn, Bun, pip, uv,
  Poetry, Conda, Cargo, and Maven while reusing the existing three Gradle rules.
- Conservative package-manager classifications for dedicated caches, mixed and shared
  repositories, global installations, configuration, credentials, toolchains, and virtual
  environments.
- Package Managers regression tests covering every requested manager, complete metadata,
  explainability, schema-version compatibility, registry indexes, deterministic ordering,
  precedence, protected persistent state, mixed-repository review boundaries, project-local
  unknown safety, and end-to-end absolute-path analysis.
- A 35-rule Containers & Virtualization knowledge pack covering Docker Desktop, Docker Engine,
  Podman, Colima, Lima, Rancher Desktop, OrbStack, Multipass, UTM, VMware Fusion, and Parallels
  Desktop.
- Conservative classifications for dedicated caches and logs, combined container stores,
  persistent images and volumes, managed VM disks, runtime configuration, credentials, and
  hypervisor settings.
- Containers & Virtualization regression tests covering every requested platform, complete
  metadata, schema-version compatibility, registry indexes, deterministic loading, precedence,
  persistent-data safety, unknown custom-disk safety, explanations, and end-to-end absolute-path
  analysis.
- A 22-rule AI & Machine Learning knowledge pack covering Ollama, LM Studio, ComfyUI,
  AUTOMATIC1111, InvokeAI, Hugging Face Hub, Transformers, PyTorch Hub, TensorFlow Hub, Whisper,
  and Open WebUI.
- Conservative AI-tool classifications for dedicated application caches and logs, downloaded
  model stores, checkpoints, LoRAs, embeddings, configuration, authentication, and persistent
  user data.
- AI & Machine Learning regression tests covering every requested tool, complete metadata,
  schema-version compatibility, registry indexes, deterministic loading, precedence,
  downloaded-model review boundaries, protected credentials and settings, mixed-cache safety,
  unknown project and dataset safety, explanations, and end-to-end absolute-path analysis.
- Terminal-only rule analytics for completed scans, including detected applications, direct
  classification coverage, distinct and total rule matches, nonoverlapping recommendation-byte
  totals, largest applications, and most frequent rules.
- Deterministic analytics tests for empty, unknown, mixed, tied, top-ten, and 100,000-node
  analyses while preserving the existing scan JSON snapshot.
- A terminal Explainability Engine that projects existing rule metadata and intelligence into
  complete application, rule, path, recommendation, risk, confidence, reason, impact, and recovery
  evidence without filesystem access or inference.
- Rule-backed verbose scan explanations in existing intelligence order, with normal, quiet, and
  JSON scan output preserved.
- Explainability regression tests covering every recommendation and risk outcome, confidence
  formatting, unknown paths, recovery estimates, deterministic rendering, and 10,000 matched
  nodes.
- First-class custom rules loaded from `~/.config/owly/rules/` in deterministic alphabetical
  order, with YAML and JSON support for add, field-level override, and built-in disable operations.
- A startup-only custom rule discovery, parsing, validation, merge, provenance, and diagnostic
  pipeline that isolates invalid files while compiling valid rules into the existing immutable
  registry.
- Read-only `owly rules` registry statistics, custom source reporting in terminal explainability
  and analytics, and deterministic tests for inheritance, duplicates, compatibility, and hundreds
  of custom files.
- A deterministic, offline `owly validate-rules` command for validating the default custom-rule
  directory, another directory, or one JSON/YAML file without performing a storage scan.
- Versioned rule-validation JSON, severity-typed diagnostics, verbose inheritance and override
  details, CI-specific exit codes, unreadable-input handling, and a 500-file validation benchmark.
- First-class installable Rule Packs discovered from `~/.local/share/owly/packs/`, with versioned
  manifests, semantic Owly compatibility checks, atomic validation, deterministic loading, and
  isolated failures.
- Immutable Rule Pack provenance, manifest identifiers in terminal explainability, pack/custom
  override and disable precedence, startup analytics counts, and the `owly packs` terminal command.
- A stable version-one `owly packs --json` schema plus regression coverage for malformed and
  missing manifests, incompatible versions, duplicate packs and rules, empty and multiple packs,
  custom precedence, deterministic ordering, explainability, analytics, CLI output, and startup
  caching.
- A deterministic 25-pack, 500-rule startup benchmark proving pack work remains initialization-only.
- A read-only Storage Attribution Engine that groups nonoverlapping logical bytes by authoritative
  application metadata, recommendation, category, matched rule, and coverage in one tree pass.
- The `owly applications [application]` list and detail views, with versioned JSON, deterministic
  application lookup, existing explainability reuse, terminal scan highlights, and 100,000-node
  performance coverage.
- A standalone `owly report --html <file>` artifact with auto, light, and dark themes; embedded
  responsive CSS; accessible SVG charts; framework-free search; collapsed application details;
  print/PDF styling; permission warnings; and optional native opening.
- A renderer-specific immutable HTML projection that reuses existing reporting, analytics,
  attribution, explainability, scanner diagnostics, and cached rule provenance without rescanning,
  reevaluating rules, changing JSON schemas, or accessing the network.
- Deterministic HTML snapshots, theme, escaping, accessibility, chart, search, print, empty,
  100-application, 1,000-application, CLI integration, and 100,000-node performance coverage.
- An optional XDG-compatible persistent CLI configuration at `~/.config/owly/config.yaml`, loaded
  once into an immutable startup snapshot with built-in defaults, environment overrides, and
  command-line precedence.
- Complete `owly config` workflows for showing, locating, editing, validating, resetting, getting,
  setting, and unsetting configuration with canonical atomic YAML persistence.
- Deterministic configuration diagnostics for malformed YAML, duplicate keys, wrong types,
  invalid enums and ranges, and forward-compatible unknown-key warnings, plus concurrency,
  precedence, persistence, failure-path, snapshot, and single-read tests.
- A complete contributor documentation suite with canonical guides for schema-v2 rule authoring,
  Custom Rule additions and policy overlays, Rule Pack manifests and distribution, and every
  bundled rule-schema field and compatibility default.
- A repository documentation index, expanded contribution workflow and rule review process,
  subsystem architecture diagrams, README extension navigation, and source-controlled diagrams for
  third-party authoring workflows.
- A deterministic release-readiness pipeline covering debug and release builds, tests, lint,
  formatting, public symbol graphs, Markdown links, JSON rule resources, duplicate identifiers and
  paths, benchmarks, whitespace, and implementation markers.
- A canonical v2 release guide, CI reference, deterministic example reports, five screenshot slots,
  GitHub issue and pull-request templates, support guidance, and a project Code of Conduct.

### Improved

- Filesystem scans now continue past permission-protected descendants, retain deterministic native
  diagnostics for each skipped path, and keep permission failures on the requested root fatal with
  exit code `77`.
- Terminal scans now append a stable skipped-directory warning, while verbose output includes the
  failing Foundation API plus Cocoa and POSIX error codes; versioned JSON output remains unchanged.
- Registry loading now reuses patterns parsed during validation instead of parsing them again
  during compilation.
- Rule validation now detects malformed patterns, missing version 2 metadata, invalid priorities,
  and invalid macOS compatibility ranges before a registry is published.
- `StorageEngine` now consumes the bundled registry's compiled rules directly and supplies a
  lexical home-relative candidate during resolution, allowing `~/` rules to match scanned absolute
  paths without changing `PathMatcher` semantics or stored analysis paths.
- Bundled rule documentation now explains Apple developer artifact coverage, review boundaries,
  protected data, and the exact/prefix-only safety policy for user-selected project locations.
- Bundled rule documentation and performance baselines now cover 159 production rules and 348
  compiled path patterns without adding reparsing, rule-engine branches, or filesystem passes.
- `owly explain` terminal output now answers what matched, why it was classified, what deletion
  means, how risky it is, and why the recommendation is trustworthy while its version 1 JSON
  schema remains byte-for-byte compatible.
- `StorageEngine` now prepares and caches its merged rule registry at initialization, limiting
  custom-rule filesystem work to startup while leaving scan-time matching and JSON output
  unchanged.
- Release packaging now derives versions consistently, includes all community files in source
  archives, validates the correct public version constant, and uses version-independent installer
  and smoke-test logic.

### Breaking Changes

- None. Existing command names, exit codes, rule matching, and version-one JSON schemas remain
  compatible.

## [1.0.0] - 2026-07-29

### Added

- Native Swift filesystem scanning with recursion, exclusions, hidden-file controls, progress,
  cancellation, symlink handling, permission errors, and deterministic folder aggregation.
- Immutable shared models and an indexed, read-only Tree Engine.
- Declarative versioned rule loading, path compilation and matching, conflict resolution,
  precedence, confidence propagation, and risk propagation.
- Deterministic Intelligence Engine output with ownership, explanations, recommendations, and
  recoverable-space estimates.
- Functional `scan`, `doctor`, `explain`, `search`, `clean`, and `report` commands.
- Registered `rules`, `config`, and `version` command surfaces.
- Terminal and versioned JSON output, plus Markdown and RFC 4180 CSV reports.
- Dry-run cleanup planning and explicit apply mode with mandatory reanalysis and per-item outcomes.
- Homebrew installation, native architecture archives, a universal archive, checksums, and release
  provenance automation.

### Improved

- Consistent terminal layouts, semantic colors, professional help, actionable typed errors,
  structured logging, and rate-limited progress rendering.
- Deterministic performance fixtures covering datasets from 10 to 100,000 nodes.
- Public API documentation, output-schema documentation, CI, SwiftLint, and swift-format checks.

### Performance

- Added repeatable measurements for scanning, tree construction, rule compilation and resolution,
  intelligence generation, command execution, cleanup planning, search, and report rendering.
- Verified stable scaling at 100,000 synthetic nodes without changing observable behavior or adding
  unsupported concurrency.

### Security

- Cleanup remains a dry run by default.
- Applied cleanup revalidates every planned item and continues safely across stale or failed items.
- Release archives include SHA-256 checksums and GitHub build-provenance attestations.

### Breaking Changes

- None. This is the first stable public release.

[Unreleased]: https://github.com/amanbotx2-fr/Owly/compare/v2.0.0...HEAD
[2.0.0]: https://github.com/amanbotx2-fr/Owly/releases/tag/v2.0.0
[1.0.0]: https://github.com/amanbotx2-fr/Owly/releases/tag/v1.0.0
