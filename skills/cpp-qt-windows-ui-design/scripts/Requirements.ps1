# Inventory only. Do not run qmake, an installer or a downloaded script here.
function Test-RequiredFiles([string]$Base,[string[]]$Files) {
    if (!$Base) {return $false}
    foreach ($file in $Files) {
        if (!(Test-Path -LiteralPath (Join-Path $Base $file) -PathType Leaf)) {return $false}
    }
    return $true
}

function Test-QtProfile([string]$Prefix,[string]$Arch,[string]$Graphics,[string]$Linkage,[string]$Toolset) {
    $needed=@('mkspecs/qconfig.pri','bin/qmake.exe','bin/moc.exe','bin/rcc.exe','bin/uic.exe',
              'lib/Qt5Core.lib','lib/Qt5Widgets.lib','lib/cmake/Qt5/Qt5Config.cmake',
              'lib/cmake/Qt5Widgets/Qt5WidgetsConfig.cmake','lib/cmake/Qt5Test/Qt5TestConfig.cmake')
    if ($Linkage -eq 'Shared') {
        $needed+=@('bin/windeployqt.exe','bin/Qt5Core.dll','bin/Qt5Widgets.dll','plugins/platforms/qwindows.dll')
    } else {$needed+='plugins/platforms/qwindows.lib'}
    if (!(Test-RequiredFiles $Prefix $needed)) {return $false}
    $pri=[IO.File]::ReadAllLines("$Prefix/mkspecs/qconfig.pri")
    $machine=if ($Arch -eq 'x64') {'x86_64'} else {'i386'}
    if (!($pri -match '^QT_VERSION\s*=\s*5\.15\.19\s*$') -or !($pri -match '^QT_EDITION\s*=\s*OpenSource\s*$') -or
        !($pri -match "^QT_ARCH\s*=\s*$machine\s*$") -or !($pri -match '^QT_MSVC_MAJOR_VERSION\s*=\s*19\s*$')) {return $false}
    if ($Toolset -eq 'v142' -and ($pri -match '^QT_MSVC_MINOR_VERSION\s*=\s*[3-9]\d')) {return $false}
    if ($Linkage -eq 'Static' -and ((Test-Path -LiteralPath "$Prefix/bin/Qt5Core.dll") -or
        !($pri -match '^QT_CONFIG\s*\+?=.*\bstatic_runtime\b'))) {return $false}
    if ($Graphics -eq 'Software') {
        $modules="$Prefix/mkspecs/modules"
        if (!(Test-RequiredFiles $modules @('qt_lib_gui_private.pri','qt_lib_gui.pri'))) {return $false}
        $priv=[IO.File]::ReadAllLines("$modules/qt_lib_gui_private.pri")
        $gui=[IO.File]::ReadAllLines("$modules/qt_lib_gui.pri")
        if (!($priv -match 'disabled_features\s*=.*\bdirect3d11\b') -or !($priv -match 'disabled_features\s*=.*\bdxgi\b') -or
            !($gui -match 'disabled_features\s*=.*\bopengl\b')) {return $false}
    }
    return (Get-QtKitReview $Prefix $Arch $Graphics $Linkage) -ne 'Rejected'
}

function Find-QtPrefixCandidate($Kit,$SdkRoot,$Arch,$Graphics,$Linkage,$Toolset,[string[]]$QtRoots,[switch]$Pinned) {
    $name=("$Arch-$Graphics-$Linkage").ToLowerInvariant()
    $candidates=@()
    if ($Kit) {$candidates+=@($Kit)}
    else {
        if (!$Pinned -and $env:QT51519_ROOT) {$candidates+=$env:QT51519_ROOT}
        if ($SdkRoot -and ($Pinned -or !$env:QT51519_ROOT)) {
            $manifest=Get-Content -LiteralPath "$SdkRoot/manifest.json" -Raw -Encoding UTF8 | ConvertFrom-Json
            $candidates+="$SdkRoot/$(Get-QtKitDirectory $manifest)/$name"
        }
        if (!$Pinned -and !$env:QT51519_ROOT) {
            $candidates+=@($env:QTDIR)+@($QtRoots)
            $candidates+=@(Get-Command qmake.exe -CommandType Application -All -ErrorAction SilentlyContinue |
                ForEach-Object {Split-Path (Split-Path $_.Source)})
            if ($env:SystemDrive) {
                $candidates+=@(Get-Item -Path "$env:SystemDrive\Qt\5.15.19\*" -ErrorAction SilentlyContinue | ForEach-Object FullName)
            }
        }
    }
    foreach ($prefix in ($candidates | Where-Object {$_} | Select-Object -Unique)) {
        if (Test-QtProfile $prefix $Arch $Graphics $Linkage $Toolset) {
            return (Resolve-Path -LiteralPath $prefix).ProviderPath
        }
    }
}

function Get-BuildPrograms($SdkRoot,$Visual) {
    $cmake=@()
    $ninja=@()
    if ($SdkRoot) {
        $cmake+="$SdkRoot/tools/cmake/bin/cmake.exe"
        $ninja+="$SdkRoot/tools/ninja/ninja.exe"
    }
    $cmake+=@(Get-Command cmake.exe -All -CommandType Application -ErrorAction SilentlyContinue | ForEach-Object Source)
    $ninja+=@(Get-Command ninja.exe -All -CommandType Application -ErrorAction SilentlyContinue | ForEach-Object Source)
    foreach ($vc in $Visual) {
        $base="$($vc.Root)\Common7\IDE\CommonExtensions\Microsoft\CMake"
        $cmake+="$base\CMake\bin\cmake.exe"
        $ninja+="$base\Ninja\ninja.exe"
    }
    $programs=[ordered]@{cmake=$null;ninja=$null}
    foreach ($path in $cmake) {
        $file=Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
        if ($file -and $file.VersionInfo.FileVersion -match '^(\d+\.\d+)' -and [version]$Matches[1] -ge [version]'3.21' -and
            (Test-Path -LiteralPath "$($file.DirectoryName)/ctest.exe" -PathType Leaf)) {
            $programs.cmake=$file.DirectoryName
            break
        }
    }
    foreach ($path in $ninja) {
        $file=Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
        if ($file -and !$file.PSIsContainer -and $file.Length) {$programs.ninja=$file.DirectoryName; break}
    }
    return $programs
}

function Get-InstalledCompiler($Visual,$Toolset,$Arch) {
    $match=if ($Toolset -eq 'v143') {'^14\.[34]\d\.'} else {'^14\.2\d\.'}
    $Visual | Where-Object {
        $_ -and $_.Version -match $match -and
        (Test-RequiredFiles $_.Path @("bin/Hostx64/$Arch/cl.exe","bin/Hostx64/$Arch/link.exe",
            "bin/Hostx64/$Arch/lib.exe",'include/string',"lib/$Arch/libcmt.lib")) -and
        (Test-Path -LiteralPath "$($_.Root)/VC/Auxiliary/Build/vcvarsall.bat" -PathType Leaf)
    } | Sort-Object {[version]$_.Version} -Descending | Select-Object -First 1
}

function Get-InstalledWindowsSdk($Arch) {
    $roots=@($env:WindowsSdkDir)
    if ($env:OS -eq 'Windows_NT') {
        foreach ($reg in 'SOFTWARE','SOFTWARE\WOW6432Node') {
            $roots+=(Get-ItemProperty "HKLM:\$reg\Microsoft\Windows Kits\Installed Roots" -ErrorAction SilentlyContinue).KitsRoot10
        }
    }
    foreach ($base in ($roots | Where-Object {$_} | Select-Object -Unique)) {
        foreach ($item in (Get-ChildItem -LiteralPath "$base/Lib" -Directory -ErrorAction SilentlyContinue)) {
            $v=$item.Name
            if ($v -match '^10\.0\.\d+\.0$' -and (Test-RequiredFiles $base @("Include/$v/um/Windows.h",
                "Include/$v/ucrt/stdio.h","Lib/$v/um/$Arch/kernel32.lib","Lib/$v/ucrt/$Arch/ucrt.lib",
                "bin/$v/x64/rc.exe","bin/$v/x64/mt.exe"))) {return $v}
        }
    }
}

function Get-QtRequirements {
    param([string]$Arch='x64',[string]$Graphics='Desktop',[string]$Linkage='Shared',[string]$Toolset='v143',
          [string]$SdkRoot,[string]$Kit,[string[]]$QtRoots,[string]$Project,[switch]$Details,[switch]$Fresh)
    if ($Kit -and $SdkRoot) {throw 'Choose either -Kit or -SdkRoot'}
    $pinned=[bool]($SdkRoot -or $env:CPP_QT_WIN_SDK)
    if ($Fresh) {$SdkRoot=$null}
    else {$SdkRoot=Find-QtSdk $SdkRoot $Project -Optional}
    $profile=("$Arch-$Graphics-$Linkage").ToLowerInvariant()
    $prefix=Find-QtPrefixCandidate $Kit $SdkRoot $Arch $Graphics $Linkage $Toolset $QtRoots -Pinned:$pinned
    $warnings=@()
    $review='Missing'
    if ($prefix) {
        $review=Get-QtKitReview $prefix $Arch $Graphics $Linkage
        if ($review -eq 'External') {$warnings+=Get-ExternalKitWarning}
    } elseif ($Kit -or $env:QT51519_ROOT -or ($SdkRoot -and (Test-Path -LiteralPath "$SdkRoot/qt-5.15.19-r1/$profile"))) {
        $review='Rejected'
        $warnings+='Check architecture, linkage, graphics, security revision 2026.12-r1 and TLS. Use a fresh destination for a damaged kit.'
    }
    $vs=@(Get-VisualToolsets)
    $programs=Get-BuildPrograms $SdkRoot $vs
    $parts=@()
    $manual=@()
    $hostMode='installed'
    $private=$env:CPP_QT_WIN_MSVC
    if (!$private -and $SdkRoot -and (Test-Path -LiteralPath "$SdkRoot/ms/toolchain.json")) {$private="$SdkRoot/ms"}
    if ($env:OS -ne 'Windows_NT' -or ![Environment]::Is64BitProcess) {$manual+='Windows x64 / 64-bit PowerShell'}
    if ($private -and $Toolset -eq 'v143') {
        $hostMode='private'
        try {Enable-PortableMsvc $private $Arch -CheckOnly}
        catch {$manual+='Repair private MSVC v143 + Windows SDK or select an installed toolchain'}
    } else {
        if (!(Get-InstalledCompiler $vs $Toolset $Arch)) {$manual+="MSVC $Toolset ($Arch)"}
        if (!(Get-InstalledWindowsSdk $Arch)) {$manual+="Windows SDK ($Arch)"}
    }
    foreach ($key in 'cmake','ninja') {if (!$programs[$key]) {$parts+=$key}}
    if (!$prefix) {
        if ($Kit -or (!$pinned -and $env:QT51519_ROOT) -or $Toolset -ne 'v143') {
            $manual+="Review explicit Qt 5.15.19 Open Source $profile / $Toolset path or build from source"
        } else {$parts+=$profile}
    }
    if ($manual.Count) {$hostMode='incomplete'}
    $choices=@()
    if ($manual.Count -or $parts.Count) {
        $choices+=@('Standard installers: Visual Studio Community or Build Tools, Desktop development with C++, matching MSVC and Windows SDK. Use the official Qt 5.15.19 Open Source recipe if needed.',
            'Developer supplies the missing components and paths, then repeat the check.',
            'With permission the agent prepares only Components from c++_win_qt_req. If unavailable, show https://github.com/sovenov/c--_win_qt_req/tree/v1.0.0 and missing items for manual setup.')
    }
    $result=[ordered]@{Ready=($choices.Count -eq 0); Profile=$profile; Toolset=$Toolset; HostTools=$hostMode
        KitReview=$review; Warnings=$warnings; Missing=@($manual+$parts); Components=$parts; Manual=$manual; Choices=$choices}
    if ($Details) {
        $repository=Find-QtRepository $Project
        # Windows PowerShell 5.1 serializes an empty pipeline as {} rather than JSON null.
        if (!$repository) {$repository=$null}
        if (!$prefix) {$prefix=$null}
        if (!$SdkRoot) {$SdkRoot=$null}
        $result.Paths=[ordered]@{Kit=$prefix; SdkRoot=$SdkRoot; CMake=$programs.cmake; Ninja=$programs.ninja
            Repository=$repository; PrivateMsvc=$private}
    }
    [pscustomobject]$result
}
