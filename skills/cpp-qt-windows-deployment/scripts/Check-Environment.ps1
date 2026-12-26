[CmdletBinding()]
param([string[]]$QtRoots=@(), [string[]]$ApprovedVM=@(),[string]$SdkRoot=$env:CPP_QT_WIN_SDK)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Toolchain.ps1"
$windows=$env:OS -eq 'Windows_NT'
$bins=[ordered]@{}
foreach ($cmd in 'cl','clang++','g++','cmake','ninja','qmake','qmake6','python','python3','py','powershell','pwsh','perl','VBoxManage','vmrun','Get-VM','ISCC') {
    $bins[$cmd]=@((Get-Command $cmd -All -ErrorAction SilentlyContinue) | ForEach-Object {$_.Source})
}
$os=[Environment]::OSVersion.VersionString
$kits=@()
$sdks=@()
$vms=@()
$vs=@()
$notes=@()
$offline=$null
if (!$SdkRoot) {$SdkRoot=Join-Path $PSScriptRoot '../../../sdk'}
if (Test-Path -LiteralPath "$SdkRoot/manifest.json" -PathType Leaf) {
    try {
        $m=Get-Content -LiteralPath "$SdkRoot/manifest.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($m.version -eq '5.15.19' -and $m.edition -eq 'OpenSource') {
            $QtRoots+=@((Resolve-Path -LiteralPath $SdkRoot).ProviderPath)
            $available=@($m.files.psobject.Properties.Name | Where-Object {$_ -match '^x(64|86)-(desktop|software)-(static|shared)$'})
            $ready=@($available | Where-Object {Test-Path -LiteralPath "$SdkRoot/qt-5.15.19/$_/qt-build.json" -PathType Leaf})
            $offline=[ordered]@{Version=$m.version;Declared=$available;Extracted=$ready;Verified=$false}
            foreach ($tool in 'cmake','ninja') {
                $sub=if ($tool -eq 'cmake') {'cmake/bin'} else {'ninja'}
                if (Test-Path -LiteralPath "$SdkRoot/tools/$sub/$tool.exe") {$bins[$tool]+="$SdkRoot/tools/$sub/$tool.exe"}
            }
        } else {$notes+='Ignoring incompatible SDK manifest'}
    } catch {$notes+='Cannot read optional SDK manifest'}
}
if ($windows) {
    $w=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $os="$($w.EditionID) $($w.DisplayVersion) build $($w.CurrentBuild).$($w.UBR)"
    $vs=@(Get-VisualToolsets)
    foreach ($vc in $vs) {
        $tools="$($vc.Root)\Common7\IDE\CommonExtensions\Microsoft\CMake"
        foreach ($pair in @{'cmake'='CMake\bin\cmake.exe';'ninja'='Ninja\ninja.exe'}.GetEnumerator()) {
            $f=Join-Path $tools $pair.Value
            if (Test-Path -LiteralPath $f) {$bins[$pair.Key]+=$f}
        }
    }
    $sdk=(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots' -ErrorAction SilentlyContinue).KitsRoot10
    if ($sdk) {$sdks=@(Get-ChildItem -LiteralPath "$sdk\Include" -Directory -ErrorAction SilentlyContinue | Where-Object {Test-Path "$($_.FullName)\um\Windows.h"} | ForEach-Object Name)}
    foreach ($pf in $env:ProgramFiles,${env:ProgramFiles(x86)}) {
        if (!$pf) {continue}
        foreach ($pair in @{'VBoxManage'='Oracle\VirtualBox\VBoxManage.exe';'vmrun'='VMware\VMware Workstation\vmrun.exe';'ISCC'='Inno Setup *\ISCC.exe'}.GetEnumerator()) {
            $bins[$pair.Key]+=@(Get-Item -Path (Join-Path $pf $pair.Value) -ErrorAction SilentlyContinue | ForEach-Object FullName)
        }
    }
    $QtRoots+=@((Get-PSDrive -PSProvider FileSystem | ForEach-Object {Join-Path $_.Root 'Qt'}))
    if ($bins.VBoxManage.Count) {
        $vb=$bins.VBoxManage[0]
        $registered=& $vb list vms 2>$null
        if ($LASTEXITCODE) {$notes+='VBox inventory unavailable'}
        foreach ($line in $registered) {
            if ($line -match '^"(.+)" \{[\da-fA-F-]+\}$') {
                $name=$Matches[1]
                $approved=$ApprovedVM -ccontains $name
                $version=$null
                if ($approved) {$version=& $vb guestproperty get $name /VirtualBox/GuestInfo/OS/Release 2>$null}
                $vms+=[pscustomobject]@{Type='VirtualBox';Name=$name;Approved=$approved;GuestRelease=$version}
            }
        }
    }
    if ($bins['Get-VM'].Count) {
        try {foreach ($vm in (Get-VM -ErrorAction Stop)) {$vms+=[pscustomobject]@{Type='Hyper-V';Name=$vm.Name;Approved=$ApprovedVM -ccontains $vm.Name;State="$($vm.State)"}}}
        catch {$notes+='Hyper-V inventory unavailable'}
    }
    if ($bins.vmrun.Count) {
        $vmrun=$bins.vmrun[0]
        foreach ($vm in (& $vmrun list 2>$null | Select-Object -Skip 1)) {$vms+=[pscustomobject]@{Type='VMware';Name=$vm;Approved=$ApprovedVM -ccontains $vm}}
    }
}
$QtRoots+=@($env:QTDIR,$env:QT51519_ROOT)
$QtRoots+=@(($bins.qmake+$bins.qmake6) | Where-Object {$_} | ForEach-Object {Split-Path (Split-Path $_)})
foreach ($root in ($QtRoots | Where-Object {$_} | Sort-Object -Unique)) {
    foreach ($suffix in 'mkspecs/qconfig.pri','*/mkspecs/qconfig.pri','*/*/mkspecs/qconfig.pri') {
        foreach ($file in (Get-Item -Path (Join-Path $root $suffix) -ErrorAction SilentlyContinue)) {
            $pri=Get-Content -LiteralPath $file.FullName
            $kits+=[pscustomobject]@{Root=$file.Directory.Parent.FullName;Info=@($pri -match '^QT_(VERSION|ARCH|EDITION)\s*=')}
        }
    }
}
$versions=@()
if ($windows) {
    foreach ($key in $bins.Keys) {
        foreach ($binary in ($bins[$key] | Where-Object {$_ -like '*.exe'} | Sort-Object -Unique)) {
            $file=Get-Item -LiteralPath $binary -ErrorAction SilentlyContinue
            if ($file) {
                $versions+=[pscustomobject]@{Command=$key;Path=$file.FullName;FileVersion=$file.VersionInfo.FileVersion}
            }
        }
    }
}
$mode=if (!$windows) {'limited'} elseif ($vms | Where-Object Approved) {'local+approved-candidates'} else {'local'}
[ordered]@{OS=$os;Architecture=[Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString();Mode=$mode;PowerShell="$($PSVersionTable.PSVersion)";VisualStudio=$vs;SDK=$sdks;OfflineQt=$offline;Qt=$kits;Commands=$bins;FileVersions=$versions;VM=$vms;Notes=$notes} | ConvertTo-Json -Depth 6
