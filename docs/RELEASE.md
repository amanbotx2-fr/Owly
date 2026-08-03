# Owly Release Guide

This is the canonical checklist for preparing, validating, packaging, and publishing an Owly
release. It is written for v2.0.0 but keeps version-specific values in `VERSION` wherever tooling
can derive them safely.

Owly releases are deterministic, offline-first, and draft-first. Local validation requires no
network after SwiftPM dependencies are available. Network access is used only to fetch dependencies
on a clean machine, install development tools, and publish or install release assets.

## Release ownership

One release owner coordinates the candidate. A second maintainer should independently verify
checksums, the Homebrew formula, native architecture results, and the public release page.

Never publish from a working tree containing unreviewed changes.

## Release status

| Item | v2.0.0 repository state |
| --- | --- |
| Semantic version | `2.0.0` |
| Release validation entry point | `Scripts/validate-release-readiness.sh` |
| Artifact builder | `Scripts/build-release.sh` |
| Artifact validator | `Scripts/validate-release.sh` |
| Release notes | `docs/releases/v2.0.0.md` |
| Formula | `Formula/owly.rb` |
| Publication | Ready for maintainer-controlled tag, release, and native installation QA |

The table describes repository readiness, not proof that an unpublished GitHub asset or Homebrew
installation already exists.

## Prerequisites

- macOS 13 or later;
- Swift 6 and Xcode command-line tools;
- SwiftLint;
- Git, Homebrew, GitHub CLI, `codesign`, `lipo`, and `shasum`;
- repository write permission for publication; and
- native Apple Silicon and Intel runners for final platform QA.

Optional release hardening tools include `shellcheck`, `actionlint`, Instruments, and a configured
Developer ID signing identity. The deterministic local package uses ad-hoc signatures unless a
separate signed distribution workflow is approved.

## 1. Prepare the version

1. Choose a semantic version without a leading `v` in `VERSION`.
2. Update `OwlyCore.version` to exactly the same value.
3. Update the Homebrew URL and formula test.
4. Add `docs/releases/v<version>.md`.
5. Move completed changelog entries from `Unreleased` to a dated version section only when the
   release commit is ready. Restore an empty `Unreleased` section above it.
6. Verify public documentation uses the intended stable version while retaining historical links
   where they are explicitly about an older release.

The release-readiness script rejects version disagreement before running expensive checks.

## 2. Run the deterministic readiness pipeline

From the repository root:

```bash
Scripts/validate-release-readiness.sh
```

The script runs these gates in a fixed order:

1. version alignment;
2. debug build;
3. release build;
4. complete test suite;
5. SwiftLint strict mode;
6. swift-format strict mode;
7. public symbol-graph generation;
8. Markdown structure, target, and heading-link validation;
9. JSON rule parsing plus duplicate identifier and path audits;
10. release-mode performance benchmarks;
11. `git diff --check`; and
12. the `TODO`/`FIXME` implementation audit.

Command output is captured under `.build/release-readiness/logs/`. The final summary contains no
durations or unordered data, so two successful runs produce the same summary.

Run the command again after any release-related edit. A successful local run does not replace the
native architecture matrix documented in [CI](CI.md).

## 3. Review documentation and examples

- Confirm every command in the README still parses.
- Check all links with `ruby Scripts/validate-markdown.rb .`.
- Confirm examples use only the fixture in [`examples/`](../examples/README.md).
- Review screenshot sources for names, paths, tokens, browser state, and timestamps.
- Verify `LICENSE`, `SECURITY.md`, `SUPPORT.md`, `CODE_OF_CONDUCT.md`, and `CONTRIBUTING.md` are
  included.
- Confirm JSON output documents still describe the unchanged schemas.

Release screenshots use the deterministic example fixture and contain no personal information.
Treat screenshot review as documentation QA rather than an automated platform gate.

## 4. Build release assets

Run:

```bash
Scripts/build-release.sh
```

The builder creates normalized, reproducible archives in `.build/release-artifacts/`:

```text
owly-2.0.0-arm64-apple-darwin.tar.gz
owly-2.0.0-x86_64-apple-darwin.tar.gz
owly-2.0.0-universal-apple-darwin.tar.gz
owly-2.0.0-source.tar.gz
SHA256SUMS
```

Every binary archive contains `owly`, `Owly_StorageCore.bundle`, `LICENSE`, `README.md`, and
`install.sh`. The source archive includes sources, tests, resources, documentation, scripts,
community files, the formula, and workflow definitions.

Build twice from the same release commit and compare:

```bash
cp .build/release-artifacts/SHA256SUMS /tmp/owly-first-SHA256SUMS
Scripts/build-release.sh
diff -u /tmp/owly-first-SHA256SUMS .build/release-artifacts/SHA256SUMS
```

An empty diff demonstrates reproducibility for that toolchain and machine.

## 5. Update and validate Homebrew

Copy the universal archive checksum from `SHA256SUMS` into `Formula/owly.rb`. Confirm the URL,
formula test, and version all refer to the same release.

Before publication, validate local syntax and style:

```bash
ruby -c Formula/owly.rb
brew style Formula/owly.rb
```

Homebrew 6 audits formula names from installed taps rather than arbitrary paths. After the draft
asset and tap commit are reachable:

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew audit --strict --tap amanbotx2-fr/owly
brew install amanbotx2-fr/owly/owly
brew test amanbotx2-fr/owly/owly
owly --version
brew uninstall owly
```

Homebrew cannot audit or install an unpublished asset URL. Record these commands as publication QA
rather than weakening checksum validation or substituting an unversioned download.

## 6. Validate generated assets

After updating the formula checksum:

```bash
Scripts/validate-release.sh
```

This verifies all checksums, archive layouts, signatures, architectures, source contents, the
universal smoke test, and formula-to-archive checksum agreement.

Never edit an archive after checksums are generated. Rebuild the complete artifact set instead.

## 7. Verify installation paths

### Build from source

Use a clean checkout or source archive:

```bash
swift package resolve
swift build --configuration release
.build/release/owly --version
.build/release/owly --help
Scripts/smoke-test.sh .build/release/owly
```

Expected version: the exact contents of `VERSION`.

### Local binary archive

```bash
validation_root=$(mktemp -d /tmp/owly-install.XXXXXX)
tar -xzf .build/release-artifacts/owly-2.0.0-universal-apple-darwin.tar.gz \
  -C "${validation_root}"
PREFIX="${validation_root}/prefix" \
  "${validation_root}/owly-2.0.0/install.sh"
"${validation_root}/prefix/bin/owly" --version
"${validation_root}/prefix/bin/owly" --help
```

Remove the explicit temporary directory after inspection. Do not point recursive cleanup commands
at an unresolved variable or a repository root.

### Homebrew

On both native architectures after the release asset is reachable:

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew trust --formula amanbotx2-fr/owly/owly
brew audit --strict --tap amanbotx2-fr/owly
brew install amanbotx2-fr/owly/owly
brew test amanbotx2-fr/owly/owly
owly --version
owly --help
```

Record architecture, macOS version, Homebrew version, Owly version, and pass/fail status.

## 8. Complete manual QA

Use a privacy-safe fixture and verify:

- all commands display help;
- `scan`, `doctor`, `explain`, `search`, `applications`, and dry-run `clean` complete;
- Markdown, JSON, CSV, and HTML reports generate;
- JSON contains no ANSI color, progress, or logs;
- redirected terminal output contains no ANSI escapes;
- a protected descendant produces a warning without aborting the scan;
- a protected root remains fatal with exit code `77`;
- unknown data never becomes a cleanup candidate;
- HTML output works offline and prints cleanly;
- custom rules and Rule Packs can be disabled through configuration; and
- no command performs network access or telemetry.

Run memory and Thread Sanitizer checks on representative long-running scans when release tooling
supports them. These platform checks remain manual because stable thresholds depend on the Xcode
and macOS environment.

## 9. Create the release commit and tag

Confirm:

```bash
git diff --check
git status --short
```

The release commit must contain the final formula checksum and release notes. Create an annotated
tag that points to that exact commit:

```bash
git tag -a v2.0.0 -m "Owly v2.0.0"
git show --no-patch --decorate v2.0.0
git push origin main
git push origin v2.0.0
```

Do not move a published stable tag.

## 10. Create and verify the GitHub Release

Create a draft first:

```bash
gh release create v2.0.0 \
  .build/release-artifacts/* \
  --draft \
  --title "Owly 2.0.0" \
  --notes-file docs/releases/v2.0.0.md \
  --verify-tag
```

The draft must contain four archives and `SHA256SUMS`. Run the repository's Release workflow with
input `v2.0.0`; it validates native architectures, downloads and checks the draft assets, creates
provenance attestations, and publishes only after validation succeeds.

After publication:

```bash
gh release verify v2.0.0
gh release verify-asset v2.0.0 \
  .build/release-artifacts/owly-2.0.0-universal-apple-darwin.tar.gz
```

## Final QA checklist

### Automated

- [ ] `Scripts/validate-release-readiness.sh` passes from the release commit.
- [ ] CI passes natively on Apple Silicon and Intel.
- [ ] Two artifact builds have identical checksums.
- [ ] `Scripts/validate-release.sh` passes after the formula checksum update.
- [ ] Release archive smoke tests pass.

### Distribution

- [ ] The annotated tag points to the release commit.
- [ ] Four archives and `SHA256SUMS` are attached to the draft.
- [ ] The Homebrew URL and SHA-256 match the uploaded universal archive.
- [ ] Fresh Homebrew installation and `brew test` pass on both architectures.
- [ ] GitHub provenance attestations exist for release archives.

### Documentation and community

- [ ] README installation commands use the released version.
- [ ] Changelog and release notes are dated and accurate.
- [ ] All Markdown links and headings pass the offline validator.
- [ ] Final screenshots contain no personal information.
- [ ] Community templates route security issues privately.

### Safety and compatibility

- [ ] JSON snapshots are unchanged unless an independently approved schema release exists.
- [ ] Exit codes and command names remain unchanged.
- [ ] Dry-run and apply-time revalidation behavior pass manual QA.
- [ ] No critical security, data-loss, or release-blocking issue remains open.

## Release handoff

Save the readiness summary, native platform matrix, artifact checksums, formula audit, Homebrew test,
smoke-test results, and publication links in the maintainer-controlled release record. Do not commit
machine-specific logs or generated artifacts unless a file is intentionally versioned documentation.
