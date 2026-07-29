# Owly CLI User Experience

Version: 1

This document defines Owly's human-facing terminal conventions. It does not change command names,
exit codes, analysis behavior, cleanup safety, or any versioned JSON schema.

## Terminal Structure

Human-readable command output follows one layout:

1. `Owly <Command>` title
2. concise outcome line
3. named sections separated by one blank line
4. aligned two-space-indented label/value rows
5. `•` bullets for actionable lists

The symbols `✓`, `⚠`, `✖`, and `ℹ` mean success, warning, failure, and information. They are
lightweight Unicode symbols rather than emoji.

Quiet output remains one deterministic line. Verbose output appends diagnostics after the normal
report. Report documents remain renderer-owned Markdown, JSON, or CSV and never receive terminal
styling.

## Semantic Colors

Owly uses ANSI colors only for interactive terminal output:

| Meaning | Color |
| --- | --- |
| Success and safe outcomes | Green |
| Warnings and review decisions | Yellow |
| Failures and critical findings | Red |
| Titles, sections, and information | Blue |
| Paths, metadata, bullets, and exit codes | Gray |

`--no-color` and `--color never` always disable styling. `--color always` explicitly enables it.
Automatic mode checks the destination stream independently: success uses stdout capability and
failure uses stderr capability. Redirected streams receive plain text. JSON and report documents
never contain ANSI escape sequences.

## Error Contract

Terminal failures contain:

- a short error title;
- a safe explanation of what happened;
- the affected path or resource, when known;
- concrete recovery suggestions; and
- the unchanged typed exit code.

Raw Swift errors, stack traces, module names, and filesystem implementation details are never
included. Machine-readable errors retain the existing deterministic `OutputDocument` shape and
existing message contract.

## Progress Contract

Interactive scanning uses a five-line transient display:

```text
Scanning... [██████████░░░░░░░░░░░░░░] 42%
Folders : 523
Files   : 13,492
Size    : 1.4 GiB
Elapsed : 3.2 s
```

The production writer:

- writes only to an interactive stderr;
- coalesces work updates and enforces a 100 ms redraw interval;
- serializes concurrent callbacks;
- clears all five lines after success or failure; and
- is replaced with a no-op writer for quiet and JSON modes.

Command lifecycle logs occur outside the transient progress lifetime so the display cannot
overwrite them.

## Structured Logging

Log records use a deterministic format:

```text
[debug] command.started command=scan
```

Supported levels, from least to most verbose, are:

- `error`
- `warning`
- `info`
- `debug`
- `trace`

The default threshold is `error`. `--verbose` selects `debug`. `OWLY_LOG_LEVEL` overrides the
threshold with any supported value; invalid values produce a typed usage error. Metadata keys are
sorted and embedded line breaks are sanitized.

Logging is written to stderr and never becomes part of a command response. JSON mode disables all
logging, including environment-requested trace output.

## Help Contract

Every registered command provides:

- Overview
- Description
- Usage
- Examples
- Arguments, when applicable
- Options
- Output
- Exit Codes

Exact help snapshots cover `scan`, `doctor`, `explain`, `search`, `clean`, `report`, `rules`,
`config`, and `version`.

## Compatibility

Phase 15 changes terminal presentation only. The following remain unchanged:

- StorageCore and every analysis engine
- command names and arguments
- exit-code mappings
- versioned Scan, Doctor, Explain, Search, Clean, and Report JSON schemas
- report renderer schemas
- cleanup selection, revalidation, and execution behavior
