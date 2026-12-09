param(
    [string]$GodotPath,
    [switch]$Capture,
    [switch]$Gallery,
    [switch]$PrepareOnly
)
$ErrorActionPreference = 'Stop'
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
if (-not $GodotPath) {
    $running = Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^Godot.*\.exe$' } | Select-Object -First 1
    if ($running) { $GodotPath = $running.ExecutablePath }
}
if (-not $GodotPath) {
    $candidate = Join-Path $env:USERPROFILE 'Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
    if (Test-Path -LiteralPath $candidate) { $GodotPath = $candidate }
}
if (-not $GodotPath -or -not (Test-Path -LiteralPath $GodotPath)) { throw 'Pass -GodotPath with your Godot executable.' }
$trialId = 'ArcanaVisualTrial-' + [guid]::NewGuid().ToString('N')
$trialRoot = Join-Path ([System.IO.Path]::GetTempPath()) $trialId
New-Item -ItemType Directory -Path $trialRoot | Out-Null
$copyLog = Join-Path $trialRoot 'copy.log'
& robocopy $projectRoot $trialRoot /E /MT:8 /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /XD .git .godot .aws .codex .agents .specify specs docs exported /XF '*.TMP' /LOG:$copyLog | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Copy failed; inspect $copyLog" }
# Seed imported resources and UID mappings by reading the source cache. Only the
# disposable copy is subsequently imported; the source cache is never edited.
$sourceCache = Join-Path $projectRoot '.godot'
$seededCache = $false
if (Test-Path -LiteralPath $sourceCache) {
    $seededCache = $true
    & robocopy $sourceCache (Join-Path $trialRoot '.godot') /E /MT:8 /R:1 /W:1 /NFL /NDL /NJH /NJS /NP /XD (Join-Path $sourceCache 'editor') (Join-Path $sourceCache 'shader_cache') /LOG+:$copyLog | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Cache copy failed; inspect $copyLog" }
}
$configPath = Join-Path $trialRoot 'project.godot'
$config = [System.IO.File]::ReadAllText($configPath)
$config = $config.Replace('[application]', "[application]`nconfig/use_custom_user_dir=true`nconfig/custom_user_dir_name=`"$trialId`"")
$config = $config.Replace('window/size/mode=3', 'window/size/mode=0')
$config = $config.Replace('*uid://dhrnq3cxmbs3y', '*res://scripts/autoload/save_system.gd').Replace('*uid://but3duylrbgtw', '*res://scripts/autoload/game_manager.gd').Replace('*uid://ds2q0uclmolvu', '*res://addons/dialogic/Core/DialogicGameHandler.gd')
[System.IO.File]::WriteAllText($configPath, $config, [System.Text.UTF8Encoding]::new($false))
$info = [ordered]@{ project=$trialRoot; godot=$GodotPath; userDir=(Join-Path $env:APPDATA $trialId); customUserDir=$trialId }
$info | ConvertTo-Json | Set-Content (Join-Path $trialRoot 'trial-paths.json') -Encoding utf8
$info | ConvertTo-Json -Compress
if ($PrepareOnly) { return }
$importLog = Join-Path $trialRoot 'import.log'
if (-not $seededCache) {
$import = Start-Process -FilePath $GodotPath -ArgumentList @('--headless','--path',"`"$trialRoot`"",'--editor','--import','--log-file',"`"$importLog`"") -PassThru -Wait -WindowStyle Hidden
if ($import.ExitCode -ne 0) { throw "Import failed; inspect $importLog" }
}
$entryScene = if ($Gallery) { 'res://scenes/previews/floor_gallery.tscn' } else { 'res://scenes/previews/basement_visual_trial.tscn' }
$runArgs = @('--path',"`"$trialRoot`"",'--rendering-method','gl_compatibility','--resolution','1280x720','--log-file',"`"$(Join-Path $trialRoot 'rendered.log')`"",$entryScene)
if ($Capture) {
    $runArgs += @('--','--capture')
    $run = Start-Process -FilePath $GodotPath -ArgumentList $runArgs -PassThru -Wait
    if ($run.ExitCode -ne 0) { throw "Capture/check failed; inspect $(Join-Path $trialRoot 'rendered.log')" }
} else {
    # This is the interactive preview window requested by the user.
    Start-Process -FilePath $GodotPath -ArgumentList $runArgs | Out-Null
}
