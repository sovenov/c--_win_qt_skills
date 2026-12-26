# Build a whole profile, then smoke-test each executable from a clean stage.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Output,[string]$Python='python',
      [ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateSet('Shared','Static')][string]$Linkage='Static',
      [ValidateSet('Desktop','Software')][string]$Graphics='Software',
      [string]$SdkRoot,[string]$PackageRoot)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$shell=(Get-Process -Id $PID).Path
. "$root/skills/cpp-qt-windows-development/scripts/Toolchain.ps1"
$profile=("$Arch-$Graphics-$Linkage").ToLowerInvariant()
$kit=& "$root/sdk/Setup.ps1" -Source $PackageRoot -Destination $SdkRoot -Component $profile
if ($Linkage -eq 'Shared') {
    & "$root/tools/verify-windows.ps1" -Kit $kit -Output $Output -Arch $Arch -Python $Python -Graphics $Graphics
    return
}
if (Test-Path -LiteralPath $Output) {throw 'Use a fresh output directory'}
$out=(New-Item -ItemType Directory -Path $Output).FullName
$dep="$root/skills/cpp-qt-windows-deployment"
$flags=@('--single-exe','--arch',$Arch)
if ($Graphics -eq 'Software') {$flags+='--software'}
$results=@()
foreach ($skill in 'development','ui-design') {
    $base="$root/skills/cpp-qt-windows-$skill"
    $build="$out/$skill"
    & $shell -NoProfile -File "$base/scripts/Build-Project.ps1" -Source "$base/assets/examples" -Kit $kit -Build $build -Arch $Arch -Linkage Static -Graphics $Graphics
    if ($LASTEXITCODE) {throw "Failed build $skill"}
    foreach ($exe in (Get-ChildItem -LiteralPath $build -Filter '*.exe' -File | Where-Object Name -ne 'kit_test.exe')) {
        $stage=(New-Item -ItemType Directory -Path "$out/package/$($exe.BaseName)").FullName
        $program=Copy-Item -LiteralPath $exe.FullName -Destination $stage -PassThru
        & $Python "$dep/scripts/audit.py" $stage @flags | Set-Content -LiteralPath "$out/$($exe.BaseName).json" -Encoding UTF8
        if ($LASTEXITCODE -notin 0,2) {throw "PE audit failed for $($exe.Name)"}
        $results+=(& "$dep/scripts/Test-Application.ps1" -Exe $program.FullName)
        if (@(Get-ChildItem -LiteralPath $stage -Force).Count -ne 1) {throw "Unexpected output in $stage"}
    }
}
if ($results.Count -ne 10) {throw "Expected 10 programs. Got $($results.Count)"}
$results | ConvertTo-Json | Set-Content -LiteralPath "$out/tests.json" -Encoding UTF8
$results | Format-Table Program,Exit,DurationMs
