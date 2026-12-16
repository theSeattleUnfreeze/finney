# Unload Finney and restart the SimpleX bridge so a promoted Modelfile is what the DM calls.
# Leaves simplex-chat.exe running (loopback WebSocket on 127.0.0.1:5225).
$ErrorActionPreference = 'Stop'
$Ollama = 'D:\ollama\app\ollama.exe'
if (-not (Test-Path $Ollama)) { $Ollama = 'ollama' }
$env:OLLAMA_HOST = '127.0.0.1:11434'
$env:OLLAMA_MODELS = 'D:\ollama\models'

$eval = @(Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" | Where-Object {
  $_.CommandLine -and ($_.CommandLine -like '*scripts\eval.ps1*' -or $_.CommandLine -like '*scripts/eval.ps1*')
})
if ($eval.Count -gt 0) {
  throw 'eval.ps1 is running; not restarting (that would unload finney:candidate mid-gate)'
}

foreach ($model in @('finney:latest', 'finney:candidate')) {
  Write-Host "ollama stop $model"
  & $Ollama stop $model
  if ($LASTEXITCODE -ne 0) {
    Write-Host "ollama stop $model exited $LASTEXITCODE (model may already be unloaded)"
  }
}

function Get-FinneyBridges {
  @(Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" | Where-Object {
    $_.CommandLine -and $_.CommandLine -like '*simplex-bridge.mjs*'
  })
}

$bridges = @(Get-FinneyBridges)
$node = $null
if ($bridges.Count -gt 0 -and $bridges[0].CommandLine -match '^"([^"]+)"') {
  $node = $Matches[1]
} elseif ($bridges.Count -gt 0 -and $bridges[0].CommandLine -match '^(\S+)') {
  $node = $Matches[1]
}
foreach ($proc in $bridges) {
  Write-Host "stopping bridge pid $($proc.ProcessId)"
  Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
}

$deadline = (Get-Date).AddSeconds(15)
do {
  $left = @(Get-FinneyBridges)
  if ($left.Count -eq 0) { break }
  Start-Sleep -Milliseconds 300
} while ((Get-Date) -lt $deadline)
$left = @(Get-FinneyBridges)
if ($left.Count -gt 0) {
  throw "bridge still running: $($left.ProcessId -join ',')"
}

if (-not $node) { $node = 'C:\Users\amcmi\.local\bin\node.exe' }
if (-not (Test-Path $node)) { $node = 'node' }

$Root = Split-Path -Parent $PSScriptRoot
Write-Host "starting bridge via $node"
Start-Process -FilePath $node -ArgumentList @('bridge\simplex-bridge.mjs') -WorkingDirectory $Root -WindowStyle Minimized

Start-Sleep -Seconds 2
$started = @(Get-FinneyBridges)
if ($started.Count -lt 1) {
  throw 'bridge process did not stay up'
}
Write-Host "bridge restarted pid $($started.ProcessId -join ',')"
Write-Host 'simplex-chat.exe was left running'
