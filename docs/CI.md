# Continuous Integration

Owly CI enforces the same deterministic release-readiness checks contributors run locally. It does
not require telemetry, hosted analysis, a cloud storage service, or a third-party quality account.

## Pull-request and push pipeline

The `CI` workflow runs on every push and pull request using native Apple Silicon and Intel macOS
runners.

```text
Checkout
   |
   v
Verify architecture and Swift tools
   |
   v
Resolve pinned SwiftPM dependencies
   |
   v
Install SwiftLint
   |
   v
Scripts/validate-release-readiness.sh
   |
   +-- debug and release builds
   +-- complete tests and release benchmarks
   +-- SwiftLint and swift-format strict checks
   +-- public symbol graphs
   +-- Markdown and local-link validation
   +-- JSON rule and duplicate audits
   +-- whitespace and implementation-marker audits
```

Both architecture jobs must pass. `fail-fast` is disabled so a failure on one architecture does not
hide evidence from the other.

## Release workflow

The manually dispatched `Release` workflow accepts an existing stable tag. It:

1. verifies the tag matches `VERSION`;
2. runs release readiness and command smoke tests on native Apple Silicon and Intel runners;
3. downloads artifacts from the draft GitHub Release;
4. validates checksums, signatures, archive structure, universal architecture, and formula SHA;
5. creates GitHub build-provenance attestations; and
6. publishes the draft only after every required job succeeds.

Publication credentials are limited to the publish job. Its `attestations`, `artifact-metadata`,
`contents`, and `id-token` write permissions are the minimum set used by artifact attestation and
release publication. Normal CI has read-only repository permissions.

## Determinism

The readiness summary uses a fixed check order and omits wall-clock durations. Discovery and audit
inputs are sorted. Benchmark timing remains diagnostic and machine-dependent; pass/fail is based on
correct deterministic output and the documented broad regression guard, not cross-machine timing.

Generated logs and symbol graphs stay under `.build/`, which is ignored by Git.

## Offline boundary

After the pinned SwiftPM dependency and developer tools are present, readiness validation does not
contact the network. The following CI steps inherently require network access:

- checking out the repository;
- fetching a missing SwiftPM dependency;
- installing SwiftLint on a clean runner;
- downloading draft release assets; and
- publishing releases and attestations.

Owly analysis itself remains offline.

## Local parity

Run the primary gate locally:

```bash
Scripts/validate-release-readiness.sh
```

For release artifact and publication checks, follow [Release Guide](RELEASE.md). A local pass is
necessary but does not replace native Intel, native Apple Silicon, Homebrew, or published-asset QA.

## Failure handling

The script continues through independent checks and prints one stable summary. Detailed command
output is retained under `.build/release-readiness/logs/`. Fix the first causal failure, rerun the
complete pipeline, and do not suppress a check solely to publish a release.
