# Owly Resources

This directory is bundled with `StorageCore` and contains Owly's declarative storage knowledge.

The production rule collection lives under [`rules/`](rules/README.md). Rule documents are loaded,
validated, compiled, and indexed deterministically during engine initialization. They never execute
code or access the filesystem.

Before adding a bundled rule, read the [Rule Authoring Guide](../docs/RULE_AUTHORING.md) and
[Rule Schema](../docs/RULE_SCHEMA.md). Release validation parses every JSON resource and rejects
duplicate identifiers or raw path patterns.
