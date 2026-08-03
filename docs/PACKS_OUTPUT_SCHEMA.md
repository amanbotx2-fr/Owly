# Rule Packs Output Schema

`owly packs --json` emits the versioned, deterministic inventory of Rule Packs discovered during
`StorageEngine` initialization. It never scans storage and does not alter the existing scan,
doctor, explain, search, clean, report, or rule-validation JSON schemas.

## Version 1

```json
{
  "schemaVersion": 1,
  "command": "packs",
  "packsDirectory": "/Users/example/.local/share/owly/packs",
  "currentOwlyVersion": "2.0.0",
  "installedPacks": 1,
  "compatiblePacks": 1,
  "packRules": 2,
  "packs": [
    {
      "directory": "ai",
      "id": "owly-rules-ai",
      "name": "AI & Machine Learning",
      "version": "1.0.0",
      "description": "Rules for local AI tooling.",
      "author": "Owly contributors",
      "license": "MIT",
      "homepage": "https://example.com/owly-rules-ai",
      "minimumOwlyVersion": "1.0.0",
      "rules": 2,
      "status": "compatible",
      "loadedFiles": [
        "lmstudio.yaml",
        "ollama.yaml"
      ],
      "diagnostics": []
    }
  ],
  "diagnostics": []
}
```

## Ordering

- `packs` follows literal installed-directory order.
- `loadedFiles` follows literal filename order within the pack's direct `rules/` directory.
- diagnostics retain deterministic manifest, file, rule, and parser order.
- JSON object keys are emitted in sorted order by Owly's shared `JSONPrinter`.

## Status

| Value | Meaning |
| --- | --- |
| `compatible` | Manifest and complete rule collection validated; rules are active |
| `incompatible` | `minimumOwlyVersion` is newer than the running Owly version; no rules are active |
| `invalid` | Manifest, layout, or rule validation failed; no rules are active |

Unknown manifest fields generate warning diagnostics and do not change a compatible status. Any
error makes the pack atomic: none of that pack's rules are loaded, while other compatible packs
continue.

## Compatibility

Version 1 fields are additive to a command introduced with Rule Packs. Future versions will use a
new `schemaVersion` when required. Other Owly command schemas remain unchanged.
