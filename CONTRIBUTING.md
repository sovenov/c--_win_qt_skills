# Maintaining the skills

[Русский](CONTRIBUTING.ru.md) · [Security](SECURITY.md) · [Evidence](docs/verification-0.4.0.md)

Version all three skills and the release together. A patch corrects compatible behavior, a minor adds compatible capabilities, a major marks incompatible changes. The Qt version is independent and requires an explicit user decision to change. Give every changed kit set its own revision and extraction directory.

1. Edit shared helpers under `skills/cpp-qt-windows-development`. Run `python tools/sync.py --write`. For gallery JSON use `python tools/gallery_data.py --write`. Review the diff and both languages. Keep each skill usable on its own.
2. In a local Python environment with `tests/requirements.txt` run `python -B -m unittest discover -s tests -v` and `python -B -m unittest discover -s tests/evaluation -v`. Run `python tests/gallery.py --native EXE` with the staged Style Lab and Chromium. Use `tests/discovery.ps1` for a copied skill and `tests/guest-runner.ps1` for local fixtures.
3. Run `tests/dependencies.ps1` in a fresh Windows PowerShell process. Supply `-Repository` with the `c++_win_qt_req` location for integration checks. Run `python -B -m unittest discover -s tests -v` and `.\sdk\Setup.ps1 -All -VerifyOnly` in the companion repo. Use `tests/sdk.ps1` and `tests/tls/Test-Tls.ps1` per profile. Run `tests/incremental.ps1 -Output .local/header-check` with a prepared x64 Software Static kit.
4. After a package change, compare companion `sdk/manifest.json` with development `assets/dependencies.json`. Pin its new SHA-256 in `scripts/Install-Dependencies.ps1`, copy the same script to companion `sdk/Setup.ps1` and resync. Keep package archives in the companion only. Keep `sdk/ms` and private data outside both Git histories.
5. Skills CI runs without the SDK. The manual `all_profiles` matrix takes `packages_url` pointing at raw HTTPS files at a reviewed commit. `build_qt` builds from source separately after licence review. Record host and guest checks separately. Publication requires explicit permission.

## Local skill archives

Use a clean commit and a new output directory.

```powershell
New-Item -ItemType Directory dist/0.4.0
python -B tools/pack.py dist/0.4.0/skills
git archive --format=zip -1 --mtime=2026-01-01T00:00:00Z --prefix=cpp_qt_win_skills/ -o dist/0.4.0/cpp_qt_win_skills.zip HEAD
```
