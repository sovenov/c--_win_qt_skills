# Export a separate, reviewable object bundle for an MSVC Release starter.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Build,
      [Parameter(Mandatory)][string]$Output,
      [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Target,
      [ValidateSet('Gui','Widgets','Sql','Concurrent','Network')][string[]]$Modules=@(),
      [ValidateSet('v143','v142')][string]$Toolset='v143')
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Output) {throw 'Supply a fresh directory outside the runtime payload'}
$Build=(Resolve-Path -LiteralPath $Build).ProviderPath
$cache=Get-Content -LiteralPath "$Build/CMakeCache.txt" -Encoding UTF8
if (!($cache -contains 'APP_STATIC_QT:BOOL=ON') -or !($cache -contains 'CMAKE_BUILD_TYPE:STRING=Release')) {
    throw 'This recipe expects a Release single-EXE starter'
}
$record=@(Get-Content -LiteralPath "$Build/pe-profile.json" -Raw -Encoding UTF8 | ConvertFrom-Json |
    ForEach-Object {$_} | Where-Object {$_.Image -eq "$Target.exe" -and $_.Linkage -eq 'Static'})
if ($record.Count -ne 1) {throw 'Missing verified static target'}
$objects=@(Get-ChildItem -LiteralPath "$Build/CMakeFiles/$Target.dir" -Recurse -File -Filter '*.obj' |
    Where-Object {$_.Name -notmatch '^Qt5.*Plugin_Import\.cpp\.obj$'} | Sort-Object FullName)
if (!$objects.Count) {throw 'Missing application objects. Preserve the Ninja build directory.'}
$out=(New-Item -ItemType Directory -Path $Output).FullName
$dir=(New-Item -ItemType Directory -Path "$out/objects").FullName
$index=0
foreach ($obj in $objects) {
    Copy-Item -LiteralPath $obj.FullName -Destination "$dir/unit$index.obj"
    ++$index
}
foreach ($name in 'Toolchain.ps1','Portable.ps1','Test-BuildProfile.ps1') {Copy-Item -LiteralPath "$PSScriptRoot/$name" -Destination $out}
foreach ($name in 'CMakeLists.txt','Relink.ps1') {Copy-Item -LiteralPath "$PSScriptRoot/../assets/relink/$name" -Destination $out}
Copy-Item -LiteralPath "$PSScriptRoot/../assets/examples/Kit.cmake" -Destination $out
Copy-Item -LiteralPath "$PSScriptRoot/../LICENSE" -Destination $out
@{target=$Target;arch=$record[0].Arch;graphics=$record[0].Graphics;toolset=$Toolset;modules=@($Modules)
    original=(Get-FileHash -LiteralPath "$Build/$Target.exe").Hash} | ConvertTo-Json | Set-Content -LiteralPath "$out/profile.json" -Encoding UTF8
Write-Output "Relink input in $out. Inspect object contents, notices, source delivery and test Relink.ps1 before release."
