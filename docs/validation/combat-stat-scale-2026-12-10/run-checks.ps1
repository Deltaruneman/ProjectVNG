param([ValidateSet('Setup','Scale','Headless','Tree','Health','Import')][string]$Lane='Setup')
$ErrorActionPreference='Stop'
$sourceRoot=[System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
if ($Lane -eq 'Setup') {
    $trialRoot=Join-Path ([System.IO.Path]::GetTempPath()) ('ArcanaVisualTrial-SkillTree-'+[guid]::NewGuid().ToString('N'))
    $info=@{trial=$trialRoot;godot='C:\Users\BaoHo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe';userDir=(Join-Path $trialRoot 'private-appdata/ArcanaVisualTrial-SkillTree-ArcanaTheUnknow-N169-check')}
    $info | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $PSScriptRoot 'trial-paths.json')
    & robocopy $sourceRoot $trialRoot /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /XD .git docs output exported art_work .agents .specify specs .vscode | Out-File (Join-Path $PSScriptRoot 'copy.log')
    if ($LASTEXITCODE -ge 8) {throw 'Trial copy failed'}
} else {
    $info=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'trial-paths.json') -Raw | ConvertFrom-Json
    $trialRoot=$info.trial
}
if ($trialRoot -eq $sourceRoot -or -not $trialRoot.Contains('ArcanaVisualTrial-SkillTree-')) {throw 'Expected private trial'}
$env:APPDATA=Join-Path $trialRoot 'private-appdata'
$env:LOCALAPPDATA=Join-Path $trialRoot 'private-localappdata'
$env:TEMP=Join-Path $trialRoot 'private-temp'
$env:TMP=$env:TEMP
New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA,$env:TEMP -Force | Out-Null
foreach ($folder in @('scripts','ui','dialog','scenes','tests')) {
    & robocopy (Join-Path $sourceRoot $folder) (Join-Path $trialRoot $folder) /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) {throw ('Overlay failed: '+$folder)}
}
$project=Get-Content -LiteralPath (Join-Path $sourceRoot 'project.godot') -Raw
$project=$project.Replace('config/name="Tower of Arcana"', 'config/name="Tower of Arcana"'+"`n"+'config/use_custom_user_dir=true'+"`n"+'config/custom_user_dir_name="ArcanaVisualTrial-SkillTree-ArcanaTheUnknow-N169-check"')
$project=$project.Replace('*uid://dhrnq3cxmbs3y','*res://scripts/autoload/save_system.gd').Replace('*uid://but3duylrbgtw','*res://scripts/autoload/game_manager.gd').Replace('*uid://ds2q0uclmolvu','*res://addons/dialogic/Core/DialogicGameHandler.gd')
[System.IO.File]::WriteAllText((Join-Path $trialRoot 'project.godot'),$project)
if ($Lane -in @('Setup','Import')) {
    $runArgs=@('--headless','--editor','--path',$trialRoot,'--rendering-method','gl_compatibility','--import','--log-file',(Join-Path $PSScriptRoot 'import.log'))
} else {
    $scene=switch($Lane){'Scale'{'combat_stat_scale_check'} 'Headless'{'combat_stat_scale_check'} 'Tree'{'skill_tree_simplified_check'} 'Health'{'max_health_upgrade_check'}}
    $runArgs=@('--path',$trialRoot,'--rendering-method','gl_compatibility','--resolution','1280x720','--log-file',(Join-Path $PSScriptRoot ($Lane+'-native.log')),('res://tests/'+$scene+'.tscn'))
}
if ($Lane -eq 'Headless') {$runArgs=@('--headless')+$runArgs}
$p=Start-Process -FilePath $info.godot -ArgumentList $runArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -RedirectStandardError (Join-Path $PSScriptRoot ($Lane+'-stderr.log'))
$p.Id | Set-Content -LiteralPath (Join-Path $PSScriptRoot ($Lane+'-pid.txt'))
if (-not $p.WaitForExit(180000)) {$p.Kill();throw 'Godot watchdog expired'}
$p.ExitCode | Set-Content -LiteralPath (Join-Path $PSScriptRoot ($Lane+'-exit.txt'))
Get-Content -LiteralPath (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -Tail 5
Write-Output ('OS exit: '+$p.ExitCode)

New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot "screenshots") | Out-Null
Get-ChildItem -LiteralPath $info.userDir -Filter "scale-*.png" | Copy-Item -Destination (Join-Path $PSScriptRoot "screenshots")
