# Local negative checks on scratch inputs. Uses only the selected compiler and Qt kit.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Kit,[ValidateSet('x64','x86')][string]$Arch='x64')
$ErrorActionPreference='Stop'
$dev=(Resolve-Path "$PSScriptRoot/../skills/cpp-qt-windows-development").ProviderPath
$root=Join-Path ([IO.Path]::GetTempPath()) ("qt-verify-"+[guid]::NewGuid())
[void][IO.Directory]::CreateDirectory($root)
$shell=(Get-Process -Id $PID).Path
. "$dev/scripts/Toolchain.ps1"
function Assert-Failure([scriptblock]$Action) {
    $rejected=$false
    try {& $Action} catch {$rejected=$true}
    if (!$rejected) {throw 'Expected rejection'}
}
$src=& "$dev/scripts/New-QtProject.ps1" -Destination "$root/src"
Assert-Failure {& "$dev/scripts/New-QtProject.ps1" -Destination "$root/src"}
Assert-Failure {& "$dev/scripts/New-QtProject.ps1" -Destination "$root/bad" -Example '../src'}
$wrong=Join-Path $root 'wrong'
[void][IO.Directory]::CreateDirectory("$wrong/mkspecs")
[void][IO.Directory]::CreateDirectory("$wrong/bin")
New-Item -Type File -Path "$wrong/bin/Qt5Core.dll" | Out-Null
foreach ($version in '5.15.2','6.9.0','5.15.18') {
    @("QT_VERSION = $version","QT_ARCH = x86_64","QT_EDITION = OpenSource") | Set-Content "$wrong/mkspecs/qconfig.pri"
    Assert-Failure {Assert-QtKit $wrong x64 v143}
}
$arguments=@('-NoProfile','-File',"$dev/scripts/Build-Project.ps1",'-Source',$src,'-Build',"$root/build",'-Kit',$Kit,'-Arch',$Arch)
& $shell @arguments *> "$root/build.log"
if ($LASTEXITCODE) {throw "Initial build failed. See $root/build.log"}
Add-Content -LiteralPath "$src/kit.h" -Value '#error dependency_probe'
# Windows PowerShell 5.1 treats redirected native stderr as an ErrorRecord.
# Read the expected failed process to completion before checking its diagnostic.
try {
    $ErrorActionPreference='Continue'
    & $shell @arguments *> "$root/broken.log"
    $failed=$LASTEXITCODE
} finally {$ErrorActionPreference='Stop'}
if (!$failed -or !(Select-String -LiteralPath "$root/broken.log" -Pattern 'C1189')) {throw 'Ninja failed to track the changed header'}
Write-Output "Version checks, no-overwrite and header tracking OK. Test evidence in $root"
