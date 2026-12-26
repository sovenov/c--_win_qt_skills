[CmdletBinding()]
param([ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
      [ValidateSet('Shared','Static')][string]$Linkage='Shared',
      [ValidateSet('v143','v142')][string]$Toolset='v143',[string]$Kit,
      [string[]]$QtRoots=@(), [string[]]$ApprovedVM=@(),[string]$SdkRoot,[switch]$IncludeVMs,[switch]$Details)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/Toolchain.ps1"
$windows=$env:OS -eq 'Windows_NT'
$bins=[ordered]@{}
$scanVM=$IncludeVMs -or $ApprovedVM.Count -gt 0
$names=@('cl','clang++','g++','cmake','ninja','qmake','qmake6','python','python3','py','powershell','pwsh','perl','ISCC')
if ($scanVM) {$names+=@('VBoxManage','vmrun','Get-VM')}
foreach ($cmd in $names) {
    $bins[$cmd]=@((Get-Command $cmd -All -ErrorAction SilentlyContinue) | ForEach-Object {$_.Source})
}
$os=[Environment]::OSVersion.VersionString
$kits=@()
$sdks=@()
$vms=@()
$vs=@()
$notes=@()
$offline=$null
$requestedSdk=$SdkRoot
$SdkRoot=Find-QtSdk $SdkRoot -Optional
if ($SdkRoot) {
    try {
        $m=Get-Content -LiteralPath "$SdkRoot/manifest.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($m.version -eq '5.15.19' -and $m.edition -eq 'OpenSource') {
            $QtRoots+=@((Resolve-Path -LiteralPath $SdkRoot).ProviderPath)
            $available=@($m.files.psobject.Properties.Name | Where-Object {$_ -match '^x(64|86)-(desktop|software)-(static|shared)$'})
            $prefix=Get-QtKitDirectory $m
            $ready=@($available | Where-Object {Test-Path -LiteralPath "$SdkRoot/$prefix/$_/qt-build.json" -PathType Leaf})
            $offline=[ordered]@{Version=$m.version;Declared=$available;Extracted=$ready;Verified=$false;PrivateToolchain=(Test-Path -LiteralPath "$SdkRoot/ms/toolchain.json")}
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
            if (!$scanVM -and $pair.Key -ne "ISCC") {continue}
            $bins[$pair.Key]+=@(Get-Item -Path (Join-Path $pf $pair.Value) -ErrorAction SilentlyContinue | ForEach-Object FullName)
        }
    }
    $QtRoots+=@((Get-PSDrive -PSProvider FileSystem | Where-Object {!$_.DisplayRoot -and $_.Root -match '^[A-Za-z]:\\$'} | ForEach-Object {Join-Path $_.Root 'Qt'}))
    if ($scanVM -and $bins.VBoxManage.Count) {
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
    if ($scanVM -and $bins['Get-VM'].Count) {
        try {foreach ($vm in (Get-VM -ErrorAction Stop)) {$vms+=[pscustomobject]@{Type='Hyper-V';Name=$vm.Name;Approved=$ApprovedVM -ccontains $vm.Name;State="$($vm.State)"}}}
        catch {$notes+='Hyper-V inventory unavailable'}
    }
    if ($scanVM -and $bins.vmrun.Count) {
        $vmrun=$bins.vmrun[0]
        foreach ($vm in (& $vmrun list 2>$null | Select-Object -Skip 1)) {$vms+=[pscustomobject]@{Type='VMware';Name=$vm;Approved=$ApprovedVM -ccontains $vm}}
    }
}
$QtRoots+=@($env:QTDIR,$env:QT51519_ROOT)
$QtRoots+=@(($bins.qmake+$bins.qmake6) | Where-Object {$_} | ForEach-Object {Split-Path (Split-Path $_)})
foreach ($root in ($QtRoots | Where-Object {$_} | Sort-Object -Unique)) {
    foreach ($suffix in 'mkspecs/qconfig.pri','*/mkspecs/qconfig.pri','*/*/mkspecs/qconfig.pri') {
        foreach ($file in (Get-Item -Path (Join-Path $root $suffix) -ErrorAction SilentlyContinue)) {
            # Get-Content decorates each line with provider metadata in Windows PowerShell 5.1.
            $pri=[IO.File]::ReadAllLines($file.FullName)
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
$roots=@($kits | ForEach-Object Root)
$plan=Get-QtRequirements -Arch $Arch -Graphics $Graphics -Linkage $Linkage -Toolset $Toolset -Kit $Kit -SdkRoot $requestedSdk -QtRoots $roots -Details:$Details
$mode=if (!$windows) {'limited'} elseif ($vms | Where-Object Approved) {'local+approved-candidates'} else {'local'}
$policy=if ($windows) {"$(Get-ExecutionPolicy)"} else {'n/a'}
if ($policy -in 'Restricted','AllSigned') {$notes+='Check Get-ExecutionPolicy -List. Respect organizational policy.'}
if (!$Details) {
    $vs=@($vs | ForEach-Object Version)
    $kits=@($kits | ForEach-Object {($_.Info -join ' / ')} | Sort-Object -Unique)
    $bins=@($bins.Keys | Where-Object {$bins[$_].Count -gt 0})
    $versions=@()
}
$osArch=if ('System.Runtime.InteropServices.RuntimeInformation' -as [type]) {
    [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
} elseif ([Environment]::Is64BitOperatingSystem) {'X64'} else {'X86'}
[ordered]@{Requirements=$plan;ExecutionPolicy=$policy;PolicyScopes=$(if ($windows) {@(Get-ExecutionPolicy -List | ForEach-Object {[pscustomobject]@{Scope="$($_.Scope)";Policy="$($_.ExecutionPolicy)"}})});OS=$os;Architecture=$osArch;Mode=$mode;PowerShell="$($PSVersionTable.PSVersion)";VisualStudio=$vs;SDK=$sdks;OfflineQt=$offline;Qt=$kits;Commands=$bins;FileVersions=$versions;VM=$vms;Notes=$notes} | ConvertTo-Json -Depth 6
