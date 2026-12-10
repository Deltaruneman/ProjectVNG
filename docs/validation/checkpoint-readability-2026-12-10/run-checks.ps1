param([ValidateSet('Import','Garden','Castle')][string]$Lane='Garden')
$ErrorActionPreference='Stop'
$sourceRoot=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$info=Get-Content (Join-Path $PSScriptRoot 'trial-paths.json') -Raw | ConvertFrom-Json
$trialRoot=$info.project
if (-not $trialRoot.Contains('ArcanaVisualTrial-') -or $trialRoot -eq $sourceRoot) {throw 'Expected disposable project'}
$env:APPDATA=Join-Path $trialRoot 'private-appdata'
$env:LOCALAPPDATA=Join-Path $trialRoot 'private-localappdata'
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
foreach ($file in @('tests/checkpoint_readability_check.gd','tests/checkpoint_readability_check.tscn','levels/objects/checkpoint/checkpoint.gd','levels/objects/checkpoint/checkpoint_readability.gd','levels/objects/checkpoint/checkpoint_pillar.gdshader')) { Copy-Item (Join-Path $sourceRoot $file) (Join-Path $trialRoot $file) }
$runArgs=@('--path',$trialRoot,'--rendering-method','gl_compatibility','--log-file',(Join-Path $PSScriptRoot ($Lane+'-native.log')))
if ($Lane -eq 'Import') {$runArgs+=@('--headless','--editor','--import')} else {$runArgs+=@('--resolution','1280x720','res://tests/checkpoint_readability_check.tscn')}
if ($Lane -eq 'Castle') {$runArgs+=@('--','--castle-only')}
$p=Start-Process -FilePath $info.godot -ArgumentList $runArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -RedirectStandardError (Join-Path $PSScriptRoot ($Lane+'-stderr.log'))
$p.Id | Set-Content (Join-Path $PSScriptRoot ($Lane+'-pid.txt'))
if (-not $p.WaitForExit(230000)) {$p.Kill();throw 'Godot watchdog expired'}
$p.ExitCode | Set-Content (Join-Path $PSScriptRoot ($Lane+'-exit.txt'))
Get-Content (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -Tail 14
Get-Content (Join-Path $PSScriptRoot ($Lane+'-stderr.log')) -Tail 12
Write-Output ('OS exit: '+$p.ExitCode)
$captures=if($Lane -eq 'Castle'){@('checkpoint-castle-f2.png')}else{@('checkpoint-faded-active.png','checkpoint-restored.png')}
foreach($capture in $captures){
 $capturePath=Join-Path (Join-Path $env:APPDATA $info.customUserDir) $capture
 if(Test-Path -LiteralPath $capturePath){Copy-Item -LiteralPath $capturePath -Destination (Join-Path $PSScriptRoot ($Lane+'-'+$capture))}
}