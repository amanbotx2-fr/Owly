# Persistent Configuration

Owly loads an optional YAML configuration from:

```text
~/.config/owly/config.yaml
```

The file is read once when the CLI starts. The validated result is immutable for that process;
Owly does not watch the file, reread it during scans, use the network, or run a configuration
daemon. If the file is absent, built-in defaults preserve the previous CLI behavior.

## Complete example

```yaml
theme: auto

report:
  default: html
  html:
    theme: auto
    open: false

output:
  color: auto
  progress: true
  unicode: true
  timestamps: false

logging:
  level: error

analytics:
  enabled: true
  applicationLimit: 10

explain:
  verbose: false

packs:
  enabled: true

customRules:
  enabled: true

validation:
  strict: true
```

`report.default` accepts `markdown`, `json`, `csv`, or `html`. Themes accept `auto`, `light`, or
`dark`; color accepts `auto`, `always`, or `never`; and logging accepts `error`, `warning`, `info`,
`debug`, or `trace`. `analytics.applicationLimit` must be between 1 and 1,000.

## Precedence

Owly resolves settings in this order, from highest to lowest priority:

1. command-line flags;
2. supported environment variables;
3. `config.yaml`;
4. built-in defaults.

Supported environment variables are:

| Variable | Configuration key | Accepted values |
| --- | --- | --- |
| `OWLY_THEME` | `theme` | `auto`, `light`, `dark` |
| `OWLY_LOG_LEVEL` | `logging.level` | `error`, `warning`, `info`, `debug`, `trace` |
| `OWLY_REPORT_THEME` | `report.html.theme` | `auto`, `light`, `dark` |
| `OWLY_PROGRESS` | `output.progress` | `true`/`false`, `1`/`0`, `yes`/`no`, `on`/`off` |
| `OWLY_COLOR` | `output.color` | `auto`, `always`, `never` |

For example, `owly report --html report.html --theme light` overrides both
`OWLY_REPORT_THEME=dark` and the file setting. `--verbose` overrides the configured log level with
`debug` for that invocation.

## Commands

```bash
owly config                  # same as `config show`
owly config show
owly config path
owly config edit
owly config validate
owly config get report.html.theme
owly config set report.html.theme dark
owly config unset report.html.theme
owly config reset
```

`set`, `unset`, and `reset` update the file atomically. They never mutate the current process's
startup snapshot, so changes take effect on the next Owly invocation. `edit` creates a canonical
default file when necessary and opens it with the default macOS editor. `reset` removes only
Owly's configuration file; it does not touch rules, packs, reports, or analysis data.

## Validation

Run validation without storage analysis:

```bash
owly config validate
```

Unknown keys and sections produce warnings for forward compatibility. Invalid enums, wrong scalar
types, duplicate keys, malformed YAML, invalid UTF-8, and out-of-range values are errors. Errors
prevent regular commands from starting, but `config show`, `path`, `edit`, `validate`, and `reset`
remain available so the file can be diagnosed or repaired. Diagnostics are sorted by source line,
key, severity, and stable diagnostic code.

Owly reuses the dependency-free YAML scalar and mapping parser used by custom rules. Configuration
supports the documented mapping hierarchy only; YAML anchors, aliases, tagged values, multiline
scalars, and sequences are intentionally unsupported.

## Determinism and performance

The native reader performs at most one configuration-file read per process. Parsing, validation,
and environment resolution happen once before command execution. All later reads are in-memory
value access with no locking or filesystem calls. The file model, diagnostics, effective model,
and runtime CLI context are immutable and `Sendable`.
