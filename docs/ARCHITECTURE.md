# Owly Architecture

Version: 1.0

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

Must NOT:

- Explain folders
- Detect applications
- Recommend cleanup
- Perform deletion

Scanner output is the raw filesystem tree.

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
- Validate rule files
- Match filesystem paths
- Assign categories
- Calculate confidence

The Rule Engine does not access the filesystem directly.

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

## Cleanup Engine

Purpose:

Generate and execute safe cleanup plans.

Responsibilities:

- Dry-run cleanup
- Interactive confirmation
- Risk analysis
- Cleanup execution
- Reporting

Cleanup is always explicit and user-controlled.

Owly never deletes files automatically.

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

StorageCLI must never contain business logic.

The CLI receives an immutable `CLIContext` containing presentation configuration, an
`OutputWriter`, and a `StorageEngine`. Commands never construct scanners, tree indexes, rule
components, or intelligence components.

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

↓

Cleanup Plan

↓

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
- ✅ CLI Framework
- ✅ Scan Command

Planned

- Doctor Command
- Explain Command
- Search Command
- Cleanup Engine
- Reporting
