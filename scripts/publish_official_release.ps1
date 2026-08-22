[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+([+-][0-9A-Za-z.-]+)?$')][string]$Version,
    [ValidateSet('stable', 'dev')][string]$Channel = 'stable',
    [ValidateRange(1, 2147483647)][int]$BuildNumber = 1,
    [switch]$Mandatory,
    [string]$MinSupportedVersion,
    [string]$ReleaseNotes = '',
    [switch]$ConfirmStable,
    [string]$EnvFile = '.env.dev'
)

$ErrorActionPreference = 'Stop'
if ($Channel -eq 'stable' -and -not $ConfirmStable) {
    throw 'Publicação stable exige -ConfirmStable. Alterações locais nunca publicam automaticamente.'
}

$root = Split-Path -Parent $PSScriptRoot
$environment = @{}
Get-Content (Join-Path $root $EnvFile) | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith('#') -and $line.Contains('=')) {
        $key, $value = $line.Split('=', 2)
        $environment[$key.Trim()] = $value.Trim()
    }
}
foreach ($key in 'SUPABASE_DEV_URL', 'SUPABASE_DEV_PUBLISHABLE_KEY', 'SUPABASE_DEV_SECRET_KEY') {
    if (-not $environment[$key]) { throw "Variável administrativa ausente: $key" }
}

$url = $environment['SUPABASE_DEV_URL'].TrimEnd('/')
$publicKey = $environment['SUPABASE_DEV_PUBLISHABLE_KEY']
$secretKey = $environment['SUPABASE_DEV_SECRET_KEY']
# As chaves novas sb_secret_* não são JWTs. Elas devem ser enviadas
# exclusivamente no cabeçalho apikey; usá-las como Bearer é rejeitado pelo gateway.
$serviceHeaders = @{ apikey = $secretKey; 'User-Agent' = 'nil-lav-release-admin/1.0' }
function Invoke-AdminJson {
    param([Parameter(Mandatory)][string]$Uri, [Parameter(Mandatory)][string]$Method, [Parameter(Mandatory)][string]$Json, [Parameter(Mandatory)][string]$Prefer)
    $headers = $serviceHeaders + @{ Prefer = $Prefer }
    $bytes = [Text.Encoding]::UTF8.GetBytes($Json)
    $response = Invoke-WebRequest -Uri $Uri -Headers $headers -Method $Method -ContentType 'application/json; charset=utf-8' -Body $bytes -UseBasicParsing
    if ([string]::IsNullOrWhiteSpace($response.Content)) { return $null }
    return $response.Content | ConvertFrom-Json
}
$flutter = 'D:\tools\flutter\bin\flutter.bat'
$iscc = 'C:\Users\ruben\AppData\Local\Programs\Inno Setup 6\ISCC.exe'
if (-not (Test-Path -LiteralPath $flutter)) { throw 'Flutter não encontrado no computador de publicação.' }
if (-not (Test-Path -LiteralPath $iscc)) { throw 'Inno Setup não encontrado no computador de publicação.' }

# Falha cedo se a migration 0002 ainda não estiver aplicada.
Invoke-RestMethod -Uri "$url/rest/v1/app_releases?select=id&limit=1" -Headers $serviceHeaders -Method Get | Out-Null
Invoke-RestMethod -Uri "$url/storage/v1/bucket/app-updates" -Headers $serviceHeaders -Method Get | Out-Null

Push-Location (Join-Path $root 'client_flutter')
try {
    & $flutter analyze --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'flutter analyze falhou.' }
    & $flutter test --no-pub
    if ($LASTEXITCODE -ne 0) { throw 'flutter test falhou.' }
    & $flutter build windows --release --no-pub "--build-name=$($Version.Split('-')[0].Split('+')[0])" "--build-number=$BuildNumber" "--dart-define=APP_VERSION=$Version" "--dart-define=UPDATE_CHANNEL=$Channel" "--dart-define=SUPABASE_URL=$url" "--dart-define=SUPABASE_PUBLISHABLE_KEY=$publicKey"
    if ($LASTEXITCODE -ne 0) { throw 'Build Windows Release falhou.' }
} finally {
    Pop-Location
}

$safeVersion = $Version -replace '[^0-9A-Za-z._-]', '_'
$artifactDirectory = Join-Path $root "artifacts\releases\$Channel\$safeVersion"
if (Test-Path -LiteralPath $artifactDirectory) {
    Get-ChildItem -LiteralPath $artifactDirectory -Force | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
} else {
    New-Item -ItemType Directory -Path $artifactDirectory | Out-Null
}
$core = $Version.Split('-')[0].Split('+')[0]
$versionInfo = "$core.$BuildNumber"
$outputBase = "NIL-LAV-Setup-$safeVersion"
& $iscc "/DMyAppVersion=$Version" "/DMyVersionInfo=$versionInfo" "/DOutputDirectory=$artifactDirectory" "/DOutputBase=$outputBase" (Join-Path $root 'installer\windows\NIL_LAV.iss')
if ($LASTEXITCODE -ne 0) { throw 'Compilação do instalador falhou.' }

$installer = Join-Path $artifactDirectory "$outputBase.exe"
$sha256 = (Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash.ToLowerInvariant()
$artifactPath = "windows/$Channel/$Version/$outputBase.exe"
$uploadUri = "$url/storage/v1/object/app-updates/$artifactPath"
try {
    Invoke-WebRequest -Uri $uploadUri -Headers ($serviceHeaders + @{ 'x-upsert' = 'false' }) -Method Post -ContentType 'application/octet-stream' -InFile $installer | Out-Null
} catch {
    if ($_.Exception.Response.StatusCode.value__ -eq 400 -or $_.Exception.Response.StatusCode.value__ -eq 409) {
        throw "O artefato $artifactPath já existe. Versões publicadas são imutáveis; use outra versão ou o script de ativação."
    }
    throw
}

$verificationFile = Join-Path $artifactDirectory 'download-verification.tmp'
try {
    Invoke-WebRequest -Uri "$url/storage/v1/object/authenticated/app-updates/$artifactPath" -Headers $serviceHeaders -OutFile $verificationFile
    $remoteHash = (Get-FileHash -LiteralPath $verificationFile -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($remoteHash -ne $sha256) { throw 'O SHA-256 do arquivo no Storage não corresponde ao instalador local.' }
} finally {
    if (Test-Path -LiteralPath $verificationFile) { Remove-Item -LiteralPath $verificationFile -Force }
}

$release = @{
    platform = 'windows'; channel = $Channel; version = $Version; build_number = $BuildNumber
    artifact_path = $artifactPath; sha256 = $sha256; mandatory = [bool]$Mandatory
    release_notes = $(if ($ReleaseNotes) { $ReleaseNotes } else { $null })
    min_supported_version = $(if ($MinSupportedVersion) { $MinSupportedVersion } else { $null })
    is_active = $false
}
$conflict = 'platform,channel,version,build_number'
$saved = Invoke-AdminJson -Uri "$url/rest/v1/app_releases?on_conflict=$conflict" -Method Post -Json ($release | ConvertTo-Json -Compress) -Prefer 'resolution=merge-duplicates,return=representation'
if (@($saved).Count -ne 1) { throw 'Metadados do release não foram confirmados.' }

# A ativação acontece por último, somente após upload e hash validados.
Invoke-AdminJson -Uri "$url/rest/v1/app_releases?platform=eq.windows&channel=eq.$Channel&is_active=eq.true" -Method Patch -Json '{"is_active":false}' -Prefer 'return=minimal' | Out-Null
$activated = Invoke-AdminJson -Uri "$url/rest/v1/app_releases?id=eq.$($saved[0].id)" -Method Patch -Json '{"is_active":true}' -Prefer 'return=representation'
if (@($activated).Count -ne 1 -or -not $activated[0].is_active) { throw 'Release enviado, mas a ativação final falhou.' }

if ($Channel -eq 'stable') {
    $delivery = Join-Path $root 'instalar aqui'
    if (-not (Test-Path -LiteralPath $delivery)) { New-Item -ItemType Directory -Path $delivery | Out-Null }
    Get-ChildItem -LiteralPath $delivery -Force | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
    Copy-Item -LiteralPath $installer -Destination (Join-Path $delivery 'Instalar NIL LAV.exe')
    Copy-Item -LiteralPath (Join-Path $root 'installer\windows\LEIA-ME.txt') -Destination (Join-Path $delivery 'LEIA-ME.txt')
}

Write-Output (ConvertTo-Json @{ published = $true; version = $Version; channel = $Channel; build_number = $BuildNumber; sha256 = $sha256; artifact_path = $artifactPath } -Compress)
