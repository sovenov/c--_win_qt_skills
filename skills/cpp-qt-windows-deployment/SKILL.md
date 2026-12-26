---
name: cpp-qt-windows-deployment
description: Package, diagnose loader failures, inspect PE and Qt plugins, audit redistribution and build Portable or Inno Setup releases of Windows C++ Qt applications. Сборка, поставка, зависимости, совместимость Windows 10 1607 и лицензии Qt. Skip unrelated installer formats and pure UI design.
license: MIT
metadata:
  version: "0.3.0"
---

# Windows Qt deployment

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

Prefer the [offline SDK](references/toolchain.md). Check the exact profile and security revision. Standard support ended in 2025. SDK 0.3 uses Windows Schannel for HTTPS. Earlier bundles omit TLS. ICU, SVG and QML are separate. Before a long Qt source rebuild explain the cost and confirm the user wants it unless already requested.

- Identify the executable, architecture, configuration, distribution channel and failure. Preserve installer identity and user data. Get authorization for installation, signing, publication or guest changes.
- For a [release](references/release.md) stage a fresh folder with matching windeployqt and app-local release CRT. For one native EXE use `-Linkage Static`, embedded plugins and /MT. Add `-Graphics Software` independently to exclude GPU imports.
- For [loader failures](references/loader.md) check every staged PE, required and delay imports, plugins and CRT. WINVER alone cannot prove compatibility. Keep unknown exports open. Run with a clean PATH and check optional features separately.
- For [redistribution](references/licensing.md) inventory modules, third-party notices, corresponding sources and security patches. Static LGPL review includes materials for relinking. Verify with the actual binaries.
- Distinguish build, host run, PE evidence, approved target runs and install/update/remove results. Do local work even when a VM is unavailable.
