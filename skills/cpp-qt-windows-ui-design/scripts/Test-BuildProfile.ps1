# Run after Set-QtToolchain. Fail closed when the selected PE cannot be parsed.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Path,
      [ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
      [ValidateSet('Shared','Static')][string]$Linkage='Shared')
$ErrorActionPreference='Stop'
$bin=Get-Item -LiteralPath $Path
$tools=Join-Path $env:VCToolsInstallDir "bin\Hostx64\$Arch"
$headers=[IO.File]::OpenRead($bin.FullName)
try {
    $reader=[IO.BinaryReader]::new($headers)
    if ($reader.ReadUInt16() -ne 0x5a4d) {throw "Invalid MZ: $Path"}
    $headers.Position=60
    $headers.Position=$reader.ReadUInt32()
    $machine=if ($Arch -eq 'x64') {0x8664} else {0x14c}
    if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne $machine) {throw "Wrong PE architecture: $Path"}
} finally {$headers.Dispose()}
# /imports lists normal and delay-loaded modules. Parse module lines, independent of MSVC UI language.
$lines=& "$tools\dumpbin.exe" /nologo /imports $bin.FullName
if ($LASTEXITCODE) {throw "Cannot inspect $Path"}
$imports=@($lines | ForEach-Object {if ($_ -match '^\s+([^\/\\:*?"<>|]+\.dll)\s*$') {$Matches[1].Trim().ToLowerInvariant()}} | Sort-Object -Unique)
if (!$imports.Count) {throw "No readable DLL imports for $Path"}
foreach ($module in $imports) {
    if ($Graphics -eq 'Software' -and $module -match '^(d3d|dxgi|dxcore|d2d|dcomp|opengl|glu32|libegl|libgles|vulkan)') {
        throw "Software profile violation in $($bin.Name): $module"
    }
    if ($Linkage -eq 'Static') {
        if ($module -match '^(qt[56]|msvcp\d|msvcr\d|vcruntime|concrt|vccorlib|ucrtbase|api-ms-win-crt|libgcc|libstdc\+\+)') {
            throw "External runtime in $($bin.Name): $module"
        }
        $osdir=if ($Arch -eq 'x86' -and [Environment]::Is64BitOperatingSystem) {'SysWOW64'} else {'System32'}
        if ($module -notmatch '^(api|ext)-ms-win-' -and !(Test-Path -LiteralPath "$env:WINDIR\$osdir\$module" -PathType Leaf)) {
            throw "External DLL in $($bin.Name): $module"
        }
    }
}
[pscustomobject]@{Image=$bin.Name;Arch=$Arch;Graphics=$Graphics;Linkage=$Linkage;Imports=$imports}
