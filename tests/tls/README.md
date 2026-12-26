# Offline Schannel test

[Русский](README.ru.md)

Use a new output directory and an explicit Schannel-enabled Qt 5.15.19 Open Source kit. Set `-Arch`, `-Graphics` and `-Linkage` to match the kit.

```powershell
powershell -NoProfile -File tests/tls/Test-Tls.ps1 -Kit ../c++_win_qt_req/sdk/qt-5.15.19-r1/x64-software-static -Arch x64 -Graphics Software -Linkage Static -Output .local/tls64
```

CTest checks the backend. The script then stages the client in `app/` and runs four isolated processes with a restricted PATH. The server listens on a random IPv4 loopback port. The Qt client requires peer verification and TLS 1.2. A socket exchanges ping and pong. An HTTPS GET must return the exact expected response. Two more HTTPS requests must fail with the expected certificate errors for missing trust and a wrong name, before sending any HTTP data. See `tls.json` for the runtime results and executable hash. PE analysis and testing other protocols or public sites are separate.

Windows PowerShell 5.1 with .NET Framework 4.7.2+ or PowerShell 7 generates an in-memory test CA and a one-hour localhost certificate. The client trusts the public CA only for the relevant connections. The server uses a temporary private-key container and checks its removal on disposal. No certificate is installed. There is no Python dependency.

## Separate runtime check

For an approved older Windows test machine without `CertificateRequest`, generate a disposable fixture on the build host. It contains the public root and the short-lived **private test leaf key**. Keep it out of Git and releases. Copy only the test script, fixture and staged app to an isolated directory on the authorized machine. Check the clocks and delete the fixture copies after testing.

```powershell
# Build host
powershell -NoProfile -File tests/tls/Invoke-Loopback.ps1 -ExportFixture .local/tls64/fixture.json
# Test directory on the authorized machine
powershell -NoProfile -File Invoke-Loopback.ps1 -Exe app/tls_client.exe -Fixture fixture.json -Report runtime.json
```

On a machine with build tools, `Test-Tls.ps1` also accepts `-Fixture fixture.json` and forwards it to the runtime check. If the test machine can generate its own fixture, omit both the export and `-Fixture`.
