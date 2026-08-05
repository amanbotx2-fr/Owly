# Owly Performance Validation

Version: 1

Phase 14 establishes repeatable measurement and regression infrastructure. It does not change
Owly's commands, output schemas, filesystem behavior, cleanup policy, or concurrency model.

## Benchmark Methodology

Benchmarks live in the dedicated `PerformanceTests` Swift Package test target. They use monotonic
`DispatchTime` measurements and immutable `BenchmarkResult` values. Every measured operation
returns a stable FNV-1a checksum so the result is consumed and deterministic output can be
verified.

The representative dataset sizes are:

- 10 nodes or rules
- 100 nodes or rules
- 1,000 nodes or rules
- 10,000 nodes or rules
- 100,000 nodes or rules

Iteration counts decrease with dataset size to keep the complete suite practical:

| Dataset size | Iterations |
| ---: | ---: |
| 10 | 25 |
| 100 | 10 |
| 1,000 | 3 |
| 10,000 | 2 |
| 100,000 | 1 |

Timing excludes deterministic fixture construction. Throughput is the total number of nodes or
rules processed across all iterations divided by total measured time.

## Deterministic Fixtures

Synthetic trees always have the exact requested node count. They use:

- root path `/benchmark`;
- at most 100 deterministically named folders;
- deterministically named one-byte files distributed evenly across folders;
- fixed UUIDs and dates;
- one validated rule that classifies the root exactly and descendants by directory prefix; and
- stable nonmatching rules for resolution workloads.

The scanner benchmark runs the real `FileSystemScanner` traversal, task scheduling, progress
accounting, node construction, and folder aggregation. An internal entry-provider seam supplies
the synthetic hierarchy, so 100,000 physical files are not created. The production
`FileEnumerator` continues to use FileManager unchanged.

StorageEngine and command benchmarks use a deterministic scanner stub returning the completed
synthetic `ScanResult`. This isolates the façade and command layers from variable disk latency.

Rule analytics tests reuse completed immutable analyses. The large fixture contains 100,001
represented nodes and verifies complete, repeatable coverage and byte totals without creating
physical files.

Explainability tests also reuse completed immutable analyses. Their scaling fixture contains
10,000 matched nodes and verifies that one explanation is produced per stored intelligence value
in the same order, without creating files or invoking another engine stage.

Custom-rule startup benchmarks generate 500 deterministic YAML additions beside the 159 bundled
rules. The measured operation includes alphabetical discovery, one read and parse per file,
validation, merge, path compilation, and immutable registry indexing. Fixture creation is outside
the timed region.

Custom-rule validation benchmarks generate a separate 500-file YAML collection. The measured
operation includes discovery, one read and parse per custom file, bundled-parent loading, schema
validation, and merge evaluation. It excludes runtime-registry compilation and StorageEngine
initialization.

## Measured Targets

- Scanner orchestration
- Tree construction and indexing
- Rule compilation
- Rule-resource discovery, decoding, validation, compilation, and registry indexing
- Custom YAML discovery, validation, merge, compilation, and registry indexing at startup
- Custom YAML validation without runtime-registry compilation
- Rule resolution
- Intelligence generation
- `StorageEngine.analyze()`
- Scan command
- Doctor command
- Explain command
- Search command
- Clean dry-run command
- Cleanup planning
- Report document construction plus verbose Markdown, JSON, and CSV rendering

## Measurements

Each `PerformanceMetrics` value records:

- total wall-clock seconds;
- iteration count;
- processed logical units;
- units per second;
- average duration per iteration; and
- process-wide peak resident memory when `getrusage` is available.

Peak resident memory is a cumulative process value, not a per-benchmark allocation delta. The
complete initial debug run observed a process peak of approximately 687 MB after all 100,000-node
workloads. Memory results must therefore be compared only with runs that use the same target order.

## Rule Analytics Complexity

Terminal rule analytics builds one node-identifier lookup from existing intelligence, then visits
the immutable scan hierarchy once. Each node performs constant-time count, byte, application, and
rule-frequency updates. No filesystem call, path rescan, JSON parse, pattern compilation, match, or
precedence operation occurs.

For `N` represented nodes, `A` detected applications, and `R` matched rule identifiers:

- aggregation is `O(N)`;
- the intelligence lookup is `O(N)` space in the fully recognized case;
- application and rule counters use `O(A + R)` space; and
- bounded top-ten selection is `O(10A + 10R)`, which is linear.

Exclusive logical-byte attribution inspects each parent-child edge once while computing a folder’s
nonoverlapping contribution. A deterministic 100,001-node regression test completes two identical
analytics builds and verifies that unknown-node and byte totals remain exact. This functional
scaling guard supplements the existing timed benchmark target without changing its published
baseline table.

## Storage Attribution Complexity

Application attribution builds a node-identifier lookup over existing intelligence and visits each
immutable scan node once. Folder contributions use aggregate size minus immediate child aggregate
sizes, so the traversal never counts the same logical bytes twice. No filesystem, JSON parsing,
rule compilation, matching, precedence, or intelligence work occurs.

For `N` scan nodes, `M` matched analyses, `A` applications, `C` application/category pairs, and
`R` distinct application/rule pairs:

- indexing and aggregation are `O(N + M)` time;
- the intelligence index is `O(M)` space;
- application, category, and rule accumulators use `O(A + C + R)` space;
- application ordering is `O(A log A)`; and
- per-application category and rule ordering is `O(C log C + R log R)` overall.

The `storage-attribution` benchmark measures deterministic datasets from 10 through 100,000 nodes.
The command performs this projection only after `StorageEngine` returns, and scanning performance
is otherwise unchanged.

## Explainability Complexity

The terminal Explainability Engine consumes only existing `IntelligenceAnalysis` values.
Requested-path explanation performs a linear root-analysis lookup and then copies the selected
rule and intelligence metadata into one immutable value. Verbose scan explanation uses one `map`
over the stored analysis order.

For `M` matched nodes:

- explanation construction is `O(M)` time;
- constructed explanation storage is `O(M)` for verbose terminal output;
- requested-path explanation requires `O(1)` result storage; and
- formatting is linear in the number of explanations plus emitted text.

No filesystem call, node traversal, path normalization, JSON parse, pattern match, precedence
evaluation, intelligence generation, or recovery calculation occurs. Normal and quiet scans do
not construct per-node explanations. The 10,000-node deterministic test runs two builds and
compares every value and output position.

## HTML Report Complexity

The standalone HTML pipeline consumes one completed analysis. It reuses the existing report,
analytics, attribution, explainability, scanner-diagnostic, and cached rule-runtime projections;
it performs no scan, path lookup, rule evaluation, or network access. Projection and markup
generation are `O(N + E)` for `N` analyzed nodes and `E` emitted report entries, plus the stable
ordering already defined by those projections. The final UTF-8 file is written once.

An August 1, 2026 debug diagnostic on the Apple Silicon development host measured:

| Analyzed nodes | Average render | Node throughput | Process peak RSS |
| ---: | ---: | ---: | ---: |
| 10 | 1.052 ms | 9,508/s | 24.5 MB |
| 100 | 1.467 ms | 68,180/s | 25.3 MB |
| 1,000 | 6.333 ms | 157,901/s | 29.9 MB |
| 10,000 | 57.056 ms | 175,266/s | 64.3 MB |
| 100,000 | 631.840 ms | 158,268/s | 444.0 MB |

These are debug-test diagnostics, not release promises. The linear scaling shape and stable output
checksums are the relevant regression signals. The largest fixture intentionally retains the
completed analysis, immutable HTML projection, and final HTML string simultaneously.

## Initial Baseline

Collected July 29, 2026 on arm64 macOS 26.5.2 with Apple Swift 6.3.3. These are debug-build
diagnostic values in milliseconds per iteration; they are not release performance promises.

| Target | 10 | 100 | 1,000 | 10,000 | 100,000 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Scanner | 0.282 | 1.182 | 10.087 | 53.092 | 415.542 |
| Tree construction | 0.058 | 0.458 | 3.665 | 29.226 | 394.575 |
| Rule compilation | 0.114 | 0.952 | 7.799 | 74.320 | 759.838 |
| Rule resolution | 0.019 | 0.157 | 1.523 | 15.435 | 160.537 |

The July 31, 2026 debug validation sample processed 500 custom YAML files in an average of
`284.774 ms` per iteration, or approximately `1,756 files/second`. Filesystem cache state and debug
assertions affect this value; compare relative results on the same runner.
| Intelligence generation | 0.055 | 0.533 | 5.337 | 55.108 | 593.748 |
| StorageEngine analysis | 0.142 | 1.146 | 10.953 | 112.483 | 1,244.901 |
| Scan command | 5.637 | 6.603 | 17.190 | 124.385 | 1,309.153 |
| Doctor command | 5.522 | 6.480 | 16.638 | 120.006 | 1,282.128 |
| Explain command | 5.322 | 6.344 | 16.018 | 114.766 | 1,217.027 |
| Search command | 6.799 | 8.011 | 23.494 | 178.593 | 1,762.016 |
| Clean dry-run | 5.745 | 6.729 | 17.754 | 130.029 | 1,404.975 |
| Cleanup planning | 0.054 | 0.273 | 2.082 | 14.373 | 164.053 |
| Report generation | 0.744 | 4.582 | 43.081 | 427.907 | 4,273.601 |

The 100,000-unit results remain consistent with the expected scaling of each implementation.
Report generation is intentionally more expensive because one sample renders all three supported
formats and verbose per-node Markdown.

## Rule Registry Loading Baseline

The scalable rule-loader benchmark creates deterministic schema-version-two files before timing,
then measures the complete `RuleLoader.loadRegistry(in:)` path. The measurement includes recursive
discovery, file reads, JSON decoding, metadata and pattern validation, compilation, and immutable
index construction.

Collected July 29, 2026 on the same Apple Silicon development host using a release build:

| Rule files | Average registry load | Rules per second |
| ---: | ---: | ---: |
| 100 | 4.564 ms | 21,911 |
| 500 | 22.725 ms | 22,003 |

The benchmark performs ten iterations at each size and validates a stable consumed checksum.
Absolute results remain hardware-specific; the approximately linear scaling is the relevant
signal. Rule fixtures are created outside the measured interval.

The production knowledge-base benchmark loads the actual 159 bundled JSON resources: 39 browser
rules, 12 Apple Development rules, 22 third-party Developer Tools rules, 29 Package Managers
rules, 35 Containers & Virtualization rules, and 22 AI & Machine Learning rules. The Package
Managers coverage also reuses three Gradle rules already counted in the Developer Tools pack.
The benchmark validates complete metadata and 348 path patterns, compiles them, and constructs
the registry indexes. The previous 137-rule baseline averaged 9.906 ms over ten iterations
(13,830 rules per second). The July 30, 2026 release-mode run averaged 11.381 ms over ten
iterations (13,971 rules per second). Registry throughput improved while the production knowledge
base grew by 16.1%. This cost remains small compared with a real filesystem scan, and resolution
reuses compiled patterns without parsing them per node.

A second release-mode guard resolves all 159 rules against 100,000 synthetic nodes while emitting
a match for every node. The previous 137-rule baseline averaged 1,704.194 ms (58,679 nodes per
second). The current run averaged 1,896.534 ms (52,728 nodes per second). The 11.3% duration
increase accompanies 10.1% more compiled path patterns. This intentionally match-heavy workload
provides an upper-bound regression signal; adding the knowledge pack does not add a scan pass,
JSON parse, compilation step, or filesystem access during resolution.

### v2.1 Developer Ecosystem dataset

Milestone 2 grows the current bundled dataset from the frozen v2.0 baseline of 159 rules and 348
patterns to 182 rules and 384 patterns. The 23 additions are ordinary schema-v2 JSON resources;
they use the same one-time discovery, validation, pattern compilation, and immutable registry
indexes. No scan pass, runtime parser, path lookup, matcher branch, or concurrency mechanism was
added.

The existing production knowledge-base benchmarks now assert the 182-rule, 384-pattern dataset
and continue to measure registry construction plus 100,000-node resolution. The synthetic dataset
sizes, benchmark harness, regression thresholds, and v2.0 baseline artifacts remain unchanged so
results stay comparable across the additive knowledge-base change.

An August 5, 2026 release-mode same-process comparison resolved the identical 100,000-node tree
against the frozen 159-rule subset in 5,237 ms and the 182-rule registry in 6,109 ms. The measured
16.6% duration increase is broadly proportional to the 14.5% increase in rule count and confirms
that the expansion adds linear comparison work rather than a new pass or algorithmic regression.
Absolute durations are machine- and toolchain-specific; the same-process ratio and stable output
checksum are the useful signals.

## Regression Protection

Performance tests provide four safeguards:

1. Fixtures are compared for exact deterministic equality at every supported size.
2. Every sample must produce finite, positive throughput, a nonzero memory observation, and a
   stable consumed checksum.
3. A 120-second per-iteration ceiling catches catastrophic regressions without treating
   machine-specific microbenchmark noise as a functional failure.
4. `PerformanceReport.significantRegressions(comparedTo:allowedSlowdown:)` compares matching
   target and dataset throughput. Baseline and current reports must have equivalent environment
   metadata before comparison.

For continuous regression tracking, collect release reports on a fixed CI runner and flag a
slowdown only after repeated samples exceed the chosen tolerance. Do not compare absolute times
from different hardware or build configurations.

The complete functional suite remains the authoritative behavior guard. Existing command and JSON
snapshot tests run unchanged alongside the benchmarks.

## Running Benchmarks

On a macOS host with a complete Xcode XCTest installation:

```bash
swift test --filter PerformanceTests
```

Use an optimized build for release baselines:

```bash
swift test -c release --filter PerformanceTests
```

Run the normal test suite after any performance change:

```bash
swift test
```

## Optimization Decisions

No production optimization was introduced in Phase 14.

The initial results showed stable, approximately linear scaling and no benchmark-supported reason
to add concurrency, caching, alternate ordering, or new allocation complexity. The only
StorageCore change is an internal test injection seam for `FileEnumerator`; its production
FileManager path and observable behavior are unchanged.

The rule-system foundation adds one benchmark-supported allocation and parsing improvement:
registry loading retains patterns parsed during validation and passes them directly into compiled
rules. It does not validate and then reparse the same raw strings. Identifier, application, author,
category, and path-pattern indexes are constructed once and remain immutable. No concurrency or
cache invalidation behavior was introduced.

Custom-rule support extends that decision: `StorageEngine` prepares one merged `RuleRuntime` at
initialization and retains its compiled registry. Startup work is `O(B + C + P)`, where `B` is the
built-in rule count, `C` is the number of custom documents, and `P` is the total number of active
patterns. Identifier and pattern ownership checks use dictionaries. After initialization, scans
perform no custom-directory lookup, document parse, validation, merge, or pattern recompilation;
their traversal and matching complexity is unchanged.

Rule-validation benchmarks cover 500 deterministic YAML files. `validate-rules` performs one
discovery pass, one read and parse per custom file, and one dictionary-backed merge evaluation. It
loads bundled rules as parent metadata but does not compile or publish a runtime registry and does
not initialize `StorageEngine`. Complexity is `O(B + C + P)` for bundled rules, custom documents,
and declared patterns; memory is `O(B + C + P)`. No work carries into later scans.

Rule Pack benchmarks cover 25 deterministic packs containing 500 total YAML rules. Discovery is
one direct pass over the pack root and one direct pass over each `rules/` directory. Every manifest
and rule file is read and decoded once, semantic checks use dictionary-backed identifier and
pattern ownership indexes, and only the final merged runtime registry is compiled. Startup
complexity is `O(B + K + R + P)`, where `K` is installed packs, `R` is pack and custom rule
documents, and `P` is active patterns. `StorageEngine` caches the resulting registry and pack
report; scanning performs no pack filesystem access, parsing, validation, or compilation.

Persistent configuration performs one optional native file read, one dependency-free YAML parse,
one validation pass, and one environment-overlay pass during CLI startup. The immutable resolved
snapshot is retained in `CLIContext`; command execution and scanning perform no configuration-file
lookups, reparsing, synchronization, or background observation. Complexity is `O(K)` in the small
number of declared configuration keys and memory is `O(K)`. The test suite verifies the reader is
invoked exactly once and that concurrent consumers observe identical values.

Future optimization proposals must include:

- before and after results from the same environment;
- identical checksums and functional snapshots;
- an explanation of the affected complexity or allocation;
- results at all representative sizes; and
- evidence that the improvement exceeds normal run-to-run noise.

## Hardware-Independent Interpretation

Prefer:

- scaling shape as input grows by 10×;
- nodes or rules processed per second;
- relative before/after throughput on the same runner; and
- repeated medians in release builds.

Avoid:

- comparing debug and release values;
- comparing different Macs by raw duration;
- treating one sample as a release service-level objective; or
- lowering correctness, determinism, or safety for a benchmark score.

## Known Limitations

- Synthetic scanner results exclude native directory-enumeration and metadata syscall latency.
- The uniform tree does not model every real-world path length or directory distribution.
- Rule resolution uses a fixed compiled rule set so the measured variable is node count.
- Rule analytics has a deterministic large-fixture scaling guard but no hardware-specific timing
  threshold in the checked-in baseline.
- Explainability has a deterministic 10,000-node functional scaling guard but no independent
  hardware-specific timing baseline.
- HTML report peak memory includes the completed synthetic analysis, attribution and explanation
  projections, XCTest process, and complete rendered string; it is not the artifact size alone.
- Permission diagnostics add constant work per skipped descendant and one `O(k log k)` final sort
  over `k` skipped paths; they add no traversal, retries, or filesystem calls.
- Custom-rule startup timing includes local filesystem latency for up to 500 small documents and
  is intentionally excluded from scan-time throughput comparisons.
- Rule-validation timing includes bundled-parent loading and local reads for 500 custom documents;
  it is a command-startup measurement rather than scan throughput.
- Peak resident memory is process-wide and order-dependent.
- Debug baselines include assertion and test-runner overhead.
- Timing varies with thermal state, background work, and power mode.
- Benchmarks do not justify parallel scanning changes; concurrency remains unchanged.
