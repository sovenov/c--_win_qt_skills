# Design sources / Основания решений

[Original MIT revision](https://github.com/sovenov/rust_win_skills/tree/ce33be9013aa634b3d3295b762ba6cf3db057dbe) · ce33be9013aa634b3d3295b762ba6cf3db057dbe. Compared the local checkout with upstream HEAD using ls-remote. The original stays read-only.

| Studied material | Decision for Qt |
|---|---|
| Both entry points, agents metadata, EN/RU guides and history | Keep routing narrow. Split shipping from development so installer tasks need one skill. Use complete independent directory copies. |
| Architecture, migration, recovery, Win32 ownership, CLI recording, starter examples | Bind UI callbacks to QObject lifetimes, record raw streams, test close during work and preserve formats. |
| CPU scan, acceleration, workload budgets, comparative process counters | Isolate optional intrinsics in one translation unit. Test forced fallback, awkward lengths and idle CPU. |
| Compatibility and release profiles, API Set, guest staging, Inno | Inspect the entire shipped tree including Qt plugins and the CRT. Stage a hash manifest only for approved systems. |
| Style profiles, layout switcher, native samples, comparison and frame tools | Share one theme definition between file-based HTML and Qt Widgets. Separate real captures from simulations. |
| Windows/portable CI, evaluation scripts, blind IDs and rubric | Keep assessments and expected criteria out of prompts, measure time and tokens separately from quality. Never extrapolate source-project scores. |

Reused under the included sovenov MIT notice from that revision. Development uses record_cli.py, compare_runs.py and Measure-Process.ps1 (renamed Measure-Performance.ps1). Deployment uses check_imports.py. UI uses Save-Window.ps1 (Capture-Window.ps1), check_contrast.py, compare_ui.py, comparison.html and frame_times.py. PowerShell namespaces are isolated. No Rust executables, screenshots or generated model results were transferred.

[Agent Skills](https://agentskills.io/specification) · [Codex](https://developers.openai.com/codex/skills/) · [Claude Code](https://code.claude.com/docs/en/skills) · [CMake presets](https://cmake.org/cmake/help/v3.27/manual/cmake-presets.7.html) · [Qt 5 CMake](https://doc.qt.io/archives/qt-5.15/cmake-manual.html). See individual references for build, OS, runtime and licence sources.

Взяты архитектурные решения и универсальные инструменты под MIT. В поставке Qt отдельно проверяем плагины, разрядность, версию и условия распространения. Сравнения исходного проекта не являются результатами новых скиллов.

The deployment asset Apache-2.0.txt is a verbatim [Apache Software Foundation licence](https://www.apache.org/licenses/LICENSE-2.0.txt), SHA-256 cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30. It is excluded from the project MIT grant.
