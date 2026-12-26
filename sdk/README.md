# Selective Windows setup

[Русский](README.ru.md) · [Skills](../README.md) · [Package list and SHA-256](../skills/cpp-qt-windows-development/assets/dependencies.json)

This folder holds launchers. The companion repository `c++_win_qt_req` supplies individual packages, sources, patches and notices. A configured PC requires no companion download.

## Check first

Run `.\sdk\Doctor.cmd` for x64 Desktop Shared. Request a different profile with matching flags throughout. Use `-Details` for local paths and `-IncludeVMs` only for requested inventory. `Requirements.Ready` describes local prerequisites. Actual builds and runtime tests remain necessary.

If ready, go straight to the build. Otherwise show `Missing` and let the developer choose.

1. Use Visual Studio Installer with Community or Build Tools, Desktop development with C++, matching MSVC and Windows SDK. Add C++ CMake tools as needed. Qt 5.15.19 Open Source can be [built from the official sources](../README.md#alternative-source-build).
2. Let the developer supply the tools and paths, for example `.\sdk\Doctor.cmd -Kit C:\Qt\5.15.19\msvc_x64`.
3. With approval, have the agent obtain only `Components` from `c++_win_qt_req`. Handle `Manual` separately.

## Select files

Sibling folders are detected automatically. For a different root set `$env:CPP_QT_WIN_REQ = 'D:\src\c++_win_qt_req'`. To use a remote source supply `-Source` with a trusted HTTPS raw file base at a reviewed commit or set `CPP_QT_WIN_REQ_URL`. Use direct file URLs without redirects. A GitHub pattern after publication is `https://raw.githubusercontent.com/OWNER/REPO/COMMIT` with real values.

```powershell
.\sdk\Doctor.cmd -Arch x86 -Graphics Software -Linkage Static
# Only after the repository option is chosen
.\sdk\Setup.cmd -InstallMissing -Arch x86 -Graphics Software -Linkage Static
# Independent examples for individual packages
.\sdk\Setup.cmd -Component ninja
.\sdk\Setup.cmd -Component cmake
.\sdk\Setup.cmd -Component x64-software-static
.\sdk\Setup.cmd -Component qtbase,qttools
```

`Setup.cmd` alone shows a plan. `-All -VerifyOnly` checks all local files without extracting. The installer checks size and SHA-256 against the skill lock before extraction and reuses valid cached files. An explicit `-Component` also supports preparing another machine.

To choose a separate destination use `-Destination D:\QtSDK` then set `$env:CPP_QT_WIN_SDK = 'D:\QtSDK'` for later commands. The default is the discovered SDK including the companion's `sdk` folder, otherwise `%LOCALAPPDATA%\cpp_qt_win_skills\sdk`. See [copied skill commands](../skills/cpp-qt-windows-development/references/toolchain.md).

If setup fails, stop automated installation. Report the reason and remaining items. Offer `c++_win_qt_req/README.md` and `.\sdk\Setup.ps1 -Component NAME` from that repository for manual use. Let the developer supply their own trusted tools and repeat the check. Investigate a mismatched hash or choose a fresh destination.

## Build and verify

```powershell
.\sdk\Doctor.cmd -Arch x86 -Graphics Software -Linkage Static
.\sdk\Build.cmd -Template desktop -Arch x86 -SingleExe -Software -Output .local\demo
```

Inspect `.local\demo\app`. Omit `-SingleExe -Software` for a normal DLL build. `QuickStart.cmd` expects x64 Software Static. `Build.cmd` never downloads packages. For an offline source rebuild prepare `qtbase,qttools`, review the Qt terms and use `Rebuild-Qt.ps1 -SourceCache DIR -Root SHORT_PATH -ConfirmLicense`. Check [distribution requirements](../skills/cpp-qt-windows-deployment/references/licensing.md).

Both Git trees exclude Microsoft files. An authorized private `c++_win_qt_req\sdk\ms` or `CPP_QT_WIN_MSVC` folder supports development without installing Visual Studio on the build PC. Windows system libraries remain necessary.
