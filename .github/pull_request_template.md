## Summary

Describe the user-visible outcome and why this change belongs in Owly.

## Scope and compatibility

- [ ] The change is focused and preserves documented dependency directions.
- [ ] Existing command names, exit codes, and versioned schemas remain compatible, or the required
      compatibility plan is linked.
- [ ] No private filesystem data, credentials, generated local reports, or unrelated files are
      included.

## Testing

- [ ] `swift build` passes without warnings.
- [ ] `swift test` passes.
- [ ] New or changed behavior has focused success, failure, and deterministic-ordering coverage.
- [ ] Relevant snapshots remain stable or their intentional changes are explained below.
- [ ] `Scripts/validate-release-readiness.sh` passes when the change is release-bound.

## Documentation

- [ ] User-facing behavior and examples are documented.
- [ ] New or renamed documents are linked from `docs/README.md`.
- [ ] Local Markdown links and headings pass the documentation audit.
- [ ] `CHANGELOG.md` is updated when the change affects a release or public contract.

## Performance

- [ ] The change adds no filesystem pass, runtime reparsing, or unnecessary allocation.
- [ ] Relevant deterministic benchmarks were run for performance-sensitive code.
- [ ] Any measured regression or optimization is documented in `docs/PERFORMANCE.md`.
- [ ] No concurrency was introduced solely to improve a microbenchmark.

## Safety review

- [ ] Cleanup remains dry-run by default and apply-time revalidation is preserved.
- [ ] Unknown data remains unknown when evidence is insufficient.
- [ ] Rule changes protect configuration, credentials, projects, and persistent user data.

## Validation notes

List commands run, platform details, relevant benchmark observations, and any intentionally deferred
manual checks.
