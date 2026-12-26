---
name: cpp-qt-windows-development
description: Build, port, debug and profile Windows C++ applications using Qt, MSVC, CMake and Win32. Includes QObject lifetime, worker shutdown, model data, storage, low CPU overhead and 1607 compatibility. Разработка и перенос приложений C++ Qt под Windows. Skip standalone styling, installer-only work and unrelated C++ targets.
license: MIT
metadata:
  version: "1.0.0"
---

# Windows C++ development

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

## Choose the scope

- For planning, design, a review or a small source edit, read only the relevant references. Skip SDK setup, deployment and VM checks until the task needs them. State which native checks remain.
- For a build run `scripts/Check-Environment.ps1` with the requested `-Arch`, `-Graphics` and `-Linkage` first. Read `Requirements.Warnings`. When ready, reuse local tools without downloads.
- Otherwise list just the gaps. Offer standard installers (Visual Studio Community or Build Tools), developer-managed setup or agent preparation from [the package repository](https://github.com/sovenov/c--_win_qt_req/tree/v1.0.0). Wait for the developer's choice unless already given.
- For agent setup follow [selective installation](references/toolchain.md). Obtain only `Requirements.Components` at the pinned commit in `assets/repository.json`. Recheck. On failure stop automated installation, explain remaining items including `Manual` and link to the repository's manual steps.

Qt 5.15.19 preserves the Windows 1607 target. Standard support for Qt 5.15 ended in 2025. Require revision `2026.12-r1` and Schannel for managed kits. Flag external provenance and TLS gaps. ICU, SVG and QML are separate. Explain the cost of building Qt and confirm unless already requested.

For explicit skill updates or reinstalls follow [maintenance](references/maintenance.md). Never auto-update during an application task.

## Workflow

- Start a new Widgets app with `scripts/New-QtProject.ps1 -Template desktop -Destination APP`. Choose console for a CLI. Use [examples](references/examples.md) for specific features. Keep tests out of production entry points.
- Reproduce failures and a neighboring success. For [workers, models, networking and storage](references/architecture.md) verify ownership, cancellation and shutdown. Check TLS capability before HTTPS and reject invalid certificates.
- For [Win32 integration](references/windows.md) check availability on 14393. For [ports](references/ports.md) compare original inputs, output and recovery. For [performance](references/performance.md) measure idle and representative load first.
- Build and test requested behavior, failures and exit. For a single EXE select `-Linkage Static`. For CPU-only rendering add `-Graphics Software`. Check the staged binary, optional plugins and runtime dependencies.
- Report local results, static analysis, target execution and gaps separately. With no Windows host do [available checks](references/toolchain.md) and mark native steps unrun.
