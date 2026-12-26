---
name: cpp-qt-windows-ui-design
description: Design, reproduce and implement Windows C++ Qt Widgets or Qt Quick interfaces from screenshots, HTML, mockups, video and existing apps. Covers QSS, delegates, style tokens, DPI, keyboard access and repaint performance. Интерфейс, темы и доступность Qt под Windows. Skip web-only styling, unrelated frameworks and packaging.
license: MIT
metadata:
  version: "0.3.0"
---

# Windows Qt interfaces

Preserve the existing project's stack, data and OS requirements. Keep reviews read-only.
For new work use **Qt 5.15.19 Open Source only**, C++20 (17 if required), MSVC v143, x64, shared Widgets and Windows 10 LTSB 2016 build 14393 through Windows 11. Use x86 or v142 when needed. Only an explicit user request can change Qt. Never select the nearest installed kit.

Prefer the [offline SDK](references/toolchain.md). Check the exact profile and security revision. Standard support ended in 2025. SDK 0.3 uses Windows Schannel for HTTPS. Earlier bundles omit TLS. ICU, SVG and QML are separate. Before a long Qt source rebuild explain the cost and confirm the user wants it unless already requested.

- Preserve actions, focus and shortcuts. For a [visual reference](references/parity.md) identify states, fonts, DPI and measurements before changing the view.
- Compare layouts in the [offline gallery](assets/gallery/index.html). Use [theme tokens](references/theme.md), [component recipes](references/components.md) and the [Widgets factory](assets/examples/style-lab/components.h). Distinguish browser previews from native captures.
- Prefer layouts, QPalette, scoped QSS and QPainter. For delegates, custom drawing or an existing Quick scene see [rendering](references/rendering.md). A software-only UI uses Widgets and `-Graphics Software`. Inspect qwindows too.
- Use `configureQtDpi()` before QApplication in new templates. Test real 125–175% scale and moving a dialog between monitors. A global scale override is only a simulation. Check clipping, translated text, keyboard focus and contrast.
- Run [Style Lab](references/toolchain.md) on available Windows. Capture only owned test windows. Record the actual OS, scaling and missing checks.
