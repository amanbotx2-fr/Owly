# Contributing to Owly

Thank you for helping make storage intelligence safer and easier to understand.

## Before opening a change

- Search existing issues and pull requests.
- Keep each change focused on one problem.
- Preserve deterministic output, immutable models, and existing dependency directions.
- Do not change a versioned JSON schema or exit code without an explicit compatibility plan.
- Add tests for behavior changes.

For larger architecture or feature proposals, open an issue before implementation.

## Local setup

Requirements:

- macOS 13 or newer
- Swift 6
- SwiftLint

```bash
git clone https://github.com/amanbotx2-fr/Owly.git
cd Owly
swift package resolve
swift build
swift test
```

Homebrew can install SwiftLint:

```bash
brew install swiftlint
```

## Required validation

Run before opening a pull request:

```bash
swift format lint --recursive --strict Sources Tests Package.swift
swiftlint lint --strict
swift build
swift test
```

Performance-sensitive changes must also run:

```bash
swift test -c release --filter PerformanceTests
```

Include before-and-after measurements from the same machine when claiming a performance
improvement.

## Pull requests

A good pull request:

- explains the user-visible problem;
- describes the chosen design and alternatives;
- lists validation performed;
- includes documentation when behavior or usage changes; and
- avoids unrelated formatting or architecture changes.

By contributing, you agree that your contribution is licensed under the MIT License.
