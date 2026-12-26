# SDK 0.2.0 verification

26 December 2026 · [Русский](sdk-verification.ru.md) · [Digests and exit codes](sdk-verification.json) · [Instructions](../sdk/README.md) · [Earlier evidence](verification.md)

## Extracted kits

Windows 11 IoT Enterprise LTSC 24H2 x64 26100.9168, MSVC v143 14.44.35207 from Visual Studio 18 Build Tools, SDK 10.0.26100.0, Qt 5.15.19 Open Source Release, bundled CMake 3.31.10 and Ninja 1.13.2. Staged processes used a restricted PATH.

| Profiles | CTest x64 + x86 | Host runs x64 + x86 | PE images x64 + x86 | Guest 14393 |
|---|---:|---:|---:|---|
| Desktop Shared | 15 + 15 | 10 + 10 | 31 + 30 | see prior iteration |
| Desktop Static | 15 + 15 | 10 + 10 | 10 + 10 | untested |
| Software Shared | 14 + 14 | 10 + 10 | 31 + 30 | untested |
| Software Static | 14 + 14 | 10 + 10 | 10 + 10 | 10 + 10 |

116 CTest cases and 80 host launches passed. Software omits the Direct3D WARP test. Each staged static program was the only file in its host directory before and after execution. Exercised the Windows platform plugin and SQLite including database reopen. System DLLs remain necessary.

The approved running VM used Windows 10 Enterprise LTSB 2016 x64 14393.2430. All 20 Software Static EXEs returned zero without shipping additional DLLs. Checked SHA-256 across the local file, host report, transfer manifest and guest result. x86 ran under WOW64. A native 32-bit OS remains untested. Coverage is limited to the exercised --smoke paths.

## Dependencies

The four Software configurations had no direct or delayed D3D, DXGI, OpenGL, ANGLE, Direct2D or Vulkan imports across inspected programs, libraries and plugins. Static samples had no Qt or external MSVC runtime DLL imports. One loaded-module sample after Style Lab Software Static window creation on the host showed 47 modules for x64 and 52 for x86 without those graphics libraries. The system dwmapi.dll was present. Windows controls system-level composition.

Negative probes detected D3D11, DXGI and OpenGL in Desktop Shared, extra files and a dynamic CRT in an invalid single-executable stage, and a shared kit requested for a static build. PE status remains review. Snapshots cannot cover every late load, driver or extension. Full 14393 export data was unavailable.

## Additional checks

- Verified the eight kits plus tools, sources, patch and notices against the manifest. Built Desktop Shared x64 and Software Static x86 at paths containing spaces, including Windows PowerShell 5.1 for x86. The isolated Inno host test installed 1.0, launched, upgraded to 1.1, launched again and uninstalled while preserving an unowned file.
- Exported application objects and relinked desktop, sqlite and style-lab with the same x64 Software Static Qt. All passed --smoke. No independently modified library was used. A distribution review is still required.
- Recovered the Windows platform plugin normally skipped without Direct3D 9 and disabled windeployqt's incorrect ANGLE assumption. Repeated both architecture checks. The two static Desktop builds used NMake and the offline source cache. Software used jom. A separate full Software source rebuild with NMake was not exercised.
- Debug, v142, signing, external apps, Quick/QML and guest compilation remain untested. The work is local.

Reproduce via [tests/sdk.ps1](../tests/sdk.ps1) using -Arch, -Graphics, -Linkage, -Python and an unused -Output directory. Guest testing is separate and optional.
