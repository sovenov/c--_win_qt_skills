# Changelog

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
