# Offline, exact-context application. Check all inputs and outputs before changing any file.
function Set-QtSecuritySeries([string]$Source,[switch]$VerifyOnly) {
    $dir="$PSScriptRoot/../assets/security"
    $hash='1a382f4290a1db1d08e932fd77c0309768e3b1cda0b70e5ca63b3b7e191056db'
    if ((Get-FileHash -LiteralPath "$dir/series.json").Hash -ne $hash) {throw 'Unreviewed security series'}
    $series=Get-Content "$dir/series.json" -Encoding UTF8 -Raw | ConvertFrom-Json
    if ((Get-FileHash -LiteralPath "$dir/qtbase.patch").Hash -ne $series.patch) {throw 'Invalid security patch'}
    $encoding=New-Object Text.UTF8Encoding($false,$true)
    $patch=[IO.File]::ReadAllLines("$dir/qtbase.patch",$encoding)
    $files=@{}
    $i=0
    foreach ($entry in $series.files) {
        $path=Join-Path $Source $entry.path
        $actual=(Get-FileHash -LiteralPath $path).Hash
        if ($VerifyOnly) {
            if ($actual -ne $entry.after) {throw "Changed security source: $path"}
            continue
        }
        if ($actual -ne $entry.before) {throw "Unexpected original source: $path"}
        if ($patch[$i] -cne "--- a/$($entry.path)" -or $patch[$i+1] -cne "+++ b/$($entry.path)") {throw 'Patch path mismatch'}
        $i+=2
        $lines=[IO.File]::ReadAllLines($path,$encoding)
        $out=New-Object 'Collections.Generic.List[string]'
        $n=0
        while ($i -lt $patch.Length -and $patch[$i] -match '^@@ -(\d+)(?:,\d+)? \+\d+(?:,\d+)? @@') {
            $start=[int]$Matches[1]-1
            while ($n -lt $start) {$out.Add($lines[$n++])}
            $i++
            while ($i -lt $patch.Length -and !$patch[$i].StartsWith('@@ ') -and !$patch[$i].StartsWith('--- a/')) {
                $line=$patch[$i++]
                $value=$line.Substring(1)
                if ($line[0] -ne '+' -and $lines[$n++] -cne $value) {throw "Patch context mismatch: $path"}
                if ($line[0] -ne '-') {$out.Add($value)}
            }
        }
        while ($n -lt $lines.Length) {$out.Add($lines[$n++])}
        $bytes=$encoding.GetBytes(($out -join "`n")+"`n")
        $sha=[Security.Cryptography.SHA256]::Create()
        try {$result=[BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-','')} finally {$sha.Dispose()}
        if ($result -ne $entry.after) {throw "Patch output mismatch: $path"}
        $files[$path]=$bytes
    }
    if (!$VerifyOnly -and $i -ne $patch.Length) {throw 'Incomplete patch'}
    foreach ($path in $files.Keys) {[IO.File]::WriteAllBytes($path,$files[$path])}
    [ordered]@{revision=$series.revision;series=$hash;patch=$series.patch;applied=@($series.applied.id)}
}
