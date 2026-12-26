# Offline, per-directory setup on Windows PowerShell 5.1 or PowerShell 7.
[CmdletBinding()]
param(
    [ValidateSet('x64','x86')][string]$Arch='x64',
    [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
    [ValidateSet('Shared','Static')][string]$Linkage='Shared',
    [string]$Destination,
    [switch]$All, [switch]$VerifyOnly
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if (!$Destination) {$Destination=$PSScriptRoot}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root=[IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination))
$source=Join-Path $PSScriptRoot manifest.json
$manifest=Get-Content -LiteralPath $source -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.revision -ne '2026.12-r1') {throw 'Unexpected SDK revision'}
if ($manifest.version -ne '5.15.19' -or $manifest.edition -ne 'OpenSource' -or $manifest.toolset -ne 'v143') {
    throw 'Unsupported SDK manifest'
}
$wanted=("$Arch-$Graphics-$Linkage").ToLowerInvariant()
$selected=if ($All) {
    foreach ($a in 'x64','x86') { foreach ($g in 'desktop','software') { foreach ($l in 'static','shared') {"$a-$g-$l"} } }
} else {@($wanted)}
$plan=@()
# Check every selected source before creating directories or launching tools.
foreach ($key in (@('qtbase','qttools','patch','notices','series','security','tools')+@($selected))) {
    $item=$manifest.files.psobject.Properties[$key]
    if (!$item) {throw "Missing SDK entry: $key"}
    $info=$item.Value
    if ($key -in 'qtbase','qttools') {$expected="sources/$key-everywhere-opensource-src-5.15.19.tar.xz"}
    elseif ($key -eq 'notices') {$expected="NOTICES.zip"}
    elseif ($key -eq 'patch') {$expected="sources/qtbase-5.15.19-software.patch"}
    elseif ($key -eq 'security') {$expected="security/qtbase.patch"}
    elseif ($key -eq 'series') {$expected="security/series.json"}
    elseif ($key -eq 'tools' -or $key -match '^x(64|86)-(software|desktop)-(static|shared)$') {$expected="packages/$key.zip"}
    else {throw 'Unknown package name'}
    if ($info.path -cne $expected) {throw "Unexpected path for $key"}
    $file=Get-Item -LiteralPath (Join-Path $PSScriptRoot $expected)
    if ($file.Length -ne $info.bytes -or (Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash -ne $info.sha256) {
        throw "Invalid archive $key. Restore it from the same reviewed revision."
    }
    if ($key -in 'qtbase','qttools','patch','notices','series','security') {continue}
    $folder=if ($key -eq 'tools') {Join-Path $root 'tools'} else {Join-Path $root "qt-5.15.19-r1/$key"}
    $plan+=[pscustomobject]@{Key=$key;Path=$file.FullName;Target=$folder;Hash=$info.sha256}
}
if ($VerifyOnly) {Write-Output "SDK file hashes OK: $($plan.Count+6)"; return}
# Two fresh builds can share tools and an extraction prefix. Keep their preflight
# and publication in one critical section, without a persistent machine change.
$hashRoot=[Security.Cryptography.SHA256]::Create()
try {
    $key=[BitConverter]::ToString($hashRoot.ComputeHash([Text.Encoding]::UTF8.GetBytes($root.TrimEnd('\').ToUpperInvariant())))
} finally {$hashRoot.Dispose()}
$gate=New-Object Threading.Mutex($false,"Local\CppQtSetup-$key")
$held=$false
try {
    try {$held=$gate.WaitOne([TimeSpan]::FromMinutes(10))}
    catch [Threading.AbandonedMutexException] {$held=$true}
    if (!$held) {throw 'SDK setup is still running in another process'}
    foreach ($unit in $plan) {
        $marker=Join-Path $unit.Target '.package-sha256'
        if ((Test-Path -LiteralPath $unit.Target) -and
            (!(Test-Path -LiteralPath $marker) -or (Get-Content -LiteralPath $marker -Raw).Trim() -ne $unit.Hash)) {
            throw "Refusing to merge into $($unit.Target). Select a fresh destination."
        }
    }
    [void][IO.Directory]::CreateDirectory($root)
    if ($root -ne $PSScriptRoot) {
        $copy=Join-Path $root 'manifest.json'
        if (!(Test-Path -LiteralPath $copy)) {[IO.File]::Copy($source,$copy)}
        elseif ((Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash -LiteralPath $source).Hash) {
            throw 'Existing SDK manifest differs. Select a fresh destination.'
        }
    }
    foreach ($unit in $plan) {
        if (!(Test-Path -LiteralPath $unit.Target)) {
            $scratch=Join-Path $root ('.extract-'+[guid]::NewGuid().ToString('N'))
            [void][IO.Directory]::CreateDirectory($scratch)
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($unit.Target))
            [IO.Compression.ZipFile]::ExtractToDirectory($unit.Path,$scratch)
            [IO.File]::WriteAllText((Join-Path $scratch '.package-sha256'),$unit.Hash)
            [IO.Directory]::Move($scratch,$unit.Target)
        }
        # Also detect previously extracted files changed behind an intact marker.
        $zip=[IO.Compression.ZipFile]::OpenRead($unit.Path)
        $hash=[Security.Cryptography.SHA256]::Create()
        try {
            foreach ($entry in $zip.Entries) {
                $path=[IO.Path]::GetFullPath((Join-Path $unit.Target $entry.FullName))
                if (!$path.StartsWith($unit.Target+'\',[StringComparison]::OrdinalIgnoreCase)) {throw 'Unexpected archive entry'}
                $inputStream=$entry.Open()
                try {$expected=[Convert]::ToBase64String($hash.ComputeHash($inputStream))} finally {$inputStream.Dispose()}
                $actual=[IO.File]::OpenRead($path)
                try {
                    if ($actual.Length -ne $entry.Length -or [Convert]::ToBase64String($hash.ComputeHash($actual)) -cne $expected) {
                        throw "Modified SDK file: $path. Use a fresh destination."
                    }
                } finally {$actual.Dispose()}
            }
        } finally {$hash.Dispose();$zip.Dispose()}
        if ($unit.Key -eq 'tools') {continue}
        $meta=Get-Content -LiteralPath "$($unit.Target)/qt-build.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($meta.security.series -ne $manifest.files.series.sha256 -or $meta.security.patch -ne $manifest.files.security.sha256 -or
            $meta.security.revision -ne $manifest.revision -or $meta.tls -ne 'schannel') {throw 'Mismatched security or TLS profile'}
        $qmake=Join-Path $unit.Target 'bin/qmake.exe'
        if ((& $qmake -query QT_VERSION) -ne '5.15.19' -or $LASTEXITCODE) {throw 'Wrong qmake version'}
        $prefix=& $qmake -query QT_INSTALL_PREFIX
        if ($LASTEXITCODE -or [IO.Path]::GetFullPath($prefix) -ne $unit.Target) {throw 'Qt prefix is not relocatable'}
        $unit.Target
    }

} finally {
    if ($held) {$gate.ReleaseMutex()}
    $gate.Dispose()
}
