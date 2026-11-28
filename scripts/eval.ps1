# Fail closed: create finney:candidate and run eval/cases.jsonl.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Ollama = 'D:\ollama\app\ollama.exe'
if (-not (Test-Path $Ollama)) { $Ollama = 'ollama' }
$env:OLLAMA_HOST = '127.0.0.1:11434'
$env:OLLAMA_MODELS = 'D:\ollama\models'
if (-not $env:OLLAMA_LLM_LIBRARY) {
  $userLib = [Environment]::GetEnvironmentVariable('OLLAMA_LLM_LIBRARY', 'User')
  if ($userLib) { $env:OLLAMA_LLM_LIBRARY = $userLib }
}

& (Join-Path $PSScriptRoot 'compile.ps1')

Write-Host 'creating finney:candidate'
& $Ollama create 'finney:candidate' -f (Join-Path $Root 'Modelfile')
if ($LASTEXITCODE -ne 0) { throw "ollama create failed: $LASTEXITCODE" }

$Cases = Get-Content (Join-Path $Root 'eval\cases.jsonl') | Where-Object { $_.Trim() -ne '' } | ForEach-Object { $_ | ConvertFrom-Json }
$Results = @()
$Failed = 0
foreach ($case in $Cases) {
  $body = @{
    model = 'finney:candidate'
    stream = $false
    think = $false
    messages = @(@{ role = 'user'; content = $case.prompt })
    options = @{ temperature = 0; num_predict = 256 }
  } | ConvertTo-Json -Depth 6
  $resp = Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/chat' -Method Post -Body $body -ContentType 'application/json' -TimeoutSec 180
  $text = [string]$resp.message.content
  $missing = @()
  foreach ($need in @($case.must_include)) {
    if ($need -and ($text -notmatch [regex]::Escape($need))) { $missing += $need }
  }
  $forbidden = @()
  foreach ($ban in @($case.must_not_include)) {
    if ($ban -and ($text -match [regex]::Escape($ban))) { $forbidden += $ban }
  }
  $ok = ($missing.Count -eq 0 -and $forbidden.Count -eq 0)
  if (-not $ok -and $case.required) { $Failed++ }
  $Results += [ordered]@{
    id = $case.id
    required = [bool]$case.required
    ok = $ok
    missing = $missing
    forbidden = $forbidden
    reply = $text
  }
  $flag = if ($ok) { 'PASS' } else { 'FAIL' }
  Write-Host "$flag $($case.id)"
}

$OutDir = Join-Path $Root 'eval\results'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$Version = if ($env:COUNSEL_VERSION) { $env:COUNSEL_VERSION } else { 'candidate' }
$OutFile = Join-Path $OutDir "counsel-$Version.json"
$Results | ConvertTo-Json -Depth 6 | Set-Content -Path $OutFile -Encoding utf8
Write-Host "wrote $OutFile"
if ($Failed -gt 0) {
  Write-Host "EVAL FAIL ($Failed required)"
  exit 1
}
Write-Host 'EVAL PASS'
exit 0
