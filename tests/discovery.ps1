# Run in a fresh process. Only the test workspace and process variables are used.
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$base=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$scratch=Join-Path $base ('.local/discovery-'+[guid]::NewGuid().ToString('N'))
$project="$scratch/consumer"
$copy="$project/.agents/skills/cpp-qt-windows-development"
$manifest='{"version":"5.15.19","edition":"OpenSource","toolset":"v143","revision":"2026.12-r1","files":{}}'
foreach ($path in "$project/.git","$copy/scripts","$scratch/config/cpp_qt_win_skills","$scratch/a","$scratch/b") {
    [void][IO.Directory]::CreateDirectory($path)
}
Copy-Item -Path "$base/skills/cpp-qt-windows-development/scripts/*.ps1" -Destination "$copy/scripts"
. "$copy/scripts/Toolchain.ps1"
function Assert-DetectedRoot([string]$Expected,[string]$Actual) {
    if ((Resolve-Path -LiteralPath $Expected).ProviderPath -ne $Actual) {throw "Unexpected SDK root: $Actual"}
}
$env:LOCALAPPDATA="$scratch/config"
$env:CPP_QT_WIN_SDK=$null
$env:CPP_QT_WIN_REQ=$null
foreach ($name in 'a','b') {Set-Content "$scratch/$name/manifest.json" $manifest -Encoding ASCII}
@{root="$scratch/a"} | ConvertTo-Json | Set-Content "$env:LOCALAPPDATA/cpp_qt_win_skills/sdk.json" -Encoding UTF8
Push-Location -LiteralPath $project
try {
    Assert-DetectedRoot "$scratch/a" (Find-QtSdk)
    [void][IO.Directory]::CreateDirectory("$project/sdk")
    Set-Content "$project/sdk/manifest.json" $manifest -Encoding ASCII
    Assert-DetectedRoot "$project/sdk" (Find-QtSdk)
    $env:CPP_QT_WIN_SDK="$scratch/b"
    Assert-DetectedRoot "$scratch/b" (Find-QtSdk)
    Assert-DetectedRoot "$project/sdk" (Find-QtSdk "$project/sdk")
    $env:CPP_QT_WIN_SDK="$scratch/missing"
    $rejected=$false
    try {$null=Find-QtSdk} catch {$rejected=$_.Exception.Message -match 'Missing SDK manifest'}
    if (!$rejected) {throw 'Explicit missing root silently ignored'}
    $env:CPP_QT_WIN_SDK=$null
    $summary=(& "$copy/scripts/Check-Environment.ps1" -SdkRoot "$project/sdk") -join [Environment]::NewLine
    $model=$summary | ConvertFrom-Json
    if ($model.VM.Count -or $model.FileVersions.Count -or $summary.Contains('PSProvider') -or
        $summary -match '[a-zA-Z]:\\\\' -or $model.OfflineQt.Version -ne '5.15.19') {throw 'Diagnostic scope or metadata leak'}
    'Copied skill, configuration, priority, no fallback and minimal diagnostics OK'
} finally {Pop-Location}
