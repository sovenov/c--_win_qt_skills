# Own the generated source below a fresh destination. Never touch an existing project.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Output)
$ErrorActionPreference='Stop'
if (Test-Path -LiteralPath $Output) {throw 'Choose a new test directory'}
$root=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$shell=(Get-Process -Id $PID).Path
& "$root/sdk/Build.ps1" -Template desktop -SingleExe -Software -Output $Output
$folder=(Resolve-Path -LiteralPath $Output).ProviderPath
$build="$folder/build"
$object='CMakeFiles/desktop.dir/src/main.cpp.obj'
. "$root/skills/cpp-qt-windows-development/scripts/Toolchain.ps1"
$plan=Get-QtRequirements -Graphics Software -Linkage Static -Details
$deps=& "$($plan.Paths.Ninja)/ninja.exe" -C $build -t deps $object
if ($LASTEXITCODE -or !($deps -match '[/\\]src[/\\]window\.h\s*$')) {throw 'Ninja missed the window header'}
$before=(Get-Item -LiteralPath "$build/$object").LastWriteTimeUtc
[IO.File]::AppendAllText("$folder/source/src/window.h","`n// incremental build check`n")
& $shell -NoProfile -File "$root/skills/cpp-qt-windows-development/scripts/Build-Project.ps1" -Kit $plan.Paths.Kit -Linkage Static -Graphics Software -Source "$folder/source" -Build $build
if ($LASTEXITCODE -or (Get-Item -LiteralPath "$build/$object").LastWriteTimeUtc -le $before) {
    throw 'Editing a header did not recompile the application'
}
'Header dependency and incremental rebuild OK'
