# Offline Qt SDK for Windows

[Русский](README.ru.md) · [Test evidence](../docs/verification-0.3.0.md) · [Distribution notes](NOTICE.md) · [Manifest](manifest.json)

The eight **Qt 5.15.19 Open Source Release** kits in `2026.12-r1` include QtNetwork with Windows Schannel. CMake 3.31.10, CTest, Ninja 1.13.2 and the Qt sources are bundled. [Security updates](../SECURITY.md) · [HTTPS verification](../tests/tls/README.md).

## Portable folder

1. Verify the private ZIP hash. Extract to a short local path on Windows x64, for example `C:\Q`. Keep `sdk` and `skills` together. The private version contains MSVC v143 and Windows SDK in `sdk/ms`. Normal application builds use built-in Windows PowerShell 5.1 and require no installations, writes to system folders or network downloads.
2. Run `.\sdk\Doctor.cmd` from the root. For full verification use `powershell -NoProfile -ExecutionPolicy RemoteSigned -File sdk/Test-Toolchain.ps1`. Double-click `sdk\QuickStart.cmd` to create a fresh directory in `.local`, build and launch Style Lab.
3. If blocked, inspect `Get-ExecutionPolicy -List` and the archive's origin. The CMD launchers request RemoteSigned only for the child process. For downloaded ZIPs verify the SHA-256 and source first. If allowed, unblock the trusted archive in file properties before extraction. Managed policies have priority. No machine settings change.

Git and the shared ZIP expect your own compiler and Windows SDK. Prepare the private copy on a licensed PC with MSVC 14.4x x64/x86, SDK 10.0.26100.0 and Python 3.10+. Review the [terms](NOTICE.md). For your own authorized build devices run `powershell -NoProfile -ExecutionPolicy RemoteSigned -File sdk/Export-Toolchain.ps1 -ForOwnBuildDevices` from the root to create `sdk/ms`. See [maintainer steps](../CONTRIBUTING.md) for assembly. Keep this private. Python is optional for additional audits on the target.

## One executable

Run from the repository root. Choose a fresh destination for each build.

```powershell
.\sdk\Build.cmd -Example style-lab -SingleExe -Software -Output .local/my-lab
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
.\sdk\Build.cmd -Template desktop -Output .local\words
.\sdk\Build.cmd -Source .local\words\source -Target desktop -SingleExe -Software -Output .local\words-release
```

Edit `source` and use a fresh destination for each build. Desktop includes separate startup and scale tests for 100, 125, 150, 175 and 200 percent. Use `-Template console` for a CLI. Supply the actual CMake target and add -Smoke only for trusted apps implementing a bounded --smoke. Add -SQLite for shared SQLite. Preserve existing applications' build systems. The helper supports the supplied CTest starters and compatible derivatives. Check every external dependency. Embed immutable resources using .qrc. Keep user databases and preferences in writable data directories.

## Extract independently

```powershell
powershell -NoProfile -File sdk/Setup.ps1 -All -VerifyOnly
powershell -NoProfile -File sdk/Setup.ps1 -Arch x64 -Graphics Software -Linkage Static
```

The first command checks 15 files by size and SHA-256. The second verifies archives, extracted files and qmake relocation. Use -All to install all variants locally. Reruns check previously extracted files and refuse to merge changed kits. Use -Destination to relocate the extraction, then -SdkRoot with build scripts. Individual skill scripts also accept CPP_QT_WIN_SDK or -Kit for an explicit prefix.

The packages directory contains kits and tools. Sources and the readable patch are in sources. See manifest.json and NOTICES.zip. Extracted tools and qt-5.15.19-r1 are local. Copy a complete checkout to another machine and configure a new build tree. Do not reuse stale CMake caches.

Standalone skills prefer explicit `-Kit`, then `-SdkRoot`, `CPP_QT_WIN_SDK`, project or nearby `sdk` and finally `%LOCALAPPDATA%\cpp_qt_win_skills\sdk.json` with `{"root":"C:/Q/cpp_qt_win_skills/sdk"}`. An invalid explicit location fails. Set `CPP_QT_WIN_MSVC` in the process for a separate private tools folder. VM discovery is off by default. Use `-Details` for paths and `-IncludeVMs` for inventory.

## Optional source rebuild

After reviewing and accepting the Qt Open Source terms, use an unused short path without spaces or shell metacharacters. Provide tar with xz, MSVC with NMake, Windows SDK and Perl if required.

```powershell
powershell -NoProfile -File sdk/Rebuild-Qt.ps1 -Root .local/qt-src -Graphics Software -Linkage Static -ConfirmLicense
```

This uses local sources and NMake. Rebuilding Qt itself uses installed MSVC. Security changes and the selected Software patch are applied automatically to a fresh tree. Add -DebugAndRelease if debug libraries are needed. Scope is qtbase with windeployqt from qttools for shared kits. Quick, QML, SVG, OpenSSL, ICU and Qt translations require separate work. Keep every Qt module pinned to the same version and check its licence.

## Software scope

Qt Widgets, raster QPainter and QImage remain available. The Software kit disables OpenGL, ANGLE, Direct2D, Vulkan and D3D backends, including the D3D9 adapter probe. Check required and delayed imports, then exercise plugins. Windows itself, drivers, system composition and late third-party loads remain separate concerns. No machine-wide graphics settings are changed.
