# Maintaining the skills

[Русский](CONTRIBUTING.ru.md) · [Security](SECURITY.md) · [Evidence](docs/verification-0.3.0.md)

Version all three skills and the release together. A patch corrects compatible behavior, a minor adds compatible capabilities, a major marks incompatible changes. The Qt version is independent and requires an explicit user decision to change. Give every changed kit set its own revision and extraction directory.

1. Edit shared helpers under `skills/cpp-qt-windows-development`. Run `python tools/sync.py --write`. For gallery JSON use `python tools/gallery_data.py --write`. Review the diff and both languages. Keep each skill usable on its own.
2. In a local Python environment with `tests/requirements.txt` run `python -B -m unittest discover -s tests -v` and `python -B -m unittest discover -s tests/evaluation -v`. Run `python tests/gallery.py --native EXE` with the staged Style Lab and Chromium. Use `tests/discovery.ps1` for a copied skill and `tests/guest-runner.ps1` for local fixtures.
3. Check `sdk/Setup.ps1 -All -VerifyOnly`, then `tests/sdk.ps1` and `tests/tls/Test-Tls.ps1` per profile. Match `-Arch`, `-Graphics`, `-Linkage`, explicit TLS kit and new output directories. For Qt source and notice generation see [provenance](sdk/NOTICE.md). Commit reviewed archives and their manifest together. Keep `sdk/ms` and private data out of the index.
4. Record hashes, platform, guest tests, static analysis and gaps separately. CI's manual `all_profiles` job covers the eight kits. `build_qt` separately builds shared Qt from source. Review the Qt licence first. Use only authorized guests. Do not publish without approval.

Run `powershell -NoProfile -File tests/incremental.ps1 -Output .local/header-check` to exercise header tracking. The test edits only its own copy of the header and checks the compiler output timestamp.

## Local archives

Use a reviewed clean commit and an empty output directory. A fixed ZIP time avoids future-dated CMake files across time zones. Adjust the version and names together.

```powershell
New-Item -ItemType Directory dist/0.3.0
python -B tools/pack.py dist/0.3.0/skills
git archive --format=zip -1 --mtime=2026-01-01T00:00:00Z --prefix=cpp_qt_win_skills/ -o dist/0.3.0/cpp_qt_win_skills.zip HEAD
```

Optional private copy on your own licensed build PC, after [preparing sdk/ms](sdk/README.md) and reviewing the terms for your devices.

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File sdk/Test-Toolchain.ps1
python -B tools/pack_private.py dist/0.3.0/cpp_qt_win_skills.zip dist/0.3.0/private/cpp_qt_win_skills-0.3.0-portable.zip --for-own-build-devices
```

Keep private archives separate. Verify hashes, inspect package entries and run a build from a fresh extraction. Never zip the entire working directory.
