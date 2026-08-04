# Owly v2.1.0 Roadmap

Status: Proposed

Release type: Backward-compatible minor release

Baseline: Owly v2.0.0

Owly v2.1.0 should deepen the usefulness of the existing storage intelligence
platform without changing its foundations. The release should recognize more
high-value macOS storage, give users safer control over scan scope, and make the
rule ecosystem easier to develop and distribute offline.

This roadmap is based on the shipped v2.0 architecture described in
[Architecture](docs/ARCHITECTURE.md), the current capabilities documented in
the [README](README.md), the contributor workflows in
[CONTRIBUTING](CONTRIBUTING.md), and the completed v2 task history. It is a
planning document, not an implementation specification.

## Guiding Principles

Every v2.1 change must preserve Owly's defining properties:

- **Deterministic:** identical inputs, rule registries, and configuration must
  produce identical results and ordering.
- **Explainable:** every classification must remain traceable to rule metadata,
  provenance, confidence, and risk.
- **Offline-first:** core workflows must not require a network connection,
  account, remote registry, or background service.
- **Privacy-first:** scan paths and results remain local unless a user
  explicitly exports them.
- **Backward compatible:** existing commands, defaults, exit codes, public
  APIs, rule precedence, and versioned output schemas remain valid.
- **Safety-biased:** uncertainty resolves to Review, Keep, or Unknown—not Safe
  to Clean.

## v2.0 Baseline

The following capabilities are complete and are not v2.1 projects:

- Native filesystem scanning with cancellation, progress, diagnostics, and
  resilient handling of protected descendants.
- Immutable scan trees, deterministic navigation, indexing, traversal, search,
  and sorting.
- Versioned rule schemas, parsing, validation, compilation, matching,
  precedence, confidence, and risk propagation.
- Bundled browser, Apple development, developer tool, package manager,
  container and virtualization, and AI/ML rule packs.
- User-authored YAML and JSON rules, overrides, disables, and deterministic
  merge behavior.
- Installable rule-pack discovery, manifests, compatibility checks,
  provenance, and runtime loading.
- Rule validation through the production validation pipeline.
- Intelligence, recommendations, recovery estimates, analytics, application
  attribution, and deterministic explanations.
- Scan, doctor, explain, search, clean, applications, report, rules, packs,
  validate-rules, config, and version commands.
- Terminal, JSON, Markdown, CSV, and standalone offline HTML output.
- Persistent CLI configuration, semantic terminal presentation, structured
  logging, and polished error handling.
- Deterministic benchmarks, release validation, Homebrew packaging, and public
  release documentation.

v2.1 should extend these systems through their existing boundaries. It should
not introduce a second scanner, matcher, validator, analytics pipeline,
explanation builder, report model, or configuration loader.

## 1. Goals for v2.1.0

### 1.1 Increase useful storage recognition

Expand the maintained knowledge base into common ecosystems that still appear
as Unknown on developer and creator Macs. New rules must be conservative,
evidence-backed, and protected by negative safety tests.

Target outcomes:

- Cover at least five additional high-value application ecosystems.
- Grow the bundled registry from its v2.0 baseline without using rule count as
  a substitute for quality.
- Require every Safe rule to document regeneration behavior and protected
  neighboring data.
- Preserve stable identifiers for every existing bundled rule.

### 1.2 Give users explicit scan-scope control

Expose safe parts of the scanner configuration through the existing CLI and
persistent configuration layers. Users should be able to exclude known paths
and bound scan depth without changing the default behavior.

Target outcomes:

- Repeatable path exclusions.
- Optional maximum depth.
- Clear hidden-file behavior.
- Deterministic normalization, deduplication, and presentation of scope
  settings.
- The v2.0 scan remains the exact default when no new setting is supplied.

### 1.3 Complete the offline rule-pack workflow

v2.0 can discover and load installed packs. v2.1 should make local pack
inspection and installation safer and easier while retaining a data-only,
offline trust model.

Target outcomes:

- Inspect a local pack before installation.
- Preview registry effects and diagnostics.
- Install and remove local packs atomically.
- Never execute pack content or automatically contact a remote service.
- Keep the existing bare `owly packs` listing behavior compatible.

### 1.4 Improve rule-author confidence

Add a deterministic fixture format and test runner for positive matches,
negative matches, expected recommendation, risk, confidence, and provenance.
The runner must reuse the production parser, validator, compiler, matcher, and
precedence logic.

### 1.5 Protect performance and release quality

Measure the effect of the larger registry and new projections before changing
implementation details. Optimize only where repeatable benchmark evidence
identifies a meaningful regression.

## Success Criteria

v2.1 is complete when:

- Existing v2.0 output-schema snapshots remain byte-for-byte compatible.
- Existing command invocations retain their defaults and exit behavior.
- No existing rule identifier or precedence result changes unintentionally.
- Each new rule has positive, negative, metadata, explanation, and precedence
  coverage.
- The expanded registry stays within an agreed performance budget on fixed
  deterministic fixtures.
- Local pack operations are offline, atomic, path-safe, and recoverable after a
  failed validation or write.
- Scan-scope options are opt-in and produce deterministic diagnostics.
- All build, test, lint, format, documentation, packaging, and release checks
  pass with zero warnings.

## Non-Goals

The following are intentionally outside v2.1:

- AI-generated classifications or recommendations.
- Automatic deletion or broader cleanup eligibility.
- Duplicate-file detection or content hashing.
- APFS physical-block, clone, compression, or deduplication accounting.
- A daemon, background watcher, scheduled scan, or telemetry service.
- A remote rule-pack marketplace or automatic pack updates.
- Executable plugins or scripts supplied by rule packs.
- A full-screen interactive terminal UI or SwiftUI application.
- Timeline and historical comparison features.
- Network, account, or cloud-sync services.

## 2. Major Features

### 2.1 Maintained Knowledge Base Expansion

Rules should be added in evidence-backed waves. A path is eligible only when it
is documented by its owner or demonstrably stable across supported macOS
versions. Broad home-directory prefixes, project-name guessing, filename
heuristics, and arbitrary recursive wildcards remain prohibited.

#### Wave A: Developer ecosystem gaps

Prioritize storage frequently present on developer workstations but not fully
covered by the current package-manager and IDE packs:

- Flutter and Dart SDK caches, pub caches, and protected configuration.
- Go module and build caches, while protecting workspaces and credentials.
- RubyGems and Bundler caches, while protecting installed toolchains and
  project dependencies.
- CocoaPods and Carthage download caches, while protecting project checkouts,
  lockfiles, and generated dependencies inside repositories.
- Unity and Unreal Engine caches, indexes, logs, and downloaded components,
  while protecting projects, assets, licenses, and user configuration.

#### Wave B: Creative and media tools

Research stable storage locations for:

- Adobe Creative Cloud applications.
- DaVinci Resolve.
- Final Cut Pro.
- Logic Pro.
- Blender.

Media libraries, source footage, project databases, render masters, presets,
licenses, and user-created assets must never be Safe. Generated render caches,
proxies, thumbnails, and logs may be Safe only when recreation behavior is
well-established. Ambiguous content should remain Review or Unknown.

#### Wave C: Communication and productivity tools

Research stable locations for:

- Slack.
- Discord.
- Microsoft Teams.
- Zoom.
- Notion.

Authentication databases, message data, offline documents, user settings, and
workspace state remain Keep. Regenerable web caches and diagnostic logs may be
Safe when isolated from session and user data.

#### Wave D: Cloud-storage clients

Treat Dropbox, Google Drive, Microsoft OneDrive, and related clients as a
high-risk research area. Synced roots, offline files, conflict copies,
credentials, and provider databases must not be cleanup candidates. Only
separately documented, regenerable caches should be considered Safe.

This wave may be deferred if research cannot establish dependable boundaries.
Unknown is an acceptable and preferred outcome.

#### Acceptance criteria for every new rule

- A stable, namespaced identifier.
- Complete schema-v2 metadata and realistic confidence.
- Source provenance and supported macOS range.
- An explanation of what the storage is and what deletion changes.
- At least one positive path fixture.
- Boundary and neighboring-path negative fixtures.
- A protected-data fixture where applicable.
- Explicit precedence coverage when a broader rule overlaps.
- Compatibility with schema-v1 rules and existing custom overrides.
- No material benchmark regression when added to the full registry.

### 2.2 Deterministic Scan Scope

Expose existing scanner capabilities through a single immutable scan-scope
model owned by the CLI configuration layer.

Proposed additive controls:

| Control | Purpose | Default |
| --- | --- | --- |
| `--exclude <path>` | Exclude an exact path subtree; repeatable | None |
| `--max-depth <n>` | Stop descent beyond a non-negative depth | Unlimited |
| `--include-hidden` | Include hidden entries when explicitly requested | Current v2.0 behavior |
| `scan.excludedPaths` | Persistent exclusions | Empty |
| `scan.maximumDepth` | Persistent depth bound | Unlimited |
| `scan.includeHidden` | Persistent hidden-entry preference | Current v2.0 behavior |

Design requirements:

- CLI flags override environment and configuration values using the established
  precedence model.
- Exclusions are parsed once, deduplicated, and ordered deterministically.
- The effective scope is included in verbose terminal diagnostics.
- JSON schemas are unchanged unless a future separately versioned scope command
  is introduced.
- Excluded paths are not reported as permission failures or Unknown nodes.
- The requested root cannot be silently excluded.
- Invalid depth or exclusion input maps through existing typed CLI errors and
  exit codes.
- Analysis commands that accept a path must share the same scope construction;
  individual commands must not implement their own filtering.

Following symbolic links should remain out of the initial v2.1 scope unless a
dedicated containment, cycle, volume-boundary, and safety review proves that the
existing option can be exposed without surprising traversal.

### 2.3 Offline Rule-Pack Lifecycle

Extend the existing `packs` command with backward-compatible subcommands. The
initial scope should support local directories; archive and network
installation should not be added until secure extraction and trust policies are
specified.

Proposed interface:

```text
owly packs
owly packs inspect <directory>
owly packs install <directory> --dry-run
owly packs install <directory>
owly packs remove <pack-id> --dry-run
owly packs remove <pack-id>
```

Required behavior:

- Reuse the production manifest, discovery, parser, validation, compatibility,
  merge, and diagnostic components.
- Parse each manifest and rule file once per operation.
- Show rule additions, conflicts, overrides, compatibility, and provenance
  before mutation.
- Stage an installation, validate it, then use an atomic rename into the XDG
  pack directory.
- Reject symlinks, path escapes, duplicate pack IDs, and unexpected executable
  content.
- Never overwrite an existing pack without an explicit future replacement
  policy.
- Make removal recoverable during the operation and leave the registry valid if
  any step fails.
- Sort all files and diagnostics deterministically.
- Preserve bare `owly packs` terminal and JSON contracts.
- Perform no network requests and run no pack-provided code.

Pack updates should initially be expressed as explicit remove/install actions.
Automatic update discovery, remote catalogs, and package signing belong to a
later design milestone.

### 2.4 Rule Fixture and Compatibility Harness

Define a small, versioned, declarative fixture format that pack authors can
store alongside rules. Fixtures operate on candidate path strings and metadata;
they do not create files or perform a scan.

Each fixture should be able to state:

- Candidate path.
- Expected matched rule or expected no match.
- Expected pattern kind and source provenance.
- Expected recommendation, risk, and confidence.
- Optional expected winner when several rules match.
- Optional explanation fields that must remain present.

Proposed invocation:

```text
owly validate-rules ./my-pack --run-tests
owly validate-rules ./my-pack --run-tests --json
```

Requirements:

- Use the same runtime compilation and resolution semantics as Owly.
- Use a versioned fixture schema independent of scan JSON schemas.
- Produce deterministic diagnostics suitable for CI and editor integrations.
- Treat malformed fixtures as validation errors.
- Allow negative safety fixtures to be mandatory for Safe recommendations.
- Provide actionable mismatch output without exposing internal Swift errors.
- Keep normal validation behavior unchanged when no fixture flag is supplied.

## 3. Minor Enhancements

Minor work should remain additive and should not displace the major milestones.

### Rule and pack usability

- Add filters to rule listings for source, application, category,
  recommendation, and compatibility.
- Show the effective source and overridden fields when inspecting a rule.
- Improve conflict diagnostics with the winning rule, losing rule, pattern, and
  precedence reason.
- Add a concise pack compatibility summary for the current Owly version.
- Add `--dry-run` consistently to every new operation that mutates local pack
  state.

### Configuration clarity

- Add an effective-configuration view that identifies whether a value came from
  a CLI flag, environment variable, configuration file, or default.
- Add scan-scope keys without reinterpreting existing configuration values.
- Improve validation messages for path lists, duplicate exclusions, and invalid
  numeric bounds.

### Command-line developer experience

- Generate shell completion scripts for zsh, bash, and fish from the registered
  command tree.
- Generate man pages from the same help metadata to prevent drift.
- Include completions and man pages in release artifacts without adding a
  runtime dependency.
- Document stable stdout versus diagnostic stderr behavior for scripting.

### Presentation consistency

- Reuse existing formatters for new pack and fixture diagnostics.
- Keep terminal tables readable at narrow widths and without Unicode or color.
- Ensure every new verbose field has a deterministic non-verbose omission.
- Avoid estimated time remaining in progress output because unstable estimates
  conflict with deterministic presentation.

## 4. Performance Opportunities

Performance work is conditional: no optimization should merge without a
repeatable baseline, a measurable improvement, and proof that observable output
is identical.

### 4.1 Expanded registry resolution

Measure rule resolution at the v2.0 registry size and the proposed v2.1 size on
10, 100, 1,000, 10,000, and 100,000-node fixtures.

If a regression is material, investigate:

- Candidate dispatch by deterministic literal path prefix.
- Reusing immutable pattern indexes across resolutions.
- Reducing intermediate arrays while preserving traversal, rule, and pattern
  order.
- Reserving collection capacity from known node and rule counts.

Any index must be an implementation detail with a fallback equivalence test
against exhaustive matching.

### 4.2 Startup rule loading

Measure built-in, pack, and custom-rule startup independently.

Potential opportunities:

- Avoid duplicate decoding between validation and compilation.
- Share immutable parsed values through the merge pipeline.
- Reserve registry storage using discovered file counts.
- Stop constructing verbose diagnostic metadata unless requested.

A persistent compiled cache is not recommended for v2.1 because invalidation,
cross-version compatibility, and tamper handling add more risk than the likely
startup benefit.

### 4.3 Scanner allocation profile

Profile large scans before changing traversal concurrency. Potential areas are
resource-value batching, temporary URL allocation, and autorelease behavior.
Scanner semantics, sorting, cancellation, progress, and protected-descendant
handling must remain unchanged.

### 4.4 Analysis projections and reports

Analytics, attribution, explainability, and report generation already consume
immutable analysis. Profile whether commands rebuild equivalent lookup maps or
sorted projections.

Potential opportunities:

- Share a command-lifetime read-only projection cache.
- Reserve HTML, JSON, Markdown, and CSV output capacity.
- Reduce temporary strings in large HTML reports.
- Avoid sorting data that is already in the required deterministic order.

Renderers must continue consuming one report document and must not acquire new
analysis responsibilities.

### 4.5 Regression budgets

Establish budgets on a pinned runner rather than absolute cross-machine times:

- No more than a 10% median regression in rule resolution or complete analysis
  after registry expansion.
- No more than a 10% median regression in peak memory on 100,000-node fixtures.
- No material change in scan-command, search, or report latency unrelated to
  the added rule count.
- Five or more samples after warm-up, reporting median and dispersion.

Threshold breaches should fail a dedicated performance job only after the
runner has demonstrated sufficiently low variance.

## 5. Developer Experience Improvements

### Rule contribution workflow

- Provide a minimal reference pack with manifest, rules, positive fixtures,
  negative fixtures, and CI commands.
- Add a rule-review template covering path evidence, protected neighbors,
  recommendation, confidence, risk, explanation, and precedence.
- Allow contributors to run validation and fixtures without initializing
  `StorageEngine` or scanning a real directory.
- Produce diagnostics in terminal and stable, versioned JSON forms.
- Document how to update intentional rule snapshots without hiding unrelated
  changes.

### Fast local verification

Define two contributor workflows:

1. A fast offline check for formatting, linting, targeted tests, rule
   validation, and fixtures.
2. The complete release validation pipeline for full tests, benchmarks, symbol
   graphs, documentation links, resources, and packaging.

The fast workflow must not replace the release pipeline.

### Public API stewardship

- Generate and diff public symbol graphs in CI.
- Require an explicit compatibility note for every public API addition.
- Prefer internal implementation types unless third-party integrations require
  a stable public contract.
- Document deprecation policy before introducing the first deprecation.

### Deterministic test utilities

- Consolidate synthetic tree and rule factories used across unit, integration,
  and performance tests.
- Require fixed seeds for randomized or property-style tests.
- Provide helpers for ordered diagnostics, fixture paths, and stable timestamps.
- Keep real home-directory contents out of all automated tests.

## 6. Documentation Improvements

Documentation should be updated alongside each milestone rather than at the end
of the release.

Planned additions and revisions:

- A v2.0-to-v2.1 migration note stating that no action is required by default.
- A maintained supported-application catalog generated or verified against the
  bundled registry.
- Evidence and safety criteria for new knowledge-pack contributions.
- A fixture-harness reference with terminal and JSON examples.
- An offline pack inspection, installation, removal, recovery, and trust guide.
- A scan-scope guide explaining exclusions, depth, hidden entries, and symlink
  policy.
- A compatibility policy covering Owly versions, rule schema versions, pack
  manifest versions, and fixture schema versions.
- A privacy note explaining what pack and fixture diagnostics contain.
- Updated architecture diagrams showing only new flows through existing
  boundaries.
- Updated performance baselines for the larger registry.
- Release notes that distinguish schema compatibility from expected knowledge
  improvements that may classify formerly Unknown paths.

Documentation must continue to pass the offline link and Markdown audits.
Examples must use deterministic, synthetic paths and must not include personal
information.

## 7. Testing Goals

### 7.1 Compatibility and regression

- Keep every existing v2.0 test passing without weakening assertions.
- Preserve all scan, doctor, explain, search, clean, application, report, rules,
  packs, validation, and configuration snapshots unless an additive v2.1 mode
  is explicitly selected.
- Compare existing JSON outputs byte-for-byte on deterministic fixtures.
- Verify existing custom rules still override new bundled rules according to
  unchanged precedence.
- Test schema-v1 and schema-v2 rule compatibility with the expanded registry.

### 7.2 Rule safety

For every new application family, test:

- Every rule category and recommendation.
- Complete and realistic metadata.
- Explanation generation and provenance.
- Exact and prefix boundary behavior.
- Similar-looking paths that must remain Unknown.
- User data that must resolve to Keep or Review.
- Overlapping patterns and deterministic precedence.
- Duplicate identifiers and patterns across the complete registry.

### 7.3 Pack lifecycle security

- Missing, malformed, incompatible, and duplicate manifests.
- Invalid rules mixed with valid rules.
- Symlinks and paths that escape the source directory.
- Interrupted staging and failed atomic installation.
- Existing destination collisions.
- Removal of unknown and incompatible packs.
- Deterministic file, rule, and diagnostic ordering.
- No execution of or access to unexpected content.
- No network access during inspect, install, list, or remove.

### 7.4 Scan scope

- Default behavior identical to v2.0.
- One and many exclusions.
- Duplicate, nested, relative, and nonexistent exclusions.
- Root exclusion rejection.
- Maximum depth at zero, one, deep, invalid, and unlimited bounds.
- Hidden-entry behavior.
- Permission warnings and analytics after exclusions.
- Scope consistency across all commands that perform analysis.

### 7.5 Robustness

- Seeded property tests for YAML, JSON, path patterns, manifests, configuration,
  HTML escaping, and CSV escaping.
- Large registries with hundreds of files and thousands of patterns.
- Deep and broad synthetic trees.
- Repeated and concurrent reads of immutable registries and configuration.
- Cancellation, permission, broken-symlink, and output-write failure paths.
- Manual leak and race checks on long scans before release.

### 7.6 Platform and packaging

- Debug and release builds on supported macOS versions where CI runners permit.
- Apple Silicon and Intel artifact verification.
- Homebrew source and bottle installation checks.
- Completion and man-page packaging tests.
- Clean-clone release validation with no untracked generated files.

## 8. Backward Compatibility Considerations

v2.1 follows semantic-versioning rules for a compatible minor release.

### Contracts that remain unchanged

- Existing command names and argument meanings.
- Existing default scan behavior.
- Existing exit-code mappings.
- Existing versioned JSON schemas and deterministic key ordering.
- Rule precedence and conflict-resolution semantics.
- Custom-rule merge order: built-in, packs, custom rules, overrides, disables.
- Cleanup eligibility and revalidation safety requirements.
- Offline operation and absence of telemetry.
- Supported schema-v1 and schema-v2 rule documents.

### Additive-change policy

- New flags are opt-in and cannot change output unless selected.
- New configuration keys receive defaults matching v2.0 behavior.
- New pack subcommands do not alter bare `owly packs` behavior.
- New JSON is allowed only for new modes and begins with its own versioned
  schema; existing response objects are not silently extended.
- Public Swift APIs are additive, documented, and symbol-graph reviewed.
- Existing bundled rule identifiers are never renamed or reused.

### Expected classification changes

Adding knowledge can cause a path previously reported as Unknown to become
recognized. This is an intended data improvement, but it must be managed like a
compatibility-sensitive change:

- Never weaken a protected classification without explicit safety review.
- Record new and changed classifications in the changelog.
- Test interactions with user overrides and disables.
- Preserve deterministic ordering when new applications or rules appear.
- Treat a Safe classification as a higher-risk change than Review or Keep.

### Rollback and migration

- A user with no new configuration or packs requires no migration.
- Removing a locally installed pack restores the prior registry on the next
  process start.
- Invalid new configuration must produce diagnostics and must not be partially
  applied.
- Pack installation failures must leave the prior installed set intact.

## 9. Milestone Breakdown

### Milestone 0: Contract freeze and baselines

Scope:

- Record v2.0 command, schema, symbol-graph, registry, and benchmark baselines.
- Approve v2.1 non-goals and success metrics.
- Identify supported macOS and architecture test coverage.

Exit criteria:

- Baseline fixtures and performance results are reproducible.
- Compatibility-sensitive files are explicitly listed.
- No unresolved design question blocks the next milestone.

Estimated size: Small.

### Milestone 1: Rule fixture harness

Scope:

- Specify the fixture schema.
- Reuse production validation and resolution components.
- Add terminal and JSON diagnostics.
- Publish a reference fixture suite.

Exit criteria:

- Positive, negative, precedence, metadata, and explanation assertions work
  offline.
- The complete bundled registry passes the harness.
- Existing validation output is unchanged without the new flag.

Estimated size: Medium.

### Milestone 2: Developer ecosystem rules

Scope:

- Flutter/Dart, Go, Ruby, CocoaPods/Carthage, and selected game-engine developer
  storage.
- Documentation, evidence, negative fixtures, and benchmark updates.

Exit criteria:

- All acceptance criteria for new rules pass.
- Project directories, source code, credentials, and installed toolchains are
  protected.
- Registry performance remains within budget.

Estimated size: Large, primarily research and validation.

### Milestone 3: Creator and productivity rules

Scope:

- Evidence-supported creative, media, communication, and productivity rules.
- Cloud-client caches only when safe boundaries can be proven.

Exit criteria:

- User media, projects, authentication, messages, and synced files are not Safe.
- Ambiguous candidates remain Review or Unknown.
- Each application family has documented ownership and recreation behavior.

Estimated size: Large, with a go/no-go gate per application family.

### Milestone 4: Deterministic scan scope

Scope:

- Immutable scope configuration.
- CLI and configuration precedence.
- Exclusions, maximum depth, and hidden-entry controls.
- Cross-command integration and diagnostics.

Exit criteria:

- Defaults are identical to v2.0.
- Scope behavior is consistent across analysis commands.
- Performance and analytics remain single-pass.

Estimated size: Medium.

### Milestone 5: Offline pack lifecycle

Scope:

- Inspect, dry-run install, install, dry-run remove, and remove for local pack
  directories.
- Atomic storage, validation reuse, and security hardening.

Exit criteria:

- Operations are deterministic, offline, path-safe, and recoverable.
- Invalid packs never corrupt or partially replace the installed registry.
- Existing pack discovery and listing contracts remain valid.

Estimated size: Medium to Large.

### Milestone 6: CLI and contributor refinements

Scope:

- Rule filters, configuration origins, improved diagnostics, shell completions,
  man pages, and fast verification workflow.

Exit criteria:

- New surfaces share existing presentation and error abstractions.
- Generated developer assets cannot drift from registered CLI help.
- Release archives contain verified completions and man pages.

Estimated size: Medium.

### Milestone 7: Evidence-based performance work

Scope:

- Re-run all benchmarks with the final registry.
- Implement only justified, behavior-preserving optimizations.
- Add stable regression thresholds where runner variance permits.

Exit criteria:

- Output equivalence tests pass.
- Any optimization includes before/after results and complexity analysis.
- Unjustified optimization proposals are explicitly deferred.

Estimated size: Small to Medium, depending on findings.

### Milestone 8: Documentation and release hardening

Scope:

- Migration, application catalog, pack workflow, scope, compatibility, privacy,
  performance, changelog, release notes, and installation verification.
- Complete public release validation.

Exit criteria:

- Clean-clone build, test, lint, format, links, resource validation,
  benchmarks, packaging, and Homebrew checks pass.
- No TODO, FIXME, placeholder, draft, or generated-file leakage remains.
- v2.1.0 artifacts are reproducible and internally consistent.

Estimated size: Medium.

## 10. Estimated Implementation Order

The milestones should be implemented in the following dependency-aware order:

| Order | Milestone | Depends on | Rationale |
| ---: | --- | --- | --- |
| 1 | Contract freeze and baselines | v2.0.0 | Prevents accidental compatibility drift |
| 2 | Rule fixture harness | Baselines | Establishes safety gates before adding knowledge |
| 3 | Developer ecosystem rules | Fixture harness | Highest-confidence coverage expansion |
| 4 | Creator and productivity rules | Fixture harness | Adds value with per-family research gates |
| 5 | Deterministic scan scope | Contract baseline | Independent user-value stream with unchanged defaults |
| 6 | Offline pack lifecycle | Validator and fixture harness | Makes curated extensions safer to distribute |
| 7 | CLI and contributor refinements | Finalized new surfaces | Avoids documenting or packaging unstable interfaces |
| 8 | Performance work | Final registry and features | Optimizes measured final behavior, not projections |
| 9 | Documentation and release hardening | All implementation milestones | Produces accurate final artifacts and validation |

Milestones 3 and 4 may be developed in parallel only if rule identifiers,
application ownership, and shared paths are reviewed centrally. Milestone 5 is
architecturally independent, but it should not ship before the baseline and
compatibility tests exist.

No milestone should be considered complete merely because code exists. Its
tests, performance evidence, documentation, and compatibility review are part
of the same deliverable.

## 11. Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| A new rule marks user data Safe | Medium | Critical | Conservative defaults, evidence review, mandatory negative and protected-data fixtures |
| Broad paths capture neighboring applications | Medium | High | Boundary tests, exact/prefix discipline, precedence fixtures, no heuristics |
| Larger registry slows resolution | Medium | Medium | Baseline first, full-size benchmarks, indexed dispatch only when proven equivalent |
| New scope settings alter default results | Low | High | Defaults fixed to v2.0, opt-in flags, cross-command snapshot tests |
| Exclusions hide permission or coverage issues | Medium | Medium | Distinguish excluded from skipped, verbose effective-scope diagnostics |
| Local pack install permits path traversal | Low | Critical | Directory-only initial scope, reject symlinks and escapes, staged atomic install |
| Pack mutation leaves partial state | Low | High | Validate before mutation, atomic rename, collision checks, rollback tests |
| Rule fixtures diverge from production semantics | Low | High | Reuse production parser, compiler, matcher, and resolver; no parallel engine |
| Knowledge changes surprise scripts | Medium | Medium | Schemas and ordering fixed, changelog classification changes, regression fixtures |
| Diagnostic output leaks private paths | Low | High | Local-only operation, concise defaults, explicit verbose output, synthetic docs |
| Configuration additions create ambiguity | Medium | Medium | Existing precedence, immutable effective config, origin display, strict validation |
| Benchmark thresholds are noisy | Medium | Medium | Pinned runner, warm-up, medians, dispersion, threshold only after variance study |
| Older macOS or Intel regressions escape CI | Medium | High | Supported-platform matrix, release artifact smoke tests, Homebrew verification |
| v2.1 scope expands beyond a minor release | Medium | High | Enforce non-goals, per-family go/no-go gates, defer TUI, history, and remote registry |

### Highest-risk review gates

The following require explicit architecture and safety approval before merging:

1. Any new Safe-to-Clean rule.
2. Any rule matching a cloud-sync, media-library, VM, model, project, or
   authentication location.
3. Any change to rule precedence or an existing bundled rule identifier.
4. Any pack operation that mutates installed state.
5. Any scan-scope default change.
6. Any public schema, exit-code, or API change.

## 12. Nice-to-Have Ideas for v2.2 and Later

These ideas are intentionally not commitments for v2.1.

### Historical comparison

- Explicitly saved, versioned analysis snapshots.
- Deterministic `owly diff` reports for storage growth and recovery changes.
- User-controlled retention with no daemon or automatic upload.

### Interactive terminal experience

- An opt-in review TUI over immutable analysis and cleanup plans.
- Keyboard-accessible drill-down by application, category, risk, and
  recommendation.
- Non-interactive commands retained as the canonical automation interface.

### SwiftUI companion

- A read-only macOS application consuming the same StorageEngine façade and
  immutable models.
- No hidden background scans or independent classification logic.

### APFS-aware accounting

- Research allocated versus logical size, clones, sparse files, compression,
  and hard links.
- Introduce only with clearly versioned models and explanations of estimation
  limits.

### External volumes and network storage

- Explicit volume boundaries and removable-drive policies.
- Conservative NAS and network-filesystem behavior.
- No automatic traversal across mounts.

### Remote rule-pack distribution

- An opt-in catalog with signed manifests, checksums, provenance, pinning, and
  offline caches.
- No automatic installation or update.
- A documented trust and revocation model before network support ships.

### Data-only plugin ecosystem

- Versioned extension points for renderers, rule metadata, or report sections.
- Executable plugins remain out of scope until sandboxing and trust can be
  guaranteed.

### Ecosystem integrations

- Finder, Quick Look, Spotlight, Raycast, and editor integrations built on
  stable CLI or report contracts.
- Support bundles with explicit redaction and user review.

### Further knowledge packs

- Gaming launchers and libraries.
- Audio production tools.
- Design and CAD applications.
- Mobile development beyond Apple platforms.
- Database servers and local development environments.

Each future pack remains subject to the same rule: Unknown is better than an
unsafe classification.

## Prioritized Implementation Plan

1. **Freeze compatibility contracts and capture v2.0 baselines.** Treat JSON
   snapshots, rule IDs, precedence, exit codes, public symbols, and default scan
   behavior as release gates.
2. **Build the production-backed rule fixture harness.** This is the prerequisite
   for safely expanding the knowledge base and improving third-party pack
   quality.
3. **Ship the developer ecosystem rule wave.** It has the strongest fit with
   Owly's target audience and the clearest stable storage locations.
4. **Add creator and productivity rules conservatively.** Approve each
   application family independently; defer cloud or media paths when boundaries
   are uncertain.
5. **Expose deterministic scan scope.** Add opt-in exclusions and depth controls
   through shared configuration while preserving v2.0 defaults.
6. **Complete the local, offline pack lifecycle.** Provide inspect, dry-run,
   atomic install, and remove operations only after validation and path-safety
   tests are in place.
7. **Finish contributor and CLI refinements.** Add rule filters, configuration
   origins, completions, man pages, and fast offline verification.
8. **Optimize only from final benchmark evidence.** Preserve output and
   semantics; defer speculative concurrency or caching.
9. **Close with documentation, compatibility, packaging, and release QA.** A
   clean clone must pass the entire deterministic release pipeline before
   v2.1.0 is tagged.
