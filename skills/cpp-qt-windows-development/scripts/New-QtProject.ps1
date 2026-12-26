[CmdletBinding()]
param([Parameter(Mandatory)][string]$Destination,[ValidatePattern('^[a-z][a-z0-9-]*$')][string]$Example='desktop')
$ErrorActionPreference='Stop'
$src=Join-Path $PSScriptRoot '../assets/examples'
if (!(Test-Path -LiteralPath "$src/$Example/sample.cmake")) {throw "Unknown example $Example"}
if (Test-Path -LiteralPath $Destination) {throw 'Choose a new destination'}
$dir=New-Item -ItemType Directory -Path $Destination
foreach ($name in 'CMakeLists.txt','CMakePresets.json','Kit.cmake','kit.h','kit_test.cpp',$Example) {
    Copy-Item -LiteralPath "$src/$name" -Destination $dir.FullName -Recurse
}
Copy-Item -LiteralPath "$PSScriptRoot/../LICENSE" -Destination $dir.FullName
$dir.FullName
