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
