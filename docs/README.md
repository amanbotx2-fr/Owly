# Owly Documentation

This directory contains the canonical user, extension, architecture, schema, performance, and
release documentation for Owly.

Start with the [project README](../README.md) for installation and everyday CLI usage. Use this
index when extending rules, integrating machine-readable output, contributing code, or preparing a
release.

## Extension guides

| Document | Audience | Purpose |
| --- | --- | --- |
| [Rule Authoring Guide](RULE_AUTHORING.md) | Built-in rule contributors and reviewers | Design principles, lifecycle, safety, examples, testing, and review checklist |
| [Rule Schema](RULE_SCHEMA.md) | Rule authors and tooling developers | Canonical schema v1/v2 field, validation, enum, default, and compatibility reference |
| [Custom Rules](CUSTOM_RULES.md) | Users and organization administrators | Add, inherit, override, disable, validate, and troubleshoot local rules |
| [Rule Pack Author Guide](RULE_PACKS.md) | External pack maintainers | Manifest, layout, compatibility, validation, installation, publishing, and distribution |
| [Bundled Rule Resources](../Resources/rules/README.md) | Knowledge-pack contributors | Current built-in coverage and resource organization |
| [Rule Validation JSON Schema](RULE_VALIDATION_SCHEMA.md) | CI and editor integration authors | Stable `validate-rules --json` contract and exit behavior |
| [Rule Fixture Harness](v2.1/RULE_FIXTURES.md) | Rule and pack authors | Synthetic positive, negative, precedence, metadata, and explanation checks using production behavior |
| [Rule Fixture JSON Schema](v2.1/RULE_FIXTURE_OUTPUT_SCHEMA.md) | CI and editor integration authors | Stable `validate-rules --run-tests --json` result contract |
| [v2.1 Developer Ecosystems](v2.1/DEVELOPER_ECOSYSTEMS.md) | Rule contributors and reviewers | Flutter, Go, Ruby, Apple dependency, and game-engine coverage, safety boundaries, and fixtures |
| [v2.1 Rule Pack Foundation](v2.1/RULE_PACKS.md) | Pack authors and maintainers | Frozen manifest contract, validation, atomic merge, identity, provenance, multi-pack fixtures, and troubleshooting |
| [v2.1 Rule Authoring Toolkit](v2.1/RULE_AUTHORING_TOOLKIT.md) | Rule and pack authors | Deterministic templates, pack validation, diagnostics, conflict and precedence previews, explanations, and CI workflow |
| [Rule Packs JSON Schema](PACKS_OUTPUT_SCHEMA.md) | Pack inventory consumers | Stable `packs --json` contract, ordering, and status values |

## User guides

| Document | Purpose |
| --- | --- |
| [Installation](INSTALLATION.md) | Homebrew, release archive, and source installation |
| [CLI UX](CLI_UX.md) | Terminal layout, help, colors, errors, progress, and logging contracts |
| [Persistent Configuration](CONFIGURATION.md) | YAML settings, precedence, environment variables, validation, and `config` commands |
| [HTML Report](HTML_REPORT.md) | Standalone report command, themes, embedded assets, charts, search, print, and accessibility |
| [Feature Reference](features_cli.md) | Detailed command and capability reference |
| [Screenshot Sources](screenshots/README.md) | Privacy-safe README image sources and rendering instructions |
| [Deterministic Examples](../examples/README.md) | Sanitized Markdown, HTML, CSV, applications, explain, and analytics output |

## Architecture and engineering

| Document | Purpose |
| --- | --- |
| [Architecture](ARCHITECTURE.md) | Layer responsibilities, dependency rules, immutable data flow, and subsystem diagrams |
| [Performance](PERFORMANCE.md) | Deterministic benchmark methodology, baselines, interpretation, and limitations |
| [v2.1 Compatibility Baseline](v2.1/BASELINE.md) | Frozen v2.0 CLI, schema, rule, API, report, platform, and validation contracts |
| [v2.1 Compatibility Checklist](v2.1/COMPATIBILITY_CHECKLIST.md) | Required regression review for every v2.1 milestone |
| [v2.1 Roadmap](../V2_1_ROADMAP.md) | Priorities, milestones, risks, non-goals, and implementation order |
| [Project Plan](PLAN.md) | Original phased architecture plan and design intent |
| [Contributing](../CONTRIBUTING.md) | Repository workflow, formatting, lint, tests, rule review, performance, and commits |
| [Security](../SECURITY.md) | Supported versions and responsible disclosure |
| [Support](../SUPPORT.md) | Issue routing, diagnostics, privacy guidance, and support boundaries |
| [Code of Conduct](../CODE_OF_CONDUCT.md) | Community expectations and enforcement |

## Command output schemas

These documents define stable machine-readable contracts. Consumers should branch on each
document's `schemaVersion` and should not parse terminal output.

| Command or artifact | Schema document |
| --- | --- |
| `owly scan --json` | [Scan Output Schema](SCAN_OUTPUT_SCHEMA.md) |
| `owly doctor --json` | [Doctor Output Schema](DOCTOR_OUTPUT_SCHEMA.md) |
| `owly explain --json` | [Explain Output Schema](EXPLAIN_OUTPUT_SCHEMA.md) |
| `owly search --json` | [Search Output Schema](SEARCH_OUTPUT_SCHEMA.md) |
| `owly clean --json` | [Clean Output Schema](CLEAN_OUTPUT_SCHEMA.md) |
| `owly report --json` and report formats | [Report Output Schema](REPORT_OUTPUT_SCHEMA.md) |
| `owly applications --json` | [Applications Output Schema](APPLICATIONS_OUTPUT_SCHEMA.md) |
| `owly packs --json` | [Rule Packs Output Schema](PACKS_OUTPUT_SCHEMA.md) |
| `owly validate-rules --json` | [Rule Validation Output Schema](RULE_VALIDATION_SCHEMA.md) |
| `owly validate-rules --run-tests --json` | [Rule Fixture Output Schema](v2.1/RULE_FIXTURE_OUTPUT_SCHEMA.md) |
| Standalone HTML report | [HTML Report](HTML_REPORT.md) |

## Release and maintenance

| Document | Purpose |
| --- | --- |
| [Release Guide](RELEASE.md) | Canonical version, validation, packaging, installation, Homebrew, publication, and QA checklist |
| [Continuous Integration](CI.md) | Native architecture matrix, offline boundaries, release workflow, and local parity |
| [Releasing compatibility link](RELEASING.md) | Pointer retained for older contributor links |
| [v2.0.0 Publication Checklist](RELEASE_CHECKLIST.md) | Ordered tag, asset, checksum, publication, Homebrew, screenshot, and announcement runbook |
| [v2.0.0 Release Notes](releases/v2.0.0.md) | Knowledge platform, reports, configuration, compatibility, and verification |
| [v1.0.0 Release Notes](releases/v1.0.0.md) | First stable release highlights and installation |
| [Changelog](../CHANGELOG.md) | Versioned project changes following Keep a Changelog |

## Historical planning documents

These files record prior milestone requirements. They are useful for context but are not current
user or API contracts.

| Document | Purpose |
| --- | --- |
| [Original CLI task ledger](TASKS/OWLY_CLI_allTasks.md) | Phase-by-phase implementation task history |
| [Owly v2 task ledger](TASKS/v2_tasks.md) | Knowledge-base and v2 milestone planning history |

## Where information belongs

To prevent documentation drift:

- schema fields and validation belong in schema documents;
- author judgment and review workflow belong in authoring guides;
- command usage belongs in the project README and feature reference;
- dependency direction and data flow belong in architecture;
- benchmark results and interpretation belong in performance; and
- operational release steps belong in release documentation.

Link to the canonical explanation instead of copying it into another page.

## Documentation contributions

When adding or renaming a document:

1. add it to this index;
2. link it from the closest user workflow;
3. use relative links that work in forks and offline checkouts;
4. verify all local targets and heading anchors;
5. keep examples free of personal information; and
6. update the [Changelog](../CHANGELOG.md) when the documentation reflects a milestone or public
   contract.
