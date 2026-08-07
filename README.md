# Owly

<div align="center">

**A deterministic, developer-first macOS storage intelligence CLI.**

[![Release](https://img.shields.io/github/v/release/amanbotx2-fr/Owly?display_name=tag&sort=semver&style=flat-square)](https://github.com/amanbotx2-fr/Owly/releases/latest)
[![v2 readiness](https://img.shields.io/badge/v2.0.0-ready%20to%20publish-16803c?style=flat-square)](docs/RELEASE_CHECKLIST.md)
[![CI](https://img.shields.io/github/actions/workflow/status/amanbotx2-fr/Owly/ci.yml?branch=main&label=CI&style=flat-square)](https://github.com/amanbotx2-fr/Owly/actions/workflows/ci.yml)
[![Tests](https://img.shields.io/badge/tests-600%20passing-2ea44f?style=flat-square)](https://github.com/amanbotx2-fr/Owly/actions/workflows/ci.yml)
[![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white&style=flat-square)](https://www.swift.org/)
[![macOS](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white&style=flat-square)](#requirements)
[![Homebrew](https://img.shields.io/badge/Homebrew-available-FBB040?logo=homebrew&logoColor=black&style=flat-square)](#homebrew)
[![License](https://img.shields.io/github/license/amanbotx2-fr/Owly?style=flat-square)](LICENSE)

[Install](#installation) ·
[Quick start](#quick-start) ·
[Commands](#command-reference) ·
[Documentation](docs/README.md) ·
[Examples](examples/README.md) ·
[Extend](#extend-owly) ·
[Safety](#safety) ·
[Architecture](#architecture) ·
[Release](docs/RELEASE.md) ·
[Contributing](#contributing)

</div>

---

## Overview

Owly helps you understand storage before you decide what to remove.

It scans a directory, builds an immutable view of its contents, applies declarative
storage rules, and produces deterministic classifications, explanations, recovery
estimates, and cleanup plans.

Owly is **not a storage cleaner**. It does not hunt for files and silently delete
them. It is a storage intelligence engine built around a more useful set of
questions:

- What exists?
- Why is it here?
- Who owns or manages it?
- How risky would removal be?
- How much space could realistically be recovered?

When Owly has no rule-backed answer, it reports that uncertainty instead of
guessing.

Owly is designed for developers, system administrators, technical support teams,
and macOS users who want an inspectable alternative to opaque cleanup utilities.
Analysis stays local, output is reproducible, and every destructive action requires
an explicit request.

## Release status

Owly v2.0.0 is ready for public publication. Version metadata, packaging, checksums, community
templates, deterministic examples, native CI definitions, and the offline readiness pipeline are
prepared. The remaining steps are maintainer-controlled tag, GitHub Release, and Homebrew actions.

Run the same gate used by CI:

```bash
Scripts/validate-release-readiness.sh
```

See the [Release Guide](docs/RELEASE.md) for the evidence required before publication.

## Why Owly?

Traditional storage cleaners often optimize for the shortest path from “disk is
full” to “files were removed.” That can be convenient, but it hides the reasoning
that matters most when build artifacts, application data, caches, archives, and
system-managed files coexist.

Owly separates understanding from action.

| Concern | Traditional cleaner | Owly |
| --- | --- | --- |
| First step | Select or delete files | Build an analysis |
| Decision model | Product-specific or opaque | Declarative and deterministic |
| Explanation | Often limited | Attached to each classified result |
| Unknown data | May be grouped into broad categories | Remains explicitly unknown |
| Cleanup default | Varies | Dry-run |
| Before deletion | Usually one scan | Reanalysis and per-item revalidation |
| Failure handling | May stop a batch | Isolates failures item by item |
| Machine output | Product-specific | Versioned deterministic JSON |
| Background activity | May use agents or daemons | None |
| Network dependency | May depend on a service | None at runtime |

Owly prioritizes transparency over automation. It analyzes, explains, recommends,
and estimates. You remain responsible for the final decision.

## Features

| | Capability | What it provides |
| --- | --- | --- |
| ✓ | Storage intelligence | Structured analysis over files, folders, ownership, risk, and recovery |
| ✓ | Rule coverage analytics | Detected applications, rule frequency, coverage, and storage attribution after terminal scans |
| ✓ | Explainable recommendations | Rule-backed descriptions without AI-generated claims |
| ✓ | Developer knowledge packs | Conservative browser, Apple development, IDE, package-manager, container, VM, and AI-tool classifications |
| ✓ | Deterministic analysis | The same inputs and rules produce the same ordered result |
| ✓ | Safe cleanup planning | Dry-run by default, strict eligibility, and apply-time revalidation |
| ✓ | Storage health reports | A documented, repeatable health score and actionable warnings |
| ✓ | Path explanations | Classification, confidence, risk, ownership, and matched-rule context |
| ✓ | Analysis search | Case-insensitive search and filters over an existing analysis |
| ✓ | Portable reports | GitHub-compatible Markdown, versioned JSON, and RFC 4180 CSV |
| ✓ | Fast recursive scanner | Native Swift traversal with cancellation and progress reporting |
| ✓ | Human-readable terminal output | Consistent sections, semantic colors, and redirect-aware rendering |
| ✓ | Machine-readable output | Stable schema version 1 contracts with deterministic key ordering |
| ✓ | Zero background services | No daemon, menu bar process, telemetry, or scheduled task |
| ✓ | Native distribution | Universal release binary, architecture-specific binaries, and Homebrew |

## Documentation

Use the [documentation index](docs/README.md) to browse every user guide, extension guide,
architecture document, JSON schema, performance reference, and release procedure.

| I want to... | Start here |
| --- | --- |
| Install and use Owly | [Installation](docs/INSTALLATION.md) and [Quick start](#quick-start) |
| Configure default CLI behavior | [Persistent Configuration](docs/CONFIGURATION.md) |
| Understand architecture and data flow | [Architecture](docs/ARCHITECTURE.md) |
| Add bundled storage knowledge | [Rule Authoring Guide](docs/RULE_AUTHORING.md) |
| Add local organization policy | [Custom Rules](docs/CUSTOM_RULES.md) |
| Publish an installable rules collection | [Rule Pack Author Guide](docs/RULE_PACKS.md) |
| Create and debug a Rule Pack | [Rule Authoring Toolkit](docs/v2.1/RULE_AUTHORING_TOOLKIT.md) |
| Integrate JSON output | [Command output schemas](docs/README.md#command-output-schemas) |
| Contribute code or documentation | [Contributing](CONTRIBUTING.md) |
| Review deterministic sample artifacts | [Examples](examples/README.md) |
| Prepare or verify a release | [Release Guide](docs/RELEASE.md) and [CI](docs/CI.md) |

## Screenshots

The examples below use deterministic, privacy-safe sample data. No personal paths
or real user storage information are included.

### Scan and progress

![Owly scan summary and progress display](docs/screenshots/scan-progress.png)

The scan view presents the requested path, elapsed time, logical size, analyzed
nodes, recoverable bytes, recommendation counts, and the highest detected risk.
Interactive terminal scans use a rate-limited progress display; JSON output never
does.

### Doctor and explain

![Owly doctor and explain output](docs/screenshots/doctor-explain.png)

`doctor` summarizes overall storage health. `explain` narrows the same immutable
analysis to one requested path and shows only evidence already produced by the
engine.

### Cleanup and reports

![Owly cleanup plan and Markdown report](docs/screenshots/clean-report.png)

Cleanup begins as a plan. Reporting is a read-only projection over analysis data
and never rescans, reclassifies, or executes cleanup.

### Extension architecture diagrams

The extension guides use source-controlled ASCII diagrams that render consistently in terminals,
forks, and offline checkouts.

| Workflow | Canonical diagram |
| --- | --- |
| Rule authoring lifecycle | [Rule lifecycle diagram](docs/RULE_AUTHORING.md#rule-lifecycle) |
| Rule source and merge precedence | [Custom Rule loading flow](docs/CUSTOM_RULES.md#loading-flow) |
| Rule Pack validation and distribution | [Rule Pack architecture](docs/ARCHITECTURE.md#rule-packs) |

### Owly v2 release gallery

These privacy-safe SVG compositions use the deterministic fixture under [`examples/`](examples/).
They contain no personal paths, runtime credentials, or live storage data.

| Scan | Applications |
| --- | --- |
| ![Owly v2 scan summary](docs/screenshots/v2-scan.svg) | ![Owly v2 application attribution](docs/screenshots/v2-applications.svg) |

| Explain | Report |
| --- | --- |
| ![Owly v2 explanation](docs/screenshots/v2-explain.svg) | ![Owly v2 report generation](docs/screenshots/v2-report.svg) |

![Owly v2 standalone HTML report](docs/screenshots/v2-html-report.svg)

Asset provenance and privacy requirements are documented in [Screenshot Sources](docs/screenshots/README.md).

## Installation

### Requirements

| Requirement | Supported |
| --- | --- |
| Operating system | macOS Ventura 13 or later |
| Architecture | Apple Silicon (`arm64`) and Intel (`x86_64`) |
| Source builds | Swift 6 toolchain |
| Package manager | Swift Package Manager |
| Homebrew | Homebrew 6 or later recommended |

Owly does not support Linux or Windows in v2. Its scanner and terminal behavior
are intentionally designed and tested for macOS.

### Homebrew

Owly is distributed from the repository's Homebrew tap:

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew trust --formula amanbotx2-fr/owly/owly
brew install owly
owly --version
```

Homebrew 6 requires explicit trust for a formula from a third-party tap. The
formula-level trust command above authorizes only Owly's formula, not the entire
tap.

To upgrade:

```bash
brew update
brew upgrade owly
```

To uninstall:

```bash
brew uninstall owly
brew untap amanbotx2-fr/owly
```

### GitHub Releases

Each release includes:

- a universal macOS archive;
- an Apple Silicon archive;
- an Intel archive;
- SHA-256 checksums;
- a source archive.

Download the archive appropriate for your Mac from
[GitHub Releases](https://github.com/amanbotx2-fr/Owly/releases/latest), verify its
checksum, and install the binary:

```bash
curl -LO https://github.com/amanbotx2-fr/Owly/releases/download/v2.0.0/owly-2.0.0-universal-apple-darwin.tar.gz
curl -LO https://github.com/amanbotx2-fr/Owly/releases/download/v2.0.0/SHA256SUMS
grep 'owly-2.0.0-universal-apple-darwin.tar.gz' SHA256SUMS | shasum -a 256 -c -
tar -xzf owly-2.0.0-universal-apple-darwin.tar.gz
cd owly-2.0.0
sudo ./install.sh
owly --version
```

The packaged installer keeps the executable and required SwiftPM resource bundle
together. It installs to `/usr/local` by default. Set `PREFIX` to select another
installation prefix:

```bash
sudo PREFIX=/opt/local ./install.sh
```

### Build from source

```bash
git clone https://github.com/amanbotx2-fr/Owly.git
cd Owly
swift package resolve
swift build -c release
.build/release/owly --version
```

Run the executable from SwiftPM's release directory so it can locate its bundled
resources. For a system installation, build the packaged archives with
`Scripts/build-release.sh`, extract the appropriate archive, and run its
`install.sh`.

## Quick start

### 1. Scan a directory

```bash
owly scan ~
```

This performs the complete analysis pipeline and prints a compact storage summary.
When no path is provided, Owly scans the current working directory.

### 2. Check storage health

```bash
owly doctor ~
```

`doctor` interprets the existing analysis as a deterministic health score,
warnings, risk counts, and recommendation totals.

### 3. Explain one path

```bash
owly explain ~/Downloads
```

If a rule classifies the path, Owly shows its application, category, ownership,
deletion safety, confidence, risk, recommendation, and explanation. Unknown paths
remain unknown.

### 4. Search an analysis

```bash
cd ~/Library
owly search cache
```

Search analyzes the current directory once and filters that immutable result. It
does not perform a second filesystem search.

### 5. Attribute storage to applications

```bash
owly applications
owly applications xcode
```

Attribution groups completed analysis by rule-authored application metadata. It performs no second
scan or rule-matching pass.

### 6. Preview safe cleanup

```bash
owly clean --dry-run
```

`clean` operates on the current directory. Dry-run is the default even when the
flag is omitted.

### 7. Generate a report

```bash
owly report --markdown --output owly-report.md
```

Create the standalone interactive report with:

```bash
owly report --html owly-report.html --open
```

Reports can also be written as versioned JSON or spreadsheet-friendly CSV.

## Command reference

| Command | Purpose | Example |
| --- | --- | --- |
| `scan [path]` | Analyze storage and summarize size, nodes, risks, and recovery | `owly scan ~/Developer` |
| `doctor [path]` | Produce a deterministic storage-health assessment | `owly doctor ~` |
| `explain <path>` | Explain the classification of one path | `owly explain ~/Library/Caches` |
| `search <query>` | Search and filter the current directory's analysis | `owly search xcode --risk review` |
| `applications [name]` | Attribute analyzed storage to applications and logical categories | `owly applications chrome` |
| `clean` | Build a dry-run cleanup plan or explicitly apply it | `owly clean --dry-run` |
| `report` | Render analysis as Markdown, JSON, CSV, or standalone HTML | `owly report --html report.html --open` |
| `rules` | Inspect built-in rules, custom rules, overrides, disables, and validation warnings | `owly rules` |
| `packs` | Inspect installed Rule Packs, compatibility, versions, and validation status | `owly packs --json` |
| `validate-rules [path]` | Validate a custom rule file or directory without scanning storage | `owly validate-rules ./rules --json` |
| `config` | Inspect, validate, and manage persistent CLI defaults | `owly config show` |
| `version` | Print the Owly version | `owly version` |

`rules` and `packs` are read-only and report the immutable registry Owly prepared at startup.
`config` manages only `~/.config/owly/config.yaml`; it never changes storage, rules, or analysis.

### Shared presentation options

Analysis commands reuse the same presentation vocabulary where applicable:

| Option | Meaning |
| --- | --- |
| `--json` | Emit schema-versioned JSON instead of terminal output |
| `--pretty` | Pretty-print JSON without changing its data |
| `--verbose` | Include diagnostic detail; enables debug logging in terminal mode |
| `--quiet` | Reduce terminal output to the shortest useful summary |
| `--no-color` | Disable ANSI styling |
| `--color <mode>` | Select `automatic`, `always`, or `never` |

Colors are disabled automatically when standard output is redirected. Progress,
ANSI escapes, and internal logs never appear in JSON.

### Scan

```text
owly scan [path]
owly scan --path <path>
```

With no path, `scan` analyzes the current working directory. Normal and verbose
terminal scans conclude with rule analytics: detected applications, classification
coverage, recommendation-byte totals, the largest recognized applications, and
the most frequent matched rules. Quiet and JSON output retain their existing
stable contracts.

### Applications

```text
owly applications [application]
```

`applications` performs one normal analysis of the current directory and then builds an
in-memory attribution report. With no application argument it lists every detected application,
ordered by total storage. A case-insensitive application argument selects the best exact, prefix,
or substring match for a detailed category and rule breakdown.

```bash
owly applications
owly applications chrome
owly applications docker --verbose
owly applications --json --pretty
```

The command never rescans paths, rematches rules, or regenerates intelligence. Its versioned JSON
contract is documented in [docs/APPLICATIONS_OUTPUT_SCHEMA.md](docs/APPLICATIONS_OUTPUT_SCHEMA.md).

Examples:

```bash
owly scan
owly scan ~/Downloads
owly scan ~ --quiet
owly scan ~/Developer --json --pretty
```

### Doctor

```text
owly doctor [path]
```

Examples:

```bash
owly doctor
owly doctor ~
owly doctor ~/Developer --verbose
owly doctor ~ --json --pretty
```

Health starts at 100 and applies deterministic penalties for critical risk,
review-required recommendations, unknown ownership, low-confidence
classifications, recoverable-space ratio, and disk fullness when available. The
result is clamped to `0...100`.

See [Doctor output schema](docs/DOCTOR_OUTPUT_SCHEMA.md) for the exact algorithm.

### Explain

```text
owly explain <path>
```

Examples:

```bash
owly explain ~/Downloads
owly explain ~/Library/Caches --verbose
owly explain ~/Developer --json --pretty
```

An unknown classification is a successful, explicit result. Owly does not invent
an owner or cleanup guidance when no matching rule exists. Known paths include
the matched rule, rule-authored reason and deletion impact, recommendation,
low/medium/high risk, whole-percentage confidence, and estimated recovery.

### Search

```text
owly search <query>
```

Search can match a path, file or directory name, application name, or category.
Matching is case-insensitive and deterministic.

Examples:

```bash
owly search cache
owly search xcode --risk review
owly search docker --owner user
owly search logs --category logs --json --pretty
```

Available filters:

| Filter | Values |
| --- | --- |
| `--risk` | `safe`, `review`, `critical` |
| `--recommendation` | `keep`, `safe-to-clean`, `requires-review`, `system-managed` |
| `--owner` | Case-insensitive ownership substring |
| `--category` | `cache`, `build-artifact`, `application-data`, `developer-tool`, `downloads`, `media`, `logs`, `system`, `user-data`, `other` |

Results are ordered by exact name match, prefix match, substring match, then
alphabetical path. An unknown query returns an empty result set, not an error.

### Clean

```text
owly clean [--dry-run | --apply]
```

`clean` analyzes the current working directory. It accepts only the `safe`
recommendation class under the current cleanup contract.

Examples:

```bash
owly clean
owly clean --dry-run
owly clean --dry-run --verbose
owly clean --dry-run --json --pretty
owly clean --apply
```

`--apply` is the only mode that removes data. Read [Safety](#safety) before using
it.

### Report

```text
owly report [--markdown | --json | --csv | --html <file>] [--output <file>]
```

Markdown is the default. Without `--output`, Owly writes the document to standard
output.

Examples:

```bash
owly report
owly report --markdown --output report.md
owly report --json --pretty --output report.json
owly report --csv --output report.csv
owly report --html report.html --theme auto
owly report --html report.html --open
```

HTML reports embed their CSS, accessible SVG charts, search, and application details in one offline
file. `--theme` accepts `auto`, `light`, or `dark`. `--open` opens the successfully written report
with the default macOS application.

### Rules and config

`rules` reports the built-in rule count, successfully loaded custom rules,
overrides, disabled built-ins, source files, and nonfatal validation warnings.
`packs` reports curated installable collections independently from user-authored custom rules.
`config` shows and manages persistent CLI defaults. It never mutates rule files.

```bash
owly rules
owly packs
owly packs --json --pretty
owly validate-rules
owly validate-rules ./company.yaml --verbose
owly validate-rules ./rules --json --pretty
owly rules --help
owly config show
owly config set theme dark
owly config get report.html.theme
owly config validate
owly config --help
```

### Version and help

```bash
owly --version
owly version
owly --help
owly scan --help
```

Every command help page includes its purpose, usage, examples, output behavior,
and possible exit codes.

### Exit codes

| Code | Meaning |
| ---: | --- |
| `0` | Success |
| `1` | Unexpected internal failure during `validate-rules` |
| `2` | Custom-rule validation errors were found |
| `64` | Invalid arguments or presentation configuration |
| `65` | Invalid rule or analysis data |
| `66` | Missing or unresolved input path |
| `69` | Requested command or capability is unavailable |
| `70` | Encoding, rendering, or internal software failure |
| `77` | Permission denied |

Owly maps internal failures to these stable codes and prints actionable errors
without exposing Swift runtime details or stack traces.

## Typical workflow

```text
┌─────────────────────────────┐
│ 1. Scan storage             │  owly scan ~
└──────────────┬──────────────┘
               │
               ▼
┌─────────────────────────────┐
│ 2. Identify problems        │  owly doctor ~
└──────────────┬──────────────┘
               │
               ▼
┌─────────────────────────────┐
│ 3. Inspect specific paths   │  owly explain <path>
└──────────────┬──────────────┘
               │
               ▼
┌─────────────────────────────┐
│ 4. Review cleanup options   │  owly clean --dry-run
└──────────────┬──────────────┘
               │
               ▼
┌─────────────────────────────┐
│ 5. Save an audit artifact   │  owly report --output report.md
└──────────────┬──────────────┘
               │
               ▼
┌─────────────────────────────┐
│ 6. Apply only if satisfied  │  owly clean --apply
└─────────────────────────────┘
```

The final step is optional. Owly remains useful as a read-only analysis and
reporting tool.

## Sample output

Values below are illustrative; results depend on the scanned path and installed
rule pack.

### Scan

```text
Owly Scan
✓ Analysis complete

Overview
  Path      /Users/demo/Developer
  Duration  3.24 s

Storage
  Logical size  18.7 GiB
  Recoverable    4.2 GiB

Nodes
  Total     14,015
  Analyzed  13,892

Recommendations
  Keep           10,441
  Review          2,903
  Safe to clean     548

Risk
  Highest risk  Review

Owly Storage Intelligence Summary

Applications Detected
  Docker Desktop
  Google Chrome
  Homebrew
  Visual Studio Code
  Xcode

Recognition
  Recognized applications  5
  Matched rules            8
  Rule matches             13,892
  Recognized nodes         13,892
  Unknown nodes               123
  Coverage                 99.12%

Recommendation Summary
  Safe      4.2 GiB
  Review    4.1 GiB
  Keep      9.6 GiB
  Unknown  819.2 MiB

Top Applications by Storage
  Xcode               9.7 GiB
  Visual Studio Code  2.4 GiB
  Docker Desktop      2.1 GiB
  Homebrew            1.2 GiB

Most Common Rule Matches
  vscode-cache        4,121 matches
  xcode-derived-data     83 matches
  docker-cache           14 matches
```

### Progress

```text
Scanning...

███████████████░░░░░ 74%

Folders  523
Files    13,492
Size     13.8 GiB

Elapsed  2.4 s
```

The progress renderer is rate-limited, redraws one region, and erases itself
before the final report. It is suppressed for `--quiet`, redirected output, and
JSON.

### Doctor

```text
Owly Doctor
⚠ Needs Attention

Health
  Path     /Users/demo
  Overall  Needs Attention
  Score    72 / 100

Storage
  Total                96.4 GiB
  Recoverable           8.8 GiB
  Recoverable percent      9.13%

Risk
  Critical   0
  Review    18
  Safe      41

Warnings
  ⚠ Some analyzed nodes have unknown ownership.
  ℹ A meaningful recoverable-space opportunity is available for review.
```

### Explain

```text
Owly Explain
✓ Safe to Clean

Path
  Matched path  ~/Library/Developer/Xcode/DerivedData

Xcode DerivedData
  Application         Xcode
  Matched rule        xcode-derived-data
  Category            Build Artifact
  Ownership           Apple
  Deletion safety     Safe to delete
  Recommendation      Safe to Clean
  Risk                Low
  Confidence          99%
  Estimated recovery  4.2 GiB

Reason
  Temporary build products, module caches, and indexes generated by Xcode.

Why
  Xcode recreates these artifacts when the project is rebuilt.
```

### Cleanup plan

```text
Owly Clean
ℹ Dry run — no files will be removed

Overview
  Mode            Dry run
  Root            /Users/demo/Library
  Recommendation  Safe to clean

Plan
  Planned items       3
  Estimated recovery  4.2 GiB

ℹ Dry run only. No items were deleted.
```

### Report

```markdown
# Owly Storage Report

## Metadata

| Field | Value |
| --- | --- |
| Scanned path | `/Users/demo` |
| Schema version | `1` |

## Storage Summary

| Metric | Value |
| --- | ---: |
| Logical size | 96.4 GiB |
| Recoverable size | 8.8 GiB |
| Files | 84,210 |
| Folders | 9,841 |
```

## Philosophy

Owly follows a small set of non-negotiable principles.

### Deterministic

No randomness, remote model, or hidden scoring service participates in an
analysis. Rule order, tree traversal, search relevance, conflict resolution, and
output ordering are stable.

### Explainable

Classifications carry rule-backed metadata and a concise explanation. Unknown
paths remain unknown; Owly does not fabricate context.

### Safe

Analysis is read-only. Cleanup defaults to dry-run. Apply mode reanalyzes the root
and revalidates each candidate before attempting removal.

### Transparent

Rules are declarative JSON, output schemas are documented, and health scoring is
specified. The project is designed to be inspected rather than trusted blindly.

### Predictable

Owly has stable command names, typed errors, documented exit codes, versioned JSON,
and no background behavior.

### Local

Storage analysis is performed on the Mac running Owly. There is no telemetry,
cloud analysis, account, or runtime network request.

## Architecture

Owly has one dependency direction. The CLI talks to the high-level storage engine;
it does not construct or coordinate lower-level components directly.

```text
┌──────────────────────────────────────────────────────────────┐
│ StorageCLI                                                   │
│ Arguments · terminal/JSON output · cleanup/report policies   │
└──────────────────────────────┬───────────────────────────────┘
                               │ calls only
                               ▼
┌──────────────────────────────────────────────────────────────┐
│ StorageEngine                                                │
│ Stable façade and orchestration boundary                     │
└──────────────────────────────┬───────────────────────────────┘
                               ▼
┌──────────────────────────────────────────────────────────────┐
│ Scanner                                                      │
│ Native filesystem discovery → immutable ScanNode hierarchy   │
└──────────────────────────────┬───────────────────────────────┘
                               ▼
┌──────────────────────────────────────────────────────────────┐
│ Tree Engine                                                  │
│ Read-only navigation · indexing · traversal · search          │
└──────────────────────────────┬───────────────────────────────┘
                               ▼
┌──────────────────────────────────────────────────────────────┐
│ Rule Engine                                                  │
│ Load · validate · compile · match · resolve precedence       │
└──────────────────────────────┬───────────────────────────────┘
                               ▼
┌──────────────────────────────────────────────────────────────┐
│ Intelligence Engine                                          │
│ Ownership · explanations · recommendations · recovery        │
└──────────────────────────────┬───────────────────────────────┘
                               ▼
┌──────────────────────────────────────────────────────────────┐
│ Immutable StorageAnalysis                                    │
└──────────┬────────────────────┬──────────────────────────────┘
           │                    │                    │
           ▼                    ▼                    ▼
    Rule analytics       Attribution          Explainability and reports
           │                    │                    │
           └────────────────────┼────────────────────┘
                                ▼
                         CLI presentation
```

Important boundaries:

- The scanner discovers the filesystem and produces the complete immutable tree.
- The Tree Engine indexes and queries that tree; it never scans or rebuilds it.
- Rules never access the filesystem.
- Intelligence consumes resolved rules and tree metadata; it does not match rules.
- Commands call only `StorageEngine.analyze(path:)`.
- Rule analytics is a terminal-only, read-only projection over the completed analysis.
- Attribution groups completed intelligence by rule-authored application metadata in one
  in-memory traversal.
- Explainability is a metadata-only terminal projection over completed intelligence.
- Reports consume existing immutable data and never recompute analysis.
- Cleanup execution is an explicit CLI policy layered above analysis.

For the full design, invariants, and data flow, read
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Project structure

```text
.
├── Package.swift
├── Sources/
│   ├── StorageCore/
│   │   ├── Models/
│   │   ├── Attribution/
│   │   ├── Scanner/
│   │   ├── Tree/
│   │   ├── Rules/
│   │   ├── RulePacks/
│   │   ├── Intelligence/
│   │   └── Engine/
│   └── StorageCLI/
│       ├── App/
│       ├── Configuration/
│       ├── Analytics/
│       ├── Applications/
│       ├── Explainability/
│       ├── Commands/
│       ├── Output/
│       ├── Cleanup/
│       ├── Reporting/
│       ├── Validation/
│       └── Performance/
├── Tests/
│   ├── Fixtures/
│   ├── StorageCoreTests/
│   ├── StorageCLITests/
│   └── Performance/
├── Resources/
│   └── rules/
├── Formula/
│   └── owly.rb
├── Scripts/
└── docs/
```

| Path | Responsibility |
| --- | --- |
| `Sources/StorageCore/Models` | Immutable shared domain models |
| `Sources/StorageCore/Attribution` | Read-only application totals, category buckets, coverage, and ordering |
| `Sources/StorageCore/Scanner` | Native filesystem enumeration, progress, cancellation, and aggregation |
| `Sources/StorageCore/Tree` | Read-only indexes, navigation, traversal, search, and sorting |
| `Sources/StorageCore/Rules` | Versioned rule loading, validation, pattern compilation, matching, and resolution |
| `Sources/StorageCore/RulePacks` | Installed pack discovery, manifest compatibility, atomic validation, and provenance |
| `Sources/StorageCore/Intelligence` | Deterministic explanations, ownership, recommendations, and recovery estimates |
| `Sources/StorageCore/Engine` | Stable orchestration façade and `StorageAnalysis` construction |
| `Sources/StorageCLI/App` | Argument Parser root, context, configuration, logging, and error mapping |
| `Sources/StorageCLI/Configuration` | Immutable startup configuration, validation, environment precedence, and persistence |
| `Sources/StorageCLI/Analytics` | Read-only rule coverage, application, frequency, and storage summaries |
| `Sources/StorageCLI/Applications` | Applications command selection, terminal formatting, and JSON projection |
| `Sources/StorageCLI/Explainability` | Immutable recommendation evidence and deterministic terminal formatting |
| `Sources/StorageCLI/Commands` | Command parsing and presentation workflows |
| `Sources/StorageCLI/Output` | Terminal styling, JSON writing, progress, and output destinations |
| `Sources/StorageCLI/Cleanup` | Read-only plan creation and explicit apply-time safety policy |
| `Sources/StorageCLI/Reporting` | Immutable report projections and Markdown, JSON, CSV, and standalone HTML renderers |
| `Sources/StorageCLI/Validation` | Rule-validation terminal and JSON projections |
| `Tests` | Unit, integration, regression, UX snapshot, and performance validation |
| `Resources/rules` | Documentation and resources for declarative storage rules |
| `Formula` | Homebrew source formula |
| `Scripts` | Release builds, artifact verification, installation, and validation |
| `docs` | User, extension, architecture, schema, performance, and release documentation |

## Extend Owly

Owly has three extension paths. They share one deterministic parser, validator, immutable registry,
matching engine, precedence policy, and explainability pipeline.

| Goal | Extension type | Canonical guide |
| --- | --- | --- |
| Contribute stable knowledge maintained with Owly | Bundled schema-v2 JSON rule | [Rule Authoring Guide](docs/RULE_AUTHORING.md) |
| Add local or organization-specific policy | Custom Rule | [Custom Rules](docs/CUSTOM_RULES.md) |
| Distribute a curated, versioned ecosystem collection | Rule Pack | [Rule Pack Author Guide](docs/RULE_PACKS.md) |

Recommended contributor workflow:

```text
Choose the extension boundary
        |
        v
Research a stable documented path
        |
        v
Author the narrowest safe classification
        |
        v
Validate with the production pipeline
        |
        v
Test positive, negative, and precedence behavior
        |
        v
Review metadata, explanation, and provenance
```

The complete bundled field contract is in [Rule Schema](docs/RULE_SCHEMA.md). CI and editor
integrations can consume the stable
[Rule Validation JSON Schema](docs/RULE_VALIDATION_SCHEMA.md).

## Rules and classification coverage

Owly rules are versioned declarative JSON documents. They describe known
applications, paths, categories, ownership, purpose, risk, confidence, deletion
safety, and cleanup strategy.

Rule schema version 2 adds explicit display name, rule version, author, supported
macOS versions, description, and priority metadata. Version 1 remains supported
through deterministic compatibility defaults.

The current pattern engine supports:

- exact paths;
- directory prefixes with component-boundary matching.

It intentionally does not infer rules from filesystem behavior. Glob, regex, and
plugin matching are not part of the v2 contract.

Classification coverage depends on the active registry. A path without a matching, validated rule
is reported as unknown. See the [Rule Authoring Guide](docs/RULE_AUTHORING.md) for design and
review, the [Rule Schema](docs/RULE_SCHEMA.md) for fields and validation, and
[Resources/rules/README.md](Resources/rules/README.md) for bundled coverage.

### Custom rules

Owly loads user-defined `.yaml`, `.yml`, and `.json` documents from:

```text
~/.config/owly/rules/
```

Files are read once at startup in deterministic alphabetical order. Custom rules
may add a rule, override explicitly selected fields of one built-in or Rule Pack rule, or
disable a built-in or Rule Pack rule. Invalid files produce diagnostics but do not prevent
independent valid files from loading.

Add a rule:

```yaml
id: mycompany_cache
match:
  path: ~/Library/Application Support/MyCompany/Cache
recommendation: safe
confidence: 97
reason: MyCompany recreates this cache when needed.
```

Override selected registry metadata:

```yaml
extends: chrome-cache
confidence: 95
reason: Company policy permits removing Chrome cache.
```

Disable a built-in or Rule Pack rule:

```yaml
disable: chrome-cache
```

Owly compiles the merged registry once. Matching, precedence, scanning, terminal
analytics, and versioned JSON schemas retain their existing behavior. Run
`owly rules` to inspect what loaded. Complete additions, inheritance, overrides, disables,
precedence, examples, and troubleshooting are documented in
[Custom Rules](docs/CUSTOM_RULES.md).

Validate the default collection, a separate directory, or one file without starting a scan:

```bash
owly validate-rules
owly validate-rules ./company-rules
owly validate-rules ./company-cache.yaml --verbose
owly validate-rules ./company-rules --json
```

Validation uses the production startup parser, schema validator, inheritance resolver, duplicate
checks, and merge checks without compiling a runtime registry or initializing `StorageEngine`.
Errors exit with status `2`; filesystem input failures use `77`. Warnings remain successful. The
versioned JSON contract is documented in
[docs/RULE_VALIDATION_SCHEMA.md](docs/RULE_VALIDATION_SCHEMA.md).

### Installable Rule Packs

Curated Rule Packs extend Owly without recompilation. Each installed pack occupies one directory
beneath:

```text
~/.local/share/owly/packs/
```

```text
packs/
└── ai/
    ├── manifest.json
    └── rules/
        ├── lmstudio.yaml
        └── ollama.yaml
```

The version-one manifest declares a stable identifier, display name, semantic pack version,
description, author, license, homepage, and minimum Owly version. Unknown manifest fields are
reported as warnings. Incompatible or invalid packs are rejected atomically without preventing
independent compatible packs from loading.

Runtime precedence is deterministic:

```text
Built-in rules
    ↓
Installed Rule Packs
    ↓
User custom additions
    ↓
User overrides
    ↓
User disables
```

This lets local policy override or disable a pack rule using the same custom-rule syntax. Pack
rules retain `Rule Pack` provenance and the manifest identifier in terminal explanations. Files
are discovered and parsed only during engine initialization; scanning performs no pack-directory
access.

```bash
owly packs
owly packs --verbose
owly packs --json --pretty
```

See the [Rule Pack Author Guide](docs/RULE_PACKS.md), the
[Rule Packs JSON Schema](docs/PACKS_OUTPUT_SCHEMA.md), and the
[Rule Authoring Guide](docs/RULE_AUTHORING.md).

The bundled browser pack recognizes stable storage locations for Google Chrome,
Chromium, Microsoft Edge, Brave, Firefox, Safari, and Arc. Reproducible caches and
crash data may be classified as safe to clean; session data and Downloads always
require review; cookies, authentication databases, and profile data are protected.
The pack does not use broad wildcard rules or infer ownership from filesystem
behavior.

The bundled Apple Development pack recognizes Xcode DerivedData, Archives, device
support, developer documentation, SwiftPM's shared cache, and CoreSimulator data
for iOS, watchOS, tvOS, and visionOS. Its policy is deliberately conservative:

| Apple development storage | Owly classification |
| --- | --- |
| DerivedData and documentation indexes | Safe to clean |
| SwiftPM shared repository, registry, artifact, and prebuilt caches | Safe to clean |
| Archives and device or platform support | Review |
| Simulator devices, runtimes, caches, and logs | Review |
| Xcode settings and otherwise unknown Xcode-managed data | Keep |
| Provisioning profiles and keychains | Keep |

Project locations are user-selected, so Owly does not guess using broad wildcard
rules. Unrecognized source, `.xcodeproj`, and `.xcworkspace` paths remain unknown
and cannot enter a cleanup plan.

The bundled Developer Tools pack recognizes stable storage roots for Visual Studio
Code, Cursor, Windsurf, Android Studio, Gradle, IntelliJ IDEA, PyCharm, WebStorm,
CLion, GoLand, PhpStorm, Rider, RubyMine, DataGrip, Fleet, and Eclipse:

| Developer-tool storage | Owly classification |
| --- | --- |
| VS Code, Cursor, and Windsurf editor, GPU, code, and service-worker caches | Safe to clean |
| Editor logs, crash reports, Gradle caches, and Gradle daemon logs | Safe to clean |
| Cached extension downloads | Review |
| Android SDK components, system images, and virtual devices | Review |
| JetBrains versioned system directories | Review |
| Settings, profiles, backups, installed extensions, plugins, credentials, and licenses | Keep |
| Eclipse configuration and p2 provisioning data | Keep |

JetBrains system directories intentionally remain Review because JetBrains stores
recoverable Local History beside cache and index data. Eclipse workspaces and all
other project roots are user-selected; Owly does not guess their locations.
Project-local `.vscode`, `.idea`, `.windsurf`, `.metadata`, source, and workspace
paths therefore remain unknown and cannot become cleanup candidates.

The v2.1 Developer Ecosystem expansion adds stable global storage for Flutter and Dart, Go,
Ruby, Bundler, RubyGems, CocoaPods, Carthage, Unity, Unreal Engine, and Godot:

| Developer ecosystem storage | Owly classification |
| --- | --- |
| Dart Pub, Go build/module, Bundler, CocoaPods, Carthage, Unity, Unreal DDC, and Godot caches | Safe to clean |
| Pub mixed shared data, CocoaPods repositories, and Unity Asset Store downloads | Review |
| Configuration, credentials, installed tools and runtimes, licenses, and export templates | Keep |
| Project dependencies, source, assets, workspaces, and user-selected SDK or project roots | Unknown |

The expansion adds no wildcard inference. A project-local `Pods`, `.dart_tool`, `.bundle`,
`vendor/bundle`, `.godot`, Unity `Assets`, or Unreal `Content` directory remains unknown. Every
new rule is exercised by the production-backed fixture suite documented in the
[Developer Ecosystem Expansion](docs/v2.1/DEVELOPER_ECOSYSTEMS.md).

The bundled Package Managers pack recognizes stable storage owned by Homebrew,
npm, pnpm, Yarn, Bun, pip, uv, Poetry, Conda, Cargo, Maven, and Gradle:

| Package-manager storage | Owly classification |
| --- | --- |
| Dedicated Homebrew, npm, pnpm, Yarn, Bun, pip, uv, Poetry, Cargo, and Gradle caches | Safe to clean |
| Conda package caches and Cargo registry indexes | Review |
| Maven local repository | Review |
| Homebrew Cellar and Caskroom, global installations, and managed toolchains | Keep |
| Configuration, credentials, authentication tokens, and lock state | Keep |
| Poetry virtual environments and Conda environments | Keep |

Review classifications protect mixed and shared repositories. Maven's local
repository can contain artifacts built or installed locally, while Conda package
caches can be hard-linked into environments. Owly does not silently treat either
as a download-only cache.

The pack never searches projects for dependency-folder names. Arbitrary
`node_modules`, `vendor`, `Pods`, `.build`, `target`, `dist`, `build`, `.venv`,
project `.yarn`, and project `.cargo` paths remain unknown. This prevents project
dependencies, source-adjacent state, and build products from becoming cleanup
candidates based on a name alone.

The bundled Containers & Virtualization pack recognizes stable storage owned by
Docker Desktop, Docker Engine, Podman, Colima, Lima, Rancher Desktop, OrbStack,
Multipass, UTM, VMware Fusion, and Parallels Desktop:

| Container or virtualization storage | Owly classification |
| --- | --- |
| Dedicated runtime caches, temporary downloads, and application logs | Safe to clean |
| Docker, Podman, Rancher Desktop, Colima, and Lima data disks | Review |
| Container images, containers, persistent volumes, and networks | Review |
| Multipass, UTM, OrbStack, VMware Fusion, and Parallels VM storage | Review |
| Runtime configuration, credentials, preferences, and hypervisor settings | Keep |
| User-created VM disks outside documented managed roots | Unknown |

Container runtimes commonly colocate images, containers, persistent volumes, and
build cache inside one managed virtual disk. Owly therefore treats the combined
disk as Review rather than claiming its cache portions are independently safe to
delete. Only dedicated, vendor-defined cache and log roots qualify for automatic
cleanup planning.

The pack uses protected application roots with more-specific Review and Safe
children. This allows deterministic precedence to recognize known storage without
making Docker credentials, VM configuration, licenses, or user-created virtual
machines cleanup candidates.

The bundled AI & Machine Learning pack recognizes documented storage for Ollama,
LM Studio, ComfyUI Desktop, AUTOMATIC1111, InvokeAI, Hugging Face Hub,
Transformers, PyTorch Hub, TensorFlow Hub, Whisper, and Open WebUI:

| AI or machine-learning storage | Owly classification |
| --- | --- |
| Ollama application caches and logs | Safe to clean |
| Hugging Face Xet chunk and shard cache | Safe to clean |
| Ollama and LM Studio downloaded models | Review |
| AUTOMATIC1111 checkpoints, LoRAs, and embeddings | Review |
| InvokeAI model download cache | Safe to clean |
| InvokeAI managed models | Review |
| Transformers legacy models, PyTorch Hub checkpoints, TensorFlow Hub modules, and Whisper models | Review |
| Configuration, credentials, preferences, extensions, databases, and Open WebUI data | Keep |
| User-selected model roots, datasets, notebooks, experiments, training output, and projects | Unknown |

Model storage is intentionally review-only. Model weights can be large, expensive
to download, required for offline work, or uniquely trained by the user. Owly
therefore never places downloaded checkpoints, LoRAs, embeddings, or Hub modules
in an automatic cleanup plan.

Some tools let users select arbitrary installation or model roots. ComfyUI Desktop
stores its path configuration in a documented macOS Application Support directory,
but the selected model root itself remains unknown. AUTOMATIC1111 and InvokeAI
rules cover only their documented standard home-directory layouts. Custom checkouts
and custom roots are not inferred.

The modern Hugging Face Hub directory deliberately remains unknown because it
colocates model, dataset, and Space repositories beneath one prefix. Owly's
exact-and-prefix pattern contract cannot distinguish those repository kinds
without wildcard or filename heuristics, so it protects the entire mixed root
instead of misclassifying datasets. Dedicated Xet cache and authentication paths
remain independently recognizable.

## Rule analytics and coverage

Every successful normal or verbose terminal scan appends a deterministic Storage
Intelligence Summary. The summary uses only the immutable `StorageAnalysis`
already returned by `StorageEngine`; it does not access the filesystem, rerun
matching, change precedence, or generate new intelligence.

Coverage measures direct authoritative resolutions:

```text
coverage = recognized nodes / (recognized nodes + unknown nodes)
```

An empty denominator produces `0.00%`. Application names come verbatim from
matched rule metadata. “Matched rules” is the number of distinct authoritative
rule identifiers, while “Rule matches” counts resolved nodes. Detected
applications retain deterministic first-recognition order; top applications sort
by logical bytes descending and then application name, and rule frequency sorts
by match count descending and then rule identifier. Both ranked lists are limited
to ten entries.

Storage totals use each node’s exclusive logical bytes: file size, or a folder’s
aggregate size minus the aggregate sizes of its immediate children. This makes
Safe, Review, Keep, and Unknown totals nonoverlapping and prevents aggregate
folders from counting descendant bytes twice. Manual-verification outcomes join
Review, and system-managed outcomes join Keep. Unknown classifications are never
assigned to an application.

Analytics is terminal-only in this release. The scan JSON schema remains version
1 and byte-for-byte compatible with existing consumers.

## Storage attribution

`StorageAttributionEngine` consumes only a completed immutable `StorageAnalysis`. It indexes the
existing `IntelligenceAnalysis` values and visits the `ScanNode` hierarchy once without accessing
the filesystem or invoking any rule or intelligence component.

Each node contributes nonoverlapping logical bytes. Matched nodes use the application and category
declared by their authoritative rule. An unmatched descendant can remain within the context of an
already matched application ancestor, making unknown bytes and per-application coverage visible
without guessing an application from a filename or path. Storage outside any matched application
hierarchy remains unattributed.

Applications sort by total bytes descending and then name. Categories sort by logical bytes
descending and then name. Rule identifiers are unique and alphabetical. Normal terminal scans
append compact Top Applications and Largest Recoverable Applications sections; scan JSON remains
unchanged.

## Explainability

Owly's terminal explainability layer is a read-only projection over the
`IntelligenceAnalysis` values already returned by `StorageEngine`. It does not
scan, rematch paths, apply precedence, inspect files, or generate new
intelligence.

For every recognized node, the explanation presents:

- the rule-authored application and display name;
- the stable matched-rule identifier and exact analyzed path;
- recommendation wording (`Safe to Clean`, `Review Before Cleaning`, or `Keep`);
- risk wording (`Low`, `Medium`, or `High`);
- rule-authored confidence as a whole percentage;
- the rule description as the reason;
- the rule cleanup impact as the “Why”; and
- the existing recoverable-space estimate.

`owly explain <path>` renders the complete explanation for exactly the requested
scan root. It never substitutes a recognized descendant when that root is
unknown. In that case it reports `No matching rule found.` and leaves
application, risk, confidence, recovery, and recommendation unknown.

Verbose terminal scans append explanations for recognized nodes in the existing
intelligence order. Normal and quiet scans remain compact. JSON output is
unchanged and continues to use the documented version 1 schemas.

## Performance

Owly includes deterministic synthetic benchmarks for scanner traversal, tree
construction, rule compilation and resolution, intelligence generation, engine
orchestration, commands, search, cleanup planning, and report rendering. Rule
analytics adds one in-memory pass over represented nodes and bounded top-ten
selection; it performs no I/O or rule evaluation.

Explainability builds one immutable value per matched node in a single pass.
Normal scans do not pay that formatting cost; verbose terminal scans render the
values in stable intelligence order. A 10,000-node matched regression fixture
verifies complete, repeatable construction without filesystem access.

The current checked-in baseline was measured on an Apple Silicon Mac using a Swift
6.3.3 debug build. These numbers are engineering diagnostics, not latency
guarantees:

| Target | 1,000 nodes | 10,000 nodes | 100,000 nodes |
| --- | ---: | ---: | ---: |
| Scanner | 10.09 ms | 53.09 ms | 415.54 ms |
| Tree construction | 3.67 ms | 29.23 ms | 394.58 ms |
| Rule compilation | 7.80 ms | 74.32 ms | 759.84 ms |
| Rule resolution | 1.52 ms | 15.44 ms | 160.54 ms |
| Intelligence generation | 5.34 ms | 55.11 ms | 593.75 ms |
| `StorageEngine.analyze()` | 10.95 ms | 112.48 ms | 1,244.90 ms |
| Search command | 23.49 ms | 178.59 ms | 1,762.02 ms |
| Report generation | 43.08 ms | 427.91 ms | 4,273.60 ms |

Interpret the table by scaling trend, not by comparing it to wall-clock scans of
real disks. Filesystem latency, permissions, path lengths, rule density, build
mode, and hardware all affect production runs.

Benchmark fixtures use fixed seeds, deterministic identifiers, and stable
checksums. Performance tests protect against catastrophic regression while
avoiding brittle hardware-specific pass/fail thresholds.

Read [docs/PERFORMANCE.md](docs/PERFORMANCE.md) for methodology, current baselines,
limitations, and optimization decisions.

## Safety

Owly's safety model is intentionally conservative.

### Analysis is read-only

`scan`, `doctor`, `explain`, `search`, and `report` do not remove files. Scanner
discovery is implemented with native `FileManager` and `URL` APIs without shelling
out to `du` or another process.

### Cleanup is a plan first

`owly clean` and `owly clean --dry-run` only generate a plan. They do not mutate
the filesystem.

A candidate qualifies only when its analysis is internally consistent with a safe
operation. Under the current contract that includes:

- recommendation is `Safe to clean`;
- deletion safety is true;
- risk is `Safe`;
- ownership is known and is not system-managed;
- no conflicting recommendation disqualifies the node.

When a parent directory is selected, descendants are excluded from the plan to
avoid overlapping deletions and double-counted recovery.

### Apply mode revalidates

`owly clean --apply`:

1. creates the initial plan;
2. runs `StorageEngine.analyze(path:)` again;
3. verifies each path still exists;
4. verifies each item still qualifies;
5. skips stale or newly unsafe items;
6. attempts remaining deletions individually;
7. records success, skip, or failure for every item.

One failed deletion does not abort unrelated safe items. Owly does not retry or
silently broaden the plan.

### Your review still matters

No cleanup tool can eliminate operational risk. Review every dry-run, keep backups
of important data, and understand application-specific consequences before using
`--apply`.

## JSON output

Owly provides versioned machine-readable output for automation, testing, and
integration.

```bash
owly scan ~/Developer --json --pretty
```

Example:

```json
{
  "command": "scan",
  "durations": {
    "analysisSeconds": 1.25,
    "scanSeconds": 0.75
  },
  "highestRisk": "safe",
  "nodes": {
    "analyzed": 1,
    "files": 2,
    "folders": 2,
    "total": 4,
    "unexplained": 3
  },
  "path": "/Users/demo/Developer",
  "recommendations": {
    "keep": 0,
    "requiresManualVerification": 0,
    "review": 0,
    "safeToClean": 1,
    "systemManaged": 0,
    "total": 1
  },
  "schemaVersion": 1,
  "storage": {
    "logicalBytes": 4096,
    "recoverableBytes": 1024,
    "volumeCapacityBytes": 1000000,
    "volumeFreeBytes": 250000,
    "volumeUsedBytes": 750000
  }
}
```

JSON guarantees:

- `schemaVersion` identifies the contract;
- keys are encoded deterministically;
- arrays use documented stable ordering;
- `--pretty` changes whitespace only;
- no ANSI color, progress display, or internal log is mixed into standard output;
- errors use typed CLI presentation and stable exit codes.

Schema documentation:

| Command | Schema |
| --- | --- |
| Scan | [docs/SCAN_OUTPUT_SCHEMA.md](docs/SCAN_OUTPUT_SCHEMA.md) |
| Doctor | [docs/DOCTOR_OUTPUT_SCHEMA.md](docs/DOCTOR_OUTPUT_SCHEMA.md) |
| Explain | [docs/EXPLAIN_OUTPUT_SCHEMA.md](docs/EXPLAIN_OUTPUT_SCHEMA.md) |
| Search | [docs/SEARCH_OUTPUT_SCHEMA.md](docs/SEARCH_OUTPUT_SCHEMA.md) |
| Clean | [docs/CLEAN_OUTPUT_SCHEMA.md](docs/CLEAN_OUTPUT_SCHEMA.md) |
| Report | [docs/REPORT_OUTPUT_SCHEMA.md](docs/REPORT_OUTPUT_SCHEMA.md) |
| Validate Rules | [docs/RULE_VALIDATION_SCHEMA.md](docs/RULE_VALIDATION_SCHEMA.md) |

## Reporting

Reports are read-only projections over one immutable analysis. The report builder
computes metadata and summaries once; renderers only serialize the resulting
document.

| Format | Use case | Contract |
| --- | --- | --- |
| Markdown | Human review, issues, runbooks, and archives | GitHub-compatible headings and tables |
| JSON | Automation and long-term structured storage | Versioned deterministic schema |
| CSV | Spreadsheets and data tools | UTF-8, RFC 4180, CRLF records |
| HTML | Sharing, archives, issue attachments, and PDF export | One responsive offline file with embedded CSS, search, and SVG charts |

CSV contains one row per analyzed node:

```text
path,application,category,ownership,recommendation,risk,confidence,recoverableBytes,deletionSafety
```

Examples:

```bash
owly report --markdown --output storage-report.md
owly report --json --pretty --output storage-report.json
owly report --csv --output storage-nodes.csv
owly report --html storage-report.html --theme auto
owly report --html storage-report.html --open
```

Report generation never rescans the filesystem, reruns rule matching, regenerates
intelligence, or executes cleanup. HTML composes the already completed report, analytics,
attribution, explainability, permission diagnostics, and cached rule-source summary. It includes no
remote assets, external fonts, analytics, or telemetry. See
[the HTML report contract](docs/HTML_REPORT.md) for the complete section, accessibility, print, and
determinism guarantees.

## Configuration

Owly optionally loads `~/.config/owly/config.yaml` once during CLI startup. If the file does not
exist, the established built-in defaults apply. The validated configuration is immutable for the
lifetime of the process and is never watched or reread during a scan.

```yaml
theme: auto
report:
  default: html
  html:
    theme: auto
    open: false
output:
  color: auto
  progress: true
  unicode: true
  timestamps: false
logging:
  level: error
analytics:
  enabled: true
  applicationLimit: 10
explain:
  verbose: false
packs:
  enabled: true
customRules:
  enabled: true
validation:
  strict: true
```

Manage it without hand-editing YAML:

```bash
owly config show
owly config set theme dark
owly config set report.html.theme auto
owly config get report.html.theme
owly config unset report.html.theme
owly config validate
owly config reset
```

Precedence is command-line flags, then environment variables, then the file, then built-in
defaults. Supported variables are `OWLY_THEME`, `OWLY_LOG_LEVEL`, `OWLY_REPORT_THEME`,
`OWLY_PROGRESS`, and `OWLY_COLOR`. See the complete
[configuration reference](docs/CONFIGURATION.md) for values, validation, and mutation semantics.

### Output format

Use `--json` for machine output. `report` additionally supports `--markdown`, `--csv`, and
`--html <file>`.

### Color

Color mode defaults to automatic:

- semantic ANSI colors are used for an interactive terminal;
- redirected standard output is unstyled;
- `--no-color` disables styling;
- `--color always` forces styling for terminal output;
- JSON is never styled.

### Verbosity

- default terminal output is concise;
- `--quiet` emits the shortest useful result;
- `--verbose` adds diagnostic detail;
- JSON data is unaffected by terminal verbosity except where a schema explicitly
  documents additional content.

### Logging

Internal logging supports:

| Level | Purpose |
| --- | --- |
| `error` | Failures requiring user attention |
| `warning` | Recoverable concerns |
| `info` | High-level activity |
| `debug` | Diagnostic detail |
| `trace` | Fine-grained development diagnostics |

Default CLI behavior emits errors only. `--verbose` selects debug logging for
terminal workflows.

Set an environment override when investigating a problem:

```bash
OWLY_LOG_LEVEL=debug owly scan ~/Developer
```

Accepted values are `error`, `warning`, `info`, `debug`, and `trace`. Logging is
suppressed in JSON mode so standard output remains parseable.

## Troubleshooting

### Permission denied

Some macOS locations are protected by privacy controls. If the requested scan root
cannot be read, Owly reports the exact path and exits with code `77`.

Protected descendants no longer stop an otherwise valid scan. Owly omits those
items, completes the readable tree, and appends a deterministic warning listing
the skipped paths. Run the same scan with `--verbose` to see the failing Foundation
API and its Cocoa and POSIX error codes.

Try one of the following:

1. scan a directory you can read;
2. grant your terminal application access to the intended directory;
3. if necessary, enable Full Disk Access in **System Settings → Privacy & Security
   → Full Disk Access**.

Grant additional access only when you intentionally want to scan protected data.

### Path does not exist

Confirm the path and quote names containing spaces:

```bash
owly scan "$HOME/Library/Application Support"
```

Missing or unresolved input exits with code `66`.

### Homebrew refuses to install the formula

Current Homebrew releases require explicit trust for third-party formulas:

```bash
brew trust --formula amanbotx2-fr/owly/owly
brew install owly
```

Formula-level trust is narrower than trusting the whole tap.

### Output has no color

This is expected when output is redirected or piped. Use `--color always` only
when the receiving program can safely handle ANSI sequences:

```bash
owly doctor ~ --color always | less -R
```

JSON never contains color.

### A path has no classification

Owly does not guess. Classification coverage comes from validated rule metadata.
An unmatched path is reported as unknown and can still appear in scans, searches,
and reports.

### A release binary cannot find its resources

Use the packaged archive layout, the Homebrew formula, or the repository
installation script. These keep the executable and SwiftPM resource bundle in the
expected relationship.

### JSON consumers report invalid data

Make sure terminal text is not being requested and read the documented schema for
that command:

```bash
owly scan ~ --json > scan.json
jq . scan.json
```

Owly suppresses progress and logs in JSON mode. A nonzero exit code means the
command failed and the output should not be treated as a successful analysis.

## Development

Developer documentation:

| Area | Guide |
| --- | --- |
| Repository workflow, tests, lint, commits, and pull requests | [Contributing](CONTRIBUTING.md) |
| Layer ownership and dependency direction | [Architecture](docs/ARCHITECTURE.md) |
| Rule contribution review | [Rule Authoring Guide](docs/RULE_AUTHORING.md) |
| Deterministic benchmark methodology | [Performance](docs/PERFORMANCE.md) |
| Release artifacts and validation | [Releasing](docs/RELEASING.md) |
| Complete documentation navigation | [Documentation Index](docs/README.md) |

### Clone and resolve dependencies

```bash
git clone https://github.com/amanbotx2-fr/Owly.git
cd Owly
swift package resolve
```

### Build

```bash
swift build
```

### Run

```bash
swift run owly --help
swift run owly scan .
```

### Test

```bash
swift test
```

### Lint

```bash
swiftlint lint --strict
```

### Check formatting

```bash
swift format lint --recursive --strict Sources Tests Package.swift
```

To apply the formatter:

```bash
swift format format --recursive --in-place Sources Tests Package.swift
```

### Run performance diagnostics

```bash
swift test -c release --filter PerformanceTests
```

### Build release artifacts

```bash
Scripts/build-release.sh
```

Archives and checksums are written to `.build/release-artifacts`.

### Run the release-readiness suite

```bash
Scripts/validate-release-readiness.sh
```

Release readiness covers debug and release builds, all tests, linting, formatting, symbol graphs,
Markdown links, JSON rules, duplicate identifiers and paths, benchmarks, whitespace, and
implementation markers. Artifact, Homebrew, native-platform, sanitizer, and leak checks remain
explicit publication gates in the [Release Guide](docs/RELEASE.md).

## Testing

Owly's current main-branch validation suite contains 600 automated tests.

| Layer | Coverage |
| --- | --- |
| Unit tests | Models, scanner, tree, rules, intelligence, formatters, cleanup, and reporting |
| Integration tests | Storage engine orchestration and CLI command boundaries |
| Regression tests | Stable JSON schemas, output snapshots, exit codes, and cleanup safety |
| UX snapshot tests | Help pages, errors, colors, progress, logging, and terminal layouts |
| Performance tests | Deterministic fixtures from 10 to 100,000 nodes |
| Concurrency tests | Cancellation, progress, thread safety, and selected Thread Sanitizer cases |
| Release smoke tests | Universal, Apple Silicon, Intel, archive, and installed-command checks |

The v2.0.0 repository readiness validation covers:

- all 600 tests, including deterministic performance fixtures;
- native Apple Silicon and Intel CI jobs;
- debug and release builds with compiler warnings treated as release blockers;
- strict SwiftLint and swift-format checks;
- public symbol graphs, documentation links, and bundled JSON resources; and
- duplicate rule, duplicate path, whitespace, and implementation-marker audits.

Published-asset, fresh Homebrew, Thread Sanitizer, and memory-leak evidence is recorded during final
platform QA rather than claimed by the repository-only gate.

Hardware- and OS-specific release validation is documented in
[docs/RELEASE.md](docs/RELEASE.md).

## Contributing

Contributions are welcome when they preserve Owly's deterministic, explainable,
and safety-first contracts.

Before opening a pull request:

1. read [CONTRIBUTING.md](CONTRIBUTING.md);
2. keep dependency directions intact;
3. add or update meaningful tests;
4. run `swift test`;
5. run SwiftLint and swift-format in strict mode;
6. document any public output or behavioral change;
7. avoid mixing unrelated refactors with a focused change.

Useful contribution areas include rule metadata, documentation, platform testing,
performance fixtures, error diagnostics, and narrowly scoped bug fixes.

## Security

Do not report security vulnerabilities in public issues.

Read [SECURITY.md](SECURITY.md) for supported versions, responsible disclosure,
response expectations, and the security properties Owly treats as release
invariants.

When reporting a cleanup-safety issue, include the command, sanitized path shape,
expected behavior, actual behavior, Owly version, macOS version, and architecture.
Never attach private filesystem listings unless they are essential and have been
redacted.

## Roadmap

Possible future directions include:

- broader maintained rule coverage;
- user-provided and organization-provided rule packs;
- a documented plugin ecosystem;
- an interactive terminal interface;
- richer rule diagnostics;
- a SwiftUI companion application.

These are directions, not commitments. New work must preserve local execution,
deterministic results, schema compatibility, and explicit cleanup safety.

See [docs/PLAN.md](docs/PLAN.md) for the project's architectural plan.

## FAQ

### Does Owly delete files?

Not during scanning, diagnosis, explanation, search, or reporting. `owly clean`
defaults to dry-run. Filesystem removal is attempted only when you explicitly use
`owly clean --apply`.

### Is Owly a replacement for a storage cleaner?

Owly solves a different problem. It produces evidence, explanations, risk
classifications, recovery estimates, and reviewable plans. It can apply strictly
qualified cleanup items, but automation is not its primary design goal.

### Does Owly require Full Disk Access?

Not for directories your terminal can already read. Protected macOS locations may
require additional permission. Owly reports permission failures rather than
bypassing the operating system.

### Can Owly scan an external drive?

Yes. Pass any mounted, readable path:

```bash
owly scan "/Volumes/External SSD"
```

Filesystem format, permissions, mount state, and device performance still apply.

### Does Owly send storage data anywhere?

No. Owly has no telemetry, cloud analysis, runtime account, or background service.
Installation and release downloads naturally use the network; storage analysis
does not.

### Does Owly use AI?

No. Explanations and recommendations are produced deterministically from validated
rule metadata and immutable scan data.

### Is cleanup safe?

Owly is deliberately conservative: dry-run is the default, only strictly eligible
items enter a plan, and apply mode reanalyzes and revalidates every item. You
should still review the plan and maintain backups of important data.

### What happens when Owly does not recognize a folder?

It reports an unknown classification and explains that no matching rule was found.
It does not infer an application or deletion policy.

### Can I use Owly in scripts?

Yes. Use `--json`, inspect `schemaVersion`, and handle the documented exit codes:

```bash
owly doctor ~ --json | jq '.health.score'
```

For long-lived integrations, validate against the command-specific schema
documentation.

### Can I create custom rules?

Yes. Place a supported YAML or JSON document in `~/.config/owly/rules/`, then run
`owly rules` to verify it. Custom documents can add rules, override selected
built-in fields, or disable built-in rules. Owly reports invalid files without
discarding other valid custom rules. See the [Custom Rule Guide](docs/CUSTOM_RULES.md).

### Why does `search` analyze the current directory?

Search is intentionally a filter over `StorageAnalysis`, not a second filesystem
search implementation. Change to the directory you want to analyze before running
the command.

### Why does `clean` not accept a path argument?

The cleanup contract operates on the current working directory so planning,
reanalysis, and apply-time revalidation share one unambiguous root.

### Are reports stable across runs?

Owly uses deterministic ordering and versioned JSON. Durations and generation
timestamps can naturally differ. Filesystem changes and rule-pack changes also
change the underlying analysis.

### How do I report a bug?

Open a [bug report](https://github.com/amanbotx2-fr/Owly/issues/new?template=bug_report.yml) with the
command, expected result, actual result, Owly version, macOS version, architecture, and a minimal
sanitized reproduction. Read [SUPPORT.md](SUPPORT.md) first, and use the private security process
for vulnerabilities.

## Acknowledgements

Owly is built with:

- [Swift](https://www.swift.org/) and Swift Package Manager;
- Apple's Foundation filesystem APIs;
- [Swift Argument Parser](https://github.com/apple/swift-argument-parser);
- the tools, review, testing, and ideas of the open-source community.

## License

Owly is available under the [MIT License](LICENSE).

Copyright © 2026 Owly contributors.

---

<div align="center">

Understand storage before removing it.

[View the latest release](https://github.com/amanbotx2-fr/Owly/releases/latest) ·
[Read the documentation](docs/) ·
[Report an issue](https://github.com/amanbotx2-fr/Owly/issues)

</div>
