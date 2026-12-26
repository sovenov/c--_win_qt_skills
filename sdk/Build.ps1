# One-command build of a supplied starter or a project generated from one.
[CmdletBinding(DefaultParameterSetName='Example')]
param(
    [Parameter(ParameterSetName='Example')]
    [ValidateSet('desktop','tray','console','cpu','catalog','transfer','sqlite','acceleration','monitor','style-lab')]
    [string]$Example='desktop',
    [Parameter(Mandatory,ParameterSetName='Template')][ValidateSet('desktop','console')][string]$Template,
    [Parameter(Mandatory,ParameterSetName='Source')][string]$Source,
    [Parameter(Mandatory,ParameterSetName='Source')][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Target,
    [Parameter(ParameterSetName='Source')][switch]$Smoke,
    [Parameter(ParameterSetName='Source')][switch]$SQLite,
    [Parameter(Mandatory)][string]$Output,
    [ValidateSet('x64','x86')][string]$Arch='x64',
    [switch]$SingleExe,[switch]$Software,
    [string]$SdkRoot,[string]$Kit
)
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Output) {throw 'Use a fresh -Output directory'}
$shell=(Get-Process -Id $PID).Path
$root=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$dev="$root/skills/cpp-qt-windows-development"
$dep="$root/skills/cpp-qt-windows-deployment"
$ui="$root/skills/cpp-qt-windows-ui-design"
$graphics=if ($Software) {'Software'} else {'Desktop'}
$linkage=if ($SingleExe) {'Static'} else {'Shared'}
. "$dev/scripts/Toolchain.ps1"
$plan=Get-QtRequirements -Arch $Arch -Graphics $graphics -Linkage $linkage -SdkRoot $SdkRoot -Kit $Kit -Project $Source -Details
if (!$plan.Ready) {
    throw "Missing: $($plan.Missing -join ', '). Run sdk/Doctor.cmd -Arch $Arch -Graphics $graphics -Linkage $linkage. $($plan.Choices -join ' ')"
}
$kit=$plan.Paths.Kit
$out=(New-Item -ItemType Directory -Path $Output).FullName
if ($PSCmdlet.ParameterSetName -eq 'Template') {
    $Target=$Template
    $Source=& "$dev/scripts/New-QtProject.ps1" -Template $Template -Destination "$out/source"
} elseif ($PSCmdlet.ParameterSetName -eq 'Example') {
    $Target=$Example
    $Smoke=$true
    if ($Example -eq 'style-lab') {$Source="$ui/assets/examples"}
    else {$Source=& "$dev/scripts/New-QtProject.ps1" -Example $Example -Destination "$out/source"}
    if ($Example -eq 'sqlite') {$SQLite=$true}
}
$saved=$env:CPP_QT_WIN_MSVC
$savedRoot=$env:CPP_QT_WIN_SDK
try {
    if ($plan.Paths.SdkRoot) {$env:CPP_QT_WIN_SDK=$plan.Paths.SdkRoot}
    if ($plan.Paths.PrivateMsvc) {$env:CPP_QT_WIN_MSVC=$plan.Paths.PrivateMsvc}
    $selection=@('-Kit',$kit,'-Arch',$Arch,'-Linkage',$linkage,'-Graphics',$graphics)
    & $shell -NoProfile -File "$dev/scripts/Build-Project.ps1" @selection -Source $Source -Build "$out/build"
    if ($LASTEXITCODE) {throw 'Compilation or tests failed'}
    $exe="$out/build/$Target.exe"
    if ($SQLite -and !$SingleExe) {$selection+='-SQLite'}
    & $shell -NoProfile -File "$dep/scripts/Deploy-Qt.ps1" @selection -Exe $exe -Destination "$out/app"
    if ($LASTEXITCODE) {throw 'Staging failed'}
} finally {$env:CPP_QT_WIN_MSVC=$saved; $env:CPP_QT_WIN_SDK=$savedRoot}
$program="$out/app/$Target.exe"
if ($Smoke) {
    $check=& "$dep/scripts/Test-Application.ps1" -Exe $program
    $check | ConvertTo-Json | Set-Content -Encoding UTF8 -LiteralPath "$out/smoke.json"
}
Get-FileHash -LiteralPath $program -Algorithm SHA256 | Select-Object Path,Hash | ConvertTo-Json
