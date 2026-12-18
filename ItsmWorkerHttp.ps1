# ItsmWorkerHttp.ps1 - polls the Power Automate flow over HTTPS and runs the matching runbook. Run on DC01 as Administrator.
# The flow reads/writes dbo.RemediationRequests; this script never connects to SQL. UNTESTED.
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$invoke  = 'C:\Program Files\ItsmRunbooks\Invoke-Runbook.ps1'
$urlFile = Join-Path $env:LOCALAPPDATA 'ItsmRunbooks\flow.url.xml'
if (-not (Test-Path $urlFile)) { Write-Host "No saved flow URL at $urlFile" -ForegroundColor Red; return }
$sec = Import-Clixml $urlFile
$url = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto([System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))

function Call-Flow([hashtable]$body) {
    Invoke-RestMethod -Uri $url -Method Post -ContentType 'application/json' -Body ($body | ConvertTo-Json -Compress) -TimeoutSec 60
}

Write-Host 'Waiting for requests (Ctrl+C to stop)...' -ForegroundColor Green
while ($true) {
    try {
        $r = Call-Flow @{ op = 'claim' }
        $row = $null
        if ($r -and $r.PSObject.Properties['Table1'] -and @($r.Table1).Count -gt 0) { $row = @($r.Table1)[0] }
        if ($row) {
            $id = [int]$row.RequestID; $action = [string]$row.ActionName; $user = [string]$row.TestAccountName
            Write-Host "Request ${id}: $action $user"
            $code = 2; $text = ''; $temp = ''
            try {
                if ($action -notin 'ResetPassword', 'ExtendAccount') { throw "Action '$action' is not available on this server." }
                if (-not $user) { throw 'This employee has no TestAccountName.' }
                $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $invoke, '-Runbook', $action, '-UserName', $user)
                if ($action -eq 'ResetPassword') { $a += '-ReturnPassword' }
                $out = (& powershell.exe $a | Out-String).Trim()
                $code = $LASTEXITCODE
                $o = $out | ConvertFrom-Json
                $text = [string]$o.message
                if ($o.PSObject.Properties['temporaryPassword']) { $temp = [string]$o.temporaryPassword }
            }
            catch { $code = 2; $text = "Worker error: $($_.Exception.Message)" }
            if ($text.Length -gt 1000) { $text = $text.Substring(0, 1000) }
            $status = if ($code -eq 0) { 'Succeeded' } else { 'Failed' }
            $sent = $false
            for ($i = 1; $i -le 3 -and -not $sent; $i++) {
                try { [void](Call-Flow @{ op = 'done'; id = $id; status = $status; exitCode = $code; text = $text; temp = $temp }); $sent = $true }
                catch { Write-Host "Could not report result (try $i): $($_.Exception.Message)" -ForegroundColor Yellow; Start-Sleep -Seconds 3 }
            }
            Write-Host "Request ${id}: $status (exit $code) $text"
            continue
        }
    }
    catch { Write-Host "Flow call failed, will retry: $($_.Exception.Message)" -ForegroundColor Yellow }
    Start-Sleep -Seconds 5
}
