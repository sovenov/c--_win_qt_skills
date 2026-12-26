# Explicit requests only. The lock ships with the skill, never with a network response.
[CmdletBinding()]
param(
    [Parameter(Mandatory,ParameterSetName='Parts')][string[]]$Component,
    [Parameter(Mandatory,ParameterSetName='Audit')][switch]$All,
    [string]$Source, [string]$Destination, [switch]$VerifyOnly
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if ($All -and !$VerifyOnly) {throw 'Use -All only with -VerifyOnly. Select -Component for installation.'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$lock=Join-Path $PSScriptRoot 'manifest.json'
$standalone=Test-Path -LiteralPath $lock -PathType Leaf
if (!$standalone) {
    $lock=Join-Path $PSScriptRoot '../assets/dependencies.json'
    . "$PSScriptRoot/Portable.ps1"
}
$previousCatalog='81d1217d9c66c30dc889ea5a2620fc9ab3d8051bbaed3f5785963744ed0f7315'
$lockHash='239a44db43d569c08aea02df113adc0bca0bd9a5fc2c6687ed9976a28e2df36f'
if ((Get-FileHash -LiteralPath $lock).Hash -ne $lockHash) {throw 'Unexpected dependency lock. Restore the reviewed release.'}
$manifest=Get-Content -LiteralPath $lock -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.version -ne '5.15.19' -or $manifest.edition -ne 'OpenSource' -or $manifest.toolset -ne 'v143' -or
    $manifest.revision -ne '2026.12-r1') {throw 'Unsupported Qt SDK'}
$keys=if ($All) {$manifest.files.PSObject.Properties.Name} else {$Component -split ','}
$keys=@($keys | ForEach-Object {$_.Trim().ToLowerInvariant()} | Select-Object -Unique)
foreach ($key in $keys) {
    if ($key -notin $manifest.files.PSObject.Properties.Name) {
        throw "Unknown component '$key'. See c++_win_qt_req/sdk/manifest.json. Install MSVC and Windows SDK separately via Visual Studio Installer or an authorized private folder."
    }
}
if (!$Source) {
    if ($standalone) {$Source=$PSScriptRoot}
    else {$Source=Find-QtRepository}
    if (!$Source) {$Source=$env:CPP_QT_WIN_REQ_URL}
    if (!$Source -and !$VerifyOnly -and !$standalone) {
        $pin=Get-Content -LiteralPath "$PSScriptRoot/../assets/repository.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($pin.commit -cnotmatch '^[0-9a-f]{40}$') {throw 'Invalid dependency revision'}
        $Source="https://raw.githubusercontent.com/sovenov/c--_win_qt_req/$($pin.commit)"
    }
}
if (!$Destination) {
    $Destination=$env:CPP_QT_WIN_SDK
    if (!$Destination -and !$standalone) {$Destination=Find-QtSdk -Optional}
    if (!$Destination -and $standalone) {$Destination=$PSScriptRoot}
    if (!$Destination) {$Destination=Join-Path $env:LOCALAPPDATA 'cpp_qt_win_skills/sdk'}
}
$root=[IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)).TrimEnd('\')
if (!$root -or $root -match '^[A-Za-z]:$') {throw 'Choose a dedicated SDK directory'}
$remote=$Source -match '^https://'
if ($remote) {
    $uri=[uri]$Source
    if (!$uri.Host -or $uri.UserInfo -or $uri.Fragment -or $uri.Query) {throw 'Use an HTTPS raw file base URL without credentials, query or fragment.'}
    $Source=$Source.TrimEnd('/')
    if (!$Source.EndsWith('/sdk')) {$Source+='/sdk'}
} elseif ($Source) {
    if ($Source -match '^[a-z][a-z0-9+.-]*://') {throw 'Only HTTPS or a local directory is allowed'}
    $Source=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Source)
    if ((Split-Path -Leaf $Source) -ne 'sdk' -and (Test-Path -LiteralPath "$Source/sdk" -PathType Container)) {$Source=Join-Path $Source 'sdk'}
}

function Assert-Artifact([string]$Path,$Info) {
    $file=Get-Item -LiteralPath $Path
    if ($file.Length -ne $Info.bytes -or (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash -ne $Info.sha256) {
        throw "Size or SHA256 mismatch for $($Info.path). Restore the reviewed file."
    }
}
# No script, manifest or URL is read from the server. Reject redirects and cap response size.
function Save-Artifact([string]$Url,[string]$Path,[long]$Size) {
    Add-Type -AssemblyName System.Net.Http
    $handler=New-Object Net.Http.HttpClientHandler
    $handler.AllowAutoRedirect=$false
    $client=New-Object Net.Http.HttpClient($handler)
    $client.Timeout=[TimeSpan]::FromMinutes(5)
    $client.MaxResponseContentBufferSize=$Size
    try {
        for ($attempt=1;$attempt -le 3;$attempt++) {
            $response=$null
            try {
                $response=$client.GetAsync($Url).GetAwaiter().GetResult()
                $status=[int]$response.StatusCode
                if ($status -eq 200) {
                    $bytes=$response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
                    break
                }
                if ($status -notin 408,429,500,502,503,504 -or $attempt -eq 3) {throw "Download failed (HTTP $status)"}
            } catch {
                $cause=$_.Exception.GetBaseException()
                if ($attempt -eq 3 -or ($cause -isnot [Net.Http.HttpRequestException] -and
                    $cause -isnot [OperationCanceledException] -and $cause -isnot [IO.IOException] -and
                    $cause -isnot [Net.WebException] -and $cause -isnot [Net.Sockets.SocketException])) {throw}
            } finally {if ($response) {$response.Dispose()}}
            Start-Sleep -Seconds $attempt
        }
        [IO.File]::WriteAllBytes($Path,$bytes)
    } finally {$client.Dispose()}
}
function Get-Artifact($Info) {
    $path=Join-Path $root $Info.path
    $origin=if ($Source -and !$remote) {Join-Path $Source $Info.path}
    if ($VerifyOnly -and $origin) {$path=$origin}
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        Assert-Artifact $path $Info
        return $path
    }
    if ($VerifyOnly) {throw "No local file to verify: $($Info.path)"}
    if (!$Source -or (!$remote -and !(Test-Path -LiteralPath $origin -PathType Leaf))) {
        throw "Missing $($Info.path). Supply -Source with the c++_win_qt_req folder or an HTTPS raw base."
    }
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    $part=$path+'.part-'+[guid]::NewGuid().ToString('N')
    try {
        if ($remote) {Save-Artifact "$Source/$($Info.path)" $part $Info.bytes}
        else {[IO.File]::Copy($origin,$part)}
        Assert-Artifact $part $Info
        [IO.File]::Move($part,$path)
        return $path
    } finally {if ([IO.File]::Exists($part)) {[IO.File]::Delete($part)}}
}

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
    $catalog=Join-Path $root 'manifest.json'
    # The previous reviewed catalog has identical Qt, CMake and Ninja bytes.
    # Leave it intact when adding the optional translation tools to a 0.4 checkout.
    if (!$VerifyOnly -and (Test-Path -LiteralPath $catalog) -and
        (Get-FileHash -LiteralPath $catalog).Hash -notin $lockHash,$previousCatalog) {
        throw 'Existing SDK manifest differs. Select a fresh destination.'
    }
    $plan=@()
    foreach ($key in $keys) {
        $info=$manifest.files.$key
        $path=Get-Artifact $info
        if ($VerifyOnly -or $key -in 'notices','patch','series','security','qtbase','qttools') {continue}
        $folder=if ($key -in 'cmake','ninja','linguist') {Join-Path $root "tools/$key"} else {Join-Path $root "qt-5.15.19-r1/$key"}
        $plan+=[pscustomobject]@{Key=$key;Path=$path;Target=$folder;Hash=$info.sha256}
    }
    if ($VerifyOnly) {Write-Output "SDK file hashes OK: $($keys.Count)"; return}
    foreach ($unit in $plan) {
        $marker=Join-Path $unit.Target '.package-sha256'
        if ((Test-Path -LiteralPath $unit.Target) -and
            (!(Test-Path -LiteralPath $marker) -or (Get-Content -LiteralPath $marker -Raw).Trim() -ne $unit.Hash)) {
            throw "Refusing to merge into $($unit.Target). Select a fresh destination."
        }
    }
    [void][IO.Directory]::CreateDirectory($root)
    if (!(Test-Path -LiteralPath $catalog)) {[IO.File]::Copy($lock,$catalog)}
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
        if ($unit.Key -in 'cmake','ninja','linguist') {continue}
        $meta=Get-Content -LiteralPath "$($unit.Target)/qt-build.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($meta.security.series -ne $manifest.files.series.sha256 -or $meta.security.patch -ne $manifest.files.security.sha256 -or
            $meta.security.revision -ne $manifest.revision -or $meta.tls -ne 'schannel') {throw 'Mismatched security or TLS profile'}
        # Build-Project invokes qmake only after enabling the matching MSVC runtime.
        $unit.Target
    }

} catch {
    throw "$($_.Exception.Message) Stop automatic setup. Offer manual installation from c++_win_qt_req/sdk, the developer's own tools or Visual Studio Installer. Run Check-Environment.ps1 again."
} finally {
    if ($held) {$gate.ReleaseMutex()}
    $gate.Dispose()
}
