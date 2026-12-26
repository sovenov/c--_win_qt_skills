[CmdletBinding()]
param([Parameter(Mandatory)][string]$Source,
      [Parameter(Mandatory)][string]$Kit,
      [Parameter(Mandatory)][string]$Build,
      [ValidateSet('Release','Debug','RelWithDebInfo')][string]$Config='Release',
      [ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateSet('v143','v142')][string]$Toolset='v143',
      [ValidateSet(17,20)][int]$Standard=20,
      [ValidateRange(1,64)][int]$Jobs=4)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Toolchain.ps1"
Set-QtToolchain $Arch $Toolset
$env:QT51519_ROOT=(Resolve-Path -LiteralPath $Kit).ProviderPath
Assert-QtKit $env:QT51519_ROOT $Arch $Toolset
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
try {
    Invoke-Checked cmake.exe @('--preset',$Config,'-B',$Build,"-DCMAKE_CXX_STANDARD=$Standard","-DCMAKE_CXX_COMPILER:FILEPATH=$compiler")
    Invoke-Checked cmake.exe @('--build',$Build,'--parallel',"$Jobs")
    Invoke-Checked ctest.exe @('--test-dir',$Build,'--output-on-failure','--no-tests=error')
} finally {Pop-Location}
