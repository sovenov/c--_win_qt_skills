# Run once on your licensed build computer. The prepared target requires no Python.
[CmdletBinding()]
param([string]$Python='python', [switch]$ForOwnBuildDevices)
$ErrorActionPreference='Stop'
if (!$ForOwnBuildDevices) {throw 'Review sdk/NOTICE.md and the Microsoft terms for your own build devices first'}
. "$PSScriptRoot/../skills/cpp-qt-windows-development/scripts/Toolchain.ps1"
Set-QtToolchain x64 v143 -Installed
$vc=$env:VCToolsInstallDir.TrimEnd('\')
$redists=Join-Path $env:VCINSTALLDIR 'Redist/MSVC'
$crt=Get-ChildItem -LiteralPath $redists -Directory | Where-Object {
    $_.Name -match '^14\.4[0-4]\.\d+$' -and (Test-Path -LiteralPath "$($_.FullName)/x86/Microsoft.VC143.CRT")
} | Sort-Object {[version]$_.Name} -Descending | Select-Object -First 1
if (!$crt) {throw 'Need matching x86 and x64 Visual C++ v143 redistributable files'}
& $Python -B "$PSScriptRoot/../tools/copy_build_tools.py" --vc $vc --crt $crt.FullName --kits $env:WindowsSdkDir.TrimEnd('\') --sdk $env:WindowsSDKVersion.TrimEnd('\') --destination "$PSScriptRoot/ms"
if ($LASTEXITCODE) {throw 'Could not prepare the private toolchain'}
