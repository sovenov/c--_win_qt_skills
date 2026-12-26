---
name: cpp-qt-windows-ui-design
description: Design, reproduce and implement Windows C++ Qt Widgets or Qt Quick interfaces from screenshots, HTML, mockups, video and existing apps. Covers QSS, delegates, style tokens, DPI, keyboard access and repaint performance. Интерфейс, темы и доступность Qt под Windows. Skip web-only styling, unrelated frameworks and packaging.
license: MIT
metadata:
  version: "0.2.0"
---

# Design Windows interfaces with Qt

Preserve the requested scope. For critique provide findings. For a visual change preserve the existing actions, shortcuts, framework, Qt and OS floor. New projects require **Qt 5.15.19 Open Source only**, shared by default, C++20, MSVC v143, x64 and Windows 10 LTSB 2016 build 14393 through Windows 11 by default. No version substitution without explicit user instruction. A visual style does not change system requirements.

1. Inspect the real renderer, navigation and data. For reference work [match states and measurements](references/parity.md) before editing. Separate observed behavior from hypotheses. Preserve focus, failure recovery and user content.
2. Choose layout independently from style. Use [the local gallery](assets/gallery/index.html) to compare the same task and [theme contract](references/theme.md) for the Qt implementation. The gallery is a design aid. Label browser studies and actual captures distinctly.
3. Default to Widgets, layouts, QPalette, scoped QSS and QPainter. For item views, custom painting or intentional Quick work use [rendering](references/rendering.md). Look up only relevant entries in [component recipes](references/components.md) and the runnable [factory](assets/examples/style-lab/components.h).
4. For setup or a missing kit see [local builds](references/toolchain.md). Build assets/examples for native Style Lab. Test real states, resizing and keyboard access on available Windows even if no VM exists. Capture only owned test windows. Report actual OS, scaling, observed behavior and untested scenarios.

For a software-only UI use the [Software kit](references/toolchain.md), Qt Widgets and QPainter. Inspect the platform plugin too. Add -Linkage Static only when a single native EXE is requested. Default raster rendering alone cannot guarantee a graphics-free import table.
