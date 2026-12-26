# Release checklist

1. Check out reviewed inputs and dependencies. Record source revision, CMake cache and preset, SDK, compiler, Qt recipe, hashes and build configuration. Test Debug with debug Qt. Stage Release or RelWithDebInfo with release DLLs. Archive matching PDBs privately keyed by executable hash. Never mix x86 and x64 in the same process or redistribute debug runtimes.
2. From a child PowerShell process use `scripts/Deploy-Qt.ps1 -Kit PREFIX -Exe APP.exe -Destination NEW_STAGE` when the matching app-local runtime is redistributable. App-local Release CRT is the default. Otherwise specify -SystemCRT and document or chain the authorized redistributable after checking the user's installation and restart policy. Use -SQLite for SQLite and -QmlDir PATH for QML with matching qmlimportscanner. Add reviewed third-party runtime dependencies, translations and assets. Verify actual loaded DLL paths and the complete inventory after final changes. [Qt deployment](https://doc.qt.io/archives/qt-5.15/windows-deployment.html).
3. Audit the staged tree. Keep settings under a stable per-user schema with a migration backup. For true portable settings explicitly select a relative writable INI location and handle read-only media. Test scripts/Test-Application.ps1 on a trusted bounded --smoke fixture. Run again with no development tools, exercise a real action, inspect failures, close and relaunch. For existing apps without --smoke adapt the command and acceptance criteria.
4. Produce the ZIP and installer with scripts/Build-Installer.ps1. Supply a persistent unique AppId and increasing version. The sample uses a per-user directory, no service, no autostart and no elevation. Its MinVersion is an installer gate. Verify the selected Inno runtime on the target separately. If signing is authorized sign inner files first, audit them, then sign and verify the final installer. Never embed signing secrets.
5. In an authorized disposable environment only, test first install as ordinary user, application launch from shortcut, repair, upgrade over old version, locked file/cancel, settings migration, rollback and uninstall. Explicitly retire obsolete owned DLLs. Do not delete unknown files or user settings. Check leftovers and reinstall. A compiled installer alone does not attest these paths.

For an explicitly approved running VirtualBox guest with an existing share, use scripts/Stage-Guest.ps1. Use -CompileRunner for the .NET Framework 4.x guest executable when PowerShell script execution is unavailable. Review the generated guest command and run it in that session. The guest runner checks all file hashes after copying to a fresh local folder. Record result.json, build number and feature coverage. Never auto-start other VMs. For VMware, Hyper-V and physical machines use the same manifest and script with an approved transfer method.

## Match two smoke runs

Record host checks using the same reviewed stage and programs as the guest. Run the following in a PowerShell process from the skill directory. Replace STAGE with the local directory and TRANSFER with the directory containing manifest.json and the finished result.json. Use a new output filename for each host run.

```powershell
$stage = (Resolve-Path STAGE).Path
$transfer = (Resolve-Path TRANSFER).Path
$manifest = Get-Content "$transfer/manifest.json" -Encoding UTF8 -Raw | ConvertFrom-Json
$rows = foreach ($name in $manifest.Programs) {
    if ($name -notmatch '^[a-z0-9_-]+\.exe$') { throw 'Invalid program name' }
    & ./scripts/Test-Application.ps1 -Exe (Join-Path $stage $name)
}
$rows | ConvertTo-Json | Out-File -NoClobber -Encoding utf8 host.json
python scripts/verify_guest.py "$transfer/manifest.json" host.json "$transfer/result.json" --build 14393
```

Only use a trusted manifest that you created and reviewed. Compare against a copy retained on the host if the share is writable. An existing local tests.json with Program, Exit, SHA256 and DurationMs works as host.json. The check rejects wrong builds, missing results, duplicate names, nonzero exits and mismatched executable hashes. It reports the guest OS architecture separately from the package architecture. Hash comparison does not authenticate the guest. Keep guest paths private.

## One EXE

Compile first using the matching -Linkage Static kit. Run Deploy-Qt.ps1 with -Linkage Static, the same -Graphics value, -Exe and a fresh -Destination. Leave out app-local, system CRT and QML directory options. This stage copies an already linked EXE after checking imports. It cannot convert an existing dynamically linked program to static. Compare the executable alone on a clean machine, prepare licences and relink material separately, and preserve the old installer identity on upgrades. A single Inno Setup installer is a separate use case.
