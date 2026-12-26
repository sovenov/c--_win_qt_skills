# cpp_qt_win_skills

Read DEVELOPMENT_PLAN.md and the latest test notes in docs before resuming. Work in this repository only. Keep the original rust_win_skills checkout read-only. No global skill installs, publishing, system changes or guest operations without specific permission.

New projects use exactly Qt 5.15.19 Open Source, shared, Qt Widgets by default, C++20 (17 when necessary), Ninja, MSVC v143 or v142, x64 or x86. Preserve existing projects. Only the user's explicit instruction authorizes a different Qt version. Never fall back to a detected kit. Target Windows 10 Enterprise LTSB 2016 build 14393 through Windows 11. Record loader checks separately from runtime observations.

Each folder under skills must work when copied alone. Keep entry points short, English, with references by task. User docs and history in English and Russian. Preserve upstream MIT notices. Update the plan, sync shared files and run tests before reporting. Use .local for scratch work. Keep raw build trees, private test data and VM images out of Git.

The optional sdk/ is the offline environment for this repository. Respect the user's choice of profile. Shared Desktop is the existing default. Software removes application-level D3D, DXGI and OpenGL requirements. Static is an explicit single-EXE option requiring a matching static-runtime build, plugin checks and a relink plan when distributing under LGPL. Preserve the 5.15.19 Open Source pin for every profile. Do not claim independence from Windows itself. Never commit unreviewed machine-specific SDK files or grant blanket redistribution rights.

## Continue from 0.3.0

Read [current evidence](docs/verification-0.3.0.md), [release steps](CONTRIBUTING.md) and [security scope](SECURITY.md). Keep the exact Open Source pin and the security patch set together. The active extraction is `sdk/qt-5.15.19-r1`. Use `sdk/Build.cmd -Template desktop -Output .local/NEW` for a clean starter. Never add `sdk/ms` or private archives to Git. Check for existing authorized local tools before suggesting installation. VM discovery is opt-in and distinct from permission to run a test. The 0.3.0 model comparison measures a specific local setup.

## 0.2.0

Read [SDK evidence](docs/sdk-verification.md) first. Per the user's explicit request the eight reviewed SDK archives, tools, Qt source archives, notices and patch belong in Git. Only the packed files listed in sdk/manifest.json are eligible. Keep extracted kits and local tests ignored. Never push without separate authorization. Verify with `powershell -NoProfile -File sdk/Setup.ps1 -All -VerifyOnly`. Use [the SDK commands](sdk/README.md) before resorting to network downloads. Keep templates, licence information, and per-profile smoke tests in sync.

## Earlier work

- Start with [the release evidence](docs/verification.md), [the original research](docs/research.md) and git status. Keep the checkout directory name independent of the project identifier. Use .local for machine-specific kits and reports. It is deliberately absent in a fresh checkout.
- Run `python tools/sync.py` and `python tools/gallery_data.py` to detect drift. Use --write on the relevant tool only after editing the authoritative development helpers or UI JSON. Test the independent directories with `python -B -m unittest discover -s tests -v`.
- Follow [the README](README.md) for release builds. Set -Python explicitly to the interpreter with tests/requirements.txt. Use new outputs per architecture. Run tests/windows.ps1 for negative cases, tests/guest-runner.ps1 for local fixtures and tests/gallery.py --native EXE for browser/Qt parity. Normal verification must work without virtualization. Installation tests are separate.
- Record host OS, compiler, build configuration, path-independent hashes, actual guest evidence and manual gaps. Keep raw logs, paths, model transcripts, private symbols and signing material out of Git. Compare prior results only on matching trials. Rebuild standalone ZIPs in a new empty destination with tools/pack.py after all changes.
