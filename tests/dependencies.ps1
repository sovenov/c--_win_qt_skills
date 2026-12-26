# Run in a child process. No external URLs, developer installations or VM operations.
[CmdletBinding()]
param([string]$Repository)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$scratch=if ($Repository) {(Resolve-Path -LiteralPath $Repository).ProviderPath} else {$root}
$work=Join-Path $scratch ('.local/parts-'+[guid]::NewGuid().ToString('N'))
$skill=Join-Path $work 'app/.agents/skills/cpp-qt-windows-development'
$source=Join-Path $work 'mirror/sdk'
$target=Join-Path $work 'selected packages'
foreach ($p in "$work/app/.git","$source/security","$skill/scripts","$skill/assets") {
    [void][IO.Directory]::CreateDirectory($p)
}
$dev="$root/skills/cpp-qt-windows-development"
Copy-Item -Path "$dev/scripts/*.ps1" -Destination "$skill/scripts"
Copy-Item -LiteralPath "$dev/assets/dependencies.json" -Destination "$skill/assets"
Copy-Item -LiteralPath "$dev/assets/security/series.json" -Destination "$source/security"
$install="$skill/scripts/Install-Dependencies.ps1"
$env:LOCALAPPDATA="$work/config"
$env:CPP_QT_WIN_SDK=$env:CPP_QT_WIN_MSVC=$env:CPP_QT_WIN_REQ=$env:CPP_QT_WIN_REQ_URL=$null
$env:QTDIR=$env:QT51519_ROOT=$null

function Assert-Refused([scriptblock]$Action,[string]$Message) {
    try {& $Action} catch {
        if ($_.Exception.Message -notmatch $Message) {throw}
        return
    }
    throw "Expected failure: $Message"
}

Push-Location -LiteralPath "$work/app"
try {
    $env:CPP_QT_WIN_REQ="$work/mirror"
    $plan=(& "$skill/scripts/Check-Environment.ps1" -Kit "$work/absent" | ConvertFrom-Json).Requirements
    if ($plan.Ready -or !$plan.Manual.Count -or $plan.Choices.Count -ne 3 -or
        (Test-Path -LiteralPath "$work/config")) {throw 'Missing explicit kit or read-only inventory'}
    $fresh=(& "$root/sdk/Setup.ps1" -Destination "$work/new sdk" | ConvertFrom-Json)
    if ($fresh.Components -notcontains 'x64-desktop-shared' -or (Test-Path -LiteralPath "$work/new sdk")) {
        throw 'Expected a read-only plan on an empty target'
    }
    & $install -Component series -Destination $target
    if (@(Get-ChildItem -LiteralPath $target -Recurse -File).Count -ne 2) {throw 'Wrong package selection'}
    # The cache must survive the complete loss of the mirror.
    & $install -Component series -Destination $target -Source "$work/no-mirror"
    Assert-Refused {& $install -Component series -Destination $target -Source 'http://invalid.example'} 'Only HTTPS'
    Assert-Refused {& $install -Component '../ms' -Destination $target} 'Unknown component'
    Assert-Refused {& $install -Component qttools -Destination $target} 'c\+\+_win_qt_req/sdk'
    Assert-Refused {& $install -All -Destination $target} 'only with -VerifyOnly'
    $bad=[IO.File]::ReadAllBytes("$source/security/series.json")
    $bad[0]=$bad[0] -bxor 1
    [IO.File]::WriteAllBytes("$source/security/series.json",$bad)
    Assert-Refused {& $install -Component series -Destination "$work/bad"} 'SHA256 mismatch'
    if (Get-ChildItem -LiteralPath "$work/bad" -Recurse -File) {throw 'Published a corrupt file or retained a partial'}
    [IO.File]::AppendAllText("$skill/assets/dependencies.json",' ')
    Assert-Refused {& $install -Component series -Destination $target} 'Unexpected dependency lock'
    'Isolated skill, three choices, individual selection, cache and error paths OK'

    if ($Repository) {
        $repo=(Resolve-Path -LiteralPath $Repository).ProviderPath
        $installer="$dev/scripts/Install-Dependencies.ps1"
        & $installer -Source $repo -Component ninja -Destination "$work/ninja only"
        if ((Test-Path -LiteralPath "$work/ninja only/tools/cmake") -or
            !(Test-Path -LiteralPath "$work/ninja only/tools/ninja/ninja.exe") -or
            @(Get-ChildItem -LiteralPath "$work/ninja only/packages" -File).Count -ne 1) {throw 'Expected just Ninja'}
        [IO.File]::AppendAllText("$work/ninja only/tools/ninja/COPYING",' ')
        Assert-Refused {& $installer -Source "$work/no-mirror" -Component ninja -Destination "$work/ninja only"} 'Modified SDK file'
        $kit=& $installer -Source $repo -Component x64-desktop-shared -Destination "$work/Qt only"
        if ((Test-Path -LiteralPath "$work/Qt only/tools") -or !(Test-Path -LiteralPath "$kit/bin/qmake.exe")) {throw 'Expected just Qt'}
        $env:CPP_QT_WIN_SDK="$work/Qt only"
        $plan=(& "$dev/scripts/Check-Environment.ps1" | ConvertFrom-Json).Requirements
        if ($plan.Components -contains 'x64-desktop-shared') {throw 'Missed installed Qt'}
        $wrong=(& "$dev/scripts/Check-Environment.ps1" -Arch x86 -Linkage Static -Graphics Software | ConvertFrom-Json).Requirements
        if ($wrong.Components -notcontains 'x86-software-static') {throw 'Accepted a nonmatching kit'}
        'Ninja only, post-extraction tamper detection, Qt only and architecture isolation OK'
    }
} finally {Pop-Location}
