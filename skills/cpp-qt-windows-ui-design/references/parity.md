# Source to native verification

| Input | Record before implementation |
|---|---|
| Screenshot or mockup | Client bounds vs frame, expected DPI, font and line height, columns, margins, content, selected and focused controls. Ask only about consequential ambiguity |
| HTML/CSS/JS | Capture viewport and device scale, grid breakpoints and computed sizes. Record click, keyboard and validation transitions. Map flex to nested layouts, overflow to scrolling, pseudo states to Qt state selectors |
| Video | Mark timestamps at idle, first input, pending work, completion and error. Separate animation duration from actual processing |
| Existing app | With permitted non-sensitive data exercise Tab, Shift+Tab, mnemonics, Escape, context menu, undo and relaunch. Preserve shortcuts and persisted geometry |
| Text | Define the main journey, failure path, minimum usable width and acceptance examples. Identify inferred decisions |

Measure at 100, 125, 150, 175 and 200 percent. Test small and large windows, different font sizes, long RU/EN translations, keyboard-only use and high contrast. Check a real mixed-DPI move with a dialog open, monitor removal and maximized restore. A process-local QT_SCALE_FACTOR is a useful stress test. It multiplies the baseline and does not emulate a real monitor transition. On 1607 per-monitor v2 is unavailable. Enable Qt 5 high-DPI attributes before QApplication. Recompute metrics on screen changes without multiplying layout coordinates twice. Check clipping with QFontMetrics, accessible names with an inspector and focus restoration with keyboard actions.

Use scripts/Capture-Window.ps1 -ProcessId PID -OutFile NEW.png on a test session, or QWidget::grab for the owned client. Confirm the capture is representative. Keep frame flags, DPI, device scale, bounds, theme, content and cursor state identical. Use `python scripts/compare_ui.py before.png after.png --tolerance 2 --max-ratio 0.01 --diff changes.png --report review.html` with Pillow. Choose thresholds by purpose. The tool rejects size mismatches. Inspect text, focus and touch targets manually. Avoid hiding a shift by resampling or masking. Compare screenshots only after reproducing a functional state, e.g. filter, Tab to the table, select row two and reopen its details.

Use scripts/check_contrast.py on an opaque sRGB roles file such as assets/contrast.json. For normal text target 4.5:1, large text and essential visual boundaries 3:1. Review disabled and high-contrast states with actual backgrounds. [WCAG contrast](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) · [Microsoft DPI awareness](https://learn.microsoft.com/en-us/windows/win32/hidpi/dpi-awareness-context).
