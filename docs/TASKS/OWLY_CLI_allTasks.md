# OWLY_CLI_allTasks.md

# Owly CLI Development Roadmap

Status: Historical baseline (completed)

Roadmap version: 1.0

---

# Development Philosophy

The project will be built incrementally.

Each task must satisfy the following:

- Atomic
- Independently testable
- Reversible
- Documented
- Reviewed before moving forward

Every completed task should leave the repository in a working state.

No task should introduce partially completed functionality.

---

# Development Workflow

For every task

1. Read requirements

2. Implement feature

3. Write tests

4. Run tests

5. Fix failures

6. Verify manually

7. Update documentation

8. Commit

Only after all steps pass should the next task begin.

---

##########################################################

PHASE 1

PROJECT FOUNDATION

##########################################################

Goal

Create a production-ready Swift Package CLI project.

Tasks

□ Initialize Swift Package

□ Configure Swift Argument Parser

□ Setup package structure

□ Configure Resources

□ Configure Tests

□ Configure CI

□ Configure SwiftLint

□ Configure Formatting

□ Configure GitHub Actions

□ Build succeeds

□ Tests succeed

Exit Criteria

Project builds successfully on macOS.

---

##########################################################

PHASE 2

CORE MODELS

##########################################################

Goal

Define every shared model before writing business logic.

Tasks

□ ScanNode

□ FileMetadata

□ FolderMetadata

□ ScanResult

□ Recommendation

□ StorageSummary

□ RiskLevel

□ Explanation

□ Rule

□ CleanupPlan

□ IntelligenceResult

□ Report

Testing

Unit tests

Model encoding

JSON decoding

Validation

Exit Criteria

All models compile.

---

##########################################################

PHASE 3

FILESYSTEM ENGINE

##########################################################

Goal

Build the scanning engine.

Tasks

□ Recursive filesystem walker

□ Symbolic link handling

□ Permission handling

□ Hidden file handling

□ File size calculation

□ Folder aggregation

□ Parallel traversal

□ Progress reporting

□ Cancellation support

Testing

Large directories

Permission denied folders

Broken symlinks

External drives

Exit Criteria

Scanner returns accurate folder sizes.

---

##########################################################

PHASE 4

TREE ENGINE

##########################################################

Goal

Provide navigation, indexing, traversal, and querying over the immutable ScanNode tree produced by the Scanner.

The Tree Engine must NOT rebuild the filesystem tree.

The Tree Engine must NOT perform filesystem discovery.

The Tree Engine is a read-only navigation layer.

Tasks

□ Tree wrapper

□ Parent lookup

□ Child lookup

□ Ancestor lookup

□ Descendant lookup

□ Path indexing

□ Name indexing

□ Breadth-first traversal

□ Depth-first traversal

□ Deterministic sorting

□ Tree searching

Testing

Parent lookup

Child lookup

Nested trees

Large trees

Single-node tree

Empty tree

DFS

BFS

Path lookup

Search

Sorting

Exit Criteria

Tree can be navigated efficiently without rescanning the filesystem.

PHASE 5

RULE ENGINE

##########################################################

Goal

Create Owly's intelligence database.

Tasks

□ Rule loader

□ JSON parser

□ Rule validator

□ Rule matcher

□ Confidence engine

□ Category engine

□ Risk engine

Testing

Known folders

Unknown folders

Invalid rules

Duplicate rules

Exit Criteria

Known folders resolve correctly.

---

##########################################################

PHASE 6

INTELLIGENCE ENGINE

##########################################################

Goal

Explain storage.

Tasks

□ Folder ownership

□ Human explanations

□ Safe deletion logic

□ Confidence scoring

□ Recovery estimation

□ Recommendation generation

Testing

WhatsApp

Docker

Xcode

Node

Flutter

Cursor

Adobe

Spotify

Unknown folders

Exit Criteria

Every known folder returns meaningful explanations.

---

##########################################################

PHASE 7

CLI FRAMEWORK

##########################################################

Goal

Create the command system.

Commands

□ scan

□ doctor

□ explain

□ search

□ rules

□ clean

□ config

□ version

□ help

Testing

Command parsing

Arguments

Flags

Invalid input

Exit Criteria

All commands execute.

---

##########################################################

PHASE 8

SCAN COMMAND

##########################################################

Tasks

□ Human output

□ Pretty output

□ JSON output

□ Scan progress

□ Timing

□ Summary

Testing

Small disk

Large disk

External drive

Exit Criteria

scan command stable.

---

##########################################################

PHASE 9

DOCTOR COMMAND

Tasks

□ Storage health

□ Recoverable space

□ Recommendations

□ Risk summary

□ Health score

Testing

Nearly full SSD

Healthy SSD

Developer machine

Exit Criteria

Doctor generates useful reports.

---

##########################################################

PHASE 10

EXPLAIN COMMAND

Tasks

□ Explain path

□ Explain application

□ Explain folder

□ Explain cache

Testing

Known

Unknown

Permission denied

Exit Criteria

Human-readable explanations.

---

##########################################################

PHASE 11

SEARCH COMMAND

Tasks

□ Search applications

□ Search folders

□ Search rules

Testing

Partial matches

Exact matches

No matches

Exit Criteria

Search works.

---

##########################################################

PHASE 12

CLEAN COMMAND

Tasks

□ Dry run

□ Cleanup planner

□ Interactive mode

□ Confirmation

□ Cleanup execution

□ Cleanup report

Testing

Recoverable caches

Protected folders

Permission denied

Rollback

Exit Criteria

Safe cleanup only.

---

##########################################################

PHASE 13

REPORTING

Tasks

□ Markdown report

□ JSON report

□ CSV report

Testing

Report validation

Exit Criteria

Reports export successfully.

---

##########################################################

PHASE 14

PERFORMANCE

Tasks

□ Profile scanner

□ Reduce allocations

□ Parallel optimization

□ Memory optimization

Testing

10GB

100GB

500GB

1TB

Exit Criteria

Scanning remains responsive.

---

##########################################################

PHASE 15

POLISH

Tasks

□ Better errors

□ Better colors

□ Better help

□ Better formatting

□ Better progress

□ Better logging

Testing

UX review

Exit Criteria

CLI feels polished.

---

##########################################################

PHASE 16

RELEASE

Tasks

□ README

□ Screenshots

□ CHANGELOG

□ LICENSE

□ Homebrew Formula

□ GitHub Release

□ Version Tag

□ Release Notes

Testing

Fresh macOS install

Homebrew install

Intel Mac

Apple Silicon

Exit Criteria

Public release.

---

# Testing Checklist

Every phase must include

□ Unit Tests

□ Integration Tests

□ Regression Tests

□ Performance Tests

□ Manual Testing

□ Memory Leak Check

□ Thread Safety

□ Error Handling

□ Edge Cases

No phase is considered complete until all tests pass.

---

# Definition of Done

A task is complete only if

✓ Code compiles

✓ Tests pass

✓ Documentation updated

✓ Manual testing completed

✓ No warnings

✓ No crashes

✓ No TODOs

✓ Ready to merge

---

# Version 1 Success Criteria

Owly should allow a user to:

✓ Scan storage

✓ Understand storage

✓ Explain folders

✓ Diagnose problems

✓ Safely recover space

without ever opening Finder or using Terminal commands manually.
