[CmdletBinding()]
param([string]$Kit,[string]$SdkRoot,[Parameter(Mandatory)][string]$Exe,
      [Parameter(Mandatory)][string]$Destination,[string]$QmlDir,
      [ValidateSet('x64','x86')][string]$Arch='x64',[ValidateSet('v142','v143')][string]$Toolset='v143',
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
      [ValidateSet('Shared','Static')][string]$Linkage='Shared',
      [switch]$AppLocalCRT,[switch]$SystemCRT,[switch]$SQLite)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Toolchain.ps1"
$Kit=Resolve-QtPrefix $Kit $SdkRoot $Arch $Graphics $Linkage
Set-QtToolchain $Arch $Toolset $Kit
Assert-QtKit $Kit $Arch $Toolset $Linkage $Graphics
if ($AppLocalCRT -and $SystemCRT) {throw 'Choose one runtime deployment method'}
$env:Path="$Kit\bin;$env:Path"
$env:QTDIR=$Kit
$env:QT_PLUGIN_PATH="$Kit\plugins"
$app=Get-Item -LiteralPath $Exe
if ($app.Extension -ne '.exe' -or (Test-Path -LiteralPath $Destination)) {throw 'Supply an EXE and an unused directory'}
$inspect=@{Arch=$Arch;Graphics=$Graphics;Linkage=$Linkage}
$report=& "$PSScriptRoot/Test-BuildProfile.ps1" -Path $app.FullName @inspect
if ($Linkage -eq 'Static' -and ($QmlDir -or $SystemCRT -or $AppLocalCRT)) {throw 'Static uses embedded resources and static CRT'}
if ($Linkage -eq 'Shared' -and !($report.Imports -match '^qt5core\.dll$')) {throw 'Expected a Qt 5 shared Release application'}
$dir=(New-Item -ItemType Directory -Path $Destination).FullName
$target=Copy-Item -LiteralPath $app.FullName -Destination $dir -PassThru
if ($Linkage -eq 'Static') {
    Write-Host "Single EXE staged at $target. Test in isolation and prepare separate licence and relinking materials."
    return
}
$options=@('--release','--no-compiler-runtime','--dir',$dir)
if (!(Test-Path -LiteralPath "$Kit/translations")) {$options+='--no-translations'}
if ($Graphics -eq 'Software') {
    # Qt 5 deployment otherwise infers ANGLE when QtGui has no opengl32 import.
    $options+=@('--no-angle','--no-opengl-sw','--no-system-d3d-compiler')
}
if ($QmlDir) {$options+=@('--qmldir',(Resolve-Path -LiteralPath $QmlDir).ProviderPath)}
Invoke-Checked "$Kit\bin\windeployqt.exe" ($options+@($target.FullName))
if ($SQLite) {
    [void][IO.Directory]::CreateDirectory("$dir\sqldrivers")
    Copy-Item -LiteralPath "$Kit\plugins\sqldrivers\qsqlite.dll" -Destination "$dir\sqldrivers"
}
if (!$SystemCRT) {
    if (!$env:VCToolsRedistDir) {throw 'Missing matching VC redist path'}
    $crt=Get-Item -Path "$env:VCToolsRedistDir\$Arch\Microsoft.VC*.CRT" | Select-Object -First 1
    if (!$crt) {throw 'Cannot locate release CRT'}
    Get-ChildItem -LiteralPath $crt.FullName -Filter '*.dll' | Copy-Item -Destination $dir
}
if (!(Test-Path -LiteralPath "$dir\Qt5Core.dll")) {throw 'Missing Qt Core'}
# Constrain plugin lookup to the shipped tree.
"[Paths]`nPrefix=.`nPlugins=.`nQml2Imports=." | Set-Content -Encoding ASCII -LiteralPath "$dir\qt.conf"
if ($Graphics -eq 'Software') {
    foreach ($dll in (Get-ChildItem -LiteralPath $dir -Filter '*.dll' -File -Recurse)) {
        $null=& "$PSScriptRoot/Test-BuildProfile.ps1" -Path $dll.FullName @inspect
    }
}
Write-Host "Staged $dir. Run audit.py, check the licences and test with a clean PATH before shipping."
