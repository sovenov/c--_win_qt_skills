# Full integrity check after moving a trusted private bundle. Never alters PATH or registry.
[CmdletBinding()]
param([string]$Root)
$ErrorActionPreference='Stop'
if (!$Root) {$Root="$PSScriptRoot/ms"}
$root=(Resolve-Path -LiteralPath $Root).ProviderPath.TrimEnd('\')
$manifest=Get-Content -LiteralPath "$root/toolchain.json" -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.format -ne 1 -or $manifest.toolset -ne 'v143' -or $manifest.sdk -ne '10.0.26100.0') {throw 'Unrecognized toolchain'}
$sha=[Security.Cryptography.SHA256]::Create()
$count=0
try {
    foreach ($entry in $manifest.files.PSObject.Properties) {
        $file=[IO.Path]::GetFullPath([IO.Path]::Combine($root,$entry.Name))
        if (!$file.StartsWith("$root\",[StringComparison]::OrdinalIgnoreCase)) {throw 'Unexpected toolchain path'}
        $stream=[IO.File]::OpenRead($file)
        try {$hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')} finally {$stream.Dispose()}
        if ($hash -ne $entry.Value) {throw "Changed toolchain file: $($entry.Name)"}
        $count++
    }
} finally {$sha.Dispose()}
if ($count -eq 0 -or @([IO.Directory]::EnumerateFiles($root,'*',[IO.SearchOption]::AllDirectories)).Count -ne $count+2) {
    throw 'Unexpected files in private toolchain. Use a clean folder.'
}
[pscustomobject]@{Toolset=$manifest.toolset;Compiler=$manifest.compiler;SDK=$manifest.sdk;FilesVerified=$count}
