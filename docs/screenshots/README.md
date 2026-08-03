# Screenshot Sources

The SVG files in this directory are deterministic, privacy-safe terminal compositions for the
Owly README. They use the exact v1 terminal vocabulary and sanitized sample paths.

PNG files are generated at 1440×900 for consistent GitHub rendering:

```bash
magick scan-progress.svg scan-progress.png
magick doctor-explain.svg doctor-explain.png
magick clean-report.svg clean-report.png
```

Both source SVGs and rendered PNGs are intentionally versioned release documentation.

## Owly v2 release slots

The v2 release uses explicit placeholders until the final candidate is captured. This keeps README
navigation stable without presenting a development machine's paths as release evidence.

| View | Placeholder | Final capture command |
| --- | --- | --- |
| Scan | [v2-scan-placeholder.svg](v2-scan-placeholder.svg) | `owly scan ~/Library` |
| Applications | [v2-applications-placeholder.svg](v2-applications-placeholder.svg) | `owly applications` |
| Explain | [v2-explain-placeholder.svg](v2-explain-placeholder.svg) | `owly explain ~/Library/Developer/Xcode/DerivedData` |
| Report | [v2-report-placeholder.svg](v2-report-placeholder.svg) | `owly report --markdown --output report.md` |
| HTML report | [v2-html-report-placeholder.svg](v2-html-report-placeholder.svg) | `owly report --html report.html --theme auto` |

## Final capture requirements

Before replacing a placeholder:

1. use the deterministic fixture values in [`examples/`](../../examples/README.md);
2. capture at 1200×675 or another consistent 16:9 high-resolution size;
3. use one terminal theme, font, width, and color configuration;
4. replace usernames, project names, volume names, and timestamps;
5. confirm no credential, cookie, token, or private rule path is visible;
6. preserve an SVG or other editable source when practical; and
7. update the README alt text if the composition changes materially.

Placeholders are documentation assets, not proof that manual platform QA passed. Record manual
Apple Silicon and Intel results separately in the release checklist.
