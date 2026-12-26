# Build and stage the exact selected kit. Run the network checks only in the isolated stage.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Kit,
      [Parameter(Mandatory)][string]$Output,
      [string]$Fixture,
      [ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateSet('Shared','Static')][string]$Linkage='Shared',
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
      [ValidateSet('v143','v142')][string]$Toolset='v143')
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Output) {throw 'Use a new output directory'}
$runtime=@{}
if ($Fixture) {$runtime.Fixture=(Resolve-Path -LiteralPath $Fixture).ProviderPath}
$Kit=(Resolve-Path -LiteralPath $Kit).ProviderPath
$features=Get-Content -LiteralPath "$Kit/include/QtNetwork/qtnetwork-config.h"
if (!($features -match '^#define QT_FEATURE_schannel 1$') -or !($features -match '^#define QT_FEATURE_ssl 1$')) {
    throw 'Qt 5.15.19 must have Schannel and SSL enabled'
}
$out=(New-Item -ItemType Directory -Path $Output).FullName
$shell=(Get-Process -Id $PID).Path
$skills=(Resolve-Path -LiteralPath "$PSScriptRoot/../../skills").ProviderPath
$profileArgs=@('-Kit',$Kit,'-Arch',$Arch,'-Graphics',$Graphics,'-Linkage',$Linkage,'-Toolset',$Toolset)
& $shell -NoProfile -File "$skills/cpp-qt-windows-development/scripts/Build-Project.ps1" -Source $PSScriptRoot -Build "$out/build" @profileArgs
if ($LASTEXITCODE) {throw 'TLS client build or backend check failed'}
& $shell -NoProfile -File "$skills/cpp-qt-windows-deployment/scripts/Deploy-Qt.ps1" -Exe "$out/build/tls_client.exe" -Destination "$out/app" @profileArgs
if ($LASTEXITCODE) {throw 'TLS client staging failed'}
if ($Linkage -eq 'Static' -and @(Get-ChildItem -LiteralPath "$out/app" -Force).Count -ne 1) {
    throw 'Expected one static EXE'
}
& "$PSScriptRoot/Invoke-Loopback.ps1" -Exe "$out/app/tls_client.exe" -Report "$out/tls.json" @runtime
