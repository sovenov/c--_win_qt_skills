# Port by behavior

Freeze one happy and one failing journey. Record paths, input bytes, output files, schema, keyboard and focus changes, error timing, settings, rollback and allowed differences. For a trusted CLI use scripts/record_cli.py OUTPUT -- PROGRAM ARG and compare with scripts/compare_runs.py BEFORE AFTER. Include CRLF, BOM, duplicate keys, Cyrillic paths, empty and invalid data, rounding and pre-existing destinations. Keep stdout, stderr and exit code independent. Compare file trees separately. Use copies and a read-only importer before making a new format the default.

| Source | First small port and regression probe |
|---|---|
| Rust | Result to explicit status at FFI. Map a bounded channel to a worker with backpressure. Test dropped receiver and panic containment |
| Python | pathlib to QFileInfo, generators to chunks. Check big integers, Decimal rounding, whitespace and newline translation |
| PyQt or PySide | Replace binding ownership assumptions with QObject parents and context connections. Map Python signals to typed slots. Check destroyed dialogs and queued values |
| Tkinter | after to context-bound QTimer. Map grid weights to QGridLayout stretch. Reopen a modal and check focus |
| C# WinForms | Invoke to queued connection, Dispose to RAII, DataGridView to model/view. Test cancellation during FormClosing |
| C# WPF | Commands to QAction, notifications to model roles and dataChanged. Compare disabled state, validation and bindings |
| Win32 C++ | Replace a message loop with QApplication. Isolate HWND and nativeEvent. Verify accelerators, COM apartment and DPI |
| Java Swing | EDT to GUI thread, SwingWorker to watcher. Test list selection after sorting and locale-sensitive formats |
| Electron | IPC to explicit validated commands. Export browser storage with schema and backup. Test offline startup and one-instance behavior |
| HTML/CSS/JS | Translate grid to nested layouts, event listeners to context-bound signals and DOM states to model data. Compare at identical physical size and DPI |
| Qt 6 to Qt 5.15.19 | Only on explicit migration. Replace position() on mouse events with localPos(), QStringConverter with QTextCodec, Qt6 CMake APIs with Qt5 imported targets. Audit container sizes, QVariant, QML imports and resource URLs |

Ship the smallest equivalent behavior first. Re-run saved fixtures before changing persistence. Preserve unknown keys and a reversible import log. For unavailable originals distinguish observed evidence from assumed behavior.
