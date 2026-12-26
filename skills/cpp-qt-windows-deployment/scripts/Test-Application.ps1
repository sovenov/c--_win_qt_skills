# For a trusted, reviewed, self-terminating --smoke entry only.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Exe,[ValidateRange(2,300)][int]$Timeout=30)
$ErrorActionPreference='Stop'
$file=Get-Item -LiteralPath $Exe
if ($file.Extension -ne '.exe') {throw 'Expected an executable'}
$start=New-Object Diagnostics.ProcessStartInfo
$start.FileName=$file.FullName
$start.WorkingDirectory=$file.DirectoryName
$start.Arguments='--smoke'
$start.UseShellExecute=$false
$start.EnvironmentVariables['PATH']="$env:WINDIR\system32;$env:WINDIR"
foreach ($key in 'QTDIR','QT_PLUGIN_PATH','QT_QPA_PLATFORM_PLUGIN_PATH','QML2_IMPORT_PATH','QML_IMPORT_PATH','QT_QPA_PLATFORM') {
    $start.EnvironmentVariables.Remove($key)
}
$p=[Diagnostics.Process]::Start($start)
try {
    if (!$p.WaitForExit($Timeout*1000)) {$p.Kill();throw "Timeout $($file.Name)"}
    [pscustomobject]@{Program=$file.Name;Exit=$p.ExitCode;DurationMs=[math]::Round(($p.ExitTime-$p.StartTime).TotalMilliseconds);SHA256=(Get-FileHash -LiteralPath $file.FullName).Hash}
    if ($p.ExitCode) {throw "$($file.Name) failed with $($p.ExitCode)"}
} finally {$p.Dispose()}
