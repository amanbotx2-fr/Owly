# Owly HTML Report

Version: 1

Owly can render one completed storage analysis as a standalone HTML document:

```bash
owly report --html storage-report.html
```

The document is a presentation artifact, not a new analysis path. Owly performs the same single
`StorageEngine.analyze(path:)` call used by the existing report command, builds immutable reporting,
analytics, attribution, and explanation projections in memory, and renders them once. It does not
rescan paths, reevaluate rules, regenerate intelligence, or execute cleanup.

## Command

```bash
owly report --html report.html
owly report --html ~/Desktop/report.html
owly report --html report.html --open
owly report --html report.html --theme dark
owly report --html report.html --theme light
owly report --html report.html --theme auto
```

`--html` accepts the destination path directly. It is mutually exclusive with `--markdown`,
`--json`, `--csv`, and `--output`. `--open` opens the successfully written file with the macOS
default application. `--theme` accepts `auto`, `light`, or `dark` and defaults to `auto`.

The existing Markdown, JSON, and CSV behavior is unchanged. In particular, the version-one report
JSON schema documented in `docs/REPORT_OUTPUT_SCHEMA.md` has no new fields.

## Document Structure

Every HTML report contains these semantic sections in stable order:

1. Overview
2. Storage Summary
3. Application Breakdown
4. Largest Recoverable Items
5. Rule Analytics
6. Storage Attribution
7. Warnings

The overview records the scanned path, scan completion time, generation time, Owly version, total
and recoverable storage, coverage, recognized applications, matched rules, and unknown storage.
Application details combine the existing attribution categories with existing deterministic
explanations. The recoverable list contains at most ten existing `Safe to Clean` explanations,
ordered by recoverable bytes descending, full path ascending, then rule identifier ascending.

Warnings are copied from the completed scanner diagnostics and ordered by path, filesystem API,
and reason. HTML rendering never performs a filesystem operation.

## Embedded Assets

The output is one UTF-8 file. It embeds:

- all CSS in a `<style>` element;
- lightweight search and expand/collapse behavior in one inline script; and
- accessible SVG charts generated from already-aggregated values.

There are no external stylesheets, fonts, images, frameworks, CDNs, requests, analytics, or
telemetry. A restrictive Content Security Policy blocks network connections and remote resources.
The report remains usable offline and can be archived or attached without an asset directory.

## Charts

The renderer produces three dependency-free inline SVG views:

- a recommendation-distribution donut;
- a stacked storage-classification bar; and
- a top-application storage bar chart.

Charts are presentation only. They do not aggregate source records. Each SVG includes a title,
description, image role, and text alternative derived from the same completed values shown in the
report.

## Themes and Responsive Layout

The light and dark palettes use CSS custom properties and system fonts. `auto` follows the
browser's `prefers-color-scheme` setting. The selected theme is embedded as document metadata, so
rendering remains deterministic.

The layout adapts at tablet and mobile widths. Cards and detail grids collapse vertically, long
paths wrap, and controls remain keyboard reachable. The page itself does not require horizontal
scrolling.

## Search and Application Details

Application cards use native `<details>` elements and are collapsed initially. Native controls
provide keyboard navigation, while the embedded buttons offer deterministic expand-all and
collapse-all actions.

Search filters precomputed application, rule, and recommendation text in place. It performs no
network or filesystem work. Matching application details open automatically, and an `aria-live`
status reports the number of visible entries.

## Print and PDF

The print stylesheet removes interactive controls and shadows, expands application details, avoids
breaking cards across pages where practical, and preserves high-contrast text. Use the browser's
Print command to create a portable PDF; Owly does not require a separate PDF renderer.

## Accessibility

Reports provide:

- semantic header, navigation, main, section, article, definition-list, and footer elements;
- a logical heading hierarchy;
- a skip link;
- visible keyboard focus;
- native keyboard-operable disclosure controls;
- explicit labels and live search status;
- accessible SVG titles and descriptions; and
- palettes designed for readable contrast in light, dark, and print modes.

All analysis-provided strings are HTML-escaped before entering markup or attributes.

## Determinism

For identical analysis data, generation time, runtime rule report, theme, and Owly version, the
renderer emits byte-identical HTML. It uses no random identifiers, locale-dependent ordering,
wall-clock reads, or remote content. Dates are rendered as UTC ISO 8601 and numeric SVG values use
the POSIX locale.

## Performance

HTML projection and rendering are linear in the analyzed-node and emitted-application counts,
apart from existing deterministic sorts over aggregate collections. The pipeline retains the
completed analysis and rendered string in memory and performs one final atomic file write.

The deterministic performance fixture covers 10, 100, 1,000, 10,000, and 100,000 analyzed nodes.
See `docs/PERFORMANCE.md` for measured diagnostic baselines and interpretation guidance.
