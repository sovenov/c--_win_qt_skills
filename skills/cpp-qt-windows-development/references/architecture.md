# Architecture and ownership

| Workload | First implementation | Boundary to test |
|---|---|---|
| CLI, file tool | QCoreApplication for Unicode arguments, small pure transformation, stderr separate from data | BOM, short reads, inaccessible destination, redirected bytes, nonzero exits |
| One window, multiwindow | QWidget + layout. Keep one document model outside views if windows share it | Close one view during queued work. Retain dirty state until commit succeeds |
| Tray or background | Explicit lifetime owner, show action and real Exit. Set quitOnLastWindowClosed(false) only with recovery | Tray unavailable, Explorer restart, session logoff |
| Client/server | Event-driven QNetworkAccessManager or QTcpSocket owned in one event thread | Timeout, disconnect mid-frame, malformed size, response after cancel |
| Catalog or telemetry | Lazy QAbstractTableModel with bounded batches or QFileSystemModel | Reordered rows, missing files, model reset while selected |
| Multimedia | Dedicated bounded audio queue and reusable buffers. Signal UI at a slower rate | Device loss, underflow, rate change, sleep/wake |
| Hardware monitor | Timed snapshots with delta computation and explicit unavailable state | Failed first sample, rollover, large sampling gap, stale sensor |

## Ownership decisions

- Give each resource one release path. A QObject parent deletes children. Avoid owning the same child in a smart pointer. Stack children must die before stack parents. For non-QObjects use values or unique_ptr. Move expensive values across an explicit boundary. Use QSharedPointer only for genuine shared ownership with no parent and a valid final deleter and thread. Break cycles with weak references.
- Bind lambda connections to a receiver context. Capture data by value. Guard any second independently destructible QObject with QPointer checked again after modal or reentrant calls. A QPointer is not synchronization. Never pass dangling views into a queued task. Check signed lengths before conversions, iterator invalidation after detach and overflow before allocation. Catch exceptions before Qt or Win32 callbacks return.
- A QThread object lives in its creator's thread. For long-lived event-driven work move an unparented worker to the new thread, create timers/sockets there, connect finished to worker deleteLater, request cancellation then quit, and wait for finished before destroying the controller. A queued stop cannot interrupt a blocking slot. Bound reads, wake waits, check interruption between chunks, reject new work while closing. Avoid terminate and GUI-thread waits on a worker needing the GUI.
- For independent jobs, limit QThreadPool, use QtConcurrent::run with copied inputs and a QFutureWatcher created and connected **before** setFuture. Qt 5 run has no effective arbitrary cancellation. Share an atomic token and cooperative checkpoints. Use generation IDs to ignore stale results, coalesce progress and marshal immutable results via queued signals. Register custom queued types. Test replacement, close, retry and cancellation during final commit. [Thread rules](https://doc.qt.io/archives/qt-5.15/threads-qobject.html).
- Keep QAbstractItemModel mutations on its own thread. Wrap the actual insertion in beginInsertRows/endInsertRows. Return zero children for leaves. Preserve a stable record ID across resets. Map QSortFilterProxyModel indexes back to source before editing. Store raw numeric sort keys, format only display roles. For large data implement canFetchMore/fetchMore and bounded caches. Verify with QAbstractItemModelTester and QSignalSpy.

## Durable data

Use QStandardPaths per-user locations. Test with explicit temporary paths and QSettings IniFormat. Namespace keys and schema, validate before migration, keep a recoverable backup. Check sync/status. Read QFile in bounded chunks. For strict UTF-8 use QTextCodec with ConverterState and check invalidChars. Use QString::fromUtf8 for known valid UTF-8 and QString::fromWCharArray for UTF-16 Win32. C++20 u8 literals are char8_t, avoid implicit char conversions. For replacement write all bytes to QSaveFile, keep direct-write fallback off and check commit. Keep user originals on errors.

Use named Qt SQL connections per thread. Bind prepared parameters, wrap batches in a checked transaction and finish queries before rollback or commit. Destroy every query and handle before removeDatabase. Test locks and schema rollback with a disposable SQLite file. For QNetworkReply set a finite timeout, bound accepted bytes, preserve TLS verification and handle HTTP status separately from transport failure. Use deleteLater after reading the final data.

Use AUTOMOC, AUTOUIC and AUTORCC. Expose built-in data via QResource paths. Keep translatable strings in tr with placeholders and plural forms. Use matching Linguist lupdate/lrelease, install QTranslator before creating widgets and retranslate on LanguageChange. Treat resources as public.
