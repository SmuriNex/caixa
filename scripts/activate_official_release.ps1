[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('stable', 'dev')][string]$Channel,
    [Parameter(Mandatory)][string]$Version,
    [switch]$ConfirmStable,
    [string]$EnvFile = '.env.dev'
)

$ErrorActionPreference = 'Stop'
if ($Channel -eq 'stable' -and -not $ConfirmStable) { throw 'Rollback/ativação stable exige -ConfirmStable.' }
$root = Split-Path -Parent $PSScriptRoot
$environment = @{}
Get-Content (Join-Path $root $EnvFile) | ForEach-Object { $line = $_.Trim(); if ($line -and -not $line.StartsWith('#') -and $line.Contains('=')) { $key, $value = $line.Split('=', 2); $environment[$key.Trim()] = $value.Trim() } }
$url = $environment['SUPABASE_DEV_URL'].TrimEnd('/'); $secret = $environment['SUPABASE_DEV_SECRET_KEY']
if (-not $url -or -not $secret) { throw 'Configuração administrativa ausente.' }
$serviceHeaders = @{ apikey = $secret; 'User-Agent' = 'nil-lav-release-admin/1.0' }
$headers = $serviceHeaders + @{ Prefer = 'return=representation' }
$encodedVersion = [Uri]::EscapeDataString($Version)
$target = Invoke-RestMethod -Uri "$url/rest/v1/app_releases?select=*&platform=eq.windows&channel=eq.$Channel&version=eq.$encodedVersion" -Headers $headers -Method Get
if (@($target).Count -ne 1) { throw 'Release alvo não encontrado ou ambíguo.' }
$download = Join-Path ([IO.Path]::GetTempPath()) 'nil-lav-rollback-verification.tmp'
try {
    Invoke-WebRequest -Uri "$url/storage/v1/object/authenticated/app-updates/$($target[0].artifact_path)" -Headers $headers -OutFile $download
    if ((Get-FileHash -LiteralPath $download -Algorithm SHA256).Hash.ToLowerInvariant() -ne $target[0].sha256) { throw 'Hash do release alvo inválido; ativação cancelada.' }
} finally { if (Test-Path -LiteralPath $download) { Remove-Item -LiteralPath $download -Force } }
$minimalHeaders = $serviceHeaders + @{ Prefer = 'return=minimal' }
$falseBytes = [Text.Encoding]::UTF8.GetBytes('{"is_active":false}')
$trueBytes = [Text.Encoding]::UTF8.GetBytes('{"is_active":true}')
Invoke-WebRequest -Uri "$url/rest/v1/app_releases?platform=eq.windows&channel=eq.$Channel&is_active=eq.true" -Headers $minimalHeaders -Method Patch -ContentType 'application/json; charset=utf-8' -Body $falseBytes -UseBasicParsing | Out-Null
$activatedResponse = Invoke-WebRequest -Uri "$url/rest/v1/app_releases?id=eq.$($target[0].id)" -Headers $headers -Method Patch -ContentType 'application/json; charset=utf-8' -Body $trueBytes -UseBasicParsing
$activated = $activatedResponse.Content | ConvertFrom-Json
if (@($activated).Count -ne 1) { throw 'Ativação não confirmada.' }
Write-Output (ConvertTo-Json @{ activated = $true; channel = $Channel; version = $Version } -Compress)
