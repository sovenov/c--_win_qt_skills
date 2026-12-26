# Starter projects

In a new destination use `powershell -File scripts/New-QtProject.ps1 -Example desktop -Destination .local/words` and pass that source to Build-Project.ps1. You can also build assets/examples as one suite. Each program accepts --smoke for a bounded check. Run a normal interactive session too.

| Folder | Exercise |
|---|---|
| console | Count bytes and LF in a file, compare a missing path |
| desktop | Edit and clear Unicode text |
| tray | Show, hide, restore and exit. Check recovery without a tray |
| catalog | Open a directory, filter by filename and sort columns |
| transfer | Choose sources and destination. Cancel in progress, inspect outputs and retry |
| cpu | Compare reference, SSE2 and gated AVX2. Use --baseline to disable optional paths |
| acceleration | Compare D3D11 readback with --software and --warp |
| sqlite | Add a bound record to a disposable database and reopen it |
| monitor | Sample physical memory and processor load, pause and resume |

For portability copy the generated project only. Installation of this skill or a sibling is unnecessary on the build machine after copying.
