# Use this file in a child PowerShell process. No user or machine variables change.
. "$PSScriptRoot/Portable.ps1"
. "$PSScriptRoot/Requirements.ps1"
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
function Set-QtToolchain([string]$Arch,[string]$Toolset,[string]$Kit,[switch]$Installed) {
    if ($Arch -notin 'x64','x86' -or $Toolset -notin 'v143','v142') {throw 'Expected x64/x86 and v143/v142'}
    if (!$Installed -and $Toolset -eq 'v143') {
        $ms=$env:CPP_QT_WIN_MSVC
        if (!$ms -and $Kit -and (Test-Path -LiteralPath "$Kit/../../ms")) {
            $ms=[IO.Path]::GetFullPath("$Kit/../../ms")
        }
        if (!$ms -and $Kit) {
            $adjacent=Find-QtSdk -Optional
            if ($adjacent -and (Test-Path -LiteralPath "$adjacent/ms/toolchain.json")) {$ms="$adjacent/ms"}
        }
        if ($ms) {
            Enable-PortableMsvc $ms $Arch
            return
        }
    }
    $match = if ($Toolset -eq 'v143') {'^14\.[34]\d\.'} else {'^14\.2\d\.'}
    $vc = Get-InstalledCompiler @(Get-VisualToolsets) $Toolset $Arch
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
function Copy-QtReleaseRuntime([string]$Arch,[string]$Destination) {
    if (!$env:VCToolsRedistDir) {throw 'Missing matching VC redist path'}
    $crt=Get-Item -Path "$env:VCToolsRedistDir\$Arch\Microsoft.VC*.CRT" | Select-Object -First 1
    if (!$crt -or !(Test-Path -LiteralPath "$($crt.FullName)/msvcp140.dll")) {throw 'Cannot locate release CRT'}
    $files=Get-ChildItem -LiteralPath $crt.FullName -Filter '*.dll' -File
    if ($env:CPP_QT_ACTIVE_MSVC) {
        $meta=Get-Content -LiteralPath "$env:CPP_QT_ACTIVE_MSVC/toolchain.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        $prefix="redist/$Arch/Microsoft.VC143.CRT/"
        $listed=@($meta.files.PSObject.Properties.Name | Where-Object {$_.StartsWith($prefix) -and $_.EndsWith('.dll')})
        if ($listed.Count -ne $files.Count) {throw 'Unexpected private runtime contents'}
    }
    foreach ($dll in $files) {
        $target=Join-Path $Destination $dll.Name
        $hash=(Get-FileHash -LiteralPath $dll.FullName).Hash
        if ($env:CPP_QT_ACTIVE_MSVC -and $meta.files.($prefix+$dll.Name) -ne $hash) {throw 'Changed private runtime'}
        if (Test-Path -LiteralPath $target) {
            if ((Get-FileHash -LiteralPath $target).Hash -ne $hash) {throw 'Different app-local runtime. Choose a fresh output.'}
        } else {Copy-Item -LiteralPath $dll.FullName -Destination $target}
    }
}
function Resolve-QtPrefix([string]$Kit,[string]$SdkRoot,[string]$Arch,[string]$Graphics,[string]$Linkage,[string]$Toolset='v143') {
    # An explicit prefix always wins. Reject nonmatching versions before running Qt.
    if ($Kit) {
        if ($SdkRoot) {throw 'Choose either -Kit or -SdkRoot'}
        return (Resolve-Path -LiteralPath $Kit).ProviderPath
    }
    $pinned=[bool]($SdkRoot -or $env:CPP_QT_WIN_SDK)
    $SdkRoot=Find-QtSdk $SdkRoot -Optional
    $found=Find-QtPrefixCandidate $null $SdkRoot $Arch $Graphics $Linkage $Toolset @() -Pinned:$pinned
    if (!$found) {throw "Missing exact Qt 5.15.19 Open Source $Arch-$Graphics-$Linkage. Run Check-Environment.ps1, then choose setup or supply -Kit."}
    return $found
}
function Enable-QtBuildTools([string]$Kit,$Programs) {
    if (!$Programs) {$Programs=Get-BuildPrograms (Find-QtSdk -Optional) @(Get-VisualToolsets)}
    if (!$Programs.cmake -or !$Programs.ninja) {throw 'Need CMake 3.21+ with CTest and Ninja. Run Check-Environment.ps1.'}
    $env:Path="$($Programs.cmake);$($Programs.ninja);$env:Path"
}
function Assert-QtKit([string]$Kit,[string]$Arch,[string]$Toolset,[string]$Linkage='Shared',[string]$Graphics='Desktop') {
    $pri=Get-Content -LiteralPath "$Kit\mkspecs\qconfig.pri"
    $machine=if ($Arch -eq 'x64') {'x86_64'} else {'i386'}
    if (!($pri -match '^QT_EDITION\s*=\s*OpenSource\s*$') -or !($pri -match "^QT_ARCH\s*=\s*$machine\s*$") -or
        !($pri -match '^QT_VERSION\s*=\s*5\.15\.19\s*$')) {
        throw "Require Qt 5.15.19 Open Source for $Arch"
    }
    $review=Get-QtKitReview $Kit $Arch $Graphics $Linkage
    if ($review -eq 'Rejected') {throw 'Qt kit recipe mismatch or stale security/TLS profile. Require 2026.12-r1 with Schannel.'}
    if ($review -eq 'External') {Write-Warning (Get-ExternalKitWarning)}
    $dll=Test-Path -LiteralPath "$Kit/bin/Qt5Core.dll" -PathType Leaf
    if ($Linkage -eq 'Static') {
        if ($dll -or !(Test-Path -LiteralPath "$Kit/lib/Qt5Core.lib") -or !($pri -match '^QT_CONFIG\s*\+?=.*\bstatic_runtime\b')) {
            throw 'Expected Qt -static -static-runtime with MSVC'
        }
    } elseif (!$dll) {throw 'Expected shared Qt'}
    if ($Graphics -eq 'Software') {
        $features=Get-Content -LiteralPath "$Kit/mkspecs/modules/qt_lib_gui_private.pri"
        if (!($features -match 'disabled_features\s*=.*\bdirect3d11\b') -or !($features -match 'disabled_features\s*=.*\bdxgi\b')) {
            throw 'This kit has no Software profile'
        }
    }
    if ((& "$Kit\bin\qmake.exe" -query QT_VERSION) -ne '5.15.19' -or $LASTEXITCODE) { throw 'Wrong qmake' }
    if (Test-Path -LiteralPath "$Kit/.package-sha256") {
        $prefix=& "$Kit\bin\qmake.exe" -query QT_INSTALL_PREFIX
        if ($LASTEXITCODE -or [IO.Path]::GetFullPath($prefix) -ne [IO.Path]::GetFullPath($Kit)) {throw 'Qt prefix is not relocatable'}
    }
    if ((& "$Kit\bin\qmake.exe" -query QMAKE_XSPEC) -ne 'win32-msvc') { throw 'Require MSVC Qt kit' }
    if (Test-Path -LiteralPath "$Kit\qt-build.json") {
        $recipe=Get-Content -LiteralPath "$Kit\qt-build.json" -Raw | ConvertFrom-Json
        if ($recipe.version -ne '5.15.19' -or $recipe.edition -ne 'OpenSource' -or $recipe.arch -ne $Arch -or
            ($recipe.linkage -and $recipe.linkage -ne $Linkage) -or ($recipe.graphics -and $recipe.graphics -ne $Graphics)) {
            throw 'Qt kit recipe mismatch. Supply matching -Arch, -Linkage and -Graphics.'
        }
        if ($Toolset -eq 'v142' -and [version]$recipe.compiler -ge [version]'14.30') {throw 'Use v143 for this kit'}
    }
}
