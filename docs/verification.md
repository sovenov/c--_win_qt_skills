# Verification of 0.1.0

26 December 2026 · [Русский](verification.ru.md) · [Hashes and process results](verification.json) · [Build commands](../README.md) · [Plan](../DEVELOPMENT_PLAN.md)

## Build and runtime evidence

All ten programs returned 0 for their built-in `--smoke` scenarios on both systems for each architecture. Each executable's SHA-256 matched the local file, transfer manifest and both run reports. The JSON file includes names, hashes, exit codes and durations without personal paths. Times include process startup.

| Release | CTest on Windows 11 | Staged on Windows 11 | Guest-local copy on Windows 10 1607 |
|---|---:|---:|---:|
| x64 | 13 + 2 | 10/10 | 10/10 |
| x86 | 13 + 2 | 10/10 | 10/10 |

- Host Windows 11 IoT Enterprise LTSC 24H2 x64, 26100.9168, Intel Core i5-14600K. Approved, already running VirtualBox guest Windows 10 Enterprise LTSB 2016 x64, 14393.2430. Both x86 runs used WOW64. A native 32-bit OS remains untested.
- Visual Studio 18 Build Tools with MSVC v143 14.44.35207, cl 19.44.35230, Windows SDK 10.0.26100.0, CMake 4.3.1-msvc1, Ninja 1.13.2 and PowerShell 7.7.0. Also exercised an x64 build and test stage with Windows PowerShell 5.1.
- Built two **Qt 5.15.19 Open Source shared Release** prefixes from [Qt source archives](https://download.qt.io/archive/qt/5.15/5.15.19/submodules/). Scope includes qtbase, Widgets, Qt Test, SQL with SQLite, desktop OpenGL and windeployqt from qttools. Quick, QML, SVG, OpenSSL, ICU and Qt translations were outside this build. Staging warned about missing translations. [Recipe and SHA-256 values](../skills/cpp-qt-windows-development/scripts/Build-Qt.ps1).
- CTest covered nine development programs, forced CPU and graphics paths, Style Lab and two kit checks. The host launched each staged executable with a clean search path after windeployqt, plugins and app-local CRT. The guest .NET runner copied files to a new temporary folder and verified hashes before launching. Checks included SQLite reopen and component creation. Manual end-to-end coverage of every guest feature is pending.
- The nine separately generated starter projects built with C++17. The development RelWithDebInfo suite passed 13 tests and produced ten private PDBs. Synthetic 5.15.2, 5.15.18 and 6.9.0 metadata was rejected. Debug with a release-only kit failed as intended. A changed header triggered C1189 during incremental Ninja rebuild.

## Delivery and compatibility

The 14393 API floor hints cover a subset of APIs. The separate export comparison used **host build 26100** System32 and SysWOW64 for 31 x64 and 30 x86 PE images. Both returned `review`, zero definite errors and eight dynamic-resolution review items each. A complete 14393 export database was unavailable. Guest execution covers only code paths exercised. Check deferred features and plugins independently.

Inno Setup 7 produced an installer alongside the sample ZIP. The isolated host test installed 1.0, launched, upgraded to 1.1, launched again and uninstalled. An unowned `saved=42` setting survived. Shortcuts and uninstall registration were disabled for this test. Signing, installation on 1607, locked files and rollback remain untested.

A draft inventory, licence texts, qtbase source archive and build recipe were prepared. The trial selected 41 of 65 candidate entries. Before distribution check actual embedded components, Apache Tika notices, CRT rights, corresponding source delivery and replaceable libraries. Use the [licensing checklist](../skills/cpp-qt-windows-deployment/references/licensing.md). Automated review cannot establish legal clearance.

## Interface and performance

- Playwright opened both file:// entry points in offline Chromium. Checked 384 combinations (16 profiles × 12 layouts × 2 modes), 64 catalog entries, comparison, search, controls, JSON round-trip, malformed input and local captures. Window widths were 1440, 1280, 1024, 768 and 390, plus stress cases with larger fonts and spacing at 375 and 1280.
- Native Style Lab accepted browser JSON, rejected malformed input, constructed 64 examples and applied 32 profile/mode combinations. The twelve layout studies run in HTML. The native component browser retains the layout identifier and its own navigation. [Light](../skills/cpp-qt-windows-ui-design/assets/gallery/qt-fluent.png) and [dark](../skills/cpp-qt-windows-ui-design/assets/gallery/qt-dark.png) captures came from QWidget. A separate PrintWindow run captured a 980 × 680 client and rejected a blank frame.
- Verified 96 default contrast pairs. Captured QT_SCALE_FACTOR 1, 1.25, 1.5, 1.75 and 2. At higher scales the screen constrained height and content scrolled. Physical mixed-DPI transitions, screen reader and system high contrast need separate checks.
- The 4 MiB + 44 byte unaligned sum yielded 534690387 for all three implementations. Checked 3300 offset/length combinations per path. Median of nine x64 timings was 840200 ns for the reference, 90200 ns for SSE2 and 60200 ns for AVX2. D3D11, WARP and QImage produced identical clear/readback content on this host. Results apply to this workload and computer. Older CPUs without AVX, battery use and other GPUs remain untested.

## Skill evaluation

18 Python tests and three skill metadata validations passed. Each ZIP was extracted into an independent folder and built against the local x64 prefix. The extracted examples passed 13 development, two UI design and two deployment CTest checks without sibling skills.

Independent contexts identified tool and library discovery, import handling, dark palette and keyboard issues. Builds and UI checks were rerun after corrections. A later fix made the guest runners propagate individual application failures. Checked both runners locally under PowerShell 5.1 and 7 with success, failure and duplicate entries. The earlier 14393 reports were rechecked using the recorded per-program status and hashes. The updated runner code was tested locally.

The [48 cases](../tests/evaluation/cases.json) yield 144 assignments. The pilot used **nine independent contexts** with explicitly assigned skills and no answer key. The pilot predates the full blind protocol. Its review was retrospective.

| Task | Control | One skill | Two skills |
|---|---|---|---|
| 01. Loader failure | Identified the 1703 boundary | Deployment, imports and fallback | Deployment and Development, target retest |
| 02. Count lines | 13/13, 4.3712 s | Development, 13/13, 4.8218 s | Development and Deployment, 13/13, 4.6977 s |
| 26. DPI | Layout and display changes | UI, double scaling | UI and Development, 1607 limits |

Tasks 01 and 26 assessed written answers. All groups covered the OS constraint, a fallback and the need for target checks. For 02 all three submissions compiled unmodified. Times are one execution per implementation on a sparse 20 GiB NTFS file. Physical disk throughput cannot be inferred. This pilot establishes no advantage for any treatment. The other 45 cases, implicit agent routing, token usage and model completion times were not measured. [Replication protocol](../tests/evaluation/README.md).

Remote CI and the complete Debug, v142, IDE and OS matrix remain outstanding. No external publication or skill installation took place.
