---
name: cpp-qt-windows-deployment
description: Package, diagnose loader failures, inspect PE and Qt plugins, audit redistribution and build Portable or Inno Setup releases of Windows C++ Qt applications. Сборка, поставка, зависимости, совместимость Windows 10 1607 и лицензии Qt. Skip unrelated installer formats and pure UI design.
license: MIT
metadata:
  version: "0.4.0"
---

# Windows Qt deployment

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

## Before using build tools

1. Run `scripts/Check-Environment.ps1` for the requested `-Arch`, `-Graphics` and `-Linkage`. For a review or design task check only tools actually needed. Reuse matching local tools. If ready, skip downloads and installation entirely.
2. If something is missing, list just the gaps. Offer three choices and wait for the developer's selection unless already given. Use standard installers (Visual Studio Community or Build Tools), let the developer supply the tools, or let the agent prepare missing packages from `c++_win_qt_req`.
3. For the repository choice follow [selective setup](references/toolchain.md). Fetch only `Requirements.Components` and recheck. If setup fails or `Manual` is nonempty, give the exact remaining items and manual steps including `c++_win_qt_req/README.md`. Stop automatic installation. Never change the Qt version or machine policy.

Check the security revision and TLS features. Standard support ended in 2025. Kits with revision `2026.12-r1` use Schannel. ICU, SVG and QML are separate. Explain the cost of rebuilding Qt from source and confirm unless already requested.

## Workflow

- Identify the executable, architecture, configuration, distribution channel and failure. Preserve installer identity and user data. Get authorization for installation, signing, publication or guest changes.
- For a [release](references/release.md) stage a fresh folder with matching windeployqt and app-local release CRT. For one native EXE use `-Linkage Static`, embedded plugins and /MT. Add `-Graphics Software` independently to exclude GPU imports.
- For [loader failures](references/loader.md) check every staged PE, required and delay imports, plugins and CRT. WINVER alone cannot prove compatibility. Keep unknown exports open. Run with a clean PATH and check optional features separately.
- For [redistribution](references/licensing.md) inventory modules, third-party notices, corresponding sources and security patches. Static LGPL review includes materials for relinking. Verify with the actual binaries.
- Distinguish build, host run, PE evidence, approved target runs and install/update/remove results. Do local work even when a VM is unavailable.
