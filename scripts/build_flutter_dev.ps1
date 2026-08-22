$ErrorActionPreference = 'Stop'

$environment = @{}
Get-Content (Join-Path $PSScriptRoot '..\.env.dev') | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith('#') -and $line.Contains('=')) {
        $key, $value = $line.Split('=', 2)
        $environment[$key.Trim()] = $value.Trim()
    }
}

foreach ($key in 'SUPABASE_DEV_URL', 'SUPABASE_DEV_PUBLISHABLE_KEY') {
    if (-not $environment[$key]) { throw "Variável local ausente: $key" }
}

$flutter = 'D:\tools\flutter\bin\flutter.bat'
if (-not (Test-Path -LiteralPath $flutter)) { throw 'Flutter não encontrado em D:\tools\flutter.' }

Push-Location (Join-Path $PSScriptRoot '..\client_flutter')
try {
    & $flutter build windows --release "--dart-define=SUPABASE_URL=$($environment['SUPABASE_DEV_URL'])" "--dart-define=SUPABASE_PUBLISHABLE_KEY=$($environment['SUPABASE_DEV_PUBLISHABLE_KEY'])"
} finally {
    Pop-Location
}

Write-Output 'Build Windows DEV concluída. A chave secreta não é lida por este script.'
