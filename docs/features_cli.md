# features_cli.md

# Owly CLI Capabilities

> Version: CLI v1
> Status: Planning

---

# Philosophy

Owly is a storage intelligence CLI.

It doesn't just tell users what is taking space.

It explains:

- What it is
- Who created it
- Why it exists
- Whether it is safe
- What happens if it is removed

Every command should help the user understand their Mac better.

---

# V1 (Must Have)

These features define Owly.

---

## 1. Scan

Command

```bash
owly scan
```

Purpose

Perform a complete storage scan.

Outputs

- Total storage
- Used storage
- Free storage
- Largest directories
- Scan duration

Options

```bash
owly scan

owly scan --json

owly scan --pretty

owly scan ~/Downloads

owly scan --path ~/Downloads

owly scan --quiet

owly scan --verbose

owly scan --no-color
```

---

## 2. Doctor

Command

```bash
owly doctor
```

Purpose

Analyze the Mac and provide actionable recommendations.

Example

- Low disk space
- Large caches
- Old developer files
- Recoverable storage
- Health summary

This should become Owly's flagship command.

---

## 3. Explain

Command

```bash
owly explain <path>
```

Purpose

Explain any file or folder.

Should answer

- What is this?
- Which application owns it?
- Why does it exist?
- Can I delete it?
- What happens if I delete it?
- Confidence level

Example

```bash
owly explain ~/Library/Developer/Xcode/DerivedData
```

---

## 4. Search

Command

```bash
owly search <keyword>
```

Purpose

Search known applications or technologies.

Example

```bash
owly search docker

owly search whatsapp

owly search cursor
```

Returns

- Matching folders
- Storage usage
- Safety information

---

## 5. Rules

Command

```bash
owly rules
```

Purpose

List every supported application.

Example

Docker

Xcode

Cursor

WhatsApp

Android Studio

Node

Flutter

Steam

Adobe

Spotify

etc.

---

## 6. Clean

Command

```bash
owly clean
```

Purpose

Safely recover storage.

Features

Interactive cleanup

Dry run

Confirmation

Recovery estimate

Cleanup report

Safety checks

Options

```bash
owly clean

owly clean --dry-run

owly clean --interactive
```

---

## 7. Version

```bash
owly version
```

Displays

- CLI version
- Rules version
- Database version

---

## 8. Config

```bash
owly config
```

Configure

- Scan depth
- Output format
- Theme
- AI
- Notifications

---

# V1.5

After first public release.

---

## Timeline

```bash
owly timeline
```

Storage growth.

Daily.

Weekly.

Monthly.

---

## History

```bash
owly history
```

View previous scans.

---

## Compare

```bash
owly compare
```

Compare

Today

vs

Last week

---

## Watch

```bash
owly watch
```

Continuously monitor storage changes.

Powered by

FSEvents.

---

## Stats

```bash
owly stats
```

Interesting metrics.

Examples

Largest apps

Largest caches

Fastest growing folders

Storage trends

---

## Export

```bash
owly export
```

Export reports.

JSON

Markdown

CSV

---

# Future

---

## Ask

```bash
owly ask
```

Natural language.

Example

Why is my storage full?

---

## Monitor

Background daemon.

Tracks storage changes.

---

## Report

Weekly reports.

---

## Menu Bar Integration

Future GUI support.

---

## Finder Extension

Context menu support.

---

## Raycast Extension

Search storage directly from Raycast.

---

## Homebrew Analytics

Anonymous optional usage metrics.

---

## Plugin System

Support third-party plugins.

Example

Docker Plugin

Unity Plugin

JetBrains Plugin

Android Plugin

---

# Intelligence Features

Owly should understand

✅ Docker

✅ Xcode

✅ Cursor

✅ VS Code

✅ Android Studio

✅ Flutter

✅ Node

✅ npm

✅ pnpm

✅ Bun

✅ Homebrew

✅ Python

✅ Conda

✅ Ollama

✅ LM Studio

✅ WhatsApp Desktop

✅ Telegram

✅ Discord

✅ Adobe

✅ Steam

✅ Spotify

More applications will be added over time.

---

# Output Modes

Human

```bash
owly doctor
```

Machine

```bash
owly doctor --json
```

Pretty

```bash
owly doctor --pretty
```

Quiet

```bash
owly doctor --quiet
```

---

# Safety Principles

Owly never deletes anything automatically.

Owly always explains every recommendation.

Every cleanup includes

- Reason
- Risk level
- Recovery estimate
- Impact

Users stay in complete control.

---

# Long-Term Vision

Owly should become the most trusted storage intelligence CLI for macOS.

The goal is not to build another cleaner.

The goal is to build the tool developers trust before deleting a single file.
