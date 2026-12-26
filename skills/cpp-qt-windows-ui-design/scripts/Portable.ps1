# A local archive source and an active SDK may be different folders.
function Find-QtRepository([string]$Project) {
    if ($env:CPP_QT_WIN_REQ) {
        $base=$env:CPP_QT_WIN_REQ
        if ((Split-Path -Leaf $base) -ne 'sdk') {$base=Join-Path $base 'sdk'}
        return $base
    }
    foreach ($base in $Project,$PWD.ProviderPath,$PSScriptRoot) {
        if (!$base) {continue}
        $dir=Get-Item -LiteralPath $base -ErrorAction SilentlyContinue
        while ($dir -and $dir.Parent) {
            $path=Join-Path $dir.Parent.FullName 'c++_win_qt_req/sdk'
            if (Test-Path -LiteralPath "$path/manifest.json" -PathType Leaf) {
                return (Resolve-Path -LiteralPath $path).ProviderPath
            }
            if (Test-Path -LiteralPath "$($dir.FullName)/.git") {break}
            $dir=$dir.Parent
        }
    }
}

# Resolve a root, never a substitute Qt version. Explicit settings fail closed.
function Find-QtSdk([string]$SdkRoot,[string]$Project,[switch]$Optional) {
    if (!$SdkRoot) {$SdkRoot=$env:CPP_QT_WIN_SDK}
    if (!$SdkRoot) {
        $roots=@()
        foreach ($base in $Project,$PWD.ProviderPath,$PSScriptRoot) {
            if (!$base) {continue}
            $dir=Get-Item -LiteralPath $base -ErrorAction SilentlyContinue
            while ($dir -and $dir.Parent) {
                $candidate=Join-Path $dir.FullName 'sdk'
                if (Test-Path -LiteralPath "$candidate/manifest.json" -PathType Leaf) {
                    $roots+=$candidate
                    break
                }
                if (Test-Path -LiteralPath "$($dir.FullName)/.git") {break}
                $dir=$dir.Parent
            }
        }
        if ($roots.Count) {$SdkRoot=$roots[0]}
        elseif ($env:LOCALAPPDATA) {
            $config=Join-Path $env:LOCALAPPDATA 'cpp_qt_win_skills/sdk.json'
            if (Test-Path -LiteralPath $config -PathType Leaf) {
                $SdkRoot=(Get-Content -LiteralPath $config -Raw -Encoding UTF8 | ConvertFrom-Json).root
                if (!$SdkRoot -or $SdkRoot -notmatch '^[A-Za-z]:[\\/]') {throw 'Set an absolute local root in sdk.json'}
            }
        }
    }
    if (!$SdkRoot -and $env:LOCALAPPDATA) {
        $cache=Join-Path $env:LOCALAPPDATA 'cpp_qt_win_skills/sdk'
        if (Test-Path -LiteralPath "$cache/manifest.json" -PathType Leaf) {$SdkRoot=$cache}
    }
    if (!$SdkRoot) {
        $local=Find-QtRepository $Project
        if ($local -and (Test-Path -LiteralPath "$local/manifest.json" -PathType Leaf)) {$SdkRoot=$local}
    }
    if (!$SdkRoot -and $Optional) {return}
    if (!$SdkRoot -or !(Test-Path -LiteralPath "$SdkRoot/manifest.json" -PathType Leaf)) {
        throw 'Missing SDK manifest. Supply -SdkRoot or CPP_QT_WIN_SDK with the extracted SDK directory.'
    }
    $m=Get-Content -LiteralPath "$SdkRoot/manifest.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($m.version -ne '5.15.19' -or $m.edition -ne 'OpenSource' -or $m.toolset -ne 'v143') {
        throw 'Require Qt 5.15.19 Open Source SDK for MSVC v143.'
    }
    (Resolve-Path -LiteralPath $SdkRoot).ProviderPath
}

function Get-QtKitDirectory($Manifest) {
    if ($Manifest.PSObject.Properties['revision']) {
        if ($Manifest.revision -ne '2026.12-r1') {throw 'Unknown SDK revision. Use matching scripts.'}
        return 'qt-5.15.19-r1'
    }
    return 'qt-5.15.19'
}

function Enable-PortableMsvc([string]$Root,[string]$Arch,[switch]$CheckOnly) {
    if (![Environment]::Is64BitProcess) {throw 'Run x64 PowerShell on Windows x64.'}
    if ($env:CL -or $env:_CL_ -or $env:LINK -or $env:_LINK_) {throw 'Review compiler/linker overrides before building'}
    $root=(Resolve-Path -LiteralPath $Root).ProviderPath
    if ($root.Contains(';')) {throw 'Choose a folder without semicolons'}
    $metadata=Get-Content -LiteralPath "$root/toolchain.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($metadata.format -ne 1 -or $metadata.compiler -notmatch '^14\.4[0-4]\.\d+$' -or
        $metadata.sdk -ne '10.0.26100.0' -or $metadata.toolset -ne 'v143') {throw 'Expected private v143 toolchain and SDK 26100'}
    $version=$metadata.sdk
    $hostBin="vc/bin/Hostx64/$Arch"
    $redist="redist/$Arch/Microsoft.VC143.CRT"
    $winBin="w/bin/$version/x64"
    foreach ($item in "$hostBin/cl.exe","$hostBin/link.exe","$hostBin/lib.exe","$hostBin/dumpbin.exe",
        "$winBin/rc.exe","$winBin/mt.exe","vc/include/string","vc/lib/$Arch/libcmt.lib",
        "w/Include/$version/um/Windows.h","w/Lib/$version/um/$Arch/kernel32.lib",
        "w/Lib/$version/ucrt/$Arch/ucrt.lib","$redist/msvcp140.dll","$redist/vcruntime140.dll") {
        $file=Join-Path $root $item
        if (!(Test-Path -LiteralPath $file -PathType Leaf) -or (Get-FileHash -LiteralPath $file).Hash -ne $metadata.files.$item) {
            throw "Incomplete or changed private toolchain: $item"
        }
    }
    if ($CheckOnly) {return}
    $env:VCToolsInstallDir="$root\vc\"
    $env:VCToolsVersion=$metadata.compiler
    $env:VCToolsRedistDir="$root\redist\"
    $env:VCINSTALLDIR="$root\vc\"
    $env:WindowsSdkDir="$root\w\"
    $env:WindowsSDKVersion="$version\"
    $env:WindowsSDKLibVersion="$version\"
    $env:UniversalCRTSdkDir=$env:WindowsSdkDir
    $env:UCRTVersion=$version
    $env:VSCMD_ARG_TGT_ARCH=$Arch
    $env:VSCMD_ARG_HOST_ARCH='x64'
    $inc="$root\w\Include\$version"
    $env:INCLUDE="$root\vc\include;$inc\ucrt;$inc\shared;$inc\um;$inc\winrt;$inc\cppwinrt"
    $env:LIB="$root\vc\lib\$Arch;$root\w\Lib\$version\ucrt\$Arch;$root\w\Lib\$version\um\$Arch"
    $env:LIBPATH=$env:LIB
    # x86 Qt tools need the x86 runtime before any x64 tools on PATH.
    # The x64-hosted compiler loads its own app-local x64 runtime.
    $env:PATH="$root\redist\$Arch\Microsoft.VC143.CRT;$root\vc\bin\Hostx64\$Arch;$root\vc\bin\Hostx64\x64;$root\w\bin\$version\x64;$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\WindowsPowerShell\v1.0"
    $env:CPP_QT_ACTIVE_MSVC=$root
    Write-Host "Private MSVC $env:VCToolsVersion / Windows SDK $version / $Arch"
}
