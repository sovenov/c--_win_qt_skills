# cpp_qt_win_skills

[Русский](README.ru.md) · [Offline gallery](index.html) · [Measured results](docs/verification-1.0.0.md) · [Source review](docs/research.md) · [History](CHANGELOG.md)

Three independent Agent Skills for building Windows desktop software with C++ and Qt. Each directory works by itself in Codex, Claude Code or another agent supporting SKILL.md.

| Choose a skill | What you get |
|---|---|
| [cpp-qt-windows-development](skills/cpp-qt-windows-development/SKILL.md) | Project generator, nine runnable programs, storage, thread lifetime, ports, CPU dispatch and D3D11 fallback |
| [cpp-qt-windows-ui-design](skills/cpp-qt-windows-ui-design/SKILL.md) | Live Qt Widgets Style Lab, offline Russian gallery, 16 looks, 12 layouts, 64 controls and patterns, capture and comparison |
| [cpp-qt-windows-deployment](skills/cpp-qt-windows-deployment/SKILL.md) | Standalone desktop sample, deployment, PE/API Set analysis, licence inventory, ZIP, Inno Setup and optional guest testing |

**New applications require Qt 5.15.19 Open Source exactly**, shared libraries by default, Widgets by default, C++20 or C++17 where needed, MSVC v143 or v142, CMake presets and Ninja. No automatic fallback. Changing Qt versions requires an explicit user instruction. Keep an existing application's Qt version, architecture, conventions and OS floor. The supplied templates and kit-specific helpers target 5.15.19.

Target Windows 10 Enterprise LTSB 2016 version 1607 build 14393 through Windows 11. The [Qt matrix](https://doc.qt.io/archives/qt-5.15/windows.html) and this project's tested configurations have different scope. See [the actual matrix](docs/verification.md). Virtualization is optional.

## Start with 1.0.0

For a code review, UI design or small edit, use the relevant skill and skip build setup. [Individual packages](https://github.com/sovenov/c--_win_qt_req/blob/v1.0.0/README.md) are available without a clone. With agent setup selected the installer uses a sibling `c--_win_qt_req` or `c++_win_qt_req` checkout, then the pinned GitHub commit if no local checkout is available. Translation tools have their own `linguist` package.

This checkout contains skills, examples, scripts and tests. The separate `c++_win_qt_req` repository holds the packages. A configured PC needs only the skills.

Check your target first. Run `.\sdk\Doctor.cmd` for a normal build. For a single software-rendered EXE use the following command.

```powershell
.\sdk\Doctor.cmd -Linkage Static -Graphics Software
```

When `Requirements.Ready` is `true`, proceed to the build. Otherwise the agent offers standard installers, developer-managed setup, or agent-assisted setup of the missing components from `c++_win_qt_req`. For the third option run `.\sdk\Setup.cmd -InstallMissing -Linkage Static -Graphics Software`. [Individual files, HTTPS and manual setup](sdk/README.md).

Build a window in a new output directory.

```powershell
.\sdk\Build.cmd -Template desktop -SingleExe -Software -Output .local\my-app
```

Edit `.local\my-app\source`. Run the EXE in `.local\my-app\app`. Choose `-Template console` for a CLI or `-Example` for a demo. Use `-SingleExe` to embed Qt, plugins and the C++ runtime. Use `-Software` to select raster rendering without required D3D, DXGI or OpenGL imports. Omit both for shared Desktop. Add `-Arch x86` for 32-bit targets. Windows system libraries remain necessary.

[Eight profiles and Windows 1607 checks](docs/verification-0.3.0.md) · [Security and Schannel](SECURITY.md) · [Model comparison](tests/evaluation/results-0.3.0.md) · [Licences and relinking](skills/cpp-qt-windows-deployment/references/licensing.md).

## Start without installing anything

Open [index.html](index.html) from disk. Choose a style, layout and colors, compare a second profile, export JSON and open it in Style Lab. The **Снимки Qt** tab contains actual Qt captures. The editor presents an interactive HTML study.

![Offline gallery](docs/gallery.png)

## Install and update for an agent

[Release 1.0.0](https://github.com/sovenov/c--_win_qt_skills/releases/tag/v1.0.0) provides three independent ZIPs and the full lightweight project. From a trusted checkout, use the first two lines for initial installation. The remaining commands inspect or update installed skills on request.

```powershell
$manager = '.\skills\cpp-qt-windows-development\scripts\Manage-Skills.ps1'
& $manager -Action Install -Source .
& $manager -Action Status
& $manager -Action Check -Latest
& $manager -Action Update -Latest
```

The default is the `skills` folder inside `CODEX_HOME` or `$HOME\.codex`. For project scope or another agent, pass `-Destination PATH` on each call, for example `.agents\skills` or `.claude\skills`. For one skill use `-Skill development`, `ui-design` or `deployment`. Confirm discovery in a new session.

`Status` runs offline. `Check -Latest` compares versions with the latest stable GitHub release. `Update` checks SHA-256 and stops on local edits. Use `-Action Update -Source .` for a development checkout. Use `& $manager -Action Reinstall -Version 1.0.0` to restore a release. Reinstallation preserves previous copies outside the skills folder and returns each `Backup` path. By default an update covers installed skills only.

Every installed folder includes [the manager](skills/cpp-qt-windows-development/scripts/Manage-Skills.ps1) and [recovery instructions](skills/cpp-qt-windows-development/references/maintenance.md). Manual extraction also works. Review changes before enrolling a manual copy through explicit reinstallation. Application tasks never trigger skill updates.

A copied skill has no SDK binaries. For a separate SDK set `$env:CPP_QT_WIN_SDK = 'C:\Q\c++_win_qt_req\sdk'` in the agent's session using the actual location, or supply `-SdkRoot`. Use `sdk\Doctor.cmd` for diagnostics.

Restart discovery in a fresh session. Invoke `$cpp-qt-windows-development` in Codex or `/cpp-qt-windows-development` in Claude Code. Implicit routing depends on the host and available descriptions. For a combined task expose the relevant folders. Git changes do not update installed copies. Compare local modifications before replacing anything.

- `$cpp-qt-windows-development Create a cancellable folder copier with no overwrite and test interruption.`
- `$cpp-qt-windows-ui-design Reproduce the attached settings window at 125% and verify keyboard order.`
- `$cpp-qt-windows-deployment Inspect my staged x86 release and explain which 1607 imports remain unverified.`

## Alternative source build

Use a Windows host with x64/x86 Visual C++ tools, Windows SDK, CMake 3.21+, Ninja and PowerShell. See [the build recipe](skills/cpp-qt-windows-development/references/toolchain.md) for prerequisites, source provenance and exact switches. Commands run from this repository root. Use a new scratch path outside the repository if its name contains spaces. Each skill includes the same build helpers.

```powershell
$dev = 'skills/cpp-qt-windows-development'
pwsh -NoProfile -File "$dev/scripts/Check-Environment.ps1"
pwsh -NoProfile -File "$dev/scripts/Build-Qt.ps1" -Root .local/q -FetchOnly
# After reviewing and accepting the applicable Qt Open Source terms
pwsh -NoProfile -File "$dev/scripts/Build-Qt.ps1" -Root .local/q -ConfirmLicense
$kit = (Resolve-Path .local/q/x64-v143-release/kit).Path
pwsh -NoProfile -File "$dev/scripts/New-QtProject.ps1" -Template desktop -Destination .local/words
pwsh -NoProfile -File "$dev/scripts/Build-Project.ps1" -Kit $kit -Source .local/words -Build .local/words-bin
pwsh -NoProfile -File "$dev/scripts/Build-Project.ps1" -Kit $kit -Source skills/cpp-qt-windows-ui-design/assets/examples -Build .local/lab-bin
```

For an already verified matching prefix set `$kit` directly and skip fetching and building Qt. Replace pwsh with powershell for Windows PowerShell 5.1. The local source recipe verifies SHA-256 for [qtbase and qttools](https://download.qt.io/archive/qt/5.15/5.15.19/submodules/) and [jom](https://download.qt.io/official_releases/jom/). It builds qtbase and windeployqt. Additional modules require separate same-version sources and licence checks. Keep this end-of-life branch under a specific security maintenance plan.

## Verify and run

Python 3.10+ for audits, corpus and tests. From a disposable virtual environment run the following. The browser download can be skipped with an installed Chromium executable in `PLAYWRIGHT_CHROMIUM`.

```powershell
python -m pip install -r tests/requirements.txt
python -B -m unittest discover -s tests -v
python -m playwright install chromium --only-shell
python tests/gallery.py
pwsh -NoProfile -File tools/verify-windows.ps1 -Kit $kit -Python (Get-Command python).Source -Output .local/check-x64
& ./.local/check-x64/package/style-lab.exe
python tests/gallery.py --native .local/check-x64/package/style-lab.exe
python tools/pack.py dist/skills
```

Shared stages include release MSVC runtime libraries by default. Use -SystemCRT for a documented installed runtime prerequisite. For x86 use the matching prefix and -Arch x86. For the native desktop sample lifecycle use `pwsh -NoProfile -File tests/installer.ps1 -Kit $kit` after reviewing the isolated test. It builds two setup programs without registration or shortcuts, runs them in a new temporary directory and verifies removal. No VM or installer runs during ordinary unit tests. Consult [deployment guidance](skills/cpp-qt-windows-deployment/references/release.md) and [the licensing checklist](skills/cpp-qt-windows-deployment/references/licensing.md) before distributing anything.

For authors use [AGENTS.md](AGENTS.md) and [the checklist](DEVELOPMENT_PLAN.md). Prepare an offline [evaluation](tests/evaluation/README.md) without calling a model. Each skill includes a copy of the MIT notice. Project content is [MIT](LICENSE) except identified third-party material. Qt, runtimes and other dependencies retain their own terms. Individual skill archives stay small. Kits and original sources live in the [companion repository](https://github.com/sovenov/c--_win_qt_req/blob/v1.0.0/README.md).
