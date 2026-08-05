# Contributing to Owly

Thank you for helping make macOS storage intelligence safer, clearer, and easier to extend.

Owly welcomes code, rules, documentation, tests, diagnostics, release engineering, and focused
performance improvements. Every contribution must preserve the project's deterministic,
explainable, offline, and safety-first behavior.

## Start here

Before opening a change:

1. search existing issues and pull requests;
2. read the [architecture](docs/ARCHITECTURE.md) and the relevant guide in the
   [documentation index](docs/README.md);
3. keep one pull request focused on one problem;
4. open an issue before a large feature, architecture change, public API change, schema change, or
   exit-code change; and
5. never include personal filesystem data, credentials, or unredacted storage reports in a test,
   issue, or pull request.

By contributing, you agree that your contribution is licensed under the repository's
[MIT License](LICENSE).

## Development requirements

| Requirement | Version or policy |
| --- | --- |
| macOS | 13 or newer |
| Swift | Swift 6 toolchain |
| Package manager | Swift Package Manager |
| Lint | SwiftLint |
| Format | Apple's `swift-format` supplied with the toolchain |

Install SwiftLint with Homebrew if necessary:

```bash
brew install swiftlint
```

Clone and resolve dependencies:

```bash
git clone https://github.com/amanbotx2-fr/Owly.git
cd Owly
swift package resolve
```

## Repository layout

```text
.
├── Package.swift
├── Sources/
│   ├── StorageCore/
│   │   ├── Models/
│   │   ├── Scanner/
│   │   ├── Tree/
│   │   ├── Rules/
│   │   ├── RulePacks/
│   │   ├── Intelligence/
│   │   ├── Attribution/
│   │   └── Engine/
│   └── StorageCLI/
│       ├── App/
│       ├── Commands/
│       ├── Configuration/
│       ├── Analytics/
│       ├── Applications/
│       ├── Explainability/
│       ├── Cleanup/
│       ├── Output/
│       ├── Reporting/
│       └── Validation/
├── Tests/
│   ├── StorageCoreTests/
│   ├── StorageCLITests/
│   └── Performance/
├── Resources/rules/
├── examples/
├── Formula/
├── Scripts/
└── docs/
```

| Path | Contribution boundary |
| --- | --- |
| `Sources/StorageCore` | Immutable models and storage-analysis layers independent of CLI presentation |
| `Sources/StorageCLI` | Argument parsing, process configuration, presentation, cleanup authorization, and reporting |
| `Tests/StorageCoreTests` | Unit and integration coverage for Core contracts |
| `Tests/StorageCLITests` | Commands, output snapshots, errors, configuration, and presentation |
| `Tests/Performance` | Deterministic synthetic performance fixtures and regression checks |
| `Resources/rules` | Bundled declarative knowledge files |
| `examples` | Deterministic, privacy-safe report and terminal artifacts |
| `docs` | Architecture, authoring guides, schemas, UX, release, and performance documentation |
| `Scripts` | Release artifact, installation, smoke, and validation automation |
| `Formula` | Homebrew source formula |

## Architecture rules

The dependency direction is:

```text
StorageCLI
    |
    v
StorageEngine facade
    |
    v
StorageCore layers
    |
    v
Immutable models
```

Preserve these boundaries:

- Scanner discovers the filesystem; it does not classify storage.
- Tree indexes the scanner's immutable hierarchy; it does not rebuild or rescan it.
- Rule matching is lexical and does not inspect the filesystem.
- Intelligence consumes completed tree and resolution data; it does not match rules.
- StorageCLI commands use the `StorageEngine` facade rather than lower-level components.
- Analytics, attribution, explainability, cleanup planning, and reports consume completed
  immutable analysis.
- JSON schemas and exit codes are compatibility contracts.

Do not add shell subprocesses, hidden network access, telemetry, background services, or mutable
global state. Read [Architecture](docs/ARCHITECTURE.md) before changing a layer boundary.

## Development workflow

### 1. Define the contract

Write down the expected input, output, ordering, error behavior, and compatibility impact. For a
bug, add a focused regression test that demonstrates the failure. For documentation, identify the
canonical page that should own the explanation.

### 2. Create a focused branch

Use a short descriptive branch name, for example:

```text
rules/example-tool-cache
fix/permission-diagnostic-order
docs/rule-pack-guide
```

### 3. Implement the smallest complete change

Avoid unrelated renaming, formatting, or architecture work. Preserve existing immutable values,
dependency injection seams, stable ordering, and typed errors.

### 4. Add or update tests

Tests should cover success, failure, boundary, and deterministic repeatability where applicable.
Do not weaken snapshots or delete assertions merely to make a change pass.

### 5. Update documentation

Document public behavior, rule semantics, configuration, output schemas, or release requirements
in the appropriate canonical page. Add cross-links instead of copying a long explanation into
several files.

### 6. Run required validation

```bash
swift format lint --recursive --strict Sources Tests Package.swift
swiftlint lint --strict
swift build
swift test
Scripts/validate-release-readiness.sh
```

### 7. Review the diff

Before committing:

```bash
git diff --check
git status --short
```

Confirm that generated files, local reports, fixture paths, credentials, and unrelated edits are
not included.

The release-readiness command is the authoritative pre-merge gate for release-bound work. It also
checks public symbol graphs, documentation links, rule resources, benchmarks, whitespace, and
implementation markers. See [Continuous Integration](docs/CI.md) for local and CI parity.

## Formatting

Owly uses Apple's `swift-format`. Check formatting with:

```bash
swift format lint --recursive --strict Sources Tests Package.swift
```

Apply formatting with:

```bash
swift format format --recursive --in-place Sources Tests Package.swift
```

Keep formatting-only changes separate from behavioral changes whenever practical.

## SwiftLint

Run the repository configuration in strict mode:

```bash
swiftlint lint --strict
```

Fix the design issue reported by a rule rather than adding a local suppression. A narrowly scoped
configuration change requires a documented project-wide reason.

## Tests

### Unit tests

Place focused tests beside the owning target:

- `Tests/StorageCoreTests` for Core models and engine layers;
- `Tests/StorageCLITests` for commands and presentation; and
- `Tests/Performance` for deterministic benchmark fixtures.

Prefer injected dependencies and in-memory synthetic data. Filesystem tests must create isolated
temporary directories and clean them up. Never depend on a contributor's actual home directory,
installed applications, custom rules, or Rule Packs.

### Integration and regression tests

Add integration coverage when data crosses a public layer boundary. Preserve or add regression
tests for:

- deterministic ordering;
- typed error mapping;
- JSON schema snapshots;
- terminal help and presentation snapshots;
- rule precedence and provenance;
- cleanup safety and revalidation; and
- startup-only configuration or rule discovery.

### Running focused tests

```bash
swift test --filter RuleValidatorTests
swift test --filter ScanCommandTests
swift test --filter ConfigurationSystemTests
```

Focused tests speed up iteration, but `swift test` is required before submission.

## Performance expectations

Correctness, safety, and deterministic behavior take priority over micro-optimizations.

Run the performance suite for changes to scanning, tree construction, registry loading,
resolution, intelligence, analytics, attribution, search, cleanup planning, or report generation:

```bash
swift test -c release --filter PerformanceTests
```

When claiming an improvement:

- compare before and after on the same Mac, OS, toolchain, configuration, and dataset;
- include repeated measurements rather than one best run;
- verify stable checksums and unchanged observable output;
- describe allocation or complexity changes; and
- do not introduce concurrency solely from a microbenchmark.

Read [Performance](docs/PERFORMANCE.md) for fixture sizes, interpretation, and limitations.

## Rule contributions

New bundled rules use schema version 2 and require focused safety review. Start with:

- [Rule Authoring Guide](docs/RULE_AUTHORING.md)
- [Rule Schema](docs/RULE_SCHEMA.md)
- [Custom Rules](docs/CUSTOM_RULES.md)
- [Rule Pack Author Guide](docs/RULE_PACKS.md)
- [Rule Fixture Harness](docs/v2.1/RULE_FIXTURES.md)

Every rule pull request should provide:

- evidence that the path is documented or demonstrably stable;
- one classification purpose per file;
- complete metadata and realistic confidence;
- safe, review, or protected policy justified by removal impact;
- positive, near-miss, precedence, metadata, and compatibility tests; and
- confirmation that credentials, configuration, projects, and user content remain protected or
  unknown.

Rules must not use wildcard guessing, filename heuristics, project inference, or runtime state.
Unknown is preferred over unsafe classification.

### Review process

Reviewers evaluate rule changes in this order:

1. path evidence and stability;
2. ownership and purpose accuracy;
3. safety of category, risk, and deletion declaration;
4. overlap and deterministic precedence;
5. explanation and cleanup-impact wording;
6. confidence and compatibility metadata; and
7. test coverage and collection-wide validation.

Use the complete [rule review checklist](docs/RULE_AUTHORING.md#review-checklist).

For user or pack documents, validate with the production pipeline:

```bash
owly validate-rules ./rules --verbose
owly validate-rules ./rules --json --pretty
owly validate-rules ./rules --run-tests
owly validate-rules ./rules --run-tests --json
```

## Documentation contributions

Documentation should be accurate, task-oriented, and cross-linked.

- Put field contracts in schema documents.
- Put workflows and judgment guidance in author guides.
- Put implementation boundaries in architecture documentation.
- Put release operations in release documentation.
- Use relative repository links so forks and offline checkouts work.
- Use fenced code blocks with a language identifier where appropriate.
- Keep examples sanitized and executable.
- Avoid future claims that the current implementation does not support.

Update [the documentation index](docs/README.md) when adding, renaming, or removing a page. Verify
every local link and heading anchor before submission.

## Commit messages

Commit messages should be concise, imperative, and scoped to one logical change.

Recommended form:

```text
<area>: <imperative summary>
```

Examples:

```text
rules: add Example IDE cache classification
scanner: preserve descendant permission diagnostics
docs: document Rule Pack publishing workflow
tests: cover custom rule inheritance cycle
```

Guidelines:

- keep the subject short enough to scan in history;
- explain motivation and compatibility impact in the body when needed;
- reference an issue or pull request when relevant;
- do not mix generated artifacts or unrelated cleanup into the commit; and
- do not claim tests passed unless they were run against that commit.

The repository does not require a specific commit-message automation tool. Clarity and atomicity
are the requirements.

## Pull requests

A good pull request:

- explains the user or contributor problem;
- describes the chosen design and important alternatives;
- identifies architecture, schema, output, or safety implications;
- lists exact validation commands and results;
- includes documentation for public behavior; and
- contains no unrelated refactoring.

Use this checklist:

- [ ] The change is focused and the working tree contains no unrelated files.
- [ ] Architecture dependency directions remain valid.
- [ ] Public APIs, JSON schemas, commands, and exit codes remain compatible or have an approved
      migration plan.
- [ ] New behavior has meaningful tests.
- [ ] Rule changes pass the rule review checklist.
- [ ] Performance-sensitive changes include comparable measurements.
- [ ] Documentation and local links are current.
- [ ] `swift format lint --recursive --strict Sources Tests Package.swift` passes.
- [ ] `swiftlint lint --strict` passes.
- [ ] `swift build` passes without warnings.
- [ ] `swift test` passes.

## Security and privacy

Do not report vulnerabilities in public issues. Follow [Security](SECURITY.md) for responsible
disclosure.

Sanitize paths, usernames, application state, report contents, tokens, credentials, signing data,
and proprietary rule sources. A cleanup-safety regression is security-sensitive even when it does
not execute automatically.

## Getting help

Use a GitHub discussion or focused issue for authoring questions that are not covered by the
[documentation index](docs/README.md). Include the Owly version, macOS version, architecture,
sanitized example, expected result, and validation output.
