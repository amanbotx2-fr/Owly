# Security Policy

Owly reads filesystem metadata and can remove explicitly approved cleanup items. Reports about
path isolation, cleanup authorization, rule trust, or sensitive diagnostic disclosure are treated
as security issues.

## Supported versions

Security updates are provided for the latest stable major release. During the v2 release-candidate
period, fixes are applied to `main` and included in the next candidate or stable release.

| Version | Supported |
| --- | --- |
| 2.x | Yes |
| 1.x | Critical fixes only until v2.0.0 is published |
| Earlier versions | No |

## Report privately

Do not open a public issue for a vulnerability that could put users, credentials, reports, or
files at risk. Use GitHub's private vulnerability reporting for
[`amanbotx2-fr/Owly`](https://github.com/amanbotx2-fr/Owly/security/advisories/new).

Include:

- the affected Owly version and installation method;
- the macOS version and architecture;
- the exact command and sanitized path shape;
- minimal reproduction steps;
- expected and actual behavior;
- potential impact; and
- any known mitigation.

Do not attach unredacted home-directory listings, generated reports, configuration files, custom
rules containing internal paths, credentials, or authentication databases.

## Response process

Maintainers will acknowledge a complete report, assess severity, reproduce it where possible, and
coordinate a fix and disclosure timeline. Please allow reasonable time for investigation before
public disclosure. Status updates will be shared through the private advisory.

## Security invariants

Owly cleanup is dry-run by default. A security report is especially important if an issue could:

- delete an item that was not classified as safe to clean;
- bypass apply-time existence, recommendation, or path revalidation;
- escape the analyzed root;
- misrepresent protected or critical-risk data as safe;
- load an untrusted rule from outside configured rule locations;
- execute code from a declarative rule or report;
- disclose sensitive paths through output, logs, or diagnostics; or
- introduce network access, telemetry, or background execution.

## Non-security support

Crashes without a security impact, incorrect classifications, documentation problems, and feature
requests belong in the public issue tracker. See [SUPPORT.md](SUPPORT.md) for the appropriate
channel and the information to include.
