# Builds the included fixture twice. No registration, shortcuts or external app paths.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Kit,[string]$Compiler)
$ErrorActionPreference='Stop'
$dep=(Resolve-Path "$PSScriptRoot/../skills/cpp-qt-windows-deployment").ProviderPath
$shell=(Get-Process -Id $PID).Path
$id='QtFixture'+[guid]::NewGuid().ToString('N')
$dir=Join-Path ([IO.Path]::GetTempPath()) $id
if (Test-Path -LiteralPath $dir) {throw 'Scratch directory already exists'}
[void][IO.Directory]::CreateDirectory($dir)
& $shell -NoProfile -File "$dep/scripts/Build-Project.ps1" -Source "$dep/assets/examples" -Kit $Kit -Build "$dir/build"
if ($LASTEXITCODE) {throw "Fixture failed $dir"}
& $shell -NoProfile -File "$dep/scripts/Deploy-Qt.ps1" -Kit $Kit -Exe "$dir/build/desktop.exe" -Destination "$dir/package" -AppLocalCRT
if ($LASTEXITCODE) {throw "Staging failed $dir"}
$install="$dir\installed"
function Invoke-FixtureSetup([string]$Path,[string]$Log,[switch]$Remove) {
    $params=@('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',"/LOG=`"$Log`"")
    if (!$Remove) {$params+="/DIR=`"$install`""}
    $child=Start-Process -FilePath $Path -WindowStyle Hidden -PassThru -ArgumentList $params
    if (!$child.WaitForExit(60000)) {throw "Timeout. Inspect $Log"}
    if ($child.ExitCode) {throw "Setup exit $($child.ExitCode). Inspect $Log"}
}
foreach ($release in '1.0','1.1') {
    Set-Content "$dir/package/version.txt" -Value $release -Encoding ASCII
    & "$dep/scripts/Build-Installer.ps1" -Stage "$dir/package" -Entry desktop.exe -Output "$dir/$release" -Product "Qt fixture" -StableId $id -Release $release -IsolatedTest -Compiler $Compiler | Out-Null
    Invoke-FixtureSetup "$dir/$release/$id-$release.exe" "$dir/install-$release.log"
    if ((Get-Content -LiteralPath "$install/version.txt") -ne $release) {throw 'Payload mismatch'}
    & "$dep/scripts/Test-Application.ps1" -Exe "$install/desktop.exe"
    if ($release -eq '1.0') {Set-Content -LiteralPath "$install/user.ini" -Value 'saved=42'}
    if ((Get-Content -LiteralPath "$install/user.ini") -ne 'saved=42') {throw 'Lost settings on upgrade'}
}
Invoke-FixtureSetup "$install/unins000.exe" "$dir/uninstall.log" -Remove
if ((Test-Path -LiteralPath "$install/desktop.exe") -or (Test-Path -LiteralPath "$install/Qt5Core.dll")) {throw 'Owned binaries remain'}
if ((Get-Content -LiteralPath "$install/user.ini") -ne 'saved=42') {throw 'Lost settings on removal'}
Write-Host "Isolated 1.0 install, launch, 1.1 upgrade, launch, uninstall and settings survival OK. Logs in $dir"
