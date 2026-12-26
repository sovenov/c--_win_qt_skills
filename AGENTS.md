# cpp_qt_win_skills

Read DEVELOPMENT_PLAN.md and the latest test notes in docs before resuming. Work in this repository and use the separate c++_win_qt_req checkout only for authorized package tasks. Keep the original rust_win_skills checkout read-only. No global skill installs, publishing, system changes or guest operations without specific permission.

New projects use exactly Qt 5.15.19 Open Source, shared, Qt Widgets by default, C++20 (17 when necessary), Ninja, MSVC v143 or v142, x64 or x86. Preserve existing projects. Only the user's explicit instruction authorizes a different Qt version. Never fall back to a detected kit. Target Windows 10 Enterprise LTSB 2016 build 14393 through Windows 11. Record loader checks separately from runtime observations.

Each folder under skills must work when copied alone. Keep entry points short, English, with references by task. User docs and history in English and Russian. Preserve upstream MIT notices. Update the plan, sync shared files and run tests before reporting. Use .local for scratch work. Keep raw build trees, private test data and VM images out of Git.

The sdk/ directory contains launchers. Packages and the optional private developer folder belong to the separate c++_win_qt_req checkout. Respect the user's choice of profile. Shared Desktop is the existing default. Software removes application-level D3D, DXGI and OpenGL requirements. Static is an explicit single-EXE option requiring a matching static-runtime build, plugin checks and a relink plan when distributing under LGPL. Preserve the 5.15.19 Open Source pin for every profile. Do not claim independence from Windows itself. Never commit unreviewed machine-specific SDK files or grant blanket redistribution rights.

## Continue from 1.0.0

Read [current evidence](docs/verification-1.0.0.md), [release steps](CONTRIBUTING.md) and [security scope](SECURITY.md). For build tasks run `sdk/Doctor.cmd` with the requested profile first. Use the developer's working tools without downloads. For gaps offer standard installation, developer-managed setup or agent-assisted preparation of only missing components. When the repository choice is authorized use `sdk/Setup.cmd -InstallMissing` with the same profile. On failure identify remaining items and give manual instructions using `c++_win_qt_req/README.md`. Do not install extra components. Use `sdk/Build.cmd -Template desktop -Output .local/NEW` for a starter.

For an authorized install, update or repair use [the lifecycle guide](skills/cpp-qt-windows-development/references/maintenance.md). Check the destination and Status first. Keep local edits and backups. Run tests/maintenance.ps1 in isolation. Never publish a release or update installed copies during ordinary application work. Use tools/sync.py --repository PATH for the local companion and --remote to compare the fixed public commit before release.

The reviewed extraction folder is `qt-5.15.19-r1`. Preserve the pin and security series together. Only the small catalog, helpers and standalone source recipe belong here. Keep binaries, archives, extraction folders and private data out of Git. The approved packages, sources and notices belong in c++_win_qt_req, with sdk/ms always excluded. Never push either repository without permission. VM discovery is opt-in and distinct from permission to run a test.

## Earlier work

- Start with [the release evidence](docs/verification.md), [the original research](docs/research.md) and git status. Keep the checkout directory name independent of the project identifier. Use .local for machine-specific kits and reports. It is deliberately absent in a fresh checkout.
- Run `python tools/sync.py` and `python tools/gallery_data.py` to detect drift. Use --write on the relevant tool only after editing the authoritative development helpers or UI JSON. Test the independent directories with `python -B -m unittest discover -s tests -v`.
- Follow [the README](README.md) for release builds. Set -Python explicitly to the interpreter with tests/requirements.txt. Use new outputs per architecture. Run tests/windows.ps1 for negative cases, tests/guest-runner.ps1 for local fixtures and tests/gallery.py --native EXE for browser/Qt parity. Normal verification must work without virtualization. Installation tests are separate.
- Record host OS, compiler, build configuration, path-independent hashes, actual guest evidence and manual gaps. Keep raw logs, paths, model transcripts, private symbols and signing material out of Git. Compare prior results only on matching trials. Rebuild standalone ZIPs in a new empty destination with tools/pack.py after all changes.
