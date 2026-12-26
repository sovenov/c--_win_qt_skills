# Manage only these skills. Status is local, read-only and works from a copied skill.
[CmdletBinding()]
param(
    [ValidateSet('Status','Check','Install','Update','Reinstall')][string]$Action='Status',
    [ValidateSet('all','development','ui-design','deployment')][string]$Skill='all',
    [string]$Destination, [string]$Source,
    [ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version, [switch]$Latest,
    [ValidatePattern('^[0-9A-Fa-f]{64}$')][string]$ExpectedSHA256
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
if (!$Destination) {
    $homeDir=if ($env:CODEX_HOME) {$env:CODEX_HOME} else {Join-Path $HOME '.codex'}
    $Destination=Join-Path $homeDir 'skills'
}
$dest=[IO.Path]::GetFullPath($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)).TrimEnd('\','/')
if (!$dest -or !$([IO.Path]::GetDirectoryName($dest)) -or $dest -match '^[A-Za-z]:$') {throw 'Choose a dedicated skills directory'}
$parent=[IO.Path]::GetDirectoryName($dest)
$state=Join-Path $parent ('.cpp-qt-'+[IO.Path]::GetFileName($dest))
$names=@('development','ui-design','deployment' | Where-Object {$Skill -eq 'all' -or $Skill -eq $_} | ForEach-Object {"cpp-qt-windows-$_"})
$origins=@($Source,$Version,$Latest.IsPresent | Where-Object {$_})
if ($Action -eq 'Status') {
    if ($origins.Count -or $ExpectedSHA256) {throw 'Status accepts only -Destination and -Skill'}
} elseif ($origins.Count -ne 1) {throw 'Choose exactly one trusted -Source, -Version or -Latest'}
if ($ExpectedSHA256 -and ($Source -or $names.Count -ne 1)) {throw 'Use a SHA256 pin with one remote -Skill'}

function Assert-RealFolder([string]$Path) {
    if (Test-Path -LiteralPath $Path) {
        $folder=Get-Item -LiteralPath $Path -Force
        if (!$folder.PSIsContainer -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Expected a real directory: $Path"
        }
    }
}
function Get-SkillFiles([string]$Path) {
    Assert-RealFolder $Path
    foreach ($file in Get-ChildItem -LiteralPath $Path -Force) {
        if ($file.Attributes -band [IO.FileAttributes]::ReparsePoint) {throw "Link refused: $($file.Name)"}
        if ($file.PSIsContainer) {
            if ($file.Name -ne '__pycache__') {Get-SkillFiles $file.FullName}
        } elseif ($file.Extension -ne '.pyc') {$file}
    }
}
function Get-SkillVersion([string]$Folder,[string]$Name) {
    $file=Join-Path $Folder 'SKILL.md'
    if (![IO.File]::Exists($file)) {return}
    $text=[IO.File]::ReadAllText($file)
    if ($text -cnotmatch '(?s)\A---\r?\n(.+?)\r?\n---(?:\r?\n|$)') {return}
    $head=$Matches[1]
    if ($head -cmatch "(?m)^name:\s*$Name\s*$" -and $head -match '(?m)^  version:\s*["'']?(\d+\.\d+\.\d+)["'']?\s*$') {
        return $Matches[1]
    }
}
function Get-SkillDigest([string]$Folder) {
    $lines=foreach ($file in Get-SkillFiles $Folder) {
        $relative=$file.FullName.Substring($Folder.Length+1).Replace('\','/')
        $hash=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        "$hash $relative"
    }
    $algorithm=[Security.Cryptography.SHA256]::Create()
    try {
        $items=[string[]]@($lines)
        [Array]::Sort($items,[StringComparer]::Ordinal)
        $bytes=[Text.Encoding]::UTF8.GetBytes(($items -join "`n"))
        [BitConverter]::ToString($algorithm.ComputeHash($bytes)).Replace('-','')
    } finally {$algorithm.Dispose()}
}
function Copy-SkillTree([string]$From,[string]$To) {
    if (!(Test-Path -LiteralPath $From -PathType Container)) {throw "Missing skill: $From"}
    foreach ($file in Get-SkillFiles $From) {
        $target=Join-Path $To $file.FullName.Substring($From.Length+1)
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        [IO.File]::Copy($file.FullName,$target)
    }
}
function Get-PublishedSkill($Release,[string]$Name,[string]$To) {
    $zip="$Name.zip"
    $asset=@($Release.assets | Where-Object {$_.name -ceq $zip})
    if ($asset.Count -ne 1 -or $asset[0].digest -cnotmatch '^sha256:([a-f0-9]{64})$') {throw "Missing release digest for $zip"}
    $expected=$Matches[1]
    if ($ExpectedSHA256 -and $expected -ne $ExpectedSHA256) {throw 'Independent SHA256 pin differs'}
    $url="https://github.com/sovenov/c--_win_qt_skills/releases/download/$($Release.tag_name)/$zip"
    $data=$client.GetByteArrayAsync($url).GetAwaiter().GetResult()
    if ($data.Length -ne $asset[0].size) {throw "Size mismatch for $zip"}
    $algorithm=[Security.Cryptography.SHA256]::Create()
    try {$actual=[BitConverter]::ToString($algorithm.ComputeHash($data)).Replace('-','')}
    finally {$algorithm.Dispose()}
    if ($actual -ne $expected) {throw "SHA256 mismatch for $zip"}
    $stream=[IO.MemoryStream]::new($data,$false)
    $archive=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read)
    try {
        $total=0
        foreach ($entry in $archive.Entries) {
            $key=$entry.FullName
            $total+=$entry.Length
            if (!$key.StartsWith("$Name/",[StringComparison]::Ordinal) -or $key -match '(^|/)\.{1,2}(/|$)|[\\:]|//|[. ]/' -or
                $total -gt 32MB -or $entry.Length -gt 4MB -or $archive.Entries.Count -gt 2000) {throw 'Unexpected release member'}
            $target=[IO.Path]::GetFullPath((Join-Path $To $key.Substring($Name.Length+1)))
            if (!$target.StartsWith($To+[IO.Path]::DirectorySeparatorChar,[StringComparison]::Ordinal)) {throw 'Archive escaped destination'}
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$target,$false)
        }
    } finally {$archive.Dispose();$stream.Dispose()}
}
function Read-InstalledSkill([string]$Name) {
    $target=Join-Path $dest $Name
    $receipt=Join-Path $state "$Name.sha256"
    $installed=$null
    $hash=$null
    $status='Absent'
    if (Test-Path -LiteralPath $target) {
        $hash=Get-SkillDigest $target
        $installed=Get-SkillVersion $target $Name
        $status='Unmanaged'
        if ([IO.File]::Exists($receipt)) {
            $status=if ($installed -and $hash -eq [IO.File]::ReadAllText($receipt).Trim()) {'Current'} else {'Modified'}
        }
    }
    [pscustomobject]@{Name=$Name;Version=$installed;State=$status;Path=$target;Digest=$hash;Receipt=$receipt;Candidate=$null;Backup=$null}
}
function Move-SkillFolder([string]$From,[string]$To) {
    $src=(Resolve-Path -LiteralPath $From).ProviderPath
    $toParent=(Resolve-Path -LiteralPath ([IO.Path]::GetDirectoryName($To))).ProviderPath
    $leaf=[IO.Path]::GetFileName($src)
    if ($leaf -notin $names -or [IO.Path]::GetFileName($To) -ne $leaf -or
        [IO.Path]::GetDirectoryName($src) -notin $dest,$stage,$backup -or $toParent -notin $dest,$stage,$backup) {
        throw 'Unexpected skill move'
    }
    Assert-RealFolder $src
    [IO.Directory]::Move($src,(Join-Path $toParent $leaf))
}

Assert-RealFolder $dest
Assert-RealFolder $state
if ($Action -eq 'Status') {
    foreach ($name in $names) {Read-InstalledSkill $name}
    return
}
if ($Source) {
    $Source=(Resolve-Path -LiteralPath $Source).ProviderPath
    if (Test-Path -LiteralPath "$Source/skills" -PathType Container) {$Source=Join-Path $Source 'skills'}
    if ($Source -eq $dest) {throw 'Use a separate source and installation directory'}
    Assert-RealFolder $Source
}

$id=[guid]::NewGuid().ToString('N')
$stage=Join-Path $state "stage-$id"
$backup=Join-Path $state "backup-$id"
$client=$null
$locked=$false
$mutex=New-Object Threading.Mutex($false,'CppQtWindowsSkillsManager')
try {
    try {$locked=$mutex.WaitOne([TimeSpan]::FromMinutes(2))} catch [Threading.AbandonedMutexException] {$locked=$true}
    if (!$locked) {throw 'Another skills operation is in progress'}
    $plan=@(foreach ($name in $names) {
        $row=Read-InstalledSkill $name
        if ($Skill -eq 'all' -and $Action -in 'Update','Check' -and $row.State -eq 'Absent') {continue}
        if ($Action -eq 'Install' -and $row.State -ne 'Absent') {throw "$name already exists. Check Status first."}
        if ($Action -eq 'Update' -and $row.State -ne 'Current') {throw "$name is $($row.State). Review local edits and use explicit Reinstall to keep a backup."}
        if ($Action -eq 'Reinstall' -and $row.State -eq 'Unmanaged' -and !$row.Version) {throw "Unrelated directory: $name"}
        $row
    })
    if (!$plan.Count) {throw 'No installed skills found. Use Install first.'}
    if (!$Source) {
        Add-Type -AssemblyName System.Net.Http
        Add-Type -AssemblyName System.IO.Compression
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $client=[Net.Http.HttpClient]::new()
        $client.Timeout=[TimeSpan]::FromMinutes(2)
        $client.MaxResponseContentBufferSize=8MB
        $client.DefaultRequestHeaders.UserAgent.ParseAdd('cpp-qt-windows-skills/1.0')
        $ref=if ($Latest) {'latest'} else {"tags/v$Version"}
        $url="https://api.github.com/repos/sovenov/c--_win_qt_skills/releases/$ref"
        $release=$client.GetStringAsync($url).GetAwaiter().GetResult() | ConvertFrom-Json
        if ($release.draft -or $release.prerelease -or $release.tag_name -cnotmatch '^v\d+\.\d+\.\d+$' -or
            ($Version -and $release.tag_name -cne "v$Version")) {throw 'Unexpected GitHub release'}
        $Version=$release.tag_name.Substring(1)
        foreach ($row in $plan) {
            $row.Candidate=$Version
            if ($Action -eq 'Update' -and [version]$Version -lt [version]$row.Version) {throw "Downgrade refused for $($row.Name)"}
        }
        # Version checks and no-op updates need only release metadata.
        if ($Action -eq 'Check' -and !$ExpectedSHA256) {$plan;return}
        if ($Action -eq 'Update' -and !($plan.Version -ne $Version) -and !$ExpectedSHA256) {$plan;return}
    }
    [void][IO.Directory]::CreateDirectory($stage)
    $swap=@()
    foreach ($row in $plan) {
        $name=$row.Name
        if (!$Source -and $Action -eq 'Update' -and $row.Version -eq $Version -and !$ExpectedSHA256) {continue}
        $next=Join-Path $stage $name
        if ($Source) {Copy-SkillTree (Join-Path $Source $name) $next}
        else {Get-PublishedSkill $release $name $next}
        $row.Candidate=Get-SkillVersion $next $name
        if (!$row.Candidate -or ($Version -and $row.Candidate -cne $Version)) {throw "Invalid name or version for $name"}
        foreach ($file in 'LICENSE','scripts/Manage-Skills.ps1','assets/dependencies.json','assets/repository.json','agents/openai.yaml') {
            if (!(Test-Path -LiteralPath "$next/$file" -PathType Leaf)) {throw "Incomplete candidate $name, missing $file"}
        }
        if ($Action -eq 'Update' -and [version]$row.Candidate -lt [version]$row.Version) {throw "Downgrade refused for $name"}
        $digest=Get-SkillDigest $next
        if ($Action -eq 'Update' -and ($digest -eq $row.Digest -or (!$Source -and $row.Version -eq $row.Candidate))) {continue}
        [IO.File]::WriteAllText("$next.sha256",$digest)
        $swap+=$row
    }
    if (@($plan.Candidate | Select-Object -Unique).Count -ne 1) {throw 'Inconsistent versions in source'}
    if ($Action -eq 'Check') {$plan;return}
    if ($swap.Count) {
        [void][IO.Directory]::CreateDirectory($dest)
        $undo=@()
        try {
            foreach ($row in $swap) {
                $name=$row.Name
                $next=Join-Path $stage $name
                $old=Join-Path $backup $name
                if ((Read-InstalledSkill $name).Digest -ne $row.Digest) {throw "Concurrent change in $name"}
                $entry=@{Row=$row;Old=$false;New=$false;Saved=$false;Signed=$false}
                $undo=@($entry)+$undo
                if ($row.Digest -or [IO.File]::Exists($row.Receipt)) {[void][IO.Directory]::CreateDirectory($backup)}
                if ($row.Digest) {
                    Move-SkillFolder $row.Path $old
                    $entry.Old=$true
                    $row.Backup=$old
                }
                if ([IO.File]::Exists($row.Receipt)) {
                    [IO.File]::Move($row.Receipt,"$old.sha256")
                    $entry.Saved=$true
                }
                Move-SkillFolder $next $row.Path
                $entry.New=$true
                [IO.File]::Move("$next.sha256",$row.Receipt)
                $entry.Signed=$true
                if ((Read-InstalledSkill $name).State -ne 'Current') {throw "Post-install verification failed for $name"}
            }
        } catch {
            foreach ($entry in $undo) {
                $row=$entry.Row
                $next=Join-Path $stage $row.Name
                $old=Join-Path $backup $row.Name
                if ($entry.Signed) {[IO.File]::Move($row.Receipt,"$next.sha256")}
                if ($entry.New) {Move-SkillFolder $row.Path $next}
                if ($entry.Saved) {[IO.File]::Move("$old.sha256",$row.Receipt)}
                if ($entry.Old) {Move-SkillFolder $old $row.Path}
            }
            throw
        }
    }
    foreach ($row in $plan) {
        $done=Read-InstalledSkill $row.Name
        $done.Backup=$row.Backup
        $done
    }
} finally {
    if ($client) {$client.Dispose()}
    try {
        if ($locked -and [IO.Directory]::Exists($stage)) {
            $actual=(Resolve-Path -LiteralPath $stage).ProviderPath
            if ([IO.Path]::GetDirectoryName($actual) -eq $state -and [IO.Path]::GetFileName($actual) -eq "stage-$id") {
                Assert-RealFolder $actual
                [IO.Directory]::Delete($actual,$true)
            }
        }
    } finally {
        if ($locked) {$mutex.ReleaseMutex()}
        $mutex.Dispose()
    }
}
