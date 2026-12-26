# Use a compatible modified static Qt 5.15.19 prefix and a fresh output directory.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Kit,[Parameter(Mandatory)][string]$Output)
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Output) {throw 'Choose a fresh output directory'}
. "$PSScriptRoot/Toolchain.ps1"
$spec=Get-Content -LiteralPath "$PSScriptRoot/profile.json" -Raw -Encoding UTF8 | ConvertFrom-Json
Set-QtToolchain $spec.arch $spec.toolset $Kit
$env:QT51519_ROOT=(Resolve-Path -LiteralPath $Kit).ProviderPath
Assert-QtKit $env:QT51519_ROOT $spec.arch $spec.toolset Static $spec.graphics
Enable-QtBuildTools $env:QT51519_ROOT
$sw=if ($spec.graphics -eq 'Software') {'ON'} else {'OFF'}
$compiler=(Get-Item -LiteralPath "$env:VCToolsInstallDir\bin\Hostx64\$($spec.arch)\cl.exe").FullName
Invoke-Checked cmake.exe @('-G','Ninja','-S',$PSScriptRoot,'-B',$Output,'-DCMAKE_BUILD_TYPE=Release','-DAPP_STATIC_QT=ON',"-DAPP_SOFTWARE=$sw","-DCMAKE_CXX_COMPILER:FILEPATH=$compiler")
Invoke-Checked cmake.exe @('--build',$Output)
& "$PSScriptRoot/Test-BuildProfile.ps1" -Path "$Output/$($spec.target).exe" -Arch $spec.arch -Graphics $spec.graphics -Linkage Static
