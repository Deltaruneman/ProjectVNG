$ErrorActionPreference='Stop'
$sourceRoot=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$info=Get-Content (Join-Path $sourceRoot 'docs/validation/garden-b3-spawn-2026-12-10/trial-paths.json') -Raw | ConvertFrom-Json
$trialRoot=$info.project
if (-not $trialRoot.Contains('ArcanaVisualTrial-') -or $trialRoot -eq $sourceRoot) {throw 'Expected disposable project'}
$env:APPDATA=Join-Path $trialRoot 'route-motion-appdata'
$env:LOCALAPPDATA=Join-Path $trialRoot 'route-motion-localappdata'
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
$files=@('tests/route_guide_motion_check.gd','tests/basement_fixture_helpers.gd','levels/level_1/basement_compact/route_guide.gd')
foreach ($file in $files) {Copy-Item (Join-Path $sourceRoot $file) (Join-Path $trialRoot $file)}
$parity=foreach ($file in $files) {
    $original=(Get-FileHash (Join-Path $sourceRoot $file)).Hash
    $trial=(Get-FileHash (Join-Path $trialRoot $file)).Hash
    [pscustomobject]@{file=$file;source=$original;trial=$trial;match=$original -eq $trial}
}
$parity | ConvertTo-Json | Set-Content (Join-Path $PSScriptRoot 'source-hashes.json')
$runArgs=@('--path',$trialRoot,'--rendering-method','gl_compatibility','--resolution','1280x720','--log-file',(Join-Path $PSScriptRoot 'native.log'),'--script','res://tests/route_guide_motion_check.gd')
$p=Start-Process -FilePath $info.godot -ArgumentList $runArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot 'stdout.log') -RedirectStandardError (Join-Path $PSScriptRoot 'stderr.log')
$p.Id | Set-Content (Join-Path $PSScriptRoot 'pid.txt')
if (-not $p.WaitForExit(180000)) {$p.Kill();throw 'Godot watchdog expired'}
$p.ExitCode | Set-Content (Join-Path $PSScriptRoot 'exit.txt')
Get-Content (Join-Path $PSScriptRoot 'stdout.log') -Tail 18
Get-Content (Join-Path $PSScriptRoot 'stderr.log') -Tail 10
Write-Output ('OS exit: '+$p.ExitCode)
$shot=Join-Path (Join-Path $env:APPDATA $info.customUserDir) 'n187-route-motion-final.png'
if(Test-Path $shot) {Copy-Item $shot (Join-Path $PSScriptRoot 'final.png')}