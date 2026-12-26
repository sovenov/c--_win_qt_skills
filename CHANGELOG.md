# Changelog

## 1.0.0 · 26 December 2026

- Install, inspect, update and reinstall one skill or the suite from GitHub releases or trusted local sources. Preserve edits, back up replaced folders and roll back failed replacements.
- Check Qt 5.15.19 Open Source revision, patch metadata and Schannel before building. Warn on external kits without provenance. Emit a single JSON diagnostic, skip foreign catalogs and support both sibling folder names.
- Pin the package commit, fetch only missing components after selection and retry transient failures. Compare both repositories in CI.
- Fix desktop translation context and add separate lupdate and lrelease 5.15.19 tools. Host tools have independent versions. Design and review tasks can skip build setup.
- [Evidence and boundaries](docs/verification-1.0.0.md) · [Packages](https://github.com/sovenov/c--_win_qt_req/releases/tag/v1.0.0).

## 0.4.0 · 26 December 2026 · local

- Moved package archives and preparation tools to `c++_win_qt_req`. Split CMake with CTest and Ninja. Kept Qt pinned to 5.15.19 Open Source.
- Added a profile check, three setup options, file-by-file SHA-256 validation and a manual recovery path to each skill.
- Split package verification from skill tests. [Setup](sdk/README.md) · [Results](docs/verification-0.4.0.md).

## 0.3.0 · 26 December 2026 · local

- Rebuilt all eight Qt 5.15.19 Open Source kits with 2026.12-r1 security changes, Schannel and integrity checks. Added [security maintenance](SECURITY.md) and [release steps](CONTRIBUTING.md).
- Added private portable MSVC and Windows SDK outside Git, CMD launchers, PowerShell diagnostics, copied-skill SDK discovery and opt-in VM inventory.
- Separated desktop and console starters from demonstrations, aligned DPI policy in all GUI entry points and shortened all three SKILL.md files.
- Corrected 8.3 paths and localized compiler output handling. Extended CI. [Local Windows 11 and 1607 evidence](docs/verification-0.3.0.md), [48-task comparison](tests/evaluation/results-0.3.0.md).

## 0.2.0 · 26 December 2026 · local

- Eight Qt 5.15.19 Open Source Release profiles for MSVC v143. Offline CMake, Ninja, sources, verified archives and SDK setup.
- Independent static single-executable and software-only choices. Shared kits stage the release CRT by default. Added PE profile checks, object export and relink tests.
- [Verified matrix](docs/sdk-verification.md) includes 116 CTest checks, 80 host staged runs and 20 guest runs on build 14393.

## 0.1.0 · 2026-12-26 · local candidate

- Added three standalone Agent Skills for Qt Windows development, interface design and deployment.
- Pinned shared Qt 5.15.19 Open Source and verified source archives. Added MSVC presets, Qt Test, PE and plugin inspection, notice generation, Portable and Inno packaging.
- Added ten programs including Style Lab, an offline gallery with 16 styles and 12 layouts, 64 native control examples and shared JSON themes.
- Corrected plus-sign paths during Qt installation, localized Ninja header tracking, transitive Qt lookup, x86 compiler choice and large PE export tables. Rechecked dark colors, keyboard actions and layout state.
- Recorded [observed results and coverage gaps](docs/verification.md). No public release or global install.
