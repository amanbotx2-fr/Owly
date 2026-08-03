# PLAN.md

> Status: Historical architecture plan; Owly CLI v2.0.0 complete
> Platform: macOS
> Primary Language: Swift
> UI: SwiftUI
> CLI: Swift Argument Parser

---

# Vision

Build the most trustworthy storage intelligence tool for macOS.

This is **not** another disk cleaner.

This is **not** another disk visualizer.

This is a storage intelligence engine that understands a Mac, explains where storage is going, and helps users safely recover space with confidence.

The project will consist of a shared engine that powers both a CLI and a native macOS application.

---

# Philosophy

The app should answer questions like:

• Why is my Mac full?
• What changed?
• What is safe to delete?
• What happens if I delete this?
• Which application owns this folder?
• How much can I safely recover?

instead of only showing

• Folder sizes

---

# Core Principles

- Native first
- Fast
- Lightweight
- Explain everything
- Never delete without explaining
- User always stays in control
- AI enhances knowledge, never replaces it
- Privacy first
- Works offline whenever possible

---

# Product Architecture

                 Shared Storage Engine

                        │
        ┌───────────────┴───────────────┐
        │                               │
      CLI                         Native macOS App
        │                               │
     Homebrew                      SwiftUI

One engine.

Multiple interfaces.

---

# Engine Components

## Scanner

Responsible for

- Walking filesystem
- Folder size calculation
- Parallel scanning
- Incremental rescans
- File metadata

---

## Knowledge Engine

Maps folders to applications.

Example

~/Library/Group Containers/group.net.whatsapp...

↓

WhatsApp Desktop

Contains

Downloaded media

Safe to delete

Recoverable

47 GB

---

## Rules Engine

Contains known rules for

- Docker
- Xcode
- Cursor
- VS Code
- Android Studio
- Flutter
- Node
- npm
- pnpm
- Homebrew
- Python
- Ollama
- LM Studio
- WhatsApp
- Telegram
- Discord
- Adobe
- Steam
- Spotify

Every rule includes

- owner
- purpose
- explanation
- risk level
- cleanup strategy
- recovery estimate

---

## Cleanup Engine

Responsible for

- Dry runs
- Safe cleanup
- Rollback information
- Confirmation
- Cleanup reports

Never delete blindly.

---

## Timeline Engine

Tracks

Daily storage growth.

Example

Monday

+18 GB

WhatsApp

Tuesday

+7 GB

Docker

Wednesday

+5 GB

Cursor

---

## Monitoring Engine

Uses FSEvents

Tracks changes continuously.

Avoids rescanning entire SSD.

---

## AI Layer

Used only when

Knowledge Engine cannot explain something.

Priority

Knowledge Database

↓

Rules

↓

AI

Never

AI

↓

Everything

---

# CLI

Commands planned

scan

doctor

explain

clean

timeline

watch

stats

search

apps

history

rules

version

config

---

## Example Commands

ducky scan

ducky doctor

ducky explain ~/Library/Caches

ducky clean --dry-run

ducky clean

ducky timeline

ducky stats

ducky search docker

ducky watch

---

# Native App

Features

Dashboard

Storage Overview

Recoverable Space

Application Breakdown

Timeline

Recommendations

Safe Cleanup

History

Settings

Knowledge Explorer

Search

---

# Feature Roadmap

## Phase 1

Storage Scanner

- Parallel scanner
- Folder sizing
- JSON output
- Human readable output

---

## Phase 2

Knowledge Database

Known folders

Known caches

Known applications

Risk ratings

Explanations

---

## Phase 3

CLI

scan

doctor

explain

clean

timeline

JSON output

---

## Phase 4

Cleanup

Safe deletion

Dry run

Recovery estimate

Cleanup reports

---

## Phase 5

Native GUI

SwiftUI

Beautiful dashboard

Interactive charts

Search

Timeline

---

## Phase 6

Background Monitoring

FSEvents

Automatic updates

Notifications

Storage growth alerts

---

## Phase 7

AI

Explain unknown folders

Summarize storage

Natural language queries

---

# Risk Levels

🟢 Safe

Temporary caches

Build artifacts

Derived data

Downloaded media

---

🟡 Review

Large user folders

Virtual environments

Downloads

---

🔴 Critical

System folders

macOS

User documents

Photos

---

# Future Features

Menu Bar App

Weekly Reports

Scheduled Scans

Finder Extension

Quick Look

Spotlight Integration

Raycast Extension

Homebrew Formula

GitHub Action

Plugin System

Cloud Backup Awareness

External Drive Analysis

NAS Support

---

# Plugin System (Future)

Allow community plugins.

Example

Docker Plugin

JetBrains Plugin

Adobe Plugin

Unity Plugin

Android Plugin

Cursor Plugin

Each plugin contributes

Rules

Explanations

Cleanup logic

---

# AI Principles

AI should never decide what to delete.

AI only explains.

All deletion logic comes from deterministic rules.

---

# Non Goals

We are NOT

- Antivirus
- RAM Cleaner
- CPU Optimizer
- Registry Cleaner
- MacKeeper clone
- One-click "magic optimizer"

Focus

Storage Intelligence.

Only storage.

---

# Success Criteria

A user should be able to answer

Why is my storage full?

within 30 seconds.

Recover storage

within one click.

Understand

what every recommendation does.

Never feel afraid to press "Clean".

---

# Long-Term Vision

Become the most trusted storage intelligence platform for macOS.

Start with storage.

Become the definitive knowledge base for how macOS uses disk space.
