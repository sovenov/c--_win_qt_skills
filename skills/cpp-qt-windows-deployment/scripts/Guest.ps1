# Run this on an authorized Windows guest in the interactive test session.
$ErrorActionPreference='Stop'
$os=Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$arch=if ($env:PROCESSOR_ARCHITEW6432) {$env:PROCESSOR_ARCHITEW6432} else {$env:PROCESSOR_ARCHITECTURE}
$arch=$arch.ToLowerInvariant().Replace('amd64','x64')
$result=[ordered]@{Build=$os.CurrentBuildNumber;Arch=$arch;Checks=@();Error=$null}
$failed=$false
try {
    $manifest=Get-Content "$PSScriptRoot/manifest.json" -Raw -Encoding UTF8 | ConvertFrom-Json
    $dir=Join-Path ([IO.Path]::GetTempPath()) ("qt-test-"+[guid]::NewGuid())
    Copy-Item -LiteralPath "$PSScriptRoot/payload" -Destination $dir -Recurse
    $result.Folder=$dir
    $actual=@(Get-ChildItem -LiteralPath $dir -File -Force -Recurse)
    if ($actual.Count -ne $manifest.Files.Count) {throw 'File count mismatch'}
    foreach ($f in $actual) {
        $rel=$f.FullName.Substring($dir.Length+1)
        $row=@($manifest.Files | Where-Object {$_.Name -ceq $rel})
        if ($row.Count -ne 1 -or (Get-FileHash -LiteralPath $f.FullName).Hash -ne $row[0].SHA256) {throw "Hash mismatch $rel"}
    }
    if (!$manifest.Programs.Count) {throw 'No smoke programs'}
    $seen=@{}
    foreach ($entry in $manifest.Programs) {
        if ($entry -notmatch '^[a-z0-9_-]+\.exe$' -or $seen[$entry]) {throw 'Invalid or duplicate executable name'}
        $seen[$entry]=$true
        try {$result.Checks+=(& "$PSScriptRoot/Test-Application.ps1" -Exe "$dir\$entry")}
        catch {$failed=$true;$result.Checks+=[pscustomobject]@{Program=$entry;Error=$_.Exception.Message}}
    }
} catch {$result.Error=$_.Exception.Message}
$result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$PSScriptRoot/result.json" -Encoding UTF8
if ($result.Error -or $failed) {exit 1}
