param([ValidateSet('Import','Baseline','Final')][string]$Lane='Baseline')
$ErrorActionPreference='Stop'
$sourceRoot=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$info=Get-Content (Join-Path $PSScriptRoot 'trial-paths.json') -Raw | ConvertFrom-Json
$trialRoot=$info.project
if (-not $trialRoot.Contains('ArcanaVisualTrial-') -or $trialRoot -eq $sourceRoot) {throw 'Expected disposable project'}
$env:APPDATA=Join-Path $trialRoot 'private-appdata'
$env:LOCALAPPDATA=Join-Path $trialRoot 'private-localappdata'
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
foreach ($file in @('tests/garden_b3_return_spawn_check.gd','tests/garden_b3_return_spawn_check.tscn','levels/level_1/basement_3.tscn')) { Copy-Item (Join-Path $sourceRoot $file) (Join-Path $trialRoot $file) }
$runArgs=@('--path',$trialRoot,'--rendering-method','gl_compatibility','--log-file',(Join-Path $PSScriptRoot ($Lane+'-native.log')))
if ($Lane -eq 'Import') {$runArgs+=@('--headless','--editor','--import')} else {$runArgs+=@('--resolution','1280x720','res://tests/garden_b3_return_spawn_check.tscn')}
$p=Start-Process -FilePath $info.godot -ArgumentList $runArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -RedirectStandardError (Join-Path $PSScriptRoot ($Lane+'-stderr.log'))
$p.Id | Set-Content (Join-Path $PSScriptRoot ($Lane+'-pid.txt'))
if (-not $p.WaitForExit(200000)) {$p.Kill();throw 'Godot watchdog expired'}
$p.ExitCode | Set-Content (Join-Path $PSScriptRoot ($Lane+'-exit.txt'))
Get-Content (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -Tail 14
Get-Content (Join-Path $PSScriptRoot ($Lane+'-stderr.log')) -Tail 12
Write-Output ('OS exit: '+$p.ExitCode)

Get-ChildItem -LiteralPath (Join-Path $env:APPDATA $info.customUserDir) -Filter 'garden-b3-arrival.png' -ErrorAction SilentlyContinue | Copy-Item -Destination (Join-Path $PSScriptRoot ($Lane+'-arrival.png'))
