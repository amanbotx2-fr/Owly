# Owly Support

Owly is a community-maintained open-source project. This page explains where to ask questions and
how to provide diagnostics without exposing private filesystem data.

## Choose the right channel

| Need | Channel |
| --- | --- |
| Reproducible bug | [Bug report](https://github.com/amanbotx2-fr/Owly/issues/new?template=bug_report.yml) |
| Feature or UX proposal | [Feature request](https://github.com/amanbotx2-fr/Owly/issues/new?template=feature_request.yml) |
| Rule authoring help | [Rule Authoring Guide](docs/RULE_AUTHORING.md) and a public discussion or issue |
| Installation problem | [Installation Guide](docs/INSTALLATION.md), then a bug report if unresolved |
| Security or cleanup-safety vulnerability | Private process in [SECURITY.md](SECURITY.md) |

## Before opening an issue

1. Confirm the problem occurs with the latest supported Owly release.
2. Read [Troubleshooting](README.md#troubleshooting).
3. Run the command again with `--verbose` when terminal output is safe to share.
4. Reduce the problem to a small synthetic directory when possible.
5. Search existing issues for the same error and macOS version.

## Useful diagnostics

Include:

```text
Owly version:
macOS version:
Architecture: arm64 or x86_64
Installation: Homebrew, release archive, or source
Command:
Exit code:
Expected result:
Actual result:
```

Use `owly --version` and `uname -m` to collect version and architecture. When reporting a rule
problem, include the rule identifier and whether its source is built-in, a Rule Pack, a Custom
Rule, or a Custom Override.

## Protect private data

Owly output can contain usernames, application names, mounted-volume names, and directory paths.
Before posting output:

- replace your username with `developer`;
- replace organization and project names with neutral example names;
- remove credentials, tokens, cookies, and configuration contents;
- do not attach a complete home-directory report unless every path has been reviewed; and
- prefer deterministic fixtures such as those under [`examples/`](examples/).

## Support boundaries

Maintainers can investigate Owly behavior and documented installation paths. They cannot recover
deleted data, administer your Mac, guarantee third-party rule accuracy for undocumented storage
locations, or provide support for modified binaries and unvalidated rule collections.

Owly is not a substitute for backups. Review every cleanup plan before applying it.
