# Security Policy

## Supported versions

Security updates are provided for the latest stable Owly release.

| Version | Supported |
| --- | --- |
| 1.x | Yes |
| Pre-release versions | No |

## Reporting a vulnerability

Do not open a public issue for a vulnerability that could put users or their files at risk.

Use GitHub's private vulnerability reporting for
[`amanbotx2-fr/Owly`](https://github.com/amanbotx2-fr/Owly/security/advisories/new). Include:

- the affected Owly version;
- the macOS version and architecture;
- steps to reproduce;
- the potential impact; and
- any suggested mitigation.

Please allow maintainers reasonable time to investigate and prepare a coordinated fix before
public disclosure.

## Cleanup safety

Owly cleanup is dry-run by default. A security report is especially important if an issue could:

- delete an item that was not classified as safe to clean;
- bypass apply-time revalidation;
- escape the analyzed path;
- misrepresent a critical-risk item as safe; or
- expose sensitive filesystem paths through machine-readable output or logs.
