# cpp_qt_win_skills

[Русский](README.ru.md) · [Offline gallery](index.html) · [Measured results](docs/sdk-verification.md) · [Source review](docs/research.md) · [History](CHANGELOG.md)

Three independent Agent Skills for building Windows desktop software with C++ and Qt. Each directory works by itself in Codex, Claude Code or another agent supporting SKILL.md.

| Choose a skill | What you get |
|---|---|
| [cpp-qt-windows-development](skills/cpp-qt-windows-development/SKILL.md) | Project generator, nine runnable programs, storage, thread lifetime, ports, CPU dispatch and D3D11 fallback |
| [cpp-qt-windows-ui-design](skills/cpp-qt-windows-ui-design/SKILL.md) | Live Qt Widgets Style Lab, offline Russian gallery, 16 looks, 12 layouts, 64 controls and patterns, capture and comparison |
| [cpp-qt-windows-deployment](skills/cpp-qt-windows-deployment/SKILL.md) | Standalone desktop sample, deployment, PE/API Set analysis, licence inventory, ZIP, Inno Setup and optional guest testing |

**New applications require Qt 5.15.19 Open Source exactly**, shared libraries by default, Widgets by default, C++20 or C++17 where needed, MSVC v143 or v142, CMake presets and Ninja. No automatic fallback. Changing Qt versions requires an explicit user instruction. Keep an existing application's Qt version, architecture, conventions and OS floor. The supplied templates and kit-specific helpers target 5.15.19.

Target Windows 10 Enterprise LTSB 2016 version 1607 build 14393 through Windows 11. The [Qt matrix](https://doc.qt.io/archives/qt-5.15/windows.html) and this project's tested configurations have different scope. See [the actual matrix](docs/verification.md). Virtualization is optional.

## Build offline

The complete repository includes [eight local SDK profiles](sdk/README.md) for x64 and x86. On a Windows x64 host with MSVC v143 x64/x86 tools and Windows SDK, run from the repository root using an unused output directory.

```powershell
powershell -NoProfile -File sdk/Build.ps1 -Example style-lab -SingleExe -Software -Output .local/my-lab
```

Run `.local/my-lab/app/style-lab.exe`. The independent -SingleExe and -Software switches select embedded Qt plugins with the static CRT and raster-only Qt without D3D, DXGI or OpenGL imports. Omit both for the default shared Desktop kit. Add -Arch x86 for 32-bit. CMake, CTest, Ninja, Qt and the matching Qt sources are bundled. Review the [test matrix](docs/sdk-verification.md), [distribution terms](sdk/NOTICE.md) and [previous tests](docs/verification.md). Provide corresponding source, notices and relinking material where required.

## Start without installing anything

Open [index.html](index.html) from disk. Choose a style, layout and colors, compare a second profile, export JSON and open it in Style Lab. The **Снимки Qt** tab contains actual Qt captures. The editor presents an interactive HTML study.

![Offline gallery](docs/gallery.png)

For a repository-local skill installation copy one complete skill directory into the target project's `.agents/skills/` for Codex or `.claude/skills/` for Claude Code. Preserve its directory name. For another host follow its Agent Skills location. From the project root this example creates a new directory only when the skill is absent. Set the destination to the actual target repository first.

```powershell
$project = Read-Host 'Target repository path'
$name = 'cpp-qt-windows-development'
$parent = Join-Path (Resolve-Path -LiteralPath $project).Path '.agents/skills'
[void][IO.Directory]::CreateDirectory($parent)
if (Test-Path -LiteralPath "$parent/$name") { throw 'Review existing copy before updating' }
Copy-Item -LiteralPath "skills/$name" -Destination $parent -Recurse
```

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
pwsh -NoProfile -File "$dev/scripts/New-QtProject.ps1" -Example desktop -Destination .local/words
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

For authors use [AGENTS.md](AGENTS.md) and [the checklist](DEVELOPMENT_PLAN.md). Prepare an offline [evaluation](tests/evaluation/README.md) without calling a model. Each skill includes a copy of the MIT notice. Project content is [MIT](LICENSE) except identified third-party material. Qt, runtimes and other dependencies retain their own terms. Individual skill archives stay small. The complete repository carries the ready-to-extract SDK and original source archives.
