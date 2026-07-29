# Releasing Owly

Owly releases use a controlled draft-first workflow so the Homebrew formula checksum and uploaded
universal archive are guaranteed to identify the same bytes.

## Prerequisites

- A clean `main` branch
- GitHub CLI with write access to `amanbotx2-fr/Owly`
- Xcode and Swift 6
- Homebrew, SwiftLint, swift-format, ShellCheck, and actionlint
- Rosetta 2 when validating the Intel binary on Apple Silicon

Developer ID signing is optional. Without a configured Developer ID identity, the packaging script
uses deterministic ad-hoc code signatures. GitHub Actions adds signed build-provenance attestations
before publication.

Release binaries omit build-timestamp debug symbols during linking while retaining their
content-derived Mach-O UUIDs. Combined with normalized archive metadata, this makes repeated builds
from the same source tree byte-for-byte identical.

## Prepare

1. Update `VERSION`, `OwlyCLI.version`, changelog, release notes, and formula metadata.
2. Run all debug and release validation.
3. Build artifacts:

   ```bash
   Scripts/build-release.sh
   ```

4. Copy the universal archive SHA-256 from `.build/release-artifacts/SHA256SUMS` into
   `Formula/owly.rb`.
5. Rebuild and confirm the archive is byte-for-byte stable.
6. Validate:

   ```bash
   Scripts/validate-release.sh
   ```

## Tag and create the draft

```bash
git tag -a v1.0.0 -m "Owly 1.0.0"
git push origin main
git push origin v1.0.0

gh release create v1.0.0 \
  .build/release-artifacts/* \
  --draft \
  --title "Owly 1.0.0" \
  --notes-file docs/releases/v1.0.0.md \
  --verify-tag
```

Draft-first publication follows GitHub's immutable-release guidance: upload and verify every asset
before making the release public.

## Validate and publish

Run the Release workflow with input `v1.0.0`. It:

1. checks out the tag;
2. runs release builds, tests, and command smoke tests on native Apple Silicon and Intel runners;
3. downloads and verifies the draft assets and Homebrew checksum;
4. generates signed GitHub provenance attestations; and
5. publishes the verified draft.

After the workflow succeeds:

```bash
gh release verify v1.0.0
gh release verify-asset v1.0.0 .build/release-artifacts/owly-1.0.0-universal-apple-darwin.tar.gz
```

## Homebrew verification

```bash
brew tap amanbotx2-fr/owly https://github.com/amanbotx2-fr/Owly.git
brew trust --formula amanbotx2-fr/owly/owly
brew audit --strict --formula amanbotx2-fr/owly/owly
brew install amanbotx2-fr/owly/owly
brew test amanbotx2-fr/owly/owly
owly --version
```

Complete the remaining items in [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md) and save the command
results in the release handoff.
