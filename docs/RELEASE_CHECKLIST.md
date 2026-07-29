# Owly Release Checklist

Use this checklist for every stable release.

## Version and repository

- [ ] `VERSION`, `OwlyCLI.version`, changelog, release notes, and formula agree.
- [ ] Semantic version tag is annotated and points to the release commit.
- [ ] Working tree is clean.
- [ ] CI passes on Apple Silicon and Intel macOS runners.

## Quality

- [ ] Debug and release builds succeed with zero warnings.
- [ ] Unit, integration, regression, performance, and UX snapshot tests pass.
- [ ] SwiftLint and swift-format strict checks pass.
- [ ] Public symbol graphs generate successfully.
- [ ] `Sources` and `Tests` contain no pending implementation markers.
- [ ] Thread Sanitizer and memory-leak checks pass.
- [ ] Every command completes in the release smoke test.

## Artifacts

- [ ] Apple Silicon binary archive generated.
- [ ] Intel binary archive generated.
- [ ] Universal binary contains both architectures.
- [ ] SwiftPM resource bundle is present in every binary archive.
- [ ] Source archive builds independently.
- [ ] Archives are ad-hoc signed and pass `codesign --verify`.
- [ ] `SHA256SUMS` matches every uploaded asset.
- [ ] GitHub build-provenance attestations are generated.

## Distribution

- [ ] Homebrew formula metadata, version, URL, and SHA-256 are correct.
- [ ] `brew audit` passes for the tap formula.
- [ ] Fresh `brew install` passes.
- [ ] Installed `owly --help` and representative analysis commands pass.
- [ ] GitHub release is published with all assets and release notes.
- [ ] Local assets match the published release.

## Documentation

- [ ] README commands and links are accurate.
- [ ] Installation and uninstall instructions are tested.
- [ ] Screenshots contain no personal information.
- [ ] CHANGELOG and release notes are complete.
- [ ] LICENSE and security policy are present.
