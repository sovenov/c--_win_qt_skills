# Security maintenance

[Русский](SECURITY.ru.md) · [Release checks](docs/verification-1.0.0.md) · [Source changes](skills/cpp-qt-windows-development/assets/security/series.json) · [Advisory decisions](docs/advisories.json)

## Report a concern

Send the maintainer a private report through a trusted channel. Use GitHub private vulnerability reporting if this repository has it enabled. Identify the release, affected module, target, profile, impact and a minimal benign reproducer. Omit passwords, private keys, proprietary sources, VM inventory and unredacted logs. Keep sensitive details out of public issues.

## Current scope

The companion SDK for 1.0.0 pins **Qt 5.15.19 Open Source**, Windows x86/x64 and package revision `2026.12-r1`. Standard Qt 5.15 support has ended. [Qt's maintenance announcement](https://www.qt.io/blog/extended-security-maintenance-for-qt-5.15-begins-may-2025) describes extended support. These local builds carry a selected set of fixes. There is no guarantee of complete CVE coverage or future updates. Older archives are historical.

The [unmodified official sources](https://download.qt.io/archive/qt/5.15/5.15.19/submodules/) remain in `c++_win_qt_req/sdk/sources`. All eight kits include the [consolidated patch](skills/cpp-qt-windows-development/assets/security/qtbase.patch) covering 18 advisories in 17 qtbase files. [Selected upstream backports](https://github.com/mitya57/qt515-cve-backports/tree/f2430a88f822e3a82aadf8e0366f8b9bb3064971/patches/qtbase) were adapted to these sources. The ledger separates applied fixes, prior fixes and exclusions. Revisit exclusions when enabling new modules, ICU, OpenSSL, other platforms or changing the build. The Software graphics changes are separate.

## Before each release

1. Review [Qt advisories](https://wiki.qt.io/List_of_known_vulnerabilities_in_Qt_products), [Schannel guidance from Qt](https://www.qt.io/blog/security-advisory-recently-reported-incomplete-cleanup-issue-in-qts-schannel-handling-can-impact-qt), embedded libraries and Windows updates. Check reachability against the actual modules, configuration and input formats. Record outstanding risk and mitigations.
2. Review changes against the exact official archives. Record provenance, hashes before and after, exclusions, patch and revision. Update `Security.ps1`, the three skill copies, `c++_win_qt_req/sdk/security` and the release manifest together. Keep an independent trusted digest. Hashes inside a modified checkout cannot prove origin.
3. Use a new kit revision and clean build trees. Verify refusal on altered inputs, all eight profiles, plugin loading, PE, the [four TLS cases](tests/tls/README.md), corresponding sources and the target OS. Record untested cases. Never ignore certificate errors. Schannel relies on the target's trust and protocol policies.
4. Notify users of affected profiles through approved channels. Rebuild and redeploy statically linked apps. Update and retest shared deployments with a matching kit. Review the [licensing checklist](skills/cpp-qt-windows-deployment/references/licensing.md).

Keep `c++_win_qt_req/sdk/ms`, test fixtures, private archives and machine-specific reports outside public releases. Verify the private copy against a digest obtained independently before use. Never relax managed execution policies or install a test root certificate.

## Release integrity

[Package trust model](https://github.com/sovenov/c--_win_qt_req/blob/v1.0.0/SECURITY.md). A digest from the same origin cannot authenticate a compromised publisher. For a single skill use `-ExpectedSHA256` from an independent trusted channel. `Status` compares files with a local installation receipt. Use `Check -Latest` for GitHub version comparison. Pre-build Qt metadata checks are distinct from installation-time file verification. Verify provenance and TLS separately for external kits.
