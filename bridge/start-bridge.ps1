# Start local simplex-chat WebSocket server (127.0.0.1:5225) and the Finney bridge.
param(
  [switch]$Pair,
  [string]$SimplexExe = 'D:\ollama\simplex\simplex-chat.exe',
  [string]$DbPrefix = 'D:\ollama\simplex-db\finney',
  [int]$Port = 5225
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $SimplexExe)) {
  throw "simplex-chat not found at $SimplexExe. Download the Windows release binary from https://github.com/simplex-chat/simplex-chat/releases"
}

$DbDir = Split-Path -Parent $DbPrefix
New-Item -ItemType Directory -Force -Path $DbDir | Out-Null

$listening = Get-NetTCPConnection -LocalAddress '127.0.0.1' -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if (-not $listening) {
  Write-Host "starting simplex-chat on 127.0.0.1:$Port (db=$DbPrefix)"
  Start-Process -FilePath $SimplexExe -ArgumentList @('-d', $DbPrefix, '-p', "$Port") -WindowStyle Minimized
  Start-Sleep -Seconds 2
}

$bridgeScript = Join-Path $PSScriptRoot 'simplex-bridge.mjs'
$nodeArgs = @($bridgeScript)
if ($Pair) { $nodeArgs += '--pair' }
& node @nodeArgs
