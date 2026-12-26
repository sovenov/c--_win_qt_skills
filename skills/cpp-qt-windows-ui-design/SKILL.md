---
name: cpp-qt-windows-ui-design
description: Design, reproduce and implement Windows C++ Qt Widgets or Qt Quick interfaces from screenshots, HTML, mockups, video and existing apps. Covers QSS, delegates, style tokens, DPI, keyboard access and repaint performance. Интерфейс, темы и доступность Qt под Windows. Skip web-only styling, unrelated frameworks and packaging.
license: MIT
metadata:
  version: "0.4.0"
---

# Windows Qt interfaces

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

## Before using build tools

1. Run `scripts/Check-Environment.ps1` for the requested `-Arch`, `-Graphics` and `-Linkage`. For a review or design task check only tools actually needed. Reuse matching local tools. If ready, skip downloads and installation entirely.
2. If something is missing, list just the gaps. Offer three choices and wait for the developer's selection unless already given. Use standard installers (Visual Studio Community or Build Tools), let the developer supply the tools, or let the agent prepare missing packages from `c++_win_qt_req`.
3. For the repository choice follow [selective setup](references/toolchain.md). Fetch only `Requirements.Components` and recheck. If setup fails or `Manual` is nonempty, give the exact remaining items and manual steps including `c++_win_qt_req/README.md`. Stop automatic installation. Never change the Qt version or machine policy.

Check the security revision and TLS features. Standard support ended in 2025. Kits with revision `2026.12-r1` use Schannel. ICU, SVG and QML are separate. Explain the cost of rebuilding Qt from source and confirm unless already requested.

## Workflow

- Preserve actions, focus and shortcuts. For a [visual reference](references/parity.md) identify states, fonts, DPI and measurements before changing the view.
- Compare layouts in the [offline gallery](assets/gallery/index.html). Use [theme tokens](references/theme.md), [component recipes](references/components.md) and the [Widgets factory](assets/examples/style-lab/components.h). Distinguish browser previews from native captures.
- Prefer layouts, QPalette, scoped QSS and QPainter. For delegates, custom drawing or an existing Quick scene see [rendering](references/rendering.md). A software-only UI uses Widgets and `-Graphics Software`. Inspect qwindows too.
- Use `configureQtDpi()` before QApplication in new templates. Test real 125–175% scale and moving a dialog between monitors. A global scale override is only a simulation. Check clipping, translated text, keyboard focus and contrast.
- Run [Style Lab](references/toolchain.md) on available Windows. Capture only owned test windows. Record the actual OS, scaling and missing checks.
