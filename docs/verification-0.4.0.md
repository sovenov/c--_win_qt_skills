# Verification of the 0.4.0 split

26 December 2026 · [Русский](verification-0.4.0.ru.md) · [Setup](../sdk/README.md) · [Previous evidence](verification-0.3.0.md)

The local host ran Windows 11 x64 26100.9168, Windows PowerShell 5.1, PowerShell 7 and Python 3.14.10. The eight Qt 5.15.19 Open Source archives retain their 0.3.0 content and SHA-256 digests, revision `2026.12-r1` and Schannel.

| Scope | Result |
|---|---|
| Skills | 3 format checks, synchronization, gallery data, 26 tests with the companion present and 3 previous evaluation checks |
| Components | 4 tests and 16 verified files from a fresh `c++_win_qt_req` checkout. Every CMake and Ninja file matched the former combined archive |
| Selection | Tested Ninja, Qt and series independently. An empty destination with installed Visual Studio tools needed only `x64-desktop-shared.zip`. The next run succeeded with an unavailable source |
| Rejections | Incorrect profile, unknown key, HTTP, missing file, changed lock, same-size corruption and modified extracted content |
| Build | x64 Desktop Shared with installed and private tools separately, x64 Software Static desktop starter and x86 Software Static console. CTest, header-triggered incremental rebuild and staged example launches passed |
| x64 Software Static | 14 CTest checks and 10 staged launches including Style Lab. All returned exit code 0 |
| Private data | Verified 10,250 files for MSVC 14.44.35207 and Windows SDK 10.0.26100.0. A fresh Git checkout excluded these files |
| Network | Four loopback TLS and HTTPS cases on x64 Software Static. The downloader retrieved just the 1,630-byte `patch` from the previous public commit `19e4265` with the matching digest |

Checks ran locally. The companion was not published. Remote CI and guest execution were outside this run. Historical 1607 evidence belongs to the preceding release.
