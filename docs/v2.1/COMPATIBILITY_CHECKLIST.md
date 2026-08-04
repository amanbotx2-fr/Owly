# Owly v2.1 Compatibility Checklist

Use this checklist for every v2.1 pull request and milestone. A checked item
means the reviewer inspected evidence; it is not satisfied by assumption.

Baseline contract: [Owly v2.1 Compatibility Baseline](BASELINE.md)

Automated gate:

```bash
Scripts/validate-v2.1-baselines.sh
```

## Change Classification

- [ ] The change is within the current v2.1 milestone.
- [ ] The change is additive or an objective bug fix, not a redesign.
- [ ] No unrelated production, test, documentation, rule, or packaging file is
      included.
- [ ] User-visible behavior changes are explicitly listed in the pull request.
- [ ] Any classification change identifies affected rule IDs and paths.

## CLI Contract

- [ ] All existing top-level commands remain registered.
- [ ] Existing arguments and flags retain their names, types, defaults, and
      meanings.
- [ ] Existing help content was not changed unintentionally.
- [ ] Root `--help`, root `--version`, and `version` output still match their
      baselines unless an approved release-version change applies.
- [ ] Existing normal, quiet, verbose, colorless, redirected, and JSON behavior
      remains covered.
- [ ] No new command was introduced outside its approved milestone.

## Exit Codes and Errors

- [ ] Codes `0`, `1`, `2`, `64`, `65`, `66`, `69`, `70`, and `77` retain their
      numeric values.
- [ ] Existing failure cases still map to the same code.
- [ ] Errors remain typed, actionable, deterministic, and free of raw runtime
      details.
- [ ] JSON mode contains no terminal styling, logs, or progress output.

## JSON and Report Schemas

- [ ] Existing schema versions remain `1`.
- [ ] No existing field was removed, renamed, retyped, or reinterpreted.
- [ ] Existing enum raw values and omission rules remain unchanged.
- [ ] Deterministic key, array, section, and row ordering remains unchanged.
- [ ] Scan, Doctor, Explain, Search, Applications, Clean, Report, Packs, and
      rule-validation fixtures still validate.
- [ ] Markdown, HTML, and CSV report hashes are unchanged unless an intentional,
      reviewed presentation change is in scope.
- [ ] Any new JSON mode has an independent versioned contract and does not
      silently extend an existing schema.

## Rules and Precedence

- [ ] Rule schema versions `1` and `2` still load.
- [ ] Pack manifest schema version `1` still loads.
- [ ] Exact and directory-prefix matching semantics are unchanged.
- [ ] Matching remains case-sensitive and performs no filesystem access.
- [ ] Precedence remains component depth, logical length, exact over prefix,
      earlier rule order, then earlier pattern order.
- [ ] Runtime merge order remains built-in, packs, custom rules, overrides,
      then disables.
- [ ] Every v2.0 bundled rule fingerprint remains unchanged.
- [ ] New identifiers and paths are unique across the complete registry.
- [ ] New Safe rules include evidence and protected-neighbor negative tests.

## Public API

- [ ] Public symbol graphs were generated.
- [ ] No v2.0 public `StorageCore` declaration was removed, renamed, narrowed,
      or changed.
- [ ] Any additive public API has an architecture rationale, documentation,
      tests, and explicit symbol-graph review.
- [ ] `StorageCLI` remains an executable boundary and does not become a new
      public library accidentally.
- [ ] The macOS 13 deployment target remains supported.

## Scanner and Safety

- [ ] Scanner traversal, aggregation, cancellation, progress, and permission
      semantics are unchanged unless the active milestone explicitly permits a
      scoped additive option.
- [ ] A protected root remains fatal and a protected descendant remains a
      deterministic warning.
- [ ] Cleanup remains dry-run by default.
- [ ] Apply still reanalyzes and revalidates every planned item.
- [ ] Keep, Review, System Managed, unknown ownership, and critical-risk items
      never become automatic cleanup candidates.
- [ ] No new retry, hidden deletion, subprocess, or network behavior exists.

## Determinism, Privacy, and Offline Operation

- [ ] Repeated execution on identical fixtures produces identical structured
      output and ordering.
- [ ] Tests use synthetic paths, fixed dates, fixed UUIDs, and fixed seeds.
- [ ] No personal path, credential, token, or machine-specific value appears in
      a fixture or snapshot.
- [ ] No telemetry, account, background service, or implicit network request was
      added.
- [ ] Logs and verbose diagnostics remain local and do not enter JSON output.

## Performance

- [ ] Deterministic fixtures and measured boundaries are unchanged.
- [ ] Performance comparisons use an equivalent runner, architecture,
      toolchain, build configuration, and fixture revision.
- [ ] Release benchmarks pass.
- [ ] Any optimization has before/after evidence and output-equivalence tests.
- [ ] No concurrency, cache, or alternate ordering was added speculatively.
- [ ] A significant regression is explained, approved, and documented rather
      than hidden by weakening a threshold.

## Platform, Packaging, and Validation

- [ ] Debug and release builds pass.
- [ ] The full unit, integration, regression, and performance suite passes.
- [ ] SwiftLint strict and swift-format strict pass.
- [ ] Public symbol-graph generation passes.
- [ ] Markdown and local links pass validation.
- [ ] JSON rule resources, duplicate identifiers, and duplicate paths pass
      validation.
- [ ] `git diff --check` and the `TODO`/`FIXME` audit pass.
- [ ] Native `arm64` and `x86_64` CI remain configured.
- [ ] Homebrew, archive layouts, resource bundles, checksums, and release assets
      were not changed unless the release milestone explicitly requires it.

## Documentation

- [ ] User-facing behavior is documented in the same change.
- [ ] Schema documentation agrees with encoded fixtures and tests.
- [ ] Rule documentation lists ownership, safety reasoning, and protected data.
- [ ] Performance documentation distinguishes measurements from promises.
- [ ] Internal links and headings are valid.
- [ ] Migration notes state whether existing users must take action.

## Required Commands

Run from the repository root:

```bash
Scripts/validate-v2.1-baselines.sh
Scripts/validate-release-readiness.sh
```

If the full release-readiness command cannot run locally, record the exact
environment limitation and require a passing native CI matrix before merge.

## Approval Record

- [ ] Baseline validator: passed
- [ ] Release-readiness validator: passed
- [ ] Compatibility review: approved
- [ ] Safety review, when rules or cleanup are affected: approved
- [ ] Performance review, when measured paths are affected: approved
- [ ] Documentation review: approved

Reviewer:

Milestone:

Commit:

Notes:

