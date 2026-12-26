# Use this file in a child PowerShell process. No user or machine variables change.
function Get-VisualToolsets {
    $vswhere = (Get-Command vswhere.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (!$vswhere -and ${env:ProgramFiles(x86)}) {
        $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    }
    if (!$vswhere -or !(Test-Path -LiteralPath "$vswhere")) {return}
    foreach ($vs in (& "$vswhere" -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)) {
        foreach ($v in (Get-ChildItem -Directory -LiteralPath "$vs\VC\Tools\MSVC" -ErrorAction SilentlyContinue)) {
            [pscustomobject]@{Root=$vs; Version=$v.Name; Path=$v.FullName}
        }
    }
}
function Set-QtToolchain([string]$Arch,[string]$Toolset) {
    if ($Arch -notin 'x64','x86' -or $Toolset -notin 'v143','v142') {throw 'Expected x64/x86 and v143/v142'}
    $match = if ($Toolset -eq 'v143') {'^14\.[34]\d\.'} else {'^14\.2\d\.'}
    $vc = Get-VisualToolsets | Where-Object { $_.Version -match $match } | Sort-Object { [version]$_.Version } -Descending | Select-Object -First 1
    if (!$vc) {throw "Missing $Toolset. Install the corresponding MSVC tools or use a prepared build host."}
    $bat=Join-Path $vc.Root 'VC\Auxiliary\Build\vcvarsall.bat'
    $ver=([version]$vc.Version).ToString(2)
    $target=if ($Arch -eq 'x64') {'x64'} else {'x64_x86'}
    $vars = & $env:ComSpec /d /c "call `"$bat`" $target -vcvars_ver=$ver >nul && set"
    if ($LASTEXITCODE) { throw "vcvarsall failed ($LASTEXITCODE)" }
    foreach ($line in $vars) {
        if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($Matches[1],$Matches[2],'Process') }
    }
    if ($env:VSCMD_ARG_TGT_ARCH -ne $Arch -or $env:VCToolsVersion -notmatch $match) {throw 'MSVC environment mismatch'}
    if ($env:CL -or $env:_CL_) { throw 'Review and clear CL/_CL_ overrides before building' }
    $cm=Join-Path $vc.Root 'Common7\IDE\CommonExtensions\Microsoft\CMake'
    $env:Path="$cm\CMake\bin;$cm\Ninja;$env:Path"
}
function Invoke-Checked([string]$Program,[string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) {throw "$Program failed with exit $LASTEXITCODE"}
}
function Assert-QtKit([string]$Kit,[string]$Arch,[string]$Toolset) {
    $pri=Get-Content -LiteralPath "$Kit\mkspecs\qconfig.pri"
    $machine=if ($Arch -eq 'x64') {'x86_64'} else {'i386'}
    if (!($pri -match '^QT_EDITION\s*=\s*OpenSource\s*$') -or !($pri -match "^QT_ARCH\s*=\s*$machine\s*$") -or
        !($pri -match '^QT_VERSION\s*=\s*5\.15\.19\s*$') -or !(Test-Path -LiteralPath "$Kit\bin\Qt5Core.dll")) {
        throw "Require shared Qt 5.15.19 Open Source for $Arch"
    }
    if ((& "$Kit\bin\qmake.exe" -query QT_VERSION) -ne '5.15.19' -or $LASTEXITCODE) { throw 'Wrong qmake' }
    if ((& "$Kit\bin\qmake.exe" -query QMAKE_XSPEC) -ne 'win32-msvc') { throw 'Require MSVC Qt kit' }
    if (Test-Path -LiteralPath "$Kit\qt-build.json") {
        $recipe=Get-Content -LiteralPath "$Kit\qt-build.json" -Raw | ConvertFrom-Json
        if ($Toolset -eq 'v142' -and [version]$recipe.compiler -ge [version]'14.30') {throw 'Use v143 for this kit'}
    }
}
