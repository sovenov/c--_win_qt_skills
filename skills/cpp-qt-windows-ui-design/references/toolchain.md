# Build and evidence

Run scripts from this skill in a child Windows PowerShell 5.1 or pwsh process. Use a writable short scratch path and separate outputs per architecture, kit and configuration. Never change system PATH. Check-Environment.ps1 reads known install locations, PATH, QTDIR, QT51519_ROOT and optional -QtRoots. VM discovery is off unless -IncludeVMs or -ApprovedVM is supplied. Use -Details only for a local investigation. Add nonstandard roots explicitly. List visibility is neither proof of a guest OS nor permission. Only name user-approved guests with -ApprovedVM. No VM is required.

## Check first and let the developer choose

Default to a read-only inventory in a trusted working tree. For a particular task choose the same flags on every command. This example uses a standalone software executable. Omit the flags for x64 Desktop Shared.

```powershell
$profile = @{ Arch='x64'; Graphics='Software'; Linkage='Static' }
$report = & ./scripts/Check-Environment.ps1 @profile | ConvertFrom-Json
$report.Requirements
```

Check `Ready`, `Missing`, `Components` and `Manual`. The report checks local files, release profile, CMake with CTest, Ninja, matching MSVC and Windows SDK. Validate the actual compiler and qmake on build. For existing projects include their declared modules, tools and architecture. A static review, gallery or script-only task does not require a build kit. For example only ask about Inno Setup for an installer. Never install all detected optional tools.

If ready, proceed without downloading or extracting anything. Otherwise report the gaps and offer these choices in the user's language.

1. Standard setup through Visual Studio Installer (Community or Build Tools), Desktop development with C++, required toolset and Windows SDK. Select C++ CMake tools if missing. Use official Qt 5.15.19 Open Source sources if the matching kit is unavailable.
2. The developer installs or provides missing dependencies using their preferred sources. Accept a prefix via `-Kit` or a prepared SDK via `-SdkRoot`. Check again.
3. If the developer chooses agent setup, install only the named gaps from [the companion repository](https://github.com/sovenov/c--_win_qt_req/tree/v1.0.0). The script uses an explicit `-Source` first. Otherwise it looks for `CPP_QT_WIN_REQ` or a sibling `c--_win_qt_req` / `c++_win_qt_req`, then `CPP_QT_WIN_REQ_URL` and finally the fixed GitHub commit in `assets/repository.json`. For a mirror specify the trusted raw HTTPS root without redirects. Use the local `assets/dependencies.json` lock. Downloads retry transient failures up to three attempts. Never guess another mirror or retry a bad hash.

```powershell
# Run only after option 3 is selected. From the single copied skill folder.
if ($report.Requirements.Components.Count) {
    & ./scripts/Install-Dependencies.ps1 -Component $report.Requirements.Components
}
& ./scripts/Check-Environment.ps1 @profile
```

For a nonstandard destination pass `-Destination` then set `$env:CPP_QT_WIN_SDK` to that folder in the current session. The default for remote setup is `%LOCALAPPDATA%\cpp_qt_win_skills\sdk` when no SDK is selected. A local companion checkout can also be used in place. Use `-Component ninja` for Ninja alone or `-Component qtbase,qttools` for the two original source archives. Select the reviewed companion revision matching the lock. Never replace a mismatched cached file automatically.

When a source or package fails, show the failing name, remaining dependencies and reason. Stop automated setup. Point to [manual instructions](https://github.com/sovenov/c--_win_qt_req/blob/v1.0.0/README.md), its `sdk/manifest.json` and `sdk/Setup.ps1 -Component NAME` for manual installation. The developer may use their own source or standard installers. Public packages exclude MSVC and Windows SDK. Use licensed installed tools or an authorized private folder, then recheck. Never substitute an available Qt version.

## Optional official source build

```powershell
powershell -NoProfile -File scripts/Build-Qt.ps1 -Root .local/q -FetchOnly
# After reviewing the Open Source terms and selecting that licence
powershell -NoProfile -File scripts/Build-Qt.ps1 -Root .local/q -ConfirmLicense -Jobs 4
powershell -NoProfile -File scripts/Build-Project.ps1 -Source assets/examples -Kit .local/q/x64-v143-release/kit -Build .local/app
```

Use an authorized portable sdk/ms bundle for Release builds, or VS Build Tools with x64/x86 tools, v143 (or -Toolset v142 from VS 2019), Windows SDK, vswhere and CMake 3.21+ with Ninja. The source build uses curl, tar with xz, Perl if needed, qmake and verified jom. Archives are pinned in Build-Qt.ps1. Keep recipe.json, config.summary, configure arguments, exact patches, kit prefix and hashes. Use a clean short path without spaces for Qt sources. Only use -Resume on your own intact tree after an interruption. After configuration changes use a fresh path. The script deliberately builds qtbase plus the deployment tool from qttools. It uses bundled SQLite, Schannel TLS and optional desktop OpenGL. It omits OpenSSL, ICU, Quick/QML, SVG and WebEngine. The reviewed backports in assets/security/series.json accompany the original 5.15.19 source. A pin does not cover future security updates. Check actual features before networking or rendering. Add needed modules from the same official 5.15.19 release with separately verified hashes, dependency order, qmake from this prefix and a licence review.

Use -Arch x86 for both scripts and a matching kit. For Debug build Qt with -DebugAndRelease and use the corresponding kit path. Use -Config RelWithDebInfo for optimized code with separate PDBs. Use -Standard 17 only when needed. The helper builds supplied templates with presets. For an existing app use its own build and declared dependencies. Never point a cached tree at a different kit. Compare qmake -query, mkspecs/qconfig.pri, compiler, DLL versions, machine and actual loaded paths. Investigate mismatches without silently substituting a version. Keep replacement of compatible modified libraries possible.

## Before the first build

Run `Get-ExecutionPolicy -List` when Windows PowerShell blocks scripts. Respect managed policy. Check provenance of downloaded files before using a permitted per-process policy. Do not change machine defaults. Use `sdk/Build.cmd` for a trusted checkout. Managed kits use `qt-5.15.19-r1`. `KitReview=ReviewedMetadata` checks profile, security revision, series, patch, Schannel headers and the extraction marker for packaged kits. Installation verifies extracted members. `External` is a warning to review the source, patches and network capabilities before relying on them. Older SDKs may have QT_NO_SSL. Require QtNetwork with QT_FEATURE_ssl=1 and QT_FEATURE_schannel=1 before promising Schannel HTTPS. Validate hostname and certificate failures without bypasses. Report the actual Windows trust and protocol limits.

## Evidence by environment

- Windows host, always build and exercise positive, failure, exit and recovery paths. Use fresh data folders, temporary INI settings and per-process variables. Separate a headless test from real display and keyboard checks. For the same binaries inspect PE imports, including DLLs and plugins, delay imports, API Set and runtime dependencies. WINVER and NTDDI only constrain headers.
- Approved target, additionally run a hash-matched staged copy locally inside the guest or on a test PC. Record actual OS build, architecture, loaded components, exercised actions, and missing coverage. Avoid guest changes, snapshots, services and installations unless specifically allowed.
- Linux, WSL or restricted CI, check source structure, portable logic, configuration, PE and data fixtures. Report Windows steps as unrun. Never raise the OS or CPU floor to satisfy a developer environment.

[Sources](https://download.qt.io/archive/qt/5.15/5.15.19/submodules/) · [Windows builds](https://doc.qt.io/archives/qt-5.15/windows-building.html) · [Qt 5.15 matrix](https://doc.qt.io/archives/qt-5.15/windows.html) · [CMake](https://cmake.org/cmake/help/v3.27/command/find_package.html) · [SDK target macros](https://learn.microsoft.com/en-us/windows/win32/winprog/using-the-windows-headers). The matrix lists Windows 10 21H2. Treat 1607 as a project target needing its own evidence.

## Offline SDK and optional profiles

An explicit `-Kit` or `-SdkRoot` takes precedence. Check `CPP_QT_WIN_SDK`, project sdk, an SDK next to the skill, `%LOCALAPPDATA%/cpp_qt_win_skills/sdk.json` (absolute field `root`), the local SDK cache and the companion checkout. Honor an explicit missing location. Check independent installations via `QT51519_ROOT`, `QTDIR`, PATH or `-QtRoots` and pass the verified exact prefix to `-Kit`. In a full skills checkout `sdk/Doctor.cmd` diagnoses and `sdk/Setup.cmd -InstallMissing` implements the approved repository choice. A single copied skill contains all required scripts and the checksum lock. Public kits target Release with v143. A developer using v142 needs a compatible separate kit.

| Request | Build and stage selections |
|---|---|
| Normal Windows app | -Linkage Shared -Graphics Desktop, the defaults |
| CPU raster, no GPU imports | -Graphics Software for both build and deployment |
| One native EXE without an external CRT | -Linkage Static with a matching -static -static-runtime Qt kit |
| Both constraints | -Graphics Software -Linkage Static |

Quick path from the repository root for a user-requested single software executable is `.\sdk\Build.cmd -Template desktop -SingleExe -Software -Output .local/first`. The app directory contains the runtime payload. The SDK wrapper also accepts -Source and -Target for matching starter projects.

Standalone skill with a matching prefix, from its own directory

```powershell
powershell -NoProfile -File scripts/Build-Project.ps1 -Kit PREFIX -Source assets/examples -Build .local/static -Linkage Static -Graphics Software
```

Without a matching kit use the included Build-Qt.ps1 with the same -Linkage and -Graphics. Software is built in the -sw suffix and Static appends -mt. For example x64-v143-release-sw-mt/kit. The source recipe applies the pinned security series to verified originals for all profiles. Software has a separate graphics patch. It removes Qt 5's unconditional Windows D3D11 RHI and D3D9 adapter probe and builds qwindows explicitly. -Offline -UseNMake -SourceCache DIR uses the two official source tarballs from a local folder. Resume only a known identical interrupted build. The SDK uses these same scripts.

Keep optional GPU code and libraries outside a Software target. WARP and a runtime flag such as --software still need the imported graphics DLLs when linked. Use Qt Widgets with QPainter/QImage. Include immutable data via .qrc. Import static Qt plugins at link time and exercise each. Templates use qt5_import_plugins for Windows and SQLite. Configure matching plugin targets for other formats. Check pe-profile.json, late loads and a clean directory launch. Windows system libraries remain necessary. Static LGPL distribution needs a working relink path and the applicable notices and sources. Verify before distributing.

## Translation tools

Only for localization, check for matching `lupdate.exe` and `lrelease.exe` under the chosen SDK's `tools/linguist`, Qt bin or PATH. Check `-version` before use. If missing, offer the normal setup choices, including `./scripts/Install-Dependencies.ps1 -Component linguist` on a Windows x64 development host. Use `lupdate src -ts translations/app.ts` for C++ and UI files and `lrelease translations/app.ts -qm translations/app.qm`. Pass source paths directly. This optional package excludes QML and qmake project readers. Put `Q_OBJECT` on classes using `tr()`, enable AUTOMOC and install the translator before constructing widgets.
