# Verification for 0.3.0

26 December 2026 · [Русский](verification-0.3.0.ru.md) · [Hashes and results](verification-0.3.0.json) · [Previous version](sdk-verification.md) · [Repeat the checks](../CONTRIBUTING.md)

## Builds and execution

All eight Qt 5.15.19 Open Source Release kits were rebuilt from official archives with the [2026.12-r1 changes](../SECURITY.md) and Schannel. Software carries additional graphics changes. The host ran Windows 11 IoT Enterprise LTSC 24H2 x64 26100.9168 with MSVC 14.44.35207, SDK 10.0.26100.0, CMake 3.31.10 and Ninja 1.13.2. Windows 10 Enterprise LTSB 2016 x64 14393.2430 ran the same staged binaries after SHA-256 verification. x86 ran under WOW64.

| Profile across x64 and x86 | Host CTest | Host apps | 1607 apps | TLS cases per OS |
|---|---:|---:|---:|---:|
| Desktop Shared | 30 | 20 | 20 | 8 |
| Desktop Static | 30 | 20 | 20 | 8 |
| Software Shared | 28 | 20 | 20 | 8 |
| Software Static | 28 | 20 | 20 | 8 |
| Total | 116 | 80 | 80 | 32 |

Ten applications per kit including Style Lab ran with `--smoke`, restricted PATH and timeout. All exit codes were zero. The table excludes eight extra Schannel backend CTests and starter tests. [Loopback](../tests/tls/README.md) covered TLS 1.2, HTTPS GET and rejection of untrusted certificates and incorrect names. Temporary keys were removed without installing trust roots. External sites, proxies and other protocols remain untested.

## Building on Windows 1607

Before testing, Windows PowerShell 5.1.14393.2430 found no cl, CMake or qmake on PATH and no vswhere or SDK headers at their standard locations. System32 already contained vcruntime140.dll. Verification covered 10,250 Microsoft files in a temporary folder with the compiler, SDK and selected packages. No installers ran. A child process used system and portable tool directories only.

Guest builds included clean desktop x64 Software Static (6 tests), Style Lab x86 Software Static (2), Schannel x64 Software Static (1 and four network cases) and console x64 Desktop Shared (1 and output `Ready`). Tests used an extracted working copy. Issues fixed during the run included localized MSVC output handling in CMake, ZIP timestamps across time zones and test-key cleanup on older .NET. Ninja tracked window.h.

During the portability check on 1607, the x86 SQLite Qt Test binary crashed with the system MSVC 14.15 runtime and passed unchanged with the matching 14.44 runtime next to it. Shared Release builds now copy the runtime into the build directory before CTest. The fresh x86 SQLite build and launch passed in the VM. Mixed console input and output encodings could also break header detection. The script temporarily matches code pages and restores the previous setting. After editing window.h the incremental test verified recompilation of main.cpp and all six starter tests on both systems.

The SQLite example now removes the connection after queries are destroyed and fails on temporary directory cleanup errors. All eight SQLite binaries were retested in isolated temporary directories on both systems. The report records the corrected hashes. The table counts one successful run per executable per OS.

## Additional evidence and limits

- On x64 and x86 on the host, and x64 in the guest, the Widgets starter checked startup, wrapping, window and captured pixel ratios for 96, 120, 144, 168 and 192 DPI via `QT_FONT_DPI`. Moving across physical monitors was outside this check.
- Software checks covered regular and delay graphics imports. Static stages contained one EXE each without a required external MSVC runtime or Qt DLLs. Both Software Static Style Lab programs were relinked from exported application objects with the same kits and launched. A separately modified Qt remains untested.
- PE reports retain `review` status. A full static target DLL and API Set reference was unavailable. Windows, drivers and dynamically loaded modules remain environmental dependencies. Runtime results apply to exercised paths. An account without administrator rights and a VM lacking the VC runtime were not independently tested.
- Verified 15 manifest entries, repeated extraction, copied skill discovery, diagnostics, Windows short names, negative source checks and synchronization. 26 main and 3 additional Python 3.12 tests passed locally. Remote CI was not run.
- Chromium checked 384 gallery variations, 64 entries, comparison and JSON import in the native Style Lab. Full manual coverage and installer retesting were outside this run.
- The [model comparison](../tests/evaluation/results-0.3.0.md) includes 144 observations on 48 tasks. It found no clear improvement in answer completeness. All six task 02 submissions including the longer retry failed compilation. Results apply to that local model setup and instruction delivery.
