# Exercise both runners on local synthetic input. No virtual machine is needed.
[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$dep=(Resolve-Path "$PSScriptRoot/../skills/cpp-qt-windows-deployment").ProviderPath
$work=Join-Path ([IO.Path]::GetTempPath()) ("qt-runner-"+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory("$work\payload")
foreach ($script in 'Test-Application.ps1','Guest.ps1') {Copy-Item -LiteralPath "$dep/scripts/$script" -Destination $work}
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
& $csc /nologo /target:exe /r:System.Web.Extensions.dll /out:"$work\Guest.exe" "$dep\assets\Guest.cs"
if ($LASTEXITCODE) {throw 'Runner compilation failed'}
@"
using System;
using System.IO;
class Smoke {
    public static int Main(string[] args) {
        if (args.Length != 1 || args[0] != "--smoke") return 3;
        return Path.GetFileName(Environment.GetCommandLineArgs()[0]) == "fail.exe" ? 7 : 0;
    }
}
"@ | Set-Content -LiteralPath "$work\Smoke.cs" -Encoding ASCII
& $csc /nologo /target:exe /out:"$work\payload\pass.exe" "$work\Smoke.cs"
if ($LASTEXITCODE) {throw 'Fixture compilation failed'}
Copy-Item -LiteralPath "$work\payload\pass.exe" -Destination "$work\payload\fail.exe"
$files=@(Get-ChildItem -LiteralPath "$work\payload" | ForEach-Object {
    [pscustomobject]@{Name=$_.Name;SHA256=(Get-FileHash -LiteralPath $_.FullName).Hash}
})
$shell=(Get-Process -Id $PID).Path
foreach ($programs in (,@('pass.exe') + ,@('fail.exe','pass.exe') + ,@('pass.exe','pass.exe'))) {
    @{Files=$files;Programs=$programs} | ConvertTo-Json -Depth 4 | Set-Content "$work\manifest.json" -Encoding UTF8
    foreach ($runner in 'dotnet','powershell') {
        'null' | Set-Content "$work\result.json" -Encoding ASCII
        if ($runner -eq 'dotnet') {& "$work\Guest.exe"} else {& $shell -NoProfile -File "$work\Guest.ps1"}
        $code=$LASTEXITCODE
        $report=Get-Content "$work\result.json" -Raw -Encoding UTF8 | ConvertFrom-Json
        if (!$report.Build -or !$report.Arch -or ($code -ne [int]($programs.Count -gt 1))) {throw "Unexpected $runner status $code"}
        if ($programs[0] -eq 'pass.exe' -and $programs.Count -gt 1) {
            if (!$report.Error) {throw 'Expected duplicate rejection'}
        } elseif ($report.Error -or $report.Checks.Count -ne $programs.Count -or $report.Checks[-1].Exit -ne 0) {
            throw "Missing results for $runner"
        }
    }
}
Write-Output 'Guest runners passed local success, failure propagation and duplicate checks.'
