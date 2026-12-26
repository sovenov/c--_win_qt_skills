# Offline lifecycle including a copied skill, changed files and a second agent.
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$dir=Join-Path $root ('.local/m-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$dest=Join-Path $dir 'agent/skills'
$dev='cpp-qt-windows-development'
$manager="$root/skills/$dev/scripts/Manage-Skills.ps1"
$env:CODEX_HOME=Join-Path $dir 'agent'
function Confirm-Refusal([scriptblock]$Action,[string]$Reason) {
    try {& $Action} catch {
        if ($_.Exception.Message -notmatch $Reason) {throw}
        return
    }
    throw "Expected refusal: $Reason"
}
if (@(& $manager | Where-Object State -eq 'Absent').Count -ne 3 -or (Test-Path -LiteralPath $dir)) {throw 'Status has side effects'}
$installed=@(& $manager -Action Install -Source $root)
if ($installed.Count -ne 3 -or ($installed.State -ne 'Current')) {throw 'Installation failed'}
$source="$dir/src"
[void][IO.Directory]::CreateDirectory($source)
foreach ($row in $installed) {
    Copy-Item -Recurse -LiteralPath $row.Path -Destination $source
    $path="$source/$($row.Name)/SKILL.md"
    $text=[IO.File]::ReadAllText($path).Replace($row.Version,'9.1.0')
    [IO.File]::WriteAllText($path,$text)
}
$copy="$dest/$dev/scripts/Manage-Skills.ps1"
[void][IO.Directory]::CreateDirectory("$dest/another-skill")
[IO.File]::WriteAllText("$dest/another-skill/keep.txt",'keep')
Confirm-Refusal {& $copy -Action Install -Source $root} 'already exists'
$check=@(& $copy -Action Check -Source $source)
if ($check.Candidate -ne '9.1.0' -or ($check.Version -eq '9.1.0')) {throw 'Check changed installation'}
$dirty="$dest/cpp-qt-windows-deployment/local.txt"
[IO.File]::WriteAllText($dirty,'user edits')
Confirm-Refusal {& $copy -Action Update -Source $source} 'Modified'
if ((& $copy).Version -eq '9.1.0') {throw 'Partial update'}
$repaired=& $copy -Action Reinstall -Skill deployment -Source $root
if ([IO.File]::ReadAllText("$($repaired.Backup)/local.txt") -ne 'user edits') {throw 'Backup lost user edits'}
# A later filesystem failure must undo earlier replacements, including their receipts.
if ($env:OS -eq 'Windows_NT') {
    $held=[IO.File]::Open("$dest/cpp-qt-windows-deployment/SKILL.md",'Open','Read','Read')
    $rejected=$false
    try {& $copy -Action Update -Source $source | Out-Null} catch {$rejected=$true}
    finally {$held.Dispose()}
    $after=@(& $copy)
    if (!$rejected -or ($after.Version -eq '9.1.0') -or ($after.State -ne 'Current')) {throw 'Rollback failed'}
}
$updated=@(& $copy -Action Update -Source $source)
if ($updated.Version -ne '9.1.0' -or $updated.State -ne 'Current') {throw 'Update failed'}
Confirm-Refusal {& $copy -Action Update -Source $root} 'Downgrade'
if ((& $copy -Action Update -Source $source).Backup -match 'backup-') {throw 'Unnecessary replacement'}
if ([IO.File]::ReadAllText("$dest/another-skill/keep.txt") -ne 'keep') {throw 'Unrelated skill changed'}
$other="$dir/second harness/.agents/skills"
$single=& $manager -Action Install -Source $source -Skill development -Destination $other
if (@(& $manager -Action Update -Source $source -Destination $other).Count -ne 1) {throw 'Unexpected extra skill'}
$restored=& $manager -Action Reinstall -Source $root -Skill development -Destination $other
if ($restored.Version -ne $installed[0].Version -or !$restored.Backup) {throw 'Version restore failed'}
'Status, check, install, upgrade, dirty preflight, downgrade guard, backup, restore, single-skill and custom location OK'
