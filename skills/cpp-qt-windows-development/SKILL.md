---
name: cpp-qt-windows-development
description: Build, port, debug and profile Windows C++ applications using Qt, MSVC, CMake and Win32. Includes QObject lifetime, worker shutdown, model data, storage, low CPU overhead and 1607 compatibility. Разработка и перенос приложений C++ Qt под Windows. Skip standalone styling, installer-only work and unrelated C++ targets.
license: MIT
metadata:
  version: "0.2.0"
---

# Windows application development

1. Establish the requested action. Keep a review read-only. For a fix, reproduce the failure and an adjacent success first. Inspect the current build, lifecycle, data formats and OS floor. Preserve an existing project's Qt version, stack, data and conventions unless explicitly asked to change them.
2. For new work use **Qt 5.15.19 Open Source only**, shared by default, C++20 (17 where required), Qt Widgets for desktop, MSVC v143 (v142 alternative), x64 by default, Windows 10 Enterprise LTSB 2016 build 14393 through Windows 11. Only the user can authorize a version change. Never substitute the nearest kit. Use [toolchain and test modes](references/toolchain.md) and scripts/Check-Environment.ps1. Prefer the matching offline SDK. If unavailable, use the verified official source recipe. Do available local work even without a VM.
3. Choose one observable slice from input to result and recovery. For a new app copy a [runnable example](references/examples.md) with scripts/New-QtProject.ps1 into a fresh location. Prefer Core for CLI and Widgets for forms and tables. Choose Quick only for a justified scene workload with same-release modules. Avoid Qt 6 APIs.
4. Read [architecture and ownership](references/architecture.md) for worker, model, network or persistence work. For system integration and failures use [Windows boundaries](references/windows.md). For ports, capture [source behavior](references/ports.md) before replacing it. For high CPU, GPU, battery or memory read [performance](references/performance.md). Limit scope to the affected path.
5. Build the requested configuration. Exercise success, failed input and shutdown. Use Qt Test, CTest and a staged run when relevant. Inspect actual imports and delayed paths for new Windows dependencies. Distinguish tested machine, static findings, target runs and open cases. Keep personal inputs, dumps and paths private.

For a single native EXE choose -Linkage Static and embed assets and plugins. For a CPU-only UI without graphics imports add -Graphics Software. Verify the resulting PE and test in isolation. Consult [profiles](references/toolchain.md) before changing linkage.
