---
name: cpp-qt-windows-ui-design
description: Design, reproduce and implement Windows C++ Qt Widgets or Qt Quick interfaces from screenshots, HTML, mockups, video and existing apps. Covers QSS, delegates, style tokens, DPI, keyboard access and repaint performance. Интерфейс, темы и доступность Qt под Windows. Skip web-only styling, unrelated frameworks and packaging.
license: MIT
metadata:
  version: "1.0.0"
---

# Windows Qt interfaces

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

- Preserve actions, focus and shortcuts. For a [visual reference](references/parity.md) identify states, fonts, DPI and measurements before changing the view.
- Compare layouts in the [offline gallery](assets/gallery/index.html). Use [theme tokens](references/theme.md), [component recipes](references/components.md) and the [Widgets factory](assets/examples/style-lab/components.h). Distinguish browser previews from native captures.
- Prefer layouts, QPalette, scoped QSS and QPainter. For delegates, custom drawing or an existing Quick scene see [rendering](references/rendering.md). A software-only UI uses Widgets and `-Graphics Software`. Inspect qwindows too.
- Use `configureQtDpi()` before QApplication in new templates. Test real 125–175% scale and moving a dialog between monitors. A global scale override is only a simulation. Check clipping, translated text, keyboard focus and contrast.
- Run [Style Lab](references/toolchain.md) on available Windows. Capture only owned test windows. Record the actual OS, scaling and missing checks.
