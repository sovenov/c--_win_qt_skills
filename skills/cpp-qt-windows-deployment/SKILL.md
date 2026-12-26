---
name: cpp-qt-windows-deployment
description: Package, diagnose loader failures, inspect PE and Qt plugins, audit redistribution and build Portable or Inno Setup releases of Windows C++ Qt applications. Сборка, поставка, зависимости, совместимость Windows 10 1607 и лицензии Qt. Skip unrelated installer formats and pure UI design.
license: MIT
metadata:
  version: "1.0.0"
---

# Windows Qt deployment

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

- Identify the executable, architecture, configuration, distribution channel and failure. Preserve installer identity and user data. Get authorization for installation, signing, publication or guest changes.
- For a [release](references/release.md) stage a fresh folder with matching windeployqt and app-local release CRT. For one native EXE use `-Linkage Static`, embedded plugins and /MT. Add `-Graphics Software` independently to exclude GPU imports.
- For [loader failures](references/loader.md) check every staged PE, required and delay imports, plugins and CRT. WINVER alone cannot prove compatibility. Keep unknown exports open. Run with a clean PATH and check optional features separately.
- For [redistribution](references/licensing.md) inventory modules, third-party notices, corresponding sources and security patches. Static LGPL review includes materials for relinking. Verify with the actual binaries.
- Distinguish build, host run, PE evidence, approved target runs and install/update/remove results. Do local work even when a VM is unavailable.
