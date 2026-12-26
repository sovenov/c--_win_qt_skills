# Windows integration

Call Unicode W APIs. Capture GetLastError immediately only for functions documenting it. HRESULT uses SUCCEEDED/FAILED. Scope handles by their matching closer, including invalid-value conventions (FindClose for searches, CloseHandle for process handles, ReleaseDC for GetDC). Use CComPtr or another audited COM owner. Pair each successful CoInitializeEx including S_FALSE with CoUninitialize on that thread. RPC_E_CHANGED_MODE needs a compatible apartment. Keep Shell dialogs on an STA with a running loop.

| Surface | Implementation and check |
|---|---|
| Registry and Shell | Prefer QSettings for app settings. Choose 32/64-bit registry view deliberately. Avoid HKLM writes. Check ShellExecuteEx results and release returned handles. Never concatenate shell commands from filenames |
| Clipboard and drag | Use QClipboard and QMimeData on GUI thread. Revalidate URLs, sizes and allowed actions on drop, handle clipboard contention. Never export private clipboard data to logs |
| IPC | QLocalServer/QLocalSocket named pipes with user-only access. Bound lengths before allocation, version frames, buffer partial reads, test concurrent senders. For QSharedMemory specify layout, synchronize, detect stale owners and incompatible versions |
| Process management | Use QProcess with absolute executable and separate arguments, handle errorOccurred and drain both channels. Time out owned children only. No waitForFinished in UI |
| Services or Task Scheduler | Distinguish background tray, scheduled execution and SCM lifecycle. Keep services noninteractive in session 0. Authenticate any UI bridge. Model stop-pending and idempotent cleanup. Request permission before registration or removal |
| Hotkeys and monitors | Pair RegisterHotKey with UnregisterHotKey. Handle conflicts, nativeEvent with Qt 5 long pointer and WM_HOTKEY. Use QScreen availableGeometry including negative origins. Re-clamp persisted bounds on display loss |
| Power and UAC | Use asInvoker. Separate narrowly privileged operations, support cancellation. Observe WM_POWERBROADCAST and battery budget. Release power requests. Pause background work when minimized if task permits |

For newer exports query a trusted system DLL at runtime. For example, resolve SetProcessDpiAwarenessContext from already loaded user32 via GetModuleHandleW and GetProcAddress, with the exact WINAPI signature. Its minimum is 1703. For 1607 prefer Qt's existing DPI setup. Never set process awareness after creating windows. Audit both the import list and calls inside plugins. Exercise an absent-function branch explicitly.

For crashes, retain matching PDBs privately. Inspect the earliest failing module and stack in WinDbg. Compare object lifetime and reentrant callbacks against the last event. Use /analyze, compiler warnings and an isolated /fsanitize=address build for lifetime faults. Disable conflicting incremental link or runtime checks for that configuration only. Use performance counters and repeated open/close cycles for GDI or handle leaks. Verify clean shutdown, no partial writes and a bounded retry path.

[SDK](https://learn.microsoft.com/en-us/windows/win32/winprog/using-the-windows-headers) · [DPI minimum](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setprocessdpiawarenesscontext)
