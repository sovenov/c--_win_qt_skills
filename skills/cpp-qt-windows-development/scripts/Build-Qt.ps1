# Run in a separate PowerShell process. Accepting the licence is explicit.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Root,
    [ValidateSet('x64','x86')][string]$Arch='x64',
    [ValidateSet('v142','v143')][string]$Toolset='v143',
    [ValidateRange(1,64)][int]$Jobs=4,
    [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
    [ValidateSet('Shared','Static')][string]$Linkage='Shared',
    [string]$SourceCache,[switch]$Offline,[switch]$UseNMake,
    [switch]$DebugAndRelease,[switch]$ConfirmLicense,[switch]$FetchOnly,[switch]$Resume,[switch]$FinishPlugins
)
$ErrorActionPreference='Stop'
if ($FinishPlugins -and (!$Resume -or $Graphics -ne 'Software')) {throw 'Use -FinishPlugins only after a completed Software base installation with -Resume'}
. "$PSScriptRoot/Toolchain.ps1"
. "$PSScriptRoot/Security.ps1"
$Root=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Root)
if ($Root -match '[\s!%&\^()|"]') {throw 'Choose a short Qt build path without spaces or shell metacharacters'}
$cache="$Root\cache"
if ($SourceCache) {$cache=(Resolve-Path -LiteralPath $SourceCache).ProviderPath}
$cfg=if ($DebugAndRelease) {'debug-and-release'} else {'release'}
$work="$Root\$Arch-$Toolset-$cfg"
if ($Graphics -eq 'Software') {$work+='-sw'}
if ($Linkage -eq 'Static') {$work+='-mt'}
$prefix="$work\kit"
$hashes=[ordered]@{
    qtbase='51e91c73abacab81e64efd01bf95794e79c0e605ad80947a024769f0dd620a32'
    qttools='2694af886130d63b8a42bcd138f4035fd8108273ebd16781f87300da352f1aa6'
    jom='d533c1ef49214229681e90196ed2094691e8c4a0a0bef0b2c901debcb562682b'
}
[void][IO.Directory]::CreateDirectory($cache)
if ($UseNMake) {$hashes.Remove('jom')}
foreach ($m in $hashes.Keys) {
    $name="$m-everywhere-opensource-src-5.15.19.tar.xz"
    $base='https://download.qt.io/archive/qt/5.15/5.15.19/submodules'
    if ($m -eq 'jom') {$base='https://download.qt.io/official_releases/jom'; $name='jom_1_1_4.zip'}
    $file=Join-Path $cache $name
    if (!(Test-Path -LiteralPath $file)) {
        if ($Offline -or $SourceCache) {throw "Missing source in offline cache: $name"}
        $part="$file.$([guid]::NewGuid()).part"
        Invoke-Checked curl.exe @('--fail','--location','--proto','=https','--proto-redir','=https','--retry','2','-o',$part,"$base/$name")
        if ((Get-FileHash -LiteralPath $part).Hash -ne $hashes[$m]) {throw "Wrong SHA256 for $part"}
        Move-Item -LiteralPath $part -Destination $file
    }
    if ((Get-FileHash -LiteralPath $file).Hash -ne $hashes[$m]) {throw "Wrong SHA256 for $file"}
    Write-Host "Verified $name"
}
if ($FetchOnly) {return}
if (!$ConfirmLicense) {throw 'Review the Qt Open Source terms before using -ConfirmLicense'}
Set-QtToolchain $Arch $Toolset -Installed
$options=@('-platform','win32-msvc','-opensource','-confirm-license',"-$cfg",'-nomake','examples','-nomake','tests','-sql-sqlite','-qt-sqlite','-no-icu','-no-openssl','-schannel','-mp')
if ($Linkage -eq 'Static') {$options+=@('-static','-static-runtime')} else {$options+='-shared'}
if ($Graphics -eq 'Software') {
    $options+=@('-no-opengl','-no-angle','-no-vulkan','-no-direct2d','-no-feature-dxgi','-no-feature-direct3d9')
} else {$options+=@('-opengl','desktop')}
if (Test-Path -LiteralPath $work) {
    if (!$Resume -or !(Test-Path -LiteralPath "$work\recipe.json")) {throw 'Choose an unused root or -Resume your own interrupted build'}
    $saved=Get-Content -LiteralPath "$work\recipe.json" -Raw | ConvertFrom-Json
    $security=Set-QtSecuritySeries "$work\qtbase" -VerifyOnly
    if ($saved.security.series -ne $security.series) {throw 'Changed patch series. Use a fresh root'}
    if (($saved.graphics -and $saved.graphics -ne $Graphics) -or ($saved.linkage -and $saved.linkage -ne $Linkage) -or
        ($saved.options -and ($saved.options -join ' ') -ne ($options -join ' '))) {throw 'Changed configuration. Use a fresh root'}
    if ($saved.compiler -ne $env:VCToolsVersion -or $saved.sdk -ne $env:WindowsSDKVersion -or $saved.prefix -ne $prefix) {throw 'Changed toolchain or prefix. Use a fresh root'}
} else {
    [void][IO.Directory]::CreateDirectory($work)
    foreach ($m in 'qtbase','qttools') {
        $src="$work\$m"
        [void][IO.Directory]::CreateDirectory($src)
        Invoke-Checked tar.exe @('-xf',"$cache\$m-everywhere-opensource-src-5.15.19.tar.xz",'-C',$src,'--strip-components','1')
    }
    if (!$UseNMake) {Expand-Archive -LiteralPath "$cache\jom_1_1_4.zip" -DestinationPath "$work\jom"}
    $security=Set-QtSecuritySeries "$work\qtbase"
    $patch=$null
    if ($Graphics -eq 'Software') {
        # Qt 5.15.19 enables the Windows QRhi D3D11 backend even without OpenGL.
        # Apply only to the freshly extracted official source, never an installed Qt.
        $enc=[Text.Encoding]::GetEncoding(28591)
        $dir="$work\qtbase\src\gui\rhi"
        $pri="$dir\rhi.pri"
        $cpp="$dir\qrhi.cpp"
        if ((Get-FileHash -LiteralPath $pri).Hash -ne 'AC60E52D4A613A493365C399AD3CB1AE2982EC7C2B6ECB91A78E25F0BE0C5832' -or
            (Get-FileHash -LiteralPath $cpp).Hash -ne '467D1A7F27F61E8C3B40D6ABF848895AF06C13AC760B07D950241BB0980BD96A') {
            throw 'Unexpected Qt RHI sources. Software patch was not applied.'
        }
        [IO.File]::WriteAllText($pri,[IO.File]::ReadAllText($pri,$enc).Replace('win32 {','win32:qtConfig(direct3d11) {'),$enc)
        [IO.File]::WriteAllText($cpp,[IO.File]::ReadAllText($cpp,$enc).Replace('#ifdef Q_OS_WIN','#if 0 // cpp_qt_win_skills software build, QRhi D3D11 disabled'),$enc)
        $patch=[ordered]@{'rhi.pri'=(Get-FileHash -LiteralPath $pri).Hash;'qrhi.cpp'=(Get-FileHash -LiteralPath $cpp).Hash}
    }
    [ordered]@{version='5.15.19';edition='OpenSource';compiler=$env:VCToolsVersion;sdk=$env:WindowsSDKVersion;prefix=$prefix;arch=$Arch;sha256=$hashes;graphics=$Graphics;linkage=$Linkage;options=$options;patch=$patch;security=$security;tls='schannel'} | ConvertTo-Json -Depth 5 | Set-Content "$work\recipe.json" -Encoding UTF8
}
if (!$UseNMake) {$env:Path="$work\jom;$env:Path"}
if (!(Get-Command perl.exe -ErrorAction SilentlyContinue)) {
    $git=Get-Command git.exe -ErrorAction SilentlyContinue
    if ($git) {$env:Path+=";$(Split-Path (Split-Path $git.Source))\usr\bin"}
}
# cmd copy treats '+' as concatenation even inside the unquoted destination
# generated by Qt 5. Use Qt's own copy helper in shadow Makefiles only.
function Repair-QtCopy([string]$BuildDir) {
    if (!$BuildDir.Contains('+')) {return}
    $enc=[Text.Encoding]::GetEncoding(28591)
    foreach ($file in (Get-ChildItem -LiteralPath $BuildDir -Filter 'Makefile*' -File -Recurse)) {
        $src=[IO.File]::ReadAllText($file.FullName,$enc)
        $next=$src -replace '(?m)^(INSTALL_FILE|COPY_FILE|INSTALL_PROGRAM)\s*=\s*copy /y[ \t]*\r?$','$1 = $$(QMAKE) -install qinstall'
        if ($next -cne $src) {[IO.File]::WriteAllText($file.FullName,$next,$enc)}
    }
}
$make="$work\jom\jom.exe"
$parallel=@('-j',"$Jobs")
$serial=@('-j','1')
if ($UseNMake) {
    $make=(Get-Command nmake.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    $parallel=@('/NOLOGO')
    $serial=@('/NOLOGO')
    $env:CL_MPCount="$Jobs"
}
[void][IO.Directory]::CreateDirectory("$work\base-build")
Push-Location -LiteralPath "$work\base-build"
try {
    if (!(Test-Path -LiteralPath 'Makefile')) {
        Invoke-Checked "$work\qtbase\configure.bat" (@('-prefix',$prefix)+$options)
    }
    if (!$FinishPlugins) {
        Invoke-Checked $make $parallel
        Repair-QtCopy "$work\base-build"
        Invoke-Checked $make ($serial+'install')
    } elseif (!(Test-Path -LiteralPath "$prefix/lib/Qt5Widgets.lib")) {throw 'Incomplete Qt base installation'}
} finally {Pop-Location}
# Qt 5 gates the whole Windows platform subdir on direct3d9. Build this one
# plugin explicitly, with the SDK headers and no OpenGL or Direct3D linkage.
if ($Graphics -eq 'Software') {
    $platform="$work\base-build\src\plugins\platforms\windows"
    $win="$work\qtbase\src\plugins\platforms\windows"
    $meta=Get-Content -LiteralPath "$work\recipe.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    if (!$meta.windowsPatch) {
        $pri="$win\windows.pri"
        $tester="$win\qwindowsopengltester.cpp"
        if ((Get-FileHash -LiteralPath $pri).Hash -ne '277cd0edee67f5c7421929a6d378e0b54f10c4c2c49226e9748e88732d0b172f' -or
            (Get-FileHash -LiteralPath $tester).Hash -ne '71d1c25a5f0b3ce8e9c2527178c598cd21844140ac2c17c33115638826f396b7') {
            throw 'Unexpected Windows plugin sources'
        }
        $enc=[Text.Encoding]::GetEncoding(28591)
        $text=[IO.File]::ReadAllText($pri,$enc) -replace '(?m)^    d3d9/nolink \\\r?\n',''
        [IO.File]::WriteAllText($pri,$text,$enc)
        # Leave the native interface's existing "no adapter" path intact.
        $text=[IO.File]::ReadAllText($tester,$enc) -replace '(?s)    using PtrDirect3DCreate9 = .*?\n\}',"    // Software profile: do not probe Direct3D adapters.$([Environment]::NewLine)}"
        if ($text.Contains('m_d3d9lib.load()')) {throw 'Unpatched D3D9 probe'}
        [IO.File]::WriteAllText($tester,$text,$enc)
        $meta | Add-Member -NotePropertyName windowsPatch -NotePropertyValue @{'windows.pri'=(Get-FileHash $pri).Hash;'qwindowsopengltester.cpp'=(Get-FileHash $tester).Hash}
        $meta | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$work\recipe.json" -Encoding UTF8
    }
    [void][IO.Directory]::CreateDirectory($platform)
    Push-Location -LiteralPath $platform
    try {
        Invoke-Checked "$work\base-build\bin\qmake.exe" @("$work\qtbase\src\plugins\platforms\windows\windows.pro")
        Invoke-Checked $make $parallel
        Repair-QtCopy $platform
        Invoke-Checked $make ($serial+'install')
    } finally {Pop-Location}
}
$env:Path="$prefix\bin;$env:Path"
$artifacts=@('bin\rcc.exe','bin\moc.exe','bin\uic.exe','lib\Qt5Widgets.lib','lib\Qt5Core.lib')
if ($Linkage -eq 'Shared') {$artifacts+=@('bin\Qt5Core.dll','plugins\platforms\qwindows.dll')}
else {$artifacts+='plugins\platforms\qwindows.lib'}
foreach ($item in $artifacts) {
    if (!(Test-Path -LiteralPath "$prefix\$item")) {throw "Incomplete Qt install: $item"}
}
$qmake="$prefix\bin\qmake.exe"
if ((& $qmake -query QT_VERSION) -ne '5.15.19') {throw 'Wrong Qt version'}
if ($Linkage -eq 'Static') {
    Copy-Item -LiteralPath "$work\recipe.json" -Destination "$prefix\qt-build.json"
    Write-Host "Static Qt 5.15.19 ready in $prefix"
    return
}
[void][IO.Directory]::CreateDirectory("$work\tools-build")
Push-Location -LiteralPath "$work\tools-build"
try {
    Invoke-Checked $qmake @("$work\qttools\qttools.pro",'-r')
    Repair-QtCopy "$work\tools-build"
    Push-Location src
    try {
        Invoke-Checked $make ($parallel+'sub-windeployqt')
        Invoke-Checked $make ($serial+'sub-windeployqt-install_subtargets')
    } finally {Pop-Location}
} finally {Pop-Location}
# This Qt 5 tool can return 1 for --version without an input binary.
if ((Get-Item -LiteralPath "$prefix\bin\windeployqt.exe").VersionInfo.FileVersion -notmatch '^5\.15\.19(\.|$)') {
    throw 'Unexpected deployment tool'
}
Copy-Item -LiteralPath "$work\recipe.json" -Destination "$prefix\qt-build.json"
Write-Host "Qt 5.15.19 ready in $prefix"
