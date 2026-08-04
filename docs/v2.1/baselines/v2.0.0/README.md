# Owly v2.0.0 Baseline Artifacts

These files freeze the v2.0.0 compatibility surface for v2.1 development.
They contain deterministic synthetic data only.

## Contents

| Artifact | Purpose |
| --- | --- |
| `command-help.txt` | Exact root and top-level command help |
| `version.txt` | Root, terminal, and JSON version output |
| `json/` | Representative version-one command documents |
| `reports/` | Representative Markdown, standalone HTML, and CSV output |
| `bundled-rules.tsv` | Canonical fingerprint of every v2.0 bundled rule |
| `public-api.txt` | Canonical `StorageCore` public symbol-graph digest |
| `performance.json` | v2.0 deterministic performance measurements and methodology identifiers |
| `manifest.json` | Expected hashes and aggregate baseline metadata |

The report snapshots were copied byte-for-byte from the deterministic v2.0
release examples. The source examples remain unmodified.

## Validation

Run from the repository root:

```bash
Scripts/validate-v2.1-baselines.sh
```

The validator checks artifact hashes, JSON syntax and schema versions, command
help, version output, report examples, bundled-rule fingerprints and counts,
and the canonical public API digest.

Do not refresh a baseline merely to make a failure disappear. First classify
the difference using the
[Compatibility Checklist](../../COMPATIBILITY_CHECKLIST.md). The v2.0 baseline
must continue to describe v2.0 even after additive v2.1 artifacts are added.
