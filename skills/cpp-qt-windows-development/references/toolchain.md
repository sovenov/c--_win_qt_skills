# Build and evidence

Run scripts from this skill in a child Windows PowerShell 5.1 or pwsh process. Use a writable short scratch path and separate outputs per architecture, kit and configuration. Never change system PATH. Check-Environment.ps1 reads known install locations, PATH, QTDIR, QT51519_ROOT and optional -QtRoots. Add nonstandard roots explicitly. List visibility is neither proof of a guest OS nor permission. Only name user-approved guests with -ApprovedVM. No VM is required.

```powershell
powershell -NoProfile -File scripts/Check-Environment.ps1
powershell -NoProfile -File scripts/Build-Qt.ps1 -Root .local/q -FetchOnly
# After reviewing the Open Source terms and selecting that licence
powershell -NoProfile -File scripts/Build-Qt.ps1 -Root .local/q -ConfirmLicense -Jobs 4
powershell -NoProfile -File scripts/Build-Project.ps1 -Source assets/examples -Kit .local/q/x64-v143-release/kit -Build .local/app
```

Use VS Build Tools with x64/x86 tools, v143 (or -Toolset v142 from VS 2019), Windows SDK, vswhere and CMake 3.21+ with Ninja. The source build uses curl, tar with xz, Perl if needed, qmake and verified jom. Archives are pinned in Build-Qt.ps1. Keep recipe.json, config.summary, configure arguments, exact patches, kit prefix and hashes. Use a clean short path without spaces for Qt sources. Only use -Resume on your own intact tree after an interruption. After configuration changes use a fresh path. The script deliberately builds qtbase plus the deployment tool from qttools. It uses desktop OpenGL and bundled SQLite, omits OpenSSL, ICU, QML, SVG and WebEngine. Check actual features before networking or rendering. Add needed modules from the same official 5.15.19 release with separately verified hashes, dependency order, qmake from this prefix and a licence review.

Use -Arch x86 for both scripts and a matching kit. For Debug build Qt with -DebugAndRelease and use the corresponding kit path. Use -Config RelWithDebInfo for optimized code with separate PDBs. Use -Standard 17 only when needed. The helper builds supplied templates with presets. For an existing app use its own build and declared dependencies. Never point a cached tree at a different kit. Compare qmake -query, mkspecs/qconfig.pri, compiler, DLL versions, machine and actual loaded paths. Investigate mismatches without silently substituting a version. Keep replacement of compatible modified libraries possible.

## Evidence by environment

- Windows host, always build and exercise positive, failure, exit and recovery paths. Use fresh data folders, temporary INI settings and per-process variables. Separate a headless test from real display and keyboard checks. For the same binaries inspect PE imports, including DLLs and plugins, delay imports, API Set and runtime dependencies. WINVER and NTDDI only constrain headers.
- Approved target, additionally run a hash-matched staged copy locally inside the guest or on a test PC. Record actual OS build, architecture, loaded components, exercised actions, and missing coverage. Avoid guest changes, snapshots, services and installations unless specifically allowed.
- Linux, WSL or restricted CI, check source structure, portable logic, configuration, PE and data fixtures. Report Windows steps as unrun. Never raise the OS or CPU floor to satisfy a developer environment.

[Sources](https://download.qt.io/archive/qt/5.15/5.15.19/submodules/) · [Windows builds](https://doc.qt.io/archives/qt-5.15/windows-building.html) · [Qt 5.15 matrix](https://doc.qt.io/archives/qt-5.15/windows.html) · [CMake](https://cmake.org/cmake/help/v3.27/command/find_package.html) · [SDK target macros](https://learn.microsoft.com/en-us/windows/win32/winprog/using-the-windows-headers). The matrix lists Windows 10 21H2. Treat 1607 as a project target needing its own evidence.
