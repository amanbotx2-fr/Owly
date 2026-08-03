# Screenshot Sources

The SVG files in this directory are deterministic, privacy-safe terminal compositions for the
Owly README. They use the current terminal vocabulary and sanitized sample paths.

PNG files are generated at 1440×900 for consistent GitHub rendering:

```bash
magick scan-progress.svg scan-progress.png
magick doctor-explain.svg doctor-explain.png
magick clean-report.svg clean-report.png
```

Both source SVGs and rendered PNGs are intentionally versioned release documentation.

## Owly v2 release assets

The v2 gallery uses deterministic SVG compositions derived from the sanitized fixture under
[`examples/`](../../examples/README.md). SVG keeps text accessible, scales cleanly on GitHub, and
allows exact source review.

| View | Asset | Reproduction command |
| --- | --- | --- |
| Scan | [v2-scan.svg](v2-scan.svg) | `owly scan ~/Library` |
| Applications | [v2-applications.svg](v2-applications.svg) | `owly applications` |
| Explain | [v2-explain.svg](v2-explain.svg) | `owly explain ~/Library/Developer/Xcode/DerivedData` |
| Report | [v2-report.svg](v2-report.svg) | `owly report --markdown --output report.md` |
| HTML report | [v2-html-report.svg](v2-html-report.svg) | `owly report --html report.html --theme auto` |

## Asset requirements

When updating a release composition:

1. use the deterministic fixture values in [`examples/`](../../examples/README.md);
2. capture at 1200×675 or another consistent 16:9 high-resolution size;
3. use one terminal theme, font, width, and color configuration;
4. replace usernames, project names, volume names, and timestamps;
5. confirm no credential, cookie, token, or private rule path is visible;
6. preserve an SVG or other editable source when practical; and
7. update the README alt text if the composition changes materially.

Documentation assets are not proof that manual platform QA passed. Record manual Apple Silicon and
Intel results separately in the release checklist.
