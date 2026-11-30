param([Parameter(Mandatory)][string]$GodotPath)
$ErrorActionPreference = 'Stop'
$game = Join-Path $PSScriptRoot 'game'
$runtime = Join-Path $PSScriptRoot '.runtime'
$docs = Join-Path $PSScriptRoot 'docs'
New-Item -ItemType Directory -Force -Path $runtime,$docs | Out-Null
if ((& $GodotPath --version) -notmatch '^4\.7\.2\.stable\.official') { throw 'Use Godot 4.7.2 with the bundled browser runtime.' }
$importLog = Join-Path $runtime 'import.log'
& $GodotPath --headless --path $game --log-file $importLog --import
if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $importLog -Pattern '^SCRIPT ERROR|^ERROR: Failed to load script' -Quiet)) { throw 'Asset or script import failed.' }
$packLog = Join-Path $runtime 'pack.log'
& $GodotPath --headless --path $game --log-file $packLog --export-pack Web (Join-Path $docs 'index.pck')
if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $packLog -Pattern '^SCRIPT ERROR|^ERROR: Failed to load script' -Quiet)) { throw 'Web export failed.' }
