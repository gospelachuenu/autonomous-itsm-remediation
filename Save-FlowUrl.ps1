# Save-FlowUrl.ps1 - reads the flow URL from a one-line text file (path or web address given as -Source),
# stores it encrypted for the current Windows user only. UNTESTED.
param([Parameter(Mandatory)][string]$Source)
$ErrorActionPreference = 'Stop'
if ($Source -match '^https?://') { $u = (Invoke-WebRequest -Uri $Source -UseBasicParsing).Content } else { $u = Get-Content -Raw $Source }
$u = $u.Trim()
if ($u -notmatch '^https://[^ ]+$') { throw 'That does not look like a single https address.' }
$dir = Join-Path $env:LOCALAPPDATA 'ItsmRunbooks'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
ConvertTo-SecureString $u -AsPlainText -Force | Export-Clixml (Join-Path $dir 'flow.url.xml')
Write-Host "Saved (encrypted, this user only). Now delete the gist you took it from." -ForegroundColor Green
