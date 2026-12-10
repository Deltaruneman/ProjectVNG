param([ValidateSet('Baseline','Optimized','Regression','All')][string]$Lane = 'All')
$ErrorActionPreference = 'Stop'
$sourceRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$info = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'trial-paths.json') -Raw | ConvertFrom-Json
$trialRoot = [System.IO.Path]::GetFullPath($info.trial)
if ($trialRoot -eq $sourceRoot -or -not $trialRoot.Contains('ArcanaVisualTrial-')) { throw 'Expected disposable trial path.' }
$env:APPDATA = Join-Path $trialRoot 'private-appdata'
$env:LOCALAPPDATA = Join-Path $trialRoot 'private-localappdata'
$env:TEMP = Join-Path $trialRoot 'private-temp'
$env:TMP = $env:TEMP
New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA,$env:TEMP -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $sourceRoot 'tests/fog_performance_check.gd') -Destination (Join-Path $trialRoot 'tests/fog_performance_check.gd')
function Run-FogLane([string]$Name, [string]$Script, [string[]]$ExtraArgs = @()) {
    $runArgs = @('--path',$trialRoot,'--rendering-method','gl_compatibility','--resolution','1280x720','--log-file',(Join-Path $PSScriptRoot "$Name-native.log"),'--script',$Script)
    if ($ExtraArgs.Count) { $runArgs += @('--') + $ExtraArgs }
    $process = Start-Process -FilePath $info.godot -ArgumentList $runArgs -WindowStyle Hidden -PassThru -Wait -RedirectStandardOutput (Join-Path $PSScriptRoot "$Name-stdout.log") -RedirectStandardError (Join-Path $PSScriptRoot "$Name-stderr.log")
    $process.ExitCode | Set-Content -LiteralPath (Join-Path $PSScriptRoot "$Name-exit.txt")
    Get-Content -LiteralPath (Join-Path $PSScriptRoot "$Name-stdout.log") -Tail 4
    if ($process.ExitCode -ne 0) { throw "$Name failed; inspect retained logs." }
    if ($Name -ne 'room-regression') {
        Copy-Item -LiteralPath (Join-Path $info.userDir 'fog-performance-results.json') -Destination (Join-Path $PSScriptRoot "$Name-results.json")
    }
}
if ($Lane -in @('Baseline','All')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'exploration-fog-before.gd.txt') -Destination (Join-Path $trialRoot 'levels/level_1/exploration_fog.gd')
    Run-FogLane 'baseline-final' 'res://tests/fog_performance_check.gd' @('--baseline')
}
if ($Lane -in @('Optimized','Regression','All')) {
    Copy-Item -LiteralPath (Join-Path $sourceRoot 'levels/level_1/exploration_fog.gd') -Destination (Join-Path $trialRoot 'levels/level_1/exploration_fog.gd')
}
if ($Lane -in @('Optimized','All')) { Run-FogLane 'optimized-final' 'res://tests/fog_performance_check.gd' }
if ($Lane -in @('Regression','All')) { Run-FogLane 'room-regression' 'res://tests/room_visibility_check.gd' }
