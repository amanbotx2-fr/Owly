# Owly Architecture

Owly version: 2.0.0

---

# Overview

Owly is an open-source, developer-first macOS Storage Intelligence CLI.

Its goal is not only to scan disk usage, but to explain storage, diagnose problems, and safely recover space using a layered architecture.

The project is intentionally designed so that the core engine can power multiple frontends in the future, including:

- Command Line Interface (CLI)
- Native SwiftUI macOS application
- Future automation or scripting integrations

The CLI is only one consumer of the core engine.

---

# Design Principles

Owly follows these principles:

- Native Swift implementation
- Dependency-free storage engine
- Layered architecture
- Immutable value models
- Test-first development
- Small, independently testable components
- No business logic inside data models
- No shell commands or external processes
- Safe-by-default behavior

---

# High-Level Architecture

```
                +----------------------+
                |      StorageCLI      |
                +----------+-----------+
                           |
                           v
                +----------------------+
                |     StorageCore      |
                +----------+-----------+
                           |
        +------------------+------------------+
        |                  |                  |
        v                  v                  v
    Models            Scanner           Tree Engine
                                              |
                                              v
                                        Rule Engine
                                              |
                                              v
                                     Intelligence Engine
                                              |
                                              v
                                       Cleanup Engine
```

Every layer has a single responsibility.

No layer may depend on a higher layer.

---

# Subsystem Diagrams

These diagrams show ownership and data flow. Arrows represent dependency or immutable-value flow,
not inheritance. Filesystem boundaries are called out explicitly.

## Scanner flow diagram

```text
Scan request
    |
    v
+--------------------------+
| FileSystemScanner        |
| coordination only        |
+------------+-------------+
             |
             v
+--------------------------+       cancellation
| FileEnumerator           | <----------------------+
| FileManager + URL        |                        |
+------------+-------------+                        |
             | metadata                             |
             +--------------------+                 |
             |                    |                 |
             v                    v                 |
+--------------------+  +--------------------+      |
| ScanNode hierarchy |  | ScannerProgress    | -----+
| discovered nodes   |  | immutable updates  |
+---------+----------+  +--------------------+
          |
          v
+--------------------------+
| FolderAggregator         |
| existing child sizes only|
+------------+-------------+
             |
             v
ScanResult
  - immutable root tree
  - deterministic summary
  - skipped-descendant diagnostics

Root access failure --------> fatal ScannerError
Descendant access failure --> ordered ScannerDiagnostic; siblings continue
```

The scanner is the only analysis layer that discovers filesystem contents. It uses native Swift,
`FileManager`, and `URL`; it never invokes a shell command or subprocess.

## StorageEngine

```text
Frontend request: analyze(path:)
             |
             v
+-------------------------------+
| StorageEngine facade          |
| owns orchestration and errors |
+---------------+---------------+
                |
                v
          Scanner.scan
                |
                v
      immutable ScanNode tree
                |
                v
           Tree indexes
                |
                v
    compiled RuleResolver matches
                |
                v
       RuleConflictResolver
                |
                v
       IntelligenceEngine
                |
                v
+-------------------------------+
| immutable StorageAnalysis     |
| ScanResult + intelligence     |
+---------------+---------------+
                |
       +--------+---------+------------------+
       |                  |                  |
       v                  v                  v
  CLI commands       Attribution       Reports/analytics
```

Frontends call the facade rather than coordinating Scanner, Tree, Rules, or Intelligence. The
facade preserves typed errors and returns one completed immutable value.

## Rule loading

```text
Bundled JSON resources
        |
        v
RuleDiscovery -- stable recursive path order
        |
        v
JSON decode into RuleFile
        |
        v
RuleValidator
  - schema and required fields
  - metadata and enum values
  - path syntax
  - identifier/pattern uniqueness
        |
        v
validated PathPattern values
        |
        v
RuleCompiler -- no reparsing
        |
        v
RuleRegistry
  - rules in stable order
  - compiled rules
  - identifier/application/author/category/pattern indexes
        |
        v
cached resolver input
```

The full field contract is documented in [Rule Schema](RULE_SCHEMA.md); author judgment and review
are documented in [Rule Authoring](RULE_AUTHORING.md).

## Rule Packs

```text
~/.local/share/owly/packs/
        |
        v
PackDiscovery -- literal directory order
        |
        +--> pack-a/manifest.json
        |          |
        |          v
        |    PackValidator + compatibility
        |          |
        |          v
        |    pack-a/rules/* -- literal file order
        |          |
        |          v
        |    shared Custom Rule parser/validator/merger
        |          |
        |          v
        |    atomic compatible pack rules
        |
        +--> pack-b/... -- isolated result
        |
        v
Built-ins + compatible packs in stable order
        |
        v
Custom Rule layer
```

An error rejects one entire pack but does not stop independent packs. Packs may add or inherit;
user overrides and disables remain outside distributed packs. See
[Rule Pack Author Guide](RULE_PACKS.md).

## Custom Rules

```text
~/.config/owly/rules/
        |
        v
CustomRuleDiscovery -- direct JSON/YAML files, literal order
        |
        v
parse each file once
        |
        +--> invalid document ----> ordered diagnostic
        |
        +--> add -----------------+
        +--> inherit -------------+--> CustomRuleMerger
        +--> override ------------+      |
        +--> disable -------------+      v
                                      final active rules
                                             |
                                             v
                                      immutable registry
```

The merge base contains built-ins and compatible pack rules. Invalid files are isolated. No rule
file is read during scanning or matching. See [Custom Rules](CUSTOM_RULES.md).

## Configuration

```text
built-in defaults -----------------------------+
                                                |
~/.config/owly/config.yaml -- one optional read +
                                                |
OWLY_* environment -----------------------------+
                                                v
                                    ConfigurationValidator
                                                |
                                                v
                                  immutable ConfigurationState
                                                |
                                                v
                                       CLIContext startup
                                                |
command flags ----------------------------------+
                                                |
                                                v
                                  command-specific CLIConfiguration

Precedence: flags > environment > file > defaults
```

Mutation commands write canonical YAML for the next process; they do not mutate the current
snapshot. StorageCore has no dependency on persistent configuration. See
[Persistent Configuration](CONFIGURATION.md).

## Analytics

```text
completed StorageAnalysis
        |
        v
single deterministic node pass
        |
        +--> recognized/unknown node counts
        +--> application totals
        +--> rule frequencies
        +--> recommendation bytes
        +--> registry source counts
        |
        v
immutable StorageAnalytics
        |
        v
terminal AnalyticsFormatter

No filesystem access
No rule matching
No JSON schema change
```

Folder aggregate sizes are converted to nonoverlapping exclusive bytes before totals are summed.
Normal JSON output bypasses this terminal-only projection.

## Attribution

```text
completed StorageAnalysis
        |
        +--> ScanNode identifier index
        |
        +--> authoritative IntelligenceAnalysis values
        |
        v
StorageAttributionEngine -- one iterative tree pass
        |
        +--> application identity from rule metadata only
        +--> category byte buckets
        +--> Safe / Review / Keep / Unknown bytes
        +--> matched rule and node counts
        +--> per-application coverage
        |
        v
ApplicationAttributionReport
        |
        +--> applications command
        +--> scan highlights
        +--> HTML report projection
```

Attribution does not infer application ownership for unmatched storage and does not reevaluate a
rule.

## Explainability

```text
completed intelligence + selected RuleResolution metadata
        |
        v
ExplanationBuilder
        |
        +--> application / owner
        +--> matched rule and provenance
        +--> recommendation / risk / confidence
        +--> reason / purpose / cleanup impact
        +--> existing recoverable-byte estimate
        |
        v
immutable RecommendationExplanation
        |
        +--> explain command terminal output
        +--> verbose scan output
        +--> application detail
        +--> HTML report detail
```

Every sentence comes from existing rule metadata or a fixed formatter. There is no AI, path
inference, rescan, or external data source.

## HTML Reports

```text
completed StorageAnalysis
        |
        +--> ReportBuilder ------------> ReportDocument
        +--> StorageAnalyticsBuilder --> StorageAnalytics
        +--> AttributionEngine --------> ApplicationAttributionReport
        +--> ExplanationBuilder -------> explanations
        +--> scanner diagnostics ------> warnings
        +--> cached runtime report ----> rule provenance counts
        |
        v
HTMLReportBuilder
        |
        v
immutable HTMLReportDocument
        |
        v
HTMLReportRenderer -- single render pass
        |
        +--> semantic HTML
        +--> embedded CSS and themes
        +--> accessible inline SVG charts
        +--> framework-free local search
        +--> print stylesheet
        |
        v
one self-contained UTF-8 file
```

Rendering performs no scan, rule evaluation, intelligence generation, network request, or cleanup.
The complete artifact contract is documented in [HTML Report](HTML_REPORT.md).

---

# Layer Responsibilities

## Models

Purpose:

Shared immutable domain objects.

Responsibilities:

- Represent Owly's data
- Codable
- Equatable
- Hashable
- Sendable

Must NOT:

- Scan files
- Explain storage
- Match rules
- Delete files

---

## Scanner

Purpose:

Discover the filesystem.

Responsibilities:

- Recursive traversal
- Metadata collection
- Folder aggregation
- Progress reporting
- Cancellation
- Error handling
- Deterministic permission diagnostics for skipped descendants

Must NOT:

- Explain folders
- Detect applications
- Recommend cleanup
- Perform deletion

Scanner output is the raw filesystem tree. A permission failure on the requested
root remains fatal. A permission failure below that root is recorded as an
immutable `ScannerDiagnostic`; the inaccessible node is omitted and traversal of
readable siblings continues. Diagnostics retain the failing Foundation API,
Cocoa error code, POSIX error code, path, and deterministic reason. The CLI
projects those diagnostics into terminal warnings without changing versioned JSON
schemas.

---

## Tree Engine

Purpose:

Provide navigation and querying over the discovered tree.

Responsibilities:

- Parent lookup
- Child lookup
- Sorting
- Searching
- Traversal
- Path indexing

The Tree Engine does NOT scan the filesystem.

It operates only on ScanNode objects produced by the Scanner.

---

## Rule Engine

Purpose:

Identify known applications and storage patterns.

Responsibilities:

- Load rule definitions
- Discover nested rule resources deterministically
- Validate rule files
- Adapt schema version one and require complete schema version two metadata
- Compile patterns once into an immutable indexed registry
- Discover and merge user-defined startup overlays
- Discover and validate installed, versioned Rule Packs
- Match filesystem paths
- Assign categories
- Calculate confidence

The Rule Engine does not access the filesystem directly.

Rule-resource access is isolated to `RuleDiscovery` and `RuleLoader`. Discovery recursively returns
regular JSON resources in stable standardized-path order. `RuleValidator` enforces field,
metadata, pattern, and collection-wide uniqueness constraints before `RuleRegistry` publishes
identifier, application, author, category, and path-pattern indexes. Registry loading reuses the
patterns parsed during validation, so repeated lookups and resolution do not reparse raw rule
strings.

`CustomRuleLoader` is a startup-only adapter over the same registry. It discovers direct `.json`,
`.yaml`, and `.yml` children of `~/.config/owly/rules/` in literal alphabetical order, parses each
file once, validates each operation independently, and merges valid additions and overrides before
applying disables. `CustomRuleMerger` preserves built-in order, appends custom additions in file
order, and publishes the same immutable `RuleRegistry` already consumed by resolution. Invalid
documents remain ordered `CustomRuleDiagnostic` values and cannot prevent unrelated valid files
from loading.

`CustomRuleCollectionValidator` exposes that same pre-compilation pipeline to authoring tools. It
accepts a single file or direct directory children, reads each custom document once, loads bundled
rules only as immutable merge parents, and returns deterministic file metadata plus severity-typed
diagnostics. It deliberately stops before `RuleRegistry` compilation. The `validate-rules` CLI is a
presentation adapter over this report and does not initialize `StorageEngine`.

`PackDiscovery`, `PackValidator`, `PackCompatibility`, and `PackLoader` form a startup-only layer
over the custom-rule parser, validator, and merger. Pack directories are visited in literal name
order, manifests are decoded once, and direct rule files are parsed once in literal filename
order. A pack is atomic: an error rejects that pack's entire rule collection while compatible
siblings continue. Unknown manifest fields are warnings. Compatible pack rules are inserted after
built-ins and before user custom operations; user overrides and disables can therefore target
pack rules without a new matching or precedence engine.

Rule provenance is immutable metadata: `built-in`, `rule-pack`, `custom`, or `custom-override`. A
pack rule also retains its stable manifest identifier. Provenance flows through
existing compiled rules and resolutions so terminal explainability can name the source without a
new match or filesystem lookup. Existing JSON projections omit this optional provenance and retain
their version-one schemas.

Schema version one remains supported through deterministic metadata defaults. Schema version two
requires explicit display name, rule version, author, macOS compatibility, description, and
priority metadata. Priority is indexed for future rule-pack policies and does not alter the stable
version-one precedence algorithm.

The bundled browser knowledge pack applies the existing precedence model conservatively. Stable
cache, GPU-cache, and crash-data locations are safe; session and download locations require review;
authentication and profile roots are protected. A protected root remains the fallback for dynamic
profile names, while a more-specific stable subpath can win without wildcard matching.

The bundled Apple Development knowledge pack uses the same model. The Xcode developer-data root is
a protected fallback, while deeper DerivedData and documentation-cache patterns can resolve as
safe and Archives or DeviceSupport resolve as review-only. CoreSimulator devices, runtimes,
caches, and logs remain review-only because path metadata cannot establish whether a device or
runtime is active. Provisioning profiles and keychains always resolve to Keep. Arbitrary source,
project, and workspace paths remain unknown instead of introducing suffix or wildcard behavior;
unknown nodes cannot enter cleanup planning.

The bundled third-party Developer Tools pack also relies on protected fallbacks and component
depth. Narrow VS Code, Cursor, and Windsurf cache or log roots can resolve as safe while their
settings, profiles, backups, extensions, authentication state, and configuration roots remain
Keep. Android SDKs and virtual devices remain review-only; Gradle caches and daemon logs are
narrower safe children of a protected Gradle user home.

JetBrains product directories contain version suffixes, and their system directories co-locate
reproducible caches with recoverable Local History. Rather than add wildcard matching or misclassify
Local History, the stable JetBrains system root is review-only, its logs root is safe, and its
configuration root is Keep. This one stable family policy covers IntelliJ IDEA, PyCharm, WebStorm,
CLion, GoLand, PhpStorm, Rider, RubyMine, DataGrip, and Fleet. Eclipse workspaces and all project
roots are user-selected, so arbitrary `.metadata`, `.idea`, `.vscode`, `.windsurf`, source, and
workspace paths remain unknown.

The bundled Package Managers pack follows the same conservative model without adding a new engine
branch. Dedicated caches for Homebrew, npm, pnpm, Yarn, Bun, pip, uv, Poetry, Cargo, and Gradle are
safe. Conda package caches, Cargo's registry index, and Maven's mixed local repository require
review because they can be shared, important to offline workflows, or contain locally produced
artifacts. Configuration, credentials, installed toolchains, global packages, Poetry virtual
environments, Homebrew Cellar and Caskroom data, and broad package-manager-owned roots resolve to
Keep. More-specific children retain precedence over protected or safe fallbacks.

Package-manager rules never search for project-local names. Arbitrary `node_modules`, `vendor`,
`Pods`, `.build`, `target`, `dist`, `build`, `.venv`, project `.yarn`, and project `.cargo`
directories remain unknown. Adding this pack therefore changes only the registry's immutable
resource data and indexes: it adds no filesystem traversal, pattern kind, reparsing, or precedence
semantics.

The v2.1 Developer Ecosystem expansion is another additive immutable registry input. It covers
stable global roots for Flutter and Dart, Go, Ruby, Bundler, RubyGems, CocoaPods, Carthage, Unity,
Unreal Engine, and Godot. Homogeneous caches are Safe, mixed repositories and downloaded assets
are Review, and configuration, credentials, toolchains, licensing, and durable user data are
Keep. Protected fallbacks and narrower children use the same frozen precedence implementation.
Project-local dependency, source, asset, workspace, and user-selected SDK paths remain unknown.
The checked-in fixture target compiles the bundled registry once and sends synthetic paths through
the production resolver, recommendation engine, and explainability projection without a scan or
parallel policy implementation. See
[Developer Ecosystem Expansion](v2.1/DEVELOPER_ECOSYSTEMS.md).

The bundled Containers & Virtualization pack applies the same immutable-data model to Docker
Desktop, Docker Engine, Podman, Colima, Lima, Rancher Desktop, OrbStack, Multipass, UTM, VMware
Fusion, and Parallels Desktop. Dedicated vendor cache and log roots are safe, but combined
container stores, persistent volumes, VM images, and virtual disks require review. Configuration,
credentials, application preferences, licensing, and hypervisor settings resolve to Keep.

Container engines often place build cache beside irreplaceable volume data inside one virtual
disk. The rules do not attempt to infer internal runtime state or split such a disk lexically.
Instead, a protected application root acts as a Keep fallback, a documented persistent-data child
overrides it as Review, and only a separately documented cache or log child can resolve as Safe.
User-selected VM files outside documented managed roots remain unknown. The pack adds no filename
heuristics, wildcard pattern, filesystem traversal, engine branch, or precedence change.

The bundled AI & Machine Learning pack is another immutable registry input. It covers documented
storage for Ollama, LM Studio, ComfyUI Desktop, AUTOMATIC1111, InvokeAI, Hugging Face Hub,
Transformers, PyTorch Hub, TensorFlow Hub, Whisper, and Open WebUI. Dedicated application caches
and logs may resolve to Safe; downloaded models, checkpoints, LoRAs, embeddings, and modules
resolve to Review; configuration, credentials, preferences, extensions, databases, and persistent
Open WebUI data resolve to Keep.

AI tools frequently allow user-selected model, project, and output roots. Those locations remain
unknown. The modern Hugging Face Hub cache also combines model, dataset, and Space repositories
beneath one prefix. Because the version-one path language supports only exact and directory-prefix
patterns, the registry deliberately does not classify that mixed root. Dedicated Xet cache and
authentication paths can still be recognized without guessing. This preserves the invariant that
datasets, notebooks, training output, experiments, custom repositories, and arbitrary model
folders cannot become cleanup candidates through lexical inference.

Rules remain lexical and environment-independent. During bundled resolution, `StorageEngine` may
derive a second `~/` candidate for a node inside the current user's home directory. This alias is
used only for matching; `ScanNode`, `Tree`, `RuleMatch`, and public analysis paths retain their
original absolute values.

---

## Intelligence Engine

Purpose:

Convert raw filesystem information into meaningful insights.

Responsibilities:

- Explain storage
- Detect problems
- Generate recommendations
- Estimate recoverable space
- Produce diagnostics

The Intelligence Engine combines:

- Immutable Tree nodes
- Final RuleResolution values

The Intelligence Engine does not scan files, match rules, apply precedence, execute cleanup, or
invent knowledge. Ownership, explanations, confidence, risk, and safety come from resolved rule
metadata. Recoverable space uses only indexed logical node size and deterministic rule declarations.

---

## Cleanup Planning and Execution

Purpose:

Project existing storage intelligence into a conservative cleanup plan and execute it only after
explicit authorization and revalidation.

Responsibilities:

- Select only existing safe-to-clean intelligence
- Produce deterministic, nonoverlapping dry-run plans
- Re-run `StorageEngine.analyze(path:progress:)` before apply
- Verify existence and renewed eligibility per planned item
- Isolate deletion failures and continue remaining safe items
- Return versioned terminal and JSON results

Cleanup planning is a command policy inside StorageCLI and consumes only immutable
`StorageAnalysis`. It does not scan, match rules, calculate risk, or generate intelligence. Native
filesystem mutation is isolated behind a minimal injected boundary that is reached only by
`--apply`.

Cleanup is always explicit and user-controlled. Owly never deletes files automatically.

---

## StorageCLI

Purpose:

Provide the command-line interface.

Responsibilities:

- Parse commands
- Validate arguments
- Invoke StorageCore
- Format output
- Display errors

StorageCLI must never contain storage discovery, classification, or intelligence business logic.
It may own command-specific selection and presentation policies defined by the CLI contract.

The CLI receives an immutable `CLIContext` containing presentation configuration, an
`OutputWriter`, and a `StorageEngine`. Commands never construct scanners, tree indexes, rule
components, or intelligence components.

### Persistent configuration

Persistent configuration belongs exclusively to `StorageCLI`. `ConfigurationLoader` performs one
optional read of `~/.config/owly/config.yaml`, delegates YAML scalar parsing to the existing
dependency-free custom-rule parser, validates the flattened keys, applies supported environment
overrides, and publishes one immutable `ConfigurationState`. `CLIContext` retains that snapshot;
commands never reread the file and `StorageCore` has no configuration dependency.

Resolution is `CLI flags → environment → file → built-in defaults`. `ConfigurationStore` writes
canonical YAML atomically for `config set` and `config unset`; `config reset` explicitly removes
the file. Mutations do not alter the current context, so every command observes one consistent
process-lifetime snapshot. Unknown keys remain ordered warnings while syntax, duplicate, type,
enum, and range failures are ordered errors. See `docs/CONFIGURATION.md` for the public contract.

---

## StorageEngine Façade

Purpose:

Provide frontends with one high-level StorageCore entrypoint.

Responsibilities:

- Coordinate Scanner → Tree → Rule Engine → Intelligence Engine
- Preserve typed errors at layer boundaries
- Return combined immutable scan and intelligence results
- Accept injected scanner dependencies for isolated testing

The façade does not implement presentation, command behavior, cleanup, reporting, or new scanning
logic. Frontends should not coordinate its underlying components directly.

Bundled rule orchestration prepares the immutable `RuleRegistry` once when `StorageEngine` is
initialized. Built-ins load first, compatible installed packs load next, custom additions and
overrides merge after them, and disables apply last. The resulting precompiled rules are reused by
every analysis performed by that engine.
Supplied in-memory rules retain the existing validate-and-compile path. No rule is reparsed and no
custom directory is accessed during node matching.

CLI contexts retain `StorageEngine` behind a synchronized lazy provider. Analysis commands resolve
the same cached façade on first use; rule validation never resolves it. This keeps validation
startup isolated from scanning and runtime-registry compilation without changing command-facing
engine APIs.

---

## Scan Command

Purpose:

Run the first complete CLI workflow without bypassing the StorageEngine façade.

Responsibilities:

- Resolve an optional path relative to an injected current working directory
- Measure total command analysis duration
- Forward scanner progress from `StorageEngine.analyze(path:progress:)`
- Build one immutable summary for terminal and JSON presentation
- Map typed engine failures to deterministic CLI exit codes

The command does not construct or call Scanner, Tree, Rule Engine, or Intelligence Engine
components. Terminal progress is serialized by a thread-safe transient writer, disabled for JSON
and quiet output, and cleared before final output or an error is returned.

The versioned JSON contract is documented in `docs/SCAN_OUTPUT_SCHEMA.md`.

---

## Rule Analytics

Purpose:

Explain what the completed scan recognized without changing analysis behavior.

Responsibilities:

- Consume only the immutable `StorageAnalysis` returned by `StorageEngine`
- Count direct authoritative node resolutions and unknown nodes
- Read application names and rule identifiers only from matched rule metadata
- Aggregate nonoverlapping logical bytes by recommendation and application
- Select deterministic top-ten application and rule-frequency summaries
- Report built-in, custom, override, and disabled rule-source totals when custom activity exists
- Render analytics only after normal and verbose terminal scan output

`StorageAnalyticsBuilder` creates an index over existing `IntelligenceAnalysis` values and visits
each represented `ScanNode` once in stable depth-first order. It performs no filesystem access,
path rescan, rule matching, precedence evaluation, or intelligence generation. Coverage is:

```
recognizedNodes / (recognizedNodes + unknownNodes)
```

The zero-node denominator maps to zero. Recognized applications retain first-recognition order.
Top applications order by logical bytes descending and then application name. Rule frequencies
order by match count descending and then identifier. Bounded top-ten selection keeps final
ranking work linear in the number of unique applications and rules.

Folder metadata contains aggregate descendant size, so summing every resolved node would count
the same bytes more than once. Analytics instead assigns each node its exclusive logical size:
files contribute their logical size, while a folder contributes its aggregate size minus the
aggregate sizes of its immediate children. Manual verification maps to Review, system-managed
storage maps to Keep, and unresolved storage remains Unknown. No unknown node is assigned
application ownership.

The layer lives in StorageCLI because it is a terminal presentation projection. Quiet output and
the existing version-one JSON payload bypass analytics, preserving command and schema
compatibility.

---

## Storage Attribution Engine

Purpose:

Provide immutable per-application storage breakdowns from a completed analysis without changing
discovery, matching, precedence, intelligence, or existing analytics.

Responsibilities:

- Consume `ScanResult` and its already-generated `IntelligenceResult`
- Attribute application identity only from authoritative matched-rule metadata
- Assign nonoverlapping logical bytes to Safe, Review, Keep, Unknown, and typed categories
- Preserve unmatched descendants beneath an explicitly matched application as unknown coverage
- Keep storage outside a matched application hierarchy globally unattributed
- Return applications ordered by total bytes and categories ordered by category bytes
- Expose distinct alphabetical rule identifiers and deterministic node coverage

`StorageAttributionEngine` lives in `StorageCore/Attribution` as a read-only projection suitable
for CLI and future frontends. It builds one node-identifier index and performs one iterative scan-
tree traversal. It never opens a path, rebuilds a tree, parses a rule, matches a pattern, resolves
precedence, or regenerates intelligence.

The `owly applications` command calls `StorageEngine.analyze(path:)` once and consumes only the
returned value. Application detail explanations reuse `ExplanationBuilder` and the existing
terminal explanation formatter. The new Applications JSON schema is isolated from every existing
command schema. Normal terminal scans append a separate attribution highlight after the unchanged
analytics document; quiet and JSON scan output remain unchanged.

---

## Explainability Engine

Purpose:

Turn existing deterministic intelligence into complete human-facing recommendation evidence.

Responsibilities:

- Consume only completed `StorageAnalysis` and `IntelligenceAnalysis` values
- Copy application, display name, rule identifier, description, purpose, cleanup impact,
  confidence, risk, recommendation, matched path, and recovery from existing immutable data
- Format recommendation outcomes as Safe to Clean, Review Before Cleaning, Keep, or No
  Recommendation
- Format rule-authored risk as Low, Medium, High, or Unknown
- Render complete requested-path explanations and verbose scan explanation lists
- Represent missing root intelligence explicitly without inferring ownership or cleanup guidance

`ExplanationBuilder` maps existing analyses once in their stored deterministic order.
`ExplanationFormatter`, `RecommendationFormatter`, `RiskFormatter`, and `ConfidenceFormatter`
contain presentation wording only. They do not inspect paths, derive application ownership,
perform filesystem access, evaluate rules, change precedence, or estimate new recovery values.

The layer lives in StorageCLI and exposes no new public API. Normal and quiet scan output remain
compact. Verbose terminal scans append rule-backed explanations for recognized nodes, while scan
and explain JSON payloads continue to use their unchanged version-one schemas.

---

## Doctor Command

Purpose:

Interpret one existing `StorageAnalysis` as an aggregate, deterministic storage-health report.

Responsibilities:

- Invoke `StorageEngine.analyze(path:progress:)` exactly once
- Summarize existing storage, risk, recommendation, confidence, and ownership values
- Apply the documented version-one health-score policy
- Produce concise terminal output and a versioned JSON payload
- Emit aggregate warnings without listing individual filesystem items

Doctor is a StorageCLI presentation layer. It does not instantiate Scanner, Tree, Rule Engine, or
Intelligence Engine components, and it does not introduce new filesystem or intelligence analysis.
It reuses the existing path, timing, progress, output, and typed error infrastructure.

The complete score policy and JSON contract are documented in
`docs/DOCTOR_OUTPUT_SCHEMA.md`.

---

## Explain Command

Purpose:

Present the existing classification for exactly one requested path without adding analysis.

Responsibilities:

- Invoke `StorageEngine.analyze(path:progress:)` exactly once
- Select only the requested scan root's existing `IntelligenceAnalysis`
- Build a complete explanation from rule-authored classification, reason, cleanup impact,
  confidence, risk, recommendation, and existing recovery
- Represent a root with no matching analysis explicitly as unknown
- Produce detailed terminal output and the existing versioned JSON payload

Explain is a StorageCLI presentation layer. It does not instantiate Scanner, Tree, Rule Engine, or
Intelligence Engine components. It never substitutes descendant intelligence for an unknown root,
and it does not reconstruct unavailable match metadata from raw rule patterns. Terminal output
uses the Explainability Engine; the existing JSON builder remains isolated and unchanged.

The complete JSON contract is documented in `docs/EXPLAIN_OUTPUT_SCHEMA.md`.

---

## Search Command

Purpose:

Filter one existing `StorageAnalysis` by path, name, application, and category without performing
independent discovery or classification.

Responsibilities:

- Invoke `StorageEngine.analyze(path:progress:)` exactly once for the current working directory
- Join existing intelligence to immutable scan nodes by stable identifier
- Apply case-insensitive query matching and optional metadata filters
- Rank exact-name, prefix, and substring matches deterministically
- Produce compact or verbose terminal output and a versioned JSON payload

Search is a StorageCLI presentation and query layer. It does not instantiate Scanner, Tree, Rule
Engine, or Intelligence Engine components. Its traversal reads only the `ScanNode` hierarchy
already returned by `StorageEngine`, and it does not access the filesystem independently.

The complete matching, ordering, filter, and JSON contract is documented in
`docs/SEARCH_OUTPUT_SCHEMA.md`.

---

## Clean Command

Purpose:

Create a deterministic cleanup plan from one existing `StorageAnalysis`, then optionally apply that
plan after a second analysis.

Responsibilities:

- Invoke `StorageEngine.analyze(path:progress:)` once for dry run and twice for apply
- Select only unambiguously safe, owned, non-system intelligence
- Avoid overlapping parent and descendant deletion entries
- Require `--apply` before accessing the mutation boundary
- Skip missing or newly disqualified items independently
- Report successful, skipped, and failed items without exposing raw filesystem errors

Clean does not instantiate Scanner, Tree, Rule Engine, or Intelligence Engine components. The
planner operates only on the returned immutable hierarchy and intelligence. Apply verifies each
planned item against refreshed intelligence and current existence, then attempts deletions in
stable plan order.

The complete planning, safety, execution, and JSON contract is documented in
`docs/CLEAN_OUTPUT_SCHEMA.md`.

---

## Reporting

Purpose:

Project one completed `StorageAnalysis` and optional `CleanupPlan` into portable, read-only
documents without repeating analysis.

Responsibilities:

- Invoke `StorageEngine.analyze(path:)` exactly once from `owly report`
- Build one immutable, renderer-independent `ReportDocument`
- Reuse the existing Doctor projection for storage, health, recommendation, risk, and confidence
  aggregates
- Copy optional cleanup totals without executing the plan
- Render GitHub-compatible Markdown, versioned JSON, RFC 4180 CSV, or standalone HTML
- Write UTF-8 content to standard output or an injected atomic file boundary

`ReportBuilder` is the only reporting component that creates summaries. Renderers consume the
completed document unchanged and never scan, query the tree, evaluate rules, generate
intelligence, plan cleanup, or execute cleanup. Per-node rows use only existing
`IntelligenceAnalysis` values and have stable full-path ordering.

HTML remains a StorageCLI presentation module. `HTMLReportBuilder` composes the existing
`ReportDocument`, rule analytics, application attribution, explainability, scanner diagnostics,
and cached rule-runtime report into an immutable renderer-specific document. `HTMLReportRenderer`
then emits one self-contained file with embedded CSS, framework-free search, and accessible inline
SVG. This composition performs no filesystem discovery, rule evaluation, intelligence generation,
or cleanup execution. The existing report JSON contract is unchanged.

Native opening is isolated behind the injected `ReportOpener` boundary and occurs only after a
successful write. The report builder and renderer remain deterministic and filesystem-independent.

The complete format, versioning, and ordering contracts are documented in
`docs/REPORT_OUTPUT_SCHEMA.md` and `docs/HTML_REPORT.md`.

---

## Performance Validation

Purpose:

Measure existing layers with deterministic synthetic workloads and detect regressions without
changing user-visible behavior.

Responsibilities:

- Exercise 10 through 100,000-node datasets with stable topology and metadata
- Measure scanner, tree, rules, intelligence, façade, commands, cleanup planning, and reporting
- Capture wall-clock time, logical throughput, stable checksums, and process peak memory
- Persist versioned `BenchmarkResult` and `PerformanceReport` values
- Compare equivalent baseline and current reports by target and dataset size

Performance validation is a dedicated test target. It introduces no command, StorageCore feature,
output-schema change, cleanup behavior, or parallel scanning change. Absolute timings are
informational; regression comparisons require the same environment and build configuration.

The complete methodology, initial baselines, and limitations are documented in
`docs/PERFORMANCE.md`.

---

## CLI Presentation

Purpose:

Provide one production-quality human interface over the completed command and engine layers.

Responsibilities:

- Convert typed CLI failures into actionable terminal explanations
- Apply semantic ANSI styling only when the selected stream supports it
- Generate complete, deterministic help for every registered command
- Share aligned terminal sections and status symbols across command formatters
- Display rate-limited, thread-safe transient scan progress
- Emit optional deterministic structured diagnostics outside JSON responses

Presentation remains entirely inside StorageCLI. It does not modify StorageCore, analysis
orchestration, command names, exit codes, report renderers, cleanup policy, or versioned JSON
schemas. The full UX contract is documented in `docs/CLI_UX.md`.

---

# Dependency Rules

Allowed

```
StorageCLI
    ↓
StorageEngine
    ↓
StorageCore components
    ↓
Models
```

Not Allowed

- Models → Scanner
- Scanner → CLI
- Rules → CLI
- Intelligence → CLI
- Cleanup → CLI

Business logic always belongs inside StorageCore.

---

# Data Flow

```
Filesystem

↓

Scanner

↓

ScanNode Tree

↓

Tree Engine

↓

Rule Engine

↓

Intelligence Engine

↓

StorageEngine Result

├────────────────┬────────────────┬────────────────
│                │                │
▼                ▼                ▼
Rule Analytics   Explainability   Cleanup Plan
│                │                │
▼                ▼                ▼
Terminal Scan    Explain Output   Report Document
Summary          │                │
│                │                │
└────────────────┴────────┬───────┘
                         ▼
                     CLI Output
```

Every stage receives structured input and produces structured output.

No stage bypasses another.

---

# Testing Philosophy

Every layer is tested independently.

Required:

- Unit tests
- Integration tests
- Regression tests
- Performance tests
- Manual validation

No phase is complete until all tests pass.

---

# Public API Philosophy

Public APIs should remain:

- Small
- Stable
- Predictable
- Documented

Implementation details should remain internal whenever possible.

---

# Performance Goals

Owly should remain responsive while scanning:

- Small developer projects
- Large home directories
- External drives
- SSDs larger than 1 TB

Performance improvements must never reduce correctness.

---

# Future Frontends

StorageCore is designed so additional interfaces can reuse the same engine.

Possible future frontends:

- SwiftUI Desktop App
- Menu Bar Utility
- LaunchAgent Background Monitor
- Automation Scripts
- REST Service (if required)

No frontend should duplicate business logic.

---

# Architecture Status

Completed

- ✅ Foundation
- ✅ Core Models
- ✅ Filesystem Scanner
- ✅ Tree Engine
- ✅ Rule Engine
- ✅ Intelligence Engine
- ✅ Explainability Engine
- ✅ CLI Framework
- ✅ Scan Command
- ✅ Doctor Command
- ✅ Explain Command
- ✅ Search Command
- ✅ Clean Command
- ✅ Reporting
- ✅ Performance Validation
- ✅ CLI Polish
- ✅ Release Engineering

---

# Related Documentation

- [Documentation Index](README.md)
- [Rule Authoring Guide](RULE_AUTHORING.md)
- [Rule Schema](RULE_SCHEMA.md)
- [Custom Rules](CUSTOM_RULES.md)
- [Rule Pack Author Guide](RULE_PACKS.md)
- [Persistent Configuration](CONFIGURATION.md)
- [Performance](PERFORMANCE.md)
- [Contributing](../CONTRIBUTING.md)
