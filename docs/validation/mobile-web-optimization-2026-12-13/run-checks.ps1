param([ValidateSet('Import','Native','ExportFixture','ExportProduction','ExportBaseline')][string]$Lane='Import')
$ErrorActionPreference='Stop'
$sourceRoot=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..'))
$info=Get-Content (Join-Path $PSScriptRoot 'trial-paths.json') -Raw | ConvertFrom-Json
$trial=$info.trial
if($trial -eq $sourceRoot -or -not $trial.Contains('ArcanaMobilePerf-20261213-')){throw 'Expected isolated project'}
$templates=Join-Path $env:APPDATA 'Godot/export_templates/4.7.2.stable/web_nothreads_release.zip'
$env:APPDATA=Join-Path $trial 'private-appdata'
$env:LOCALAPPDATA=Join-Path $trial 'private-localappdata'
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
foreach($file in @('ui/combat_warmup.gd','scripts/autoload/game_settings.gd','tests/web_performance_check.gd')){Copy-Item -LiteralPath (Join-Path $sourceRoot $file) -Destination (Join-Path $trial $file)}
$project=[IO.File]::ReadAllText((Join-Path $sourceRoot 'project.godot')).Replace('config/name="Tower of Arcana"', 'config/name="Tower of Arcana"'+"`n"+'config/use_custom_user_dir=true'+"`n"+'config/custom_user_dir_name="ArcanaWebPerf-20261205-MobileReview-20261213"')
$project=$project.Replace('*uid://dhrnq3cxmbs3y','*res://scripts/autoload/save_system.gd').Replace('*uid://but3duylrbgtw','*res://scripts/autoload/game_manager.gd').Replace('*uid://ds2q0uclmolvu','*res://addons/dialogic/Core/DialogicGameHandler.gd')
$preset=[IO.File]::ReadAllText((Join-Path $sourceRoot 'export_presets.cfg'))
if($Lane -eq 'ExportBaseline'){
  $preset=$preset.Replace('exported/*,output/*,art_work/*,scenes/dev_preview/*,','exported/*,')
  # Add only the two candidate excluded folders for a same-source pack comparison.
  foreach($folder in @('output','art_work')){
    & robocopy (Join-Path $sourceRoot $folder) (Join-Path $trial $folder) /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if($LASTEXITCODE -ge 8){throw 'baseline content copy failed'}
  }
}
if($Lane -eq 'ExportFixture'){
  $project=$project.Replace('run/main_scene="res://ui/main_menu.tscn"','run/main_scene="res://tests/web_performance_check.tscn"')
  $preset=$preset.Replace('tests/*,','')
  $preset=$preset.Replace('docs/*,','docs/*,tests/mentor_gameplay_check.gd,')
}
if($Lane -like 'Export*'){
  if(-not(Test-Path -LiteralPath $templates)){throw 'Missing existing Web release template'}
  $preset=$preset.Replace('custom_template/release=""',('custom_template/release="'+$templates.Replace('\','/')+'"'))
}
[IO.File]::WriteAllText((Join-Path $trial 'project.godot'),$project)
[IO.File]::WriteAllText((Join-Path $trial 'export_presets.cfg'),$preset)
$runArgs=@('--path',$trial,'--rendering-method','gl_compatibility','--audio-driver','Dummy','--log-file',(Join-Path $PSScriptRoot ($Lane+'-native.log')))
if($Lane -eq 'Import'){$runArgs=@('--headless','--editor','--import')+$runArgs}
elseif($Lane -eq 'Native'){$runArgs+=@('--resolution','1280x720','res://tests/web_performance_check.tscn')}
else{
  $build=Join-Path $trial $Lane
  New-Item -ItemType Directory -Force $build | Out-Null
  $runArgs=@('--headless','--export-release','Web',(Join-Path $build 'index.html'))+$runArgs
}
$p=Start-Process -FilePath $info.godot -ArgumentList $runArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot ($Lane+'-stdout.log')) -RedirectStandardError (Join-Path $PSScriptRoot ($Lane+'-stderr.log'))
$p.Id | Set-Content (Join-Path $PSScriptRoot ($Lane+'-pid.txt'))
Write-Output ($Lane+' PID '+$p.Id)

if($Lane -like 'Export*'){
  if($p.WaitForExit(60000)){
    $p.ExitCode | Set-Content (Join-Path $PSScriptRoot ($Lane+'-exit.txt'))
    Write-Output ('OS exit: '+$p.ExitCode)
  } else {Write-Output 'Export still running; PID and logs retained, no exit code claimed.'}
}