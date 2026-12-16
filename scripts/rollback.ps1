# Point finney:latest at an existing finney:<version> and restart the bridge.
# Does not delete model tags or git tags.
param(
  [Parameter(Mandatory = $true)][string]$Version
)
$ErrorActionPreference = 'Stop'
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "Version must be X.Y.Z, got $Version" }
$Ollama = 'D:\ollama\app\ollama.exe'
if (-not (Test-Path $Ollama)) { $Ollama = 'ollama' }
$env:OLLAMA_HOST = '127.0.0.1:11434'
$env:OLLAMA_MODELS = 'D:\ollama\models'

$Tag = "finney:$Version"
& $Ollama show $Tag | Out-Null
if ($LASTEXITCODE -ne 0) { throw "model $Tag is not installed; not repointing latest" }

Write-Host "copy $Tag -> finney:latest"
& $Ollama cp $Tag 'finney:latest'
if ($LASTEXITCODE -ne 0) { throw "ollama cp failed: $LASTEXITCODE" }

& (Join-Path $PSScriptRoot 'restart.ps1')
Write-Host "live model is $Tag"
Write-Host "git tree for this tag: git checkout counsel-v$Version"
