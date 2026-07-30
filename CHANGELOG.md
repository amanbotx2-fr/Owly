# Changelog

All notable changes to Owly are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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

### Improved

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

[Unreleased]: https://github.com/amanbotx2-fr/Owly/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/amanbotx2-fr/Owly/releases/tag/v1.0.0
