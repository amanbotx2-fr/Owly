# Owly

[![CI](https://github.com/amanbotx2-fr/Owly/actions/workflows/ci.yml/badge.svg)](https://github.com/amanbotx2-fr/Owly/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/amanbotx2-fr/Owly)](https://github.com/amanbotx2-fr/Owly/releases/latest)
[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-0A84FF)](https://support.apple.com/macos)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](https://www.swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-34C759.svg)](LICENSE)

Owly is an open-source, developer-first macOS Storage Intelligence CLI. It scans local storage,
builds an immutable view of what it finds, and turns deterministic classifications into health
summaries, explanations, cleanup plans, search results, and portable reports.

Owly exists for developers who want to understand disk usage before deleting anything. Its layers
are read-only until `clean --apply` is requested explicitly, and dry-run cleanup is always the
default.

## See Owly in action

![Owly scan and progress output](docs/screenshots/scan-progress.png)

<p>
  <img src="docs/screenshots/doctor-explain.png" alt="Owly doctor and explain output" width="49%">
  <img src="docs/screenshots/clean-report.png" alt="Owly clean and report output" width="49%">
</p>

The screenshots use sanitized example paths and deterministic sample data.

## Features

- Native recursive filesystem scanning using Swift, `FileManager`, and `URL`
- Immutable tree navigation, indexing, traversal, search, and stable ordering
- Declarative, versioned storage rules with deterministic matching and precedence
- Structured ownership, risk, confidence, explanation, and recommendation results
- Storage health reports with documented, repeatable scoring
- Safe cleanup planning with revalidation before every applied deletion
- Deterministic terminal and versioned JSON output
- GitHub-compatible Markdown, versioned JSON, and RFC 4180 CSV reports
- No shell-based scanning, subprocess-based storage discovery, telemetry, or AI

## Installation

### Homebrew

Homebrew is the recommended installation method:

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew trust --formula amanbotx2-fr/owly/owly
brew install owly
owly --version
```

Homebrew 6 requires an explicit one-time trust decision for every third-party formula. Owly uses
formula-level trust so future formulae or commands added to the tap are not trusted automatically.

Upgrade later with:

```bash
brew update
brew upgrade owly
```

### Release binary

The universal release runs natively on Apple Silicon and Intel Macs:

```bash
curl -LO https://github.com/amanbotx2-fr/Owly/releases/download/v1.0.0/owly-1.0.0-universal-apple-darwin.tar.gz
curl -LO https://github.com/amanbotx2-fr/Owly/releases/download/v1.0.0/SHA256SUMS
grep 'universal-apple-darwin' SHA256SUMS | shasum -a 256 -c -
tar -xzf owly-1.0.0-universal-apple-darwin.tar.gz
cd owly-1.0.0
sudo ./install.sh
owly --version
```

Architecture-specific archives are available on the
[v1.0.0 release page](https://github.com/amanbotx2-fr/Owly/releases/tag/v1.0.0).

### Build from source

Building requires macOS 13 or newer and Swift 6:

```bash
git clone https://github.com/amanbotx2-fr/Owly.git
cd Owly
swift build -c release
.build/release/owly --version
```

See [Installation](docs/INSTALLATION.md) for checksum verification, uninstall instructions, and
architecture-specific downloads.

## Quick start

```bash
owly scan ~
owly doctor ~
owly explain ~/Downloads
owly search xcode
owly clean --dry-run
owly report --markdown --output owly-report.md
```

Use `--json` on analysis commands for deterministic machine-readable output. Use `--no-color`
when terminal styling is not wanted, or `--verbose` for structured diagnostics.

## Command reference

| Command | Purpose |
| --- | --- |
| `owly scan [path]` | Analyze a path and summarize size, nodes, risk, and recovery opportunities. |
| `owly doctor [path]` | Produce a deterministic storage-health score and warning summary. |
| `owly explain <path>` | Explain the classification available for one path. |
| `owly search <query>` | Search the current directory's completed analysis. |
| `owly clean` | Create a safe cleanup plan; dry-run unless `--apply` is explicit. |
| `owly report` | Render the current directory's analysis as Markdown, JSON, or CSV. |
| `owly rules` | Inspect the registered rule-command surface. |
| `owly config` | Inspect the registered configuration-command surface. |
| `owly version` | Print the installed Owly version. |

Run `owly <command> --help` for complete examples, output details, options, and exit codes.

### Scan

```bash
owly scan
owly scan ~/Library --verbose
owly scan ~/Downloads --json --pretty
```

The current directory is used when no path is supplied.

### Doctor

```bash
owly doctor ~
owly doctor ~/Library --quiet
owly doctor --json --pretty
```

Doctor interprets the existing analysis; it does not introduce another scanner or intelligence
pipeline.

### Explain

```bash
owly explain ~/Library/Caches
owly explain ~/Downloads --verbose
owly explain ~/Library --json
```

Unknown classifications are reported as unknown rather than guessed.

### Search

```bash
cd ~/Library
owly search xcode
owly search cache --risk review
owly search docker --recommendation safe-to-clean --json
```

Search analyzes the current directory once, then filters the immutable result.

### Clean

```bash
cd ~/Library
owly clean
owly clean --dry-run --verbose
owly clean --apply
```

`--apply` is the only mode that removes items. Owly reanalyzes planned items and skips anything
that no longer qualifies. Review every plan before applying it.

### Report

```bash
owly report
owly report --markdown --output owly-report.md
owly report --json --pretty
owly report --csv --output owly-report.csv
```

Report generation is a read-only projection over one analysis and dry-run cleanup plan.

## Output and exit codes

Terminal output uses semantic colors only when the destination is interactive. JSON never contains
ANSI sequences or logs. Owly preserves the following stable process statuses:

| Code | Meaning |
| ---: | --- |
| `0` | Success |
| `64` | Invalid arguments or presentation configuration |
| `65` | Invalid rules or analysis data |
| `66` | Missing or unresolved input |
| `69` | Unavailable command |
| `70` | Software, encoding, or rendering failure |
| `77` | Permission denied |

Versioned output contracts live in [`docs`](docs/).

## Requirements

- macOS Ventura 13.0 or newer
- Apple Silicon (`arm64`) or 64-bit Intel (`x86_64`)
- Homebrew 6 or newer for the recommended installation path
- Swift 6 only when building from source

Owly operates on local filesystem URLs. It does not support Linux or Windows in v1.0.0.

## Development

```bash
swift package resolve
swift build
swift test
swift format lint --recursive --strict Sources Tests Package.swift
swiftlint lint --strict
```

Run performance validation with:

```bash
swift test -c release --filter PerformanceTests
```

Architecture and performance methodology are documented in
[ARCHITECTURE.md](docs/ARCHITECTURE.md) and [PERFORMANCE.md](docs/PERFORMANCE.md).

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md), keep changes scoped and
deterministic, and open a focused pull request. Please report security issues according to
[SECURITY.md](SECURITY.md).

## License

Owly is available under the [MIT License](LICENSE). SPDX-License-Identifier: MIT.
