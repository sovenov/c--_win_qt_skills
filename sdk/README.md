# Offline Qt SDK for Windows

[Русский](README.ru.md) · [Test evidence](../docs/sdk-verification.md) · [Distribution notes](NOTICE.md) · [Manifest](manifest.json)

The full checkout contains eight **Qt 5.15.19 Open Source Release** kits, CMake 3.31.10, CTest and Ninja 1.13.2. No network is required to build the examples. Use an x64 Windows development host with MSVC v143 x64/x86 tools, Windows SDK and PowerShell 5.1 or 7. The Visual Studio IDE is optional. Microsoft compilers and the Windows SDK are separate prerequisites. Python is used for additional audits.

## One executable

Run from the repository root. Choose a fresh destination for each build.

```powershell
powershell -NoProfile -File sdk/Build.ps1 -Example style-lab -SingleExe -Software -Output .local/my-lab
```

Run `.local/my-lab/app/style-lab.exe`. The app directory contains one native EXE. It has no Qt unpacking step or separate Visual C++ installation. It still uses Windows system APIs. Keep build files separate. Review [distribution obligations](NOTICE.md) before sharing the result.

| Switches | Output |
|---|---|
| Default | Desktop shared Qt with app-local VC runtime and plugins |
| `-Software` | Shared Qt with raster rendering |
| `-SingleExe` | Static Desktop Qt and CRT, GPU APIs allowed |
| `-SingleExe -Software` | Static software Qt and CRT, one EXE without graphics accelerator imports |

Add `-Arch x86` for 32-bit targets. Default is x64. Examples are desktop, console, catalog, transfer, sqlite, tray, monitor, cpu, acceleration and style-lab. The acceleration example uses QImage in Software and can exercise D3D11 and WARP in Desktop.

### Your own starter

```powershell
powershell -NoProfile -File skills/cpp-qt-windows-development/scripts/New-QtProject.ps1 -Example desktop -Destination .local/words
powershell -NoProfile -File sdk/Build.ps1 -Source .local/words -Target desktop -SingleExe -Software -Output .local/words-release -Smoke
```

Edit the copied project, use the actual CMake target and add -Smoke only for trusted apps implementing a bounded --smoke. Add -SQLite for shared SQLite. Preserve existing applications' own build systems. The helper supports the supplied CTest starters and compatible derivatives. Check every external dependency. Embed immutable resources using .qrc. Keep user databases and preferences in writable data directories.

## Extract independently

```powershell
powershell -NoProfile -File sdk/Setup.ps1 -All -VerifyOnly
powershell -NoProfile -File sdk/Setup.ps1 -Arch x64 -Graphics Software -Linkage Static
```

The first command checks 13 files by size and SHA-256. The second verifies archives, extracted files and qmake relocation. Use -All to install all variants locally. Reruns check previously extracted files and refuse to merge changed kits. Use -Destination to relocate the extraction, then -SdkRoot with build scripts. Individual skill scripts also accept CPP_QT_WIN_SDK or -Kit for an explicit prefix.

The packages directory contains kits and tools. Sources and the readable patch are in sources. See manifest.json and NOTICES.zip. Extracted tools and qt-5.15.19 are local. Copy a complete checkout to another machine and configure a new build tree. Do not reuse stale CMake caches.

## Optional source rebuild

After reviewing and accepting the Qt Open Source terms, use an unused short path without spaces or shell metacharacters. Provide tar with xz, MSVC with NMake, Windows SDK and Perl if required.

```powershell
powershell -NoProfile -File sdk/Rebuild-Qt.ps1 -Root .local/qt-src -Graphics Software -Linkage Static -ConfirmLicense
```

This uses local sources and NMake. The Software patch is applied automatically to a fresh tree. Add -DebugAndRelease if debug libraries are needed. Scope is qtbase with windeployqt from qttools for shared kits. Quick, QML, SVG, OpenSSL, ICU and Qt translations require separate work. Keep every Qt module pinned to the same version and check its licence.

## Software scope

Qt Widgets, raster QPainter and QImage remain available. The Software kit disables OpenGL, ANGLE, Direct2D, Vulkan and D3D backends, including the D3D9 adapter probe. Check required and delayed imports, then exercise plugins. Windows itself, drivers, system composition and late third-party loads remain separate concerns. No machine-wide graphics settings are changed.
