# features_cli.md

# Owly CLI Capabilities

> Version: CLI v2
> Status: Stable v2.0.0 release

---

# Philosophy

Owly is a storage intelligence CLI.

It doesn't just tell users what is taking space.

It explains:

- What it is
- Who created it
- Why it exists
- Whether it is safe
- What happens if it is removed

Every command should help the user understand their Mac better.

---

# V1 (Must Have)

These features define Owly.

---

## 1. Scan

Command

```bash
owly scan
```

Purpose

Perform a complete storage scan.

Outputs

- Total storage
- Used storage
- Free storage
- Largest directories
- Scan duration

Options

```bash
owly scan

owly scan --json

owly scan --pretty

owly scan ~/Downloads

owly scan --path ~/Downloads

owly scan --quiet

owly scan --verbose

owly scan --no-color
```

---

## 2. Doctor

Command

```bash
owly doctor
```

Purpose

Analyze the Mac and provide actionable recommendations.

Example

- Low disk space
- Large caches
- Old developer files
- Recoverable storage
- Health summary

This should become Owly's flagship command.

Options

```bash
owly doctor

owly doctor ~/Library

owly doctor --json

owly doctor --pretty

owly doctor --quiet

owly doctor --verbose

owly doctor --no-color
```

Outputs

- Overall health and deterministic score
- Logical and recoverable storage
- File, folder, analyzed, and unknown counts
- Risk and recommendation summaries
- Aggregate warnings without individual file listings

---

## 3. Explain

Command

```bash
owly explain <path>
```

Purpose

Explain why Owly classified one existing file or folder.

Should answer

- What is this?
- Which application owns it?
- Why does it exist?
- Can I delete it?
- What happens if I delete it?
- Confidence level

Example

```bash
owly explain ~/Library/Developer/Xcode/DerivedData

owly explain ~/Library/Developer/Xcode/DerivedData --json

owly explain ~/Library/Developer/Xcode/DerivedData --pretty

owly explain ~/Library/Developer/Xcode/DerivedData --verbose

owly explain ~/Library/Developer/Xcode/DerivedData --no-color
```

Outputs

- Requested path only
- Application, category, ownership, and deletion-safety declaration
- Rule-authored deterministic explanation
- Existing confidence, risk, recommendation, and recoverable bytes
- Matched rule identifier and public source when available
- An explicit unknown result when no rule classified the requested path

Explain calls `StorageEngine.analyze(path:)` once and never performs independent scanning, rule
matching, or intelligence generation. Its version-one JSON contract is documented in
`docs/EXPLAIN_OUTPUT_SCHEMA.md`.

---

## 4. Search

Command

```bash
owly search <query>
```

Purpose

Search paths and existing storage classifications within the current directory's
`StorageAnalysis`.

Example

```bash
owly search docker

owly search cache --category cache

owly search xcode --risk review --recommendation requires-review

owly search docker --owner "Docker Inc." --json

owly search developer --pretty

owly search build --verbose --no-color
```

Returns

- Matching file and folder paths
- Existing application, category, ownership, recommendation, and risk metadata
- Existing recoverable-byte estimates
- Existing explanation, confidence, and deletion-safety metadata in verbose output

Matching is case-insensitive across path, name, application, and category. Results use stable
exact-name, prefix, substring, then alphabetical-path ordering. The optional `--risk`,
`--recommendation`, `--owner`, and `--category` filters are combined with AND semantics.

Search calls `StorageEngine.analyze(path:)` once for the current directory and filters only the
returned immutable `StorageAnalysis`. It never performs an independent filesystem search, rule
evaluation, or intelligence generation. Its version-one JSON contract is documented in
`docs/SEARCH_OUTPUT_SCHEMA.md`.

---

## 5. Rules

Command

```bash
owly rules
```

Purpose

List every supported application.

Example

Docker

Xcode

Cursor

WhatsApp

Android Studio

Node

Flutter

Steam

Adobe

Spotify

etc.

---

## 5.1 Validate Rules

Command

```bash
owly validate-rules [file-or-directory]
```

Purpose

Validate custom JSON and YAML rules through the production startup pipeline without scanning
storage or compiling a runtime registry. Terminal and schema-version-one JSON output support local
authoring, CI, pre-commit hooks, and editor integrations. Validation errors exit `2`; unreadable
explicit inputs exit `77`.

---

## 5.2 Rule Packs

Command

```bash
owly packs
```

Purpose

Inspect curated Rule Packs discovered from `~/.local/share/owly/packs/` during startup.

Outputs

- Installed and compatible pack counts
- Active pack-rule count
- Manifest identifier, name, version, author, license, and minimum Owly version
- Compatible, incompatible, or invalid status
- Isolated manifest and rule diagnostics

Options

```bash
owly packs
owly packs --verbose
owly packs --json
owly packs --json --pretty
```

The command reads the cached startup report and never scans storage. Version-one packs JSON is
documented in `docs/PACKS_OUTPUT_SCHEMA.md`; existing command schemas remain unchanged.

---

## 5.3 Applications

Command

```bash
owly applications [application]
```

Purpose

Group a completed current-directory analysis by the application metadata carried by authoritative
rules. With no argument, applications are ordered by total storage. A case-insensitive argument
selects one deterministic detail view using exact, prefix, then substring relevance.

Outputs

- Total, recoverable, Safe, Review, Keep, and Unknown logical bytes
- Matched and unknown node counts plus per-application coverage
- Typed category totals ordered by storage and name
- Distinct matched rules in alphabetical order
- Existing rule-backed explanations in application detail terminal output
- Globally unattributed storage that has no matched application context

Options

```bash
owly applications
owly applications chrome
owly applications --json
owly applications --json --pretty
owly applications --verbose
```

The command calls `StorageEngine.analyze(path:)` once for the current directory. Attribution then
uses only the returned immutable scan and intelligence values. The version-one JSON contract is
documented in `docs/APPLICATIONS_OUTPUT_SCHEMA.md`; scan JSON remains unchanged.

---

## 6. Clean

Command

```bash
owly clean
```

Purpose

Create a deterministic safe-cleanup plan from the current directory's existing storage analysis.
Deletion is performed only when explicitly requested.

Features

- Dry run by default
- Explicit `--apply` execution
- Safe-to-clean recommendation filtering
- Nonoverlapping deletion plans
- Recovery estimates from existing intelligence
- Second-analysis revalidation before deletion
- Per-item deleted, skipped, and failed results
- Terminal and versioned JSON output

Options

```bash
owly clean

owly clean --dry-run

owly clean --apply

owly clean --recommendation safe

owly clean --json

owly clean --pretty

owly clean --quiet

owly clean --verbose

owly clean --no-color
```

Only items already classified as safe to clean, safe to delete, safe risk, owned, and non-system
are eligible. Keep, review, manual-verification, system-managed, unknown-owner, and critical-risk
items are never planned automatically.

Apply mode re-runs `StorageEngine.analyze(path:)`, verifies each planned path still exists and still
qualifies, skips only stale items, and continues after individual deletion failures.

The machine-readable contract and complete safety policy are documented in
`docs/CLEAN_OUTPUT_SCHEMA.md`.

---

## 7. Report

Command

```bash
owly report
```

Purpose

Export a read-only projection of the current directory's completed storage analysis.

Formats

- GitHub-compatible Markdown by default
- Versioned deterministic JSON
- RFC 4180 UTF-8 CSV with one row per analyzed node
- Standalone offline HTML with embedded charts, search, application details, and print styling

Options

```bash
owly report

owly report --markdown

owly report --json

owly report --json --pretty

owly report --csv

owly report --html reports/storage.html

owly report --html reports/storage.html --theme dark

owly report --html reports/storage.html --open

owly report --output reports/storage.md

owly report --markdown --verbose

owly report --no-color
```

`ReportBuilder` creates one immutable `ReportDocument` from existing `StorageAnalysis` and
optional `CleanupPlan` values. Renderers never rescan, match rules, regenerate intelligence, or
execute cleanup. HTML additionally reuses the completed analytics, attribution, explainability,
runtime-rule, and permission-diagnostic projections. `--theme` accepts `auto`, `light`, or `dark`;
`--open` uses the default macOS application after the file is written. The version-one portable
format contracts are documented in `docs/REPORT_OUTPUT_SCHEMA.md`; the standalone HTML contract is
documented in `docs/HTML_REPORT.md`.

---

## 8. Version

```bash
owly version
```

Displays

- CLI version
- Rules version
- Database version

---

## 9. Config

```bash
owly config
```

Manage the optional immutable startup configuration:

```bash
owly config show
owly config path
owly config edit
owly config validate
owly config get <key>
owly config set <key> <value>
owly config unset <key>
owly config reset
```

The file lives at `~/.config/owly/config.yaml`. It controls presentation, report defaults,
logging, analytics presentation, explain verbosity, and rule-source preferences. CLI flags and
supported `OWLY_*` environment variables take precedence. Configuration never changes storage
analysis algorithms or portable output schemas.

---

# V1.5

After first public release.

---

## Timeline

```bash
owly timeline
```

Storage growth.

Daily.

Weekly.

Monthly.

---

## History

```bash
owly history
```

View previous scans.

---

## Compare

```bash
owly compare
```

Compare

Today

vs

Last week

---

## Watch

```bash
owly watch
```

Continuously monitor storage changes.

Powered by

FSEvents.

---

## Stats

```bash
owly stats
```

Interesting metrics.

Examples

Largest apps

Largest caches

Fastest growing folders

Storage trends

---

# Future

---

## Ask

```bash
owly ask
```

Natural language.

Example

Why is my storage full?

---

## Monitor

Background daemon.

Tracks storage changes.

---

## Report

Weekly reports.

---

## Menu Bar Integration

Future GUI support.

---

## Finder Extension

Context menu support.

---

## Raycast Extension

Search storage directly from Raycast.

---

## Homebrew Analytics

Anonymous optional usage metrics.

---

## Plugin System

Support third-party plugins.

Example

Docker Plugin

Unity Plugin

JetBrains Plugin

Android Plugin

---

# Intelligence Features

Owly should understand

✅ Docker

✅ Xcode

✅ Cursor

✅ VS Code

✅ Android Studio

✅ Flutter

✅ Node

✅ npm

✅ pnpm

✅ Bun

✅ Homebrew

✅ Python

✅ Conda

✅ Ollama

✅ LM Studio

✅ WhatsApp Desktop

✅ Telegram

✅ Discord

✅ Adobe

✅ Steam

✅ Spotify

More applications will be added over time.

---

# Output Modes

Human

```bash
owly doctor
```

Machine

```bash
owly doctor --json
```

Pretty

```bash
owly doctor --pretty
```

Quiet

```bash
owly doctor --quiet
```

---

# Safety Principles

Owly never deletes anything automatically.

Owly always explains every recommendation.

Every cleanup includes

- Reason
- Risk level
- Recovery estimate
- Impact

Users stay in complete control.

---

# Long-Term Vision

Owly should become the most trusted storage intelligence CLI for macOS.

The goal is not to build another cleaner.

The goal is to build the tool developers trust before deleting a single file.
