# Owly v2 — Roadmap & Tasks

> **Status:** Historical roadmap (completed for v2.0.0)
>
> Owly v1.0.0 established a stable, production-quality foundation with deterministic storage analysis, reporting, cleanup planning, Homebrew distribution, and comprehensive documentation.
>
> **v2 is not a rewrite.**
>
> The StorageCore architecture is considered mature and stable. The primary goal of v2 is to make Owly significantly more useful in real-world environments by expanding its knowledge base and improving the overall user experience without sacrificing determinism.

---

# Guiding Principles

## Preserve Stability

The following components should remain stable unless a critical bug is discovered.

- StorageCore
- Scanner
- Tree Engine
- Rule Engine
- Intelligence Engine
- StorageEngine
- CLI architecture
- JSON schemas
- Existing commands
- Exit codes

No breaking changes.

---

# Vision

Owly should become the most intelligent storage analysis tool available for macOS.

Instead of simply showing file sizes, it should understand:

- what the files belong to
- why they exist
- whether they are safe to remove
- how much storage can actually be recovered
- how confident Owly is about every recommendation

---

# Priority 1 — Knowledge Base Expansion (Highest Priority)

## Goal

Transform Owly from an engine with a small rule set into a comprehensive storage knowledge platform.

Current issue:

```
Analyzed nodes: 0
Unknown nodes: 286190
```

Target:

```
Analyzed nodes: 260000+

Recognized applications: 150+

Recoverable storage:
18.3 GB

Top recommendations:

Chrome Cache
Xcode DerivedData
Docker Images
Node Cache
Flutter Cache
```

---

# Rule Pack Categories

---

## Browsers

Support:

- Google Chrome
- Chromium
- Microsoft Edge
- Brave
- Firefox
- Safari
- Arc Browser

Recognize:

- Cache
- GPU Cache
- Shader Cache
- Crash Reports
- Cookies
- Session Data
- Downloads
- Temporary Storage

Classify:

- Safe
- Review
- Keep

---

## Apple Development

Support:

- Xcode
- Simulator
- DerivedData
- Archives
- SwiftPM Cache
- Device Support
- Documentation Cache

Estimate:

- Recoverable size
- Build artifacts
- Active development files

---

## Developer Tools

Support:

- VS Code
- Cursor
- Windsurf
- JetBrains IDEs
- Android Studio
- Eclipse

Recognize:

- Extension cache
- Workspace cache
- Logs
- Temporary indexes

---

## Package Managers

Support:

- Homebrew
- npm
- pnpm
- yarn
- bun
- pip
- uv
- poetry
- conda
- cargo
- Maven
- Gradle

Recognize:

- Package cache
- Download cache
- Build cache
- Temporary artifacts

---

## Docker & Containers

Support:

- Docker Desktop
- Podman
- Colima
- Lima

Recognize:

- Images
- Volumes
- Build cache
- Containers
- Logs

Estimate reclaimable storage.

---

## Flutter / Android

Support:

- Flutter SDK cache
- pub cache
- Gradle cache
- Android SDK temp files
- Emulator data

---

## AI / ML Tools

Support:

- Ollama
- LM Studio
- Hugging Face
- ComfyUI
- Stable Diffusion
- Automatic1111
- Diffusers

Recognize:

- Models
- Cache
- Downloads
- Temporary files

---

## Media Software

Support:

- Adobe Creative Cloud
- Premiere Pro
- Photoshop
- After Effects
- DaVinci Resolve
- Final Cut Pro
- Logic Pro

Recognize:

- Render cache
- Proxy media
- Temporary exports

---

## Communication Apps

Support:

- Discord
- Slack
- Teams
- Telegram
- WhatsApp

Recognize:

- Media cache
- Temporary files
- Logs

---

## Cloud Storage

Support:

- iCloud Drive
- Dropbox
- OneDrive
- Google Drive
- Synology Drive

Identify:

- Local cache
- Offline copies
- Sync artifacts

---

## Gaming

Support:

- Steam
- Epic Games
- Heroic
- Battle.net

Recognize:

- Shader cache
- Download cache
- Temporary files

---

## Python Ecosystem

Support:

- Virtualenv
- venv
- Conda
- Poetry
- uv

Recognize:

- Environment cache
- Package cache

---

## Miscellaneous

Support:

- Spotify
- Zoom
- OBS
- VMware
- Parallels
- UTM

---

# Priority 2 — Explainability

Current:

```
Recommendation:

Safe
```

Future:

```
Recommendation

Safe to Clean

Matched Rule

chrome_cache

Application

Google Chrome

Reason

Browser cache directory.

Confidence

99%

Estimated Recovery

1.42 GB

Risk

Low

Why?

Cache files are automatically regenerated.
```

Every recommendation should answer:

- What?
- Why?
- How?
- Confidence?
- Risk?
- Recovery?

---

# Priority 3 — Custom Rule Support

Allow users to create their own rules.

Example:

```
~/.config/owly/rules/
```

Capabilities:

- override rules
- add rules
- disable rules

No recompilation required.

---

# Priority 4 — Rule Packs

Support installable rule collections.

Examples:

```
owly-rules-dev

owly-rules-design

owly-rules-ai

owly-rules-video

owly-rules-gaming
```

This keeps the core lightweight while allowing specialized knowledge.

---

# Priority 5 — Rule Validation

Create validation tooling.

Example:

```
owly validate-rules
```

Checks:

- duplicate identifiers
- invalid schema
- conflicting priorities
- unreachable rules

---

# Priority 6 — Interactive Terminal Mode

Optional interactive mode.

Example:

```
owly doctor
```

Display:

```
Chrome Cache

1.3 GB

Safe

↓

Select action

Explain

Ignore

Export

Preview Cleanup
```

Navigation:

- keyboard
- arrows
- enter
- search

---

# Priority 7 — Configuration Improvements

Support persistent configuration.

Examples:

```
owly config set color auto

owly config set progress true

owly config set log-level warning

owly config set report markdown
```

---

# Priority 8 — Performance Improvements

Continue optimization.

Goals:

- lower allocations
- faster rule matching
- faster cache lookup
- improved parallel traversal

Only if measurable improvements exist.

---

# Priority 9 — Better Reports

HTML reports.

Interactive reports.

Charts.

Treemap visualization.

Timeline.

Largest directories.

---

# Priority 10 — Rule Analytics

Display:

```
Applications detected

Chrome

VS Code

Docker

Xcode

Flutter

Node

Homebrew
```

Summary:

```
Recognized Applications

18

Recognized Rules

142

Unknown Nodes

4%

Coverage

96%
```

---

# Priority 11 — Plugin Architecture (Long-Term)

Allow external plugins.

Example:

```
owly plugin install docker

owly plugin install flutter

owly plugin install adobe
```

Plugins provide:

- additional rules
- custom reports
- additional analyzers

---

# Priority 12 — Documentation

Expand documentation.

Add:

- rule authoring guide
- architecture diagrams
- plugin guide
- API reference
- JSON schema documentation

---

# Things We Will NOT Build

- AI-powered recommendations
- Telemetry
- User accounts
- Cloud synchronization
- Background daemon
- Electron rewrite
- Automatic deletion without explicit confirmation
- Hidden cleanup behavior

Owly should remain:

- deterministic
- transparent
- explainable
- privacy-first
- offline-first

---

# Success Criteria for v2

Owly should be able to recognize the majority of storage consumed by a modern macOS developer workstation.

Example output:

```
Storage Analysis

Applications Recognized

Google Chrome
VS Code
Xcode
Docker
Homebrew
Flutter
Node.js
Android Studio
Ollama

Coverage

97%

Recoverable

21.4 GB

Top Recommendations

✓ Chrome Cache
1.8 GB

✓ Xcode DerivedData
7.6 GB

✓ Docker Builder Cache
5.3 GB

✓ Flutter pub Cache
1.4 GB

⚠ Large Downloads Folder
Review

⚠ Old Simulator Images
Review
```

---

# Definition of Done

Owly v2 is complete only when:

- 150+ high-quality storage rules are implemented.
- Unknown node percentage is drastically reduced.
- Recommendations include detailed explanations.
- Users can add custom rule packs.
- Rule validation tooling is available.
- Documentation for rule development is complete.
- Interactive features remain optional and do not compromise scripting.
- All existing tests continue to pass.
- Performance remains equal to or better than v1.0.0.
- No breaking changes are introduced.

---

# Long-Term Goal

Owly should become the **definitive storage intelligence platform for macOS**, capable of understanding the storage footprint of modern developer tools, creative software, browsers, AI applications, package managers, and everyday applications while remaining deterministic, explainable, privacy-first, and completely offline.
