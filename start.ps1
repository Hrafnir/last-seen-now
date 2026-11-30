param([switch]$Offline)
$ErrorActionPreference = 'Stop'
$gamePort = if ($env:LAST_SEEN_PORT) { $env:LAST_SEEN_PORT } elseif ($Offline) { '8875' } else { '8874' }
$env:LAST_SEEN_PORT = $gamePort
$gameUrl = 'http://127.0.0.1:' + $gamePort + '/'
function Get-GameService {
    try {
        $reply = Invoke-RestMethod -Uri ($gameUrl + 'health') -TimeoutSec 1
        if ($reply.service -eq 'last-seen-now') { return $reply }
    } catch { return $null }
}
if (Get-GameService) { Start-Process $gameUrl; exit 0 }
$nodePath = Get-Command 'node.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
if (-not $nodePath) {
    $bundle = Get-AppxPackage -Name '*CodexPrimaryRuntime*' | Sort-Object Version -Descending | Select-Object -First 1
    if ($bundle) { $nodePath = Join-Path $bundle.InstallLocation 'dependencies/node/bin/node.exe' }
}
if (-not $nodePath -or -not (Test-Path -LiteralPath $nodePath)) { throw 'Spillet trenger Node.js 22 eller nyere.' }
$serviceEntry = Join-Path $PSScriptRoot 'server/serve.mjs'
$nodeArgs = '"' + $serviceEntry + '"'
if ($Offline) { $nodeArgs += ' --offline' }
$process = Start-Process -FilePath $nodePath -ArgumentList $nodeArgs -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -PassThru
for ($i = 0; $i -lt 32; $i++) {
    if (Get-GameService) { Start-Process $gameUrl; exit 0 }
    if ($process.HasExited) { break }
    Start-Sleep -Milliseconds 200
}
throw "Last Seen: Now kunne ikke starte på port $gamePort."
