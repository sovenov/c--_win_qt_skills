# Local smoke builds only. Does not invoke guests, installers or setup changes.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Kit,[Parameter(Mandatory)][string]$Output,
      [ValidateSet('x64','x86')][string]$Arch='x64',[ValidateSet('v143','v142')][string]$Toolset='v143',
      [string]$Python='python',[switch]$AppLocalCRT,[switch]$SystemCRT,
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop')
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Output) {throw 'Use a new output folder'}
$Kit=(Resolve-Path -LiteralPath $Kit).ProviderPath
$out=(New-Item -ItemType Directory -Path $Output).FullName
$skills=(Resolve-Path "$PSScriptRoot/../skills").ProviderPath
$dev="$skills/cpp-qt-windows-development"
$dep="$skills/cpp-qt-windows-deployment"
$ui="$skills/cpp-qt-windows-ui-design"
$shell=(Get-Process -Id $PID).Path
foreach ($skill in $dev,$ui) {
    $folder=Split-Path $skill -Leaf
    & $shell -NoProfile -File "$skill/scripts/Build-Project.ps1" -Source "$skill/assets/examples" -Kit $Kit -Build "$out/$folder" -Arch $Arch -Toolset $Toolset -Graphics $Graphics
    if ($LASTEXITCODE) {throw "Build failed $skill"}
}
$stage="$out/package"
$flags=@()
if ($SystemCRT) {$flags+='-SystemCRT'}
if ($AppLocalCRT) {$flags+='-AppLocalCRT'}
& $shell -NoProfile -File "$dep/scripts/Deploy-Qt.ps1" -Kit $Kit -Exe "$out/cpp-qt-windows-development/desktop.exe" -Destination $stage -Arch $Arch -Toolset $Toolset -Graphics $Graphics -SQLite @flags
if ($LASTEXITCODE) {throw 'Deploy failed'}
foreach ($name in 'console','cpu','acceleration','sqlite','monitor','transfer','catalog','tray') {
    Copy-Item -LiteralPath "$out/cpp-qt-windows-development/$name.exe" -Destination $stage
}
Copy-Item -LiteralPath "$out/cpp-qt-windows-ui-design/style-lab.exe" -Destination $stage
foreach ($dll in 'Qt5Sql','Qt5Concurrent') {Copy-Item -LiteralPath "$Kit/bin/$dll.dll" -Destination $stage}
$auditFlags=@()
if ($Graphics -eq 'Software') {$auditFlags+='--software'}
& $Python "$dep/scripts/audit.py" $stage --gui --sqlite --images qjpeg --arch $Arch @auditFlags | Set-Content -LiteralPath "$out/audit.json" -Encoding UTF8
if ($LASTEXITCODE -notin 0,2) {throw "PE audit failed. Inspect $out/audit.json"}
if ($LASTEXITCODE -eq 2) {Write-Warning 'Static review remains, including target system DLLs and dynamic calls.'}
$results=foreach ($exe in (Get-ChildItem -LiteralPath $stage -Filter '*.exe')) {
    & "$dep/scripts/Test-Application.ps1" -Exe $exe.FullName
}
$results | ConvertTo-Json | Set-Content -LiteralPath "$out/tests.json" -Encoding UTF8
$results | Format-Table Program,Exit,DurationMs
