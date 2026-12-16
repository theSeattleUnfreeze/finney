# Install finney:<version> and latest only after a green eval.
# Does not commit, tag, or push.
param(
  [Parameter(Mandatory = $true)][string]$Version
)
$ErrorActionPreference = 'Stop'
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "Version must be X.Y.Z, got $Version" }
$Ollama = 'D:\ollama\app\ollama.exe'
if (-not (Test-Path $Ollama)) { $Ollama = 'ollama' }
$env:OLLAMA_HOST = '127.0.0.1:11434'
$env:OLLAMA_MODELS = 'D:\ollama\models'
$env:COUNSEL_VERSION = $Version

& (Join-Path $PSScriptRoot 'eval.ps1')
if ($LASTEXITCODE -ne 0) { throw 'eval failed; not promoting' }

$Tag = "finney:$Version"
Write-Host "copy candidate -> $Tag"
& $Ollama cp 'finney:candidate' $Tag
if ($LASTEXITCODE -ne 0) { throw "ollama cp failed: $LASTEXITCODE" }
& $Ollama cp $Tag 'finney:latest'
if ($LASTEXITCODE -ne 0) { throw "ollama cp latest failed: $LASTEXITCODE" }

Write-Host "installed $Tag and finney:latest"
& (Join-Path $PSScriptRoot 'restart.ps1')
Write-Host "rollback: powershell -ExecutionPolicy Bypass -File scripts\rollback.ps1 -Version <previous>"
Write-Host "git tag (you run this): git tag counsel-v$Version"
