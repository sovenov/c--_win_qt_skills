# Review distribution of an application using Qt

The included [Apache 2.0 text](../assets/Apache-2.0.txt) comes from [Apache](https://www.apache.org/licenses/LICENSE-2.0.txt). It is an unmodified licence document for attribution generation. Review any upstream NOTICE file separately. For the bundled SQLite version verify [SQLite terms](https://www.sqlite.org/copyright.html) and any extensions.

Use primary documents from the exact sources. Select terms per component. A proprietary application may use eligible shared modules under LGPLv3 subject to compliance. Commercial use alone does not determine the licence. Review the actual design, contract, local law and distribution channel with qualified counsel where needed.

- Inventory EXE, Qt DLLs and plugins, runtime libraries, QtMain, fonts, icons, codecs, translations, embedded third-party code and changes to Qt. Compare headers, qt_attribution.json, source licence files and build flags. Tools used solely to build can differ from code shipped inside the app. Treat GPL-only candidates such as Qt Charts in this branch as a stop for a proprietary LGPL plan pending an alternative or sufficient rights. A filename list is incomplete.
- Supply prominent use and copyright notices, both GPLv3 and LGPLv3 texts, references from any displayed copyright notices and applicable third-party texts. Check LGPL sections 3 and 4. Permit modification of library portions and reverse engineering to debug modifications. Verify that a user can actually substitute an interface-compatible modified library. Avoid exact file-hash locks and signature policies preventing substitution. Keep the build pin separate from release restrictions. Consider installation information when required.
- For shipped LGPL binaries, prepare exact corresponding source including changes, configuration, scripts and required build inputs. For network distribution under GPLv3 section 6(d) provide equivalent access at no extra cost with clear directions beside the binary. Keep it available. A generic upstream link can go stale. Other distribution methods have different requirements. The written offer path has specific conditions for physical products. Check LGPL section 4(d)(0) for static linkage, including application object code or other sufficient relinking material and a tested relink procedure. Review non-LGPL embedded dependencies separately.
- Run `python scripts/notices.py STAGE QTBASE_SOURCE NEW_OUTPUT --archive ARCHIVE --recipe RECIPE_JSON`. Add --component IDs from the build's qt_attribution.json records, or inspect the candidate list first. Copy reviewed notices and texts into the stage and publish verified sources separately if appropriate. Include build flags and all patches. Review missing metadata, actual binary-to-source mapping, other modules and CRT rights manually.

[Qt obligations](https://www.qt.io/development/open-source-lgpl-obligations) · [Qt 5.15 licensing](https://doc.qt.io/archives/qt-5.15/licensing.html) · [GNU LGPLv3](https://www.gnu.org/licenses/lgpl-3.0.html) · [GNU GPLv3](https://www.gnu.org/licenses/gpl-3.0.html) · [Microsoft redistribution](https://learn.microsoft.com/en-us/cpp/windows/redistributing-visual-cpp-files).

## Preserve a relink option

For supplied Release static MSVC/Ninja starters, retain build output. Export the application objects separately. Explicitly list the target's Qt modules beyond Core. Use Widgets for desktop/style-lab, Sql for sqlite, Widgets and Concurrent for transfer and Gui for acceleration. Check other libraries, flags, resources, tool inputs, installation information and rights on a per-product basis. Include all necessary material. Keep private credentials, debug data and paths out of distributed objects. Test from a new directory with a compatible modified library and a clean target machine before making any compliance claim.

```powershell
powershell -NoProfile -File scripts/Export-Relink.ps1 -Build BUILD -Target desktop -Modules Widgets -Output RELINK
powershell -NoProfile -File RELINK/Relink.ps1 -Kit COMPATIBLE_STATIC_PREFIX -Output NEW_BUILD
```

The bundle includes code to regenerate plugin registration units from the recipient's kit. The original EXE digest is informational. No signature or file-digest lock is enforced. For custom projects adapt the recipe for all object files, build options and generated code. Keep relink materials and source delivery accessible separately from the single runnable file. The exporter alone cannot establish compliance.
