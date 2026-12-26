[CmdletBinding(DefaultParameterSetName='Template')]
param([Parameter(Mandatory)][string]$Destination,
      [Parameter(ParameterSetName='Template')][ValidateSet('desktop','console')][string]$Template='desktop',
      [Parameter(ParameterSetName='Example',Mandatory)][ValidatePattern('^[a-z][a-z0-9-]*$')][string]$Example)
$ErrorActionPreference='Stop'
$src=Join-Path $PSScriptRoot '../assets/examples'
$files=@('CMakePresets.json','Kit.cmake','kit.h')
if ($Example) {
    if (!(Test-Path -LiteralPath "$src/$Example/sample.cmake")) {throw "Unknown example $Example"}
    $files+=@('CMakeLists.txt','kit_test.cpp','dpi.h',$Example)
} elseif ($Template -eq 'desktop') {$files+='dpi.h'}
if (Test-Path -LiteralPath $Destination) {throw 'Choose a new destination'}
$dir=New-Item -ItemType Directory -Path $Destination
foreach ($name in $files) {
    Copy-Item -LiteralPath "$src/$name" -Destination $dir.FullName -Recurse
}
if (!$Example) {
    Get-ChildItem -LiteralPath "$PSScriptRoot/../assets/templates/$Template" |
        Copy-Item -Destination $dir.FullName -Recurse
}
Copy-Item -LiteralPath "$PSScriptRoot/../LICENSE" -Destination $dir.FullName
# ZIP timestamps can be in the future after a timezone change. Only adjust
# files we just copied to this new project, never the user's existing sources.
$now=[DateTime]::UtcNow
foreach ($file in (Get-ChildItem -LiteralPath $dir.FullName -File -Recurse)) {
    if ($file.LastWriteTimeUtc -gt $now) {$file.LastWriteTimeUtc=$now}
}
$dir.FullName
