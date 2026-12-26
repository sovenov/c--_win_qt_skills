---
name: cpp-qt-windows-development
description: Build, port, debug and profile Windows C++ applications using Qt, MSVC, CMake and Win32. Includes QObject lifetime, worker shutdown, model data, storage, low CPU overhead and 1607 compatibility. Разработка и перенос приложений C++ Qt под Windows. Skip standalone styling, installer-only work and unrelated C++ targets.
license: MIT
metadata:
  version: "0.3.0"
---

# Windows C++ development

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

Prefer the [offline SDK](references/toolchain.md). Check the exact profile and security revision. Standard support ended in 2025. SDK 0.3 uses Windows Schannel for HTTPS. Earlier bundles omit TLS. ICU, SVG and QML are separate. Before a long Qt source rebuild explain the cost and confirm the user wants it unless already requested.

- Start a new Widgets app with `scripts/New-QtProject.ps1 -Template desktop -Destination APP`. Choose console for a CLI. Use [examples](references/examples.md) for specific features. Keep tests out of production entry points.
- Reproduce failures and a neighboring success. For [workers, models, networking and storage](references/architecture.md) verify ownership, cancellation and shutdown. Check TLS capability before HTTPS and reject invalid certificates.
- For [Win32 integration](references/windows.md) check availability on 14393. For [ports](references/ports.md) compare original inputs, output and recovery. For [performance](references/performance.md) measure idle and representative load first.
- Build and test requested behavior, failures and exit. For a single EXE select `-Linkage Static`. For CPU-only rendering add `-Graphics Software`. Check the staged binary, optional plugins and runtime dependencies.
- Report local results, static analysis, target execution and gaps separately. With no Windows host do [available checks](references/toolchain.md) and mark native steps unrun.
