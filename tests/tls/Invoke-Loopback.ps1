# Runs on Windows PowerShell 5.1, including on 1607 with a host-generated fixture.
using namespace System.Net
using namespace System.Net.Security
using namespace System.Net.Sockets
using namespace System.Security.Authentication
using namespace System.Security.Cryptography
using namespace System.Security.Cryptography.X509Certificates

[CmdletBinding(DefaultParameterSetName='Run')]
param([Parameter(Mandatory,ParameterSetName='Run')][string]$Exe,
      [Parameter(ParameterSetName='Run')][string]$Report,
      [Parameter(ParameterSetName='Run')][string]$Fixture,
      [Parameter(Mandatory,ParameterSetName='Export')][string]$ExportFixture)
$ErrorActionPreference='Stop'

function New-LoopbackFixture {
    # Only the public root and a one-hour localhost leaf leave this function.
    # Neither certificate points to AIA, CRL, OCSP or other external endpoints.
    if (!('System.Security.Cryptography.X509Certificates.CertificateRequest' -as [type])) {
        throw 'Generate a short-lived fixture on a .NET 4.7.2+ host with -ExportFixture, then pass -Fixture'
    }
    $now=[DateTimeOffset]::UtcNow
    $issuer=$server=$root=$public=$signed=$null
    try {
        $issuer=[RSACng]::new(2048)
        $server=[RSACng]::new(2048)
        $ca=[CertificateRequest]::new("CN=Qt loopback $([guid]::NewGuid())", $issuer, [HashAlgorithmName]::SHA256, [RSASignaturePadding]::Pkcs1)
        $ca.CertificateExtensions.Add([X509BasicConstraintsExtension]::new($true,$true,0,$true))
        $ca.CertificateExtensions.Add([X509KeyUsageExtension]::new([X509KeyUsageFlags]::KeyCertSign,$true))
        $id=[X509SubjectKeyIdentifierExtension]::new($ca.PublicKey,$false)
        $ca.CertificateExtensions.Add($id)
        $root=$ca.CreateSelfSigned($now.AddMinutes(-10),$now.AddHours(2))

        $leaf=[CertificateRequest]::new('CN=localhost', $server, [HashAlgorithmName]::SHA256, [RSASignaturePadding]::Pkcs1)
        $leaf.CertificateExtensions.Add([X509BasicConstraintsExtension]::new($false,$false,0,$true))
        $leaf.CertificateExtensions.Add([X509KeyUsageExtension]::new([X509KeyUsageFlags]'DigitalSignature,KeyEncipherment',$true))
        $usage=[OidCollection]::new()
        [void]$usage.Add([Oid]::new('1.3.6.1.5.5.7.3.1')) # TLS server authentication
        $leaf.CertificateExtensions.Add([X509EnhancedKeyUsageExtension]::new($usage,$false))
        $names=[SubjectAlternativeNameBuilder]::new()
        $names.AddDnsName('localhost')
        $leaf.CertificateExtensions.Add($names.Build())
        # AuthorityKeyIdentifier encodes the issuer's 20-byte key ID in context tag 0.
        [byte[]]$authority=@(0x30,0x16,0x80,0x14) + $id.RawData[2..21]
        $leaf.CertificateExtensions.Add([X509Extension]::new('2.5.29.35',$authority,$false))
        $public=$leaf.Create($root,$now.AddMinutes(-5),$now.AddHours(1),[guid]::NewGuid().ToByteArray())
        $signed=[RSACertificateExtensions]::CopyWithPrivateKey($public,$server)
        [pscustomobject]@{Root=[Convert]::ToBase64String($root.RawData)
            Leaf=[Convert]::ToBase64String($signed.Export([X509ContentType]::Pkcs12,'loopback'))}
    } finally {
        foreach ($item in $signed,$public,$root,$issuer,$server) {if ($item) {$item.Dispose()}}
    }
}

function Invoke-LoopbackCase([string]$Test,[string]$RootDer,[X509Certificate2]$Certificate,[IO.FileInfo]$Program) {
    $client=$tcp=$tls=$reader=$diagnostic=$null
    $listener=[TcpListener]::new([IPAddress]::Loopback,0)
    $listener.Start()
    try {
        $port=$listener.LocalEndpoint.Port
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Program.FullName
        $start.WorkingDirectory=$Program.DirectoryName
        $start.Arguments="$Test $port $RootDer"
        $start.UseShellExecute=$false
        $start.CreateNoWindow=$true
        $start.RedirectStandardOutput=$true
        $start.RedirectStandardError=$true
        $start.EnvironmentVariables['QT_FORCE_STDERR_LOGGING']='1'
        $start.EnvironmentVariables['PATH']="$env:WINDIR\System32;$env:WINDIR"
        foreach ($name in 'QT_PLUGIN_PATH','QTDIR','QT_QPA_PLATFORM_PLUGIN_PATH') {
            $start.EnvironmentVariables.Remove($name)
        }
        $client=[Diagnostics.Process]::Start($start)
        $diagnostic=$client.StandardError.ReadToEndAsync()
        $connection=$listener.AcceptTcpClientAsync()
        $timer=[Diagnostics.Stopwatch]::StartNew()
        while (!$connection.IsCompleted) {
            if ($client.WaitForExit(50)) {throw "$Test client exited before connecting ($($client.ExitCode))"}
            if ($timer.ElapsedMilliseconds -gt 25000) {throw "$Test connection timed out"}
        }
        $tcp=$connection.GetAwaiter().GetResult()
        $tcp.ReceiveTimeout=25000
        $tcp.SendTimeout=25000
        $tls=[SslStream]::new($tcp.GetStream(),$false)
        $tls.AuthenticateAsServer($Certificate,$false,[SslProtocols]::Tls12,$false)
        if (!$tls.IsEncrypted -or $tls.SslProtocol -ne [SslProtocols]::Tls12) {throw 'Expected TLS 1.2'}

        if ($Test -in 'untrusted','wrong-name') {
            # Schannel validates on the client after the server handshake. No GET can follow.
            try {
                if ($tls.ReadByte() -ne -1) {throw "$Test client sent application data"}
            } catch [IO.IOException] {
                # A reset is allowed only when the client reports the exact verification failure.
            }
        } else {
            $reader=[IO.StreamReader]::new($tls,[Text.Encoding]::ASCII)
            if ($Test -eq 'tls') {
                if ($reader.ReadLine() -cne 'ping') {throw 'TLS payload mismatch'}
                $answer="pong`r`n"
            } else {
                if ($reader.ReadLine() -cne 'GET /check HTTP/1.1') {throw 'Expected HTTPS GET /check'}
                do {
                    $line=$reader.ReadLine()
                    if ($null -eq $line) {throw 'Truncated HTTP headers'}
                } while ($line.Length)
                $answer="HTTP/1.1 200 OK`r`nContent-Length: 11`r`nConnection: close`r`n`r`nschannel-ok"
            }
            $bytes=[Text.Encoding]::ASCII.GetBytes($answer)
            $tls.Write($bytes,0,$bytes.Length)
            $tls.Flush()
        }
        if (!$client.WaitForExit(25000)) {throw "$Test client timed out"}
        $summary=$client.StandardOutput.ReadToEnd().Trim()
        if ($client.ExitCode -ne 0 -or !$summary.StartsWith("$Test Qt 5.15.19 ")) {
            throw "$Test failed ($($client.ExitCode))"
        }
        [pscustomobject]@{Test=$Test;Exit=$client.ExitCode;Runtime=$summary}
    } catch {
        if ($diagnostic -and $client.WaitForExit(1000) -and $diagnostic.Result) {
            throw "$($_.Exception.Message) $($diagnostic.Result.Trim())"
        }
        throw
    } finally {
        $listener.Stop()
        if ($reader) {$reader.Dispose()}
        if ($tls) {$tls.Dispose()}
        if ($tcp) {$tcp.Close()}
        if ($client) {
            if (!$client.HasExited) {$client.Kill()}
            $client.Dispose()
        }
    }
}

if ($ExportFixture) {
    if (Test-Path -LiteralPath $ExportFixture) {throw 'Choose an unused fixture path'}
    New-LoopbackFixture | ConvertTo-Json | Set-Content -Encoding ASCII -LiteralPath $ExportFixture
    return
}
if ($Report -and (Test-Path -LiteralPath $Report)) {throw 'Choose an unused report path'}
$program=Get-Item -LiteralPath $Exe
if ($program.Name -cne 'tls_client.exe') {throw 'Use the reviewed tls_client.exe'}
$data=if ($Fixture) {Get-Content -LiteralPath $Fixture -Raw | ConvertFrom-Json} else {New-LoopbackFixture}
$rootDer=[Convert]::ToBase64String([Convert]::FromBase64String($data.Root))
# Only use a freshly generated private test fixture. This script never adds a
# certificate to a Windows store. SslStream needs a temporary user key on 1607.
$keyName=$container=$key=$null
$cert=[X509Certificate2]::new([Convert]::FromBase64String($data.Leaf),'loopback',[X509KeyStorageFlags]::DefaultKeySet)
try {
    $key=[RSACertificateExtensions]::GetRSAPrivateKey($cert)
    if ($key -isnot [RSACng]) {throw 'Expected the generated CNG server key'}
    $container=$key.Key
    $provider=$container.Provider
    if ($container.IsMachineKey -or $provider.Provider -ne 'Microsoft Software Key Storage Provider' -or
        $cert.Subject -ne 'CN=localhost' -or $cert.Issuer -notmatch '^CN=Qt loopback [0-9a-f-]{36}$') {
        throw 'Expected our local test server certificate'
    }
    $keyName=$container.KeyName
    if (!$keyName -or ![CngKey]::Exists($keyName,$provider)) {throw 'Expected a temporary CNG container'}
    $checks=foreach ($case in 'tls','https','untrusted','wrong-name') {
        Invoke-LoopbackCase $case $rootDer $cert $program
    }
} finally {
    $cert.Dispose()
    try {
        # Older .NET Framework can retain the CNG container. Limit explicit
        # cleanup to the handle returned by this import, never a lookup by name.
        if ($keyName -and [CngKey]::Exists($keyName,$provider)) {$container.Delete()}
    } finally {
        if ($container) {$container.Dispose()}
        if ($key) {$key.Dispose()}
    }
    if ($keyName -and [CngKey]::Exists($keyName,$provider)) {throw 'Temporary server key was not released'}
}
$result=[ordered]@{Program=$program.Name;SHA256=(Get-FileHash -LiteralPath $program.FullName).Hash
    Protocol='TLS 1.2';TemporaryKeyReleased=$true;Checks=$checks}
if ($Report) {$result | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $Report -Encoding UTF8}
$checks
