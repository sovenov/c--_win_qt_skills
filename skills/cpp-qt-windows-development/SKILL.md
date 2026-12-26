---
name: cpp-qt-windows-development
description: Build, port, debug and profile Windows C++ applications using Qt, MSVC, CMake and Win32. Includes QObject lifetime, worker shutdown, model data, storage, low CPU overhead and 1607 compatibility. Разработка и перенос приложений C++ Qt под Windows. Skip standalone styling, installer-only work and unrelated C++ targets.
license: MIT
metadata:
  version: "0.4.0"
---

# Windows C++ development

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

## Before using build tools

1. Run `scripts/Check-Environment.ps1` for the requested `-Arch`, `-Graphics` and `-Linkage`. For a review or design task check only tools actually needed. Reuse matching local tools. If ready, skip downloads and installation entirely.
2. If something is missing, list just the gaps. Offer three choices and wait for the developer's selection unless already given. Use standard installers (Visual Studio Community or Build Tools), let the developer supply the tools, or let the agent prepare missing packages from `c++_win_qt_req`.
3. For the repository choice follow [selective setup](references/toolchain.md). Fetch only `Requirements.Components` and recheck. If setup fails or `Manual` is nonempty, give the exact remaining items and manual steps including `c++_win_qt_req/README.md`. Stop automatic installation. Never change the Qt version or machine policy.

Check the security revision and TLS features. Standard support ended in 2025. Kits with revision `2026.12-r1` use Schannel. ICU, SVG and QML are separate. Explain the cost of rebuilding Qt from source and confirm unless already requested.

## Workflow

- Start a new Widgets app with `scripts/New-QtProject.ps1 -Template desktop -Destination APP`. Choose console for a CLI. Use [examples](references/examples.md) for specific features. Keep tests out of production entry points.
- Reproduce failures and a neighboring success. For [workers, models, networking and storage](references/architecture.md) verify ownership, cancellation and shutdown. Check TLS capability before HTTPS and reject invalid certificates.
- For [Win32 integration](references/windows.md) check availability on 14393. For [ports](references/ports.md) compare original inputs, output and recovery. For [performance](references/performance.md) measure idle and representative load first.
- Build and test requested behavior, failures and exit. For a single EXE select `-Linkage Static`. For CPU-only rendering add `-Graphics Software`. Check the staged binary, optional plugins and runtime dependencies.
- Report local results, static analysis, target execution and gaps separately. With no Windows host do [available checks](references/toolchain.md) and mark native steps unrun.
