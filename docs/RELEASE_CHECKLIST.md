# Owly v2.0.0 Publication Checklist

Use this checklist from the reviewed v2.0.0 release commit. The detailed rationale and platform QA
requirements live in the [Release Guide](RELEASE.md); this page is the ordered publication runbook.

Release owner: ____________________

Independent verifier: ____________________

Release commit: ____________________

Publication date: ____________________

## 0. Confirm the release commit

- [ ] Review every staged change and commit the final release preparation.
- [ ] Confirm the current branch is `main` and synchronized with the intended remote branch.
- [ ] Confirm `git status --porcelain` prints nothing.
- [ ] Confirm `VERSION`, `OwlyCore.version`, `Formula/owly.rb`, release notes, changelog, workflows,
      and packaging scripts all identify `2.0.0`.
- [ ] Run `Scripts/validate-release-readiness.sh` and retain the 12/12 passing summary.
- [ ] Run `Scripts/build-release.sh` from the release commit.
- [ ] Confirm `Formula/owly.rb` contains the universal archive SHA-256 from
      `.build/release-artifacts/SHA256SUMS`.
- [ ] Run `Scripts/validate-release.sh` after the formula checksum is final.
- [ ] Confirm no existing `v2.0.0` tag or public release would be overwritten.

## 1. Create the annotated tag

```bash
git tag -a v2.0.0 -m "Owly v2.0.0"
git show --no-patch --decorate v2.0.0
```

- [ ] The tag is annotated, not lightweight.
- [ ] The tag points to the reviewed release commit.
- [ ] The tag message is exactly `Owly v2.0.0`.

## 2. Push the release commit and tag

```bash
git push origin main
git push origin v2.0.0
```

- [ ] The remote `main` commit matches the tagged commit.
- [ ] `git ls-remote --tags origin v2.0.0` returns the new tag.
- [ ] Native Apple Silicon and Intel CI jobs pass for the release commit.

## 3. Create the GitHub Release

Create the release as an unpublished draft so assets can be verified before publication:

```bash
gh release create v2.0.0 \
  --draft \
  --title "Owly 2.0.0" \
  --notes-file docs/releases/v2.0.0.md \
  --verify-tag
```

- [ ] The release targets tag `v2.0.0`.
- [ ] The title is `Owly 2.0.0`.
- [ ] The description matches `docs/releases/v2.0.0.md`.
- [ ] The release remains unpublished until asset verification succeeds.

## 4. Upload release artifacts

```bash
gh release upload v2.0.0 \
  .build/release-artifacts/owly-2.0.0-arm64-apple-darwin.tar.gz \
  .build/release-artifacts/owly-2.0.0-x86_64-apple-darwin.tar.gz \
  .build/release-artifacts/owly-2.0.0-universal-apple-darwin.tar.gz \
  .build/release-artifacts/owly-2.0.0-source.tar.gz \
  .build/release-artifacts/SHA256SUMS
```

- [ ] Apple Silicon archive uploaded.
- [ ] Intel archive uploaded.
- [ ] Universal archive uploaded.
- [ ] Source archive uploaded.
- [ ] `SHA256SUMS` uploaded.
- [ ] No unexpected or locally generated file is attached.

## 5. Verify uploaded checksums and assets

```bash
verification_root=$(mktemp -d /tmp/owly-v2-release.XXXXXX)
gh release download v2.0.0 --dir "${verification_root}"
cd "${verification_root}"
shasum -a 256 -c SHA256SUMS
```

- [ ] Every downloaded archive reports `OK`.
- [ ] The downloaded universal SHA-256 matches `Formula/owly.rb`.
- [ ] `codesign --verify --strict` succeeds for extracted binaries.
- [ ] `lipo` confirms the universal binary contains `arm64` and `x86_64`.
- [ ] The source archive builds and reports version `2.0.0`.
- [ ] GitHub provenance attestations are present after the Release workflow completes.

Remove only the explicit temporary verification directory after recording evidence.

## 6. Publish the GitHub Release

Run the repository Release workflow with input `v2.0.0`. After it succeeds, confirm publication:

```bash
gh release view v2.0.0
gh release verify v2.0.0
gh release verify-asset v2.0.0 \
  .build/release-artifacts/owly-2.0.0-universal-apple-darwin.tar.gz
```

- [ ] The Release workflow passed on native Apple Silicon and Intel runners.
- [ ] The release is public and marked latest.
- [ ] The release page contains the complete description and all five assets.
- [ ] Asset attestations and checksums verify.

## 7. Publish the Homebrew formula update

The repository formula is already versioned and checksum-pinned in the release commit. Once the
GitHub asset is public, publish or synchronize that formula through the Owly tap.

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew update
brew audit --strict --tap amanbotx2-fr/owly
```

- [ ] Formula URL points to the public v2.0.0 universal archive.
- [ ] Formula SHA-256 matches the uploaded universal archive.
- [ ] Formula test expects `2.0.0`.
- [ ] Strict Homebrew audit passes.

## 8. Perform a fresh Homebrew installation

Use a clean macOS environment without an existing Owly installation:

```bash
brew uninstall owly 2>/dev/null || true
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew trust --formula amanbotx2-fr/owly/owly
brew install amanbotx2-fr/owly/owly
brew test amanbotx2-fr/owly/owly
```

- [ ] Fresh Apple Silicon installation passes.
- [ ] Fresh Intel installation passes.
- [ ] Homebrew installs both the executable and `Owly_StorageCore.bundle`.
- [ ] No manual post-install step is required.

## 9. Verify the installed command

```bash
owly --version
owly --help
owly scan --help
owly scan /tmp --json
owly report --html /tmp/owly-v2-report.html
```

- [ ] `owly --version` prints exactly `2.0.0`.
- [ ] Root and command help render correctly.
- [ ] A deterministic fixture scan succeeds.
- [ ] JSON output contains no ANSI escapes, progress, or logs.
- [ ] Markdown, JSON, CSV, and standalone HTML reports generate.
- [ ] Dry-run cleanup remains the default.
- [ ] No network or telemetry occurs during analysis.

## 10. Verify release screenshots and documentation

- [ ] The README displays scan, applications, explain, report, and HTML report assets.
- [ ] Screenshot paths use only `/Users/developer` and deterministic fixture values.
- [ ] No username, project name, volume name, credential, token, cookie, or private rule is visible.
- [ ] All README installation links resolve to the public v2.0.0 assets.
- [ ] `ruby Scripts/validate-markdown.rb .` passes after publication links are final.
- [ ] GitHub renders the README, release description, tables, images, and code blocks correctly.

## 11. Announce the release

- [ ] Prepare a concise announcement using the Highlights and Compatibility sections of the
      [release description](releases/v2.0.0.md).
- [ ] Link the public GitHub Release and installation guide.
- [ ] Mention deterministic analysis, offline operation, cleanup safety, Custom Rules, Rule Packs,
      attribution, and HTML reports without overstating automatic cleanup.
- [ ] Publish only after GitHub and Homebrew installation verification succeeds.
- [ ] Monitor support, issue, and private security channels for release regressions.

## Completion record

- [ ] Every item above is complete.
- [ ] No critical release, security, data-loss, packaging, or installation issue remains open.
- [ ] Owly v2.0.0 is publicly available through GitHub Releases and Homebrew.

Release URL: ____________________

Homebrew verification environment: ____________________

Final verifier: ____________________
