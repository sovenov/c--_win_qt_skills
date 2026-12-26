[CmdletBinding()]
param([Parameter(Mandatory)][string]$Kit,[Parameter(Mandatory)][string]$Exe,
      [Parameter(Mandatory)][string]$Destination,[string]$QmlDir,
      [ValidateSet('x64','x86')][string]$Arch='x64',[ValidateSet('v142','v143')][string]$Toolset='v143',
      [switch]$AppLocalCRT,[switch]$SQLite)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Toolchain.ps1"
Set-QtToolchain $Arch $Toolset
$Kit=(Resolve-Path -LiteralPath $Kit).ProviderPath
Assert-QtKit $Kit $Arch $Toolset
$env:Path="$Kit\bin;$env:Path"
$env:QTDIR=$Kit
$env:QT_PLUGIN_PATH="$Kit\plugins"
$app=Get-Item -LiteralPath $Exe
if ($app.Extension -ne '.exe' -or (Test-Path -LiteralPath $Destination)) {throw 'Supply an EXE and an unused directory'}
$dir=(New-Item -ItemType Directory -Path $Destination).FullName
$target=Copy-Item -LiteralPath $app.FullName -Destination $dir -PassThru
$options=@('--release','--no-compiler-runtime','--dir',$dir)
if ($QmlDir) {$options+=@('--qmldir',(Resolve-Path -LiteralPath $QmlDir).ProviderPath)}
Invoke-Checked "$Kit\bin\windeployqt.exe" ($options+@($target.FullName))
if ($SQLite) {
    [void][IO.Directory]::CreateDirectory("$dir\sqldrivers")
    Copy-Item -LiteralPath "$Kit\plugins\sqldrivers\qsqlite.dll" -Destination "$dir\sqldrivers"
}
if ($AppLocalCRT) {
    if (!$env:VCToolsRedistDir) {throw 'Missing matching VC redist path'}
    $crt=Get-Item -Path "$env:VCToolsRedistDir\$Arch\Microsoft.VC*.CRT" | Select-Object -First 1
    if (!$crt) {throw 'Cannot locate release CRT'}
    Get-ChildItem -LiteralPath $crt.FullName -Filter '*.dll' | Copy-Item -Destination $dir
}
if (!(Test-Path -LiteralPath "$dir\Qt5Core.dll")) {throw 'Missing Qt Core'}
# Constrain plugin lookup to the shipped tree.
"[Paths]`nPrefix=.`nPlugins=.`nQml2Imports=." | Set-Content -Encoding ASCII -LiteralPath "$dir\qt.conf"
Write-Host "Staged $dir. Run audit.py, check the licences and test with a clean PATH before shipping."
