[CmdletBinding()]
param([Parameter(Mandatory)][string]$Source,
      [string]$Kit,[string]$SdkRoot,
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
      [ValidateSet('Shared','Static')][string]$Linkage='Shared',
      [Parameter(Mandatory)][string]$Build,
      [ValidateSet('Release','Debug','RelWithDebInfo')][string]$Config='Release',
      [ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateSet('v143','v142')][string]$Toolset='v143',
      [ValidateSet(17,20)][int]$Standard=20,
      [ValidateRange(1,64)][int]$Jobs=4)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Toolchain.ps1"
$toolsRoot=Find-QtSdk $SdkRoot $Source -Optional
if (!$Kit -and !$SdkRoot -and $toolsRoot -and !$env:QT51519_ROOT -and
    (Test-Path -LiteralPath "$Source/sdk/manifest.json")) {$SdkRoot=$toolsRoot}
$env:QT51519_ROOT=Resolve-QtPrefix $Kit $SdkRoot $Arch $Graphics $Linkage $Toolset
if ($Kit -and (Test-Path -LiteralPath "$Kit/../../manifest.json")) {$toolsRoot=[IO.Path]::GetFullPath("$Kit/../..")}
# Capture the exact host tools before private MSVC restricts the process PATH.
$programs=Get-BuildPrograms $toolsRoot @(Get-VisualToolsets)
Set-QtToolchain $Arch $Toolset $env:QT51519_ROOT
Assert-QtKit $env:QT51519_ROOT $Arch $Toolset $Linkage $Graphics
Enable-QtBuildTools $env:QT51519_ROOT $programs
$env:Path="$env:QT51519_ROOT\bin;$env:Path"
$env:QT_PLUGIN_PATH="$env:QT51519_ROOT\plugins"
$env:QT_QPA_PLATFORM_PLUGIN_PATH="$env:QT_PLUGIN_PATH\platforms"
$Source=(Resolve-Path -LiteralPath $Source).ProviderPath
$Build=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Build)
$compiler=(Get-Item -LiteralPath "$env:VCToolsInstallDir\bin\Hostx64\$Arch\cl.exe").FullName
if (Test-Path -LiteralPath "$Build\CMakeCache.txt") {
    foreach ($line in (Get-Content -LiteralPath "$Build\CMakeCache.txt")) {
        if ($line -match '^CMAKE_CXX_COMPILER:[^=]+=(.+)$' -and [IO.Path]::GetFullPath($Matches[1]) -ne $compiler) {
            throw 'Cached compiler differs. Choose a fresh build directory.'
        }
    }
}
Push-Location -LiteralPath $Source
$restoreInput=$null
try {
    # CMake decodes cl /showIncludes using the console input code page. cl
    # writes the output code page. A mismatch silently drops Ninja header edges.
    # Leave headless workers alone and restore the calling console on failure too.
    $inputCodePage=$outputCodePage=$null
    try {
        $inputCodePage=[Console]::InputEncoding
        $outputCodePage=[Console]::OutputEncoding
    } catch [System.IO.IOException] {}
    if ($inputCodePage -and $outputCodePage -and $inputCodePage.CodePage -ne $outputCodePage.CodePage) {
        $restoreInput=$inputCodePage
        [Console]::InputEncoding=$outputCodePage
    }
    $static=if ($Linkage -eq 'Static') {'ON'} else {'OFF'}
    $software=if ($Graphics -eq 'Software') {'ON'} else {'OFF'}
    Invoke-Checked cmake.exe @('--preset',$Config,'-B',$Build,"-DCMAKE_CXX_STANDARD=$Standard","-DCMAKE_CXX_COMPILER:FILEPATH=$compiler","-DAPP_STATIC_QT:BOOL=$static","-DAPP_SOFTWARE:BOOL=$software")
    Invoke-Checked cmake.exe @('--build',$Build,'--parallel',"$Jobs")
    if ($Linkage -eq 'Static' -or $Graphics -eq 'Software') {
        $reports=foreach ($program in (Get-ChildItem -LiteralPath $Build -File -Filter '*.exe')) {
            & "$PSScriptRoot/Test-BuildProfile.ps1" -Path $program.FullName -Arch $Arch -Graphics $Graphics -Linkage $Linkage
        }
        if (!$reports) {throw 'Expected at least one example EXE'}
        if ($Linkage -eq 'Shared') {
            foreach ($lib in 'bin/Qt5Gui.dll','bin/Qt5Widgets.dll','plugins/platforms/qwindows.dll') {
                $reports=@($reports)+@(& "$PSScriptRoot/Test-BuildProfile.ps1" -Path "$env:QT51519_ROOT/$lib" -Arch $Arch -Graphics $Graphics)
            }
        }
        $reports | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$Build/pe-profile.json" -Encoding UTF8
    }
    # Windows searches system32 before PATH. An older installed runtime can
    # crash Qt Test before the first assertion even on a correctly linked build.
    if ($Linkage -eq 'Shared' -and $Config -ne 'Debug' -and $env:VCToolsRedistDir) {
        Copy-QtReleaseRuntime $Arch $Build
    }
    Invoke-Checked ctest.exe @('--test-dir',$Build,'--output-on-failure','--no-tests=error')
} finally {
    Pop-Location
    if ($restoreInput) {[Console]::InputEncoding=$restoreInput}
}
