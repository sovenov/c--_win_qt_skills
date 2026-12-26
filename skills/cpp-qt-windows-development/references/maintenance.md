# Install, check, update and reinstall

Use Windows PowerShell 5.1 or PowerShell 7. Run the manager only for a requested skill operation. Application builds never run it. Inspect the code and release source before installing. A skill can include executable scripts. Use a separate working copy for edits.

## From any installed skill directory

```powershell
$manager = '.\scripts\Manage-Skills.ps1'
& $manager -Action Status
& $manager -Action Check -Latest
& $manager -Action Update -Latest
```

The default directory is `$env:CODEX_HOME\skills` or `$HOME\.codex\skills`. Use `-Destination PATH` on each call for a different host, for example a project's `.agents\skills` or `.claude\skills`. Do not put multiple copies on the same agent's discovery path. A single skill can manage the other two. Use `-Skill development`, `-Skill ui-design` or `-Skill deployment` to target one.

- `Status` is read-only and offline. `Current` means the installed files match their local receipt. Compare the version with `Candidate` via `Check` to see whether an update exists.
- `Install` requires empty target names. `Update` handles only installed skills by default, skips unchanged versions from GitHub and refuses modified, unmanaged or older candidates. A local `-Source` can carry a same-version change.
- `Reinstall` explicitly replaces the selected skills. Use `-Skill` for a single repair. Existing folders and receipts are retained under the adjacent `.cpp-qt-<directory>/backup-*` folder. The result lists each `Backup` path. Review local changes first. Select an earlier release via `-Version 1.0.0` or pass the backup's parent directory to `-Source` with the matching `-Skill`.
- Choose one source. `-Latest` and `-Version 1.0.0` use published stable GitHub releases of [this project](https://github.com/sovenov/c--_win_qt_skills/releases). The manager checks the asset size, SHA-256 and skill name and version before replacement. For one remote skill, `-ExpectedSHA256 HEX` pins an independently obtained digest. Trust the publisher separately. A digest from the same account cannot establish publisher identity.
- `-Source` accepts a trusted checkout root or a directory of named skill folders. It never downloads anything. A manual copy without a receipt requires explicit `Reinstall` to enroll it. Preserve the sibling receipt directory and exclude backups from version control. Bytecode caches are ignored.

## From a development checkout

```powershell
$manager = '.\skills\cpp-qt-windows-development\scripts\Manage-Skills.ps1'
& $manager -Action Install -Source . -Destination .local\test-agent\skills
& $manager -Action Update -Source . -Destination .local\test-agent\skills
& $manager -Action Reinstall -Version 1.0.0 -Skill development -Destination .local\test-agent\skills
```

Review the diff, sync shared files and run the repository tests per [CONTRIBUTING](https://github.com/sovenov/c--_win_qt_skills/blob/main/CONTRIBUTING.md). Test in a disposable destination before updating the real one. Check `Status` and verify that the harness lists the expected paths and versions after reload or a new session. Resolve duplicate names before continuing. No SDK, toolchain, registry, PATH or agent configuration is changed by this manager.
