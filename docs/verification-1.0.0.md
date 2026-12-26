# Release 1.0.0 verification

[Русский](verification-1.0.0.ru.md) · [Per-binary evidence](verification-1.0.0.json) · [Package commit](https://github.com/sovenov/c--_win_qt_req/tree/e5a62b21b0d8bd9b43fe8ea059d1d18a7cc47560)

26 December 2026. Windows 11 IoT Enterprise LTSC 24H2 x64 26100.9168. MSVC v143 14.44.35207 / Windows SDK 10.0.26100.0 / CMake 3.31.10 / Ninja 1.13.2 / Release. Qt 5.15.19 Open Source, `2026.12-r1`.

| Profile | CTest | Staged launches | TLS checks | PE reports |
|---|---:|---:|---:|---:|
| x64-desktop-shared | 16 | 10 | 4 | 1 |
| x64-desktop-static | 16 | 10 | 4 | 10 |
| x64-software-shared | 15 | 10 | 4 | 1 |
| x64-software-static | 15 | 10 | 4 | 10 |
| x86-desktop-shared | 16 | 10 | 4 | 1 |
| x86-desktop-static | 16 | 10 | 4 | 10 |
| x86-software-shared | 15 | 10 | 4 | 1 |
| x86-software-static | 15 | 10 | 4 | 10 |
| Total | 124 | 80 | 32 | 44 |

`tests/sdk.ps1` built the examples and launched each program from its own staged distribution. Every process exited with code 0. Static applications each ran from a directory containing one EXE. Software builds were checked for direct and delayed graphics imports. Static profiles were also checked for separate Qt and Visual C++ runtime DLLs. Windows system libraries remain necessary.

`tests/tls/Test-Tls.ps1` verified Schannel, TLS 1.2 loopback HTTPS and rejection of untrusted certificates and wrong names. No machine certificate installation was needed. All 44 PE reports had zero policy errors and kept status `review`. A complete Windows 14393 export reference was unavailable. No fresh guest execution was performed. [Earlier 14393 results](verification-0.3.0.md) cover the builds recorded there.

## Change coverage

- `tests/discovery.ps1` and `tests/dependencies.ps1 -Repository PATH` covered both checkout names, foreign catalogs, explicit path errors, local selection, tampering, obsolete SDKs, Schannel and external kit warnings. A copied deployment skill without a sibling repository downloaded only `x64-desktop-shared.zip` at the pinned commit and reached ready status.
- `tests/incremental.ps1` and `tests/translation.ps1` checked header rebuilds, five DPI values from 96 to 192, string extraction and two real translated widget strings using lupdate, lrelease and QTranslator.
- `tests/maintenance.ps1` exercised isolated installs, local updates, dirty and downgrade refusals, backup, restoration and rollback on a locked file. `tests/release-zip.ps1` checked all three archives and corruption rejection locally.
- The gallery passed 384 layouts, 64 entries and native Style Lab import. Python suites, negative Windows cases, local guest-runner fixtures, repository parity and all 17 dependency hashes were checked.

This release did not remeasure agent effectiveness. The [earlier comparison](../tests/evaluation/results-0.3.0.md) established no advantage. Each shipping product needs checks of its distribution, licences, target devices, installation and accessibility.
