param(
    [Parameter(Mandatory)][string]$Trial,
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Name,
    [ValidateSet('short','loops','long')][string]$Route = 'short',
    [switch]$FullHD,
    [ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$WarmFrom
)
$ErrorActionPreference = 'Stop'
$Trial = (Resolve-Path -LiteralPath $Trial).Path
$exe = Join-Path $Trial 'win/p0.exe'
$log = Join-Path $Trial "$Name.log"
$csv = Join-Path $Trial "$Name.csv"
if ((Test-Path $log) -or (Test-Path $csv)) { throw "Choose a fresh run name" }
if (-not (Select-String -LiteralPath (Join-Path $Trial 'game/project.godot') -SimpleMatch 'config/custom_user_dir_name="ArcanaP0-41a1730e"')) { throw "Expected a private project" }
$env:APPDATA = Join-Path $Trial "$Name-data"
$env:LOCALAPPDATA = Join-Path $Trial "$Name-local"
New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA -Force | Out-Null
if ($WarmFrom) {
    $cache = Join-Path $Trial "$WarmFrom-data/ArcanaP0-41a1730e/shader_cache"
    $user = Join-Path $env:APPDATA 'ArcanaP0-41a1730e'
    New-Item -ItemType Directory -Path $user -Force | Out-Null
    Copy-Item -LiteralPath $cache -Destination $user -Recurse
}
$arguments = @('--rendering-method','gl_compatibility','--rendering-driver','opengl3_angle','--windowed','--log-file',('"' + $log + '"'),'--',$Route)
if ($FullHD) { $arguments += '1080' }
$limit = @{short=240; loops=1200; long=3600}[$Route]
$rows = [System.Collections.Generic.List[string]]::new()
$rows.Add('unix_ms,private_bytes,working_set_bytes,cpu_ms')
$watch = [Diagnostics.Stopwatch]::StartNew()
$process = Start-Process -FilePath $exe -WorkingDirectory (Split-Path $exe) -ArgumentList $arguments -WindowStyle Hidden -PassThru
try {
    while (-not $process.HasExited) {
        $process.Refresh()
        if ($process.HasExited) { break }
        $rows.Add(('{0},{1},{2},{3}' -f [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds(),$process.PrivateMemorySize64,$process.WorkingSet64,[long]$process.TotalProcessorTime.TotalMilliseconds))
        if ($watch.Elapsed.TotalSeconds -ge $limit) {
            $process.Kill()
            throw 'Benchmark timeout'
        }
        Start-Sleep -Milliseconds 200
    }
    $process.WaitForExit()
    if ($process.ExitCode -ne 0 -or -not (Select-String -LiteralPath $log -SimpleMatch '"label":"end"')) { throw "Incomplete run $Name, exit $($process.ExitCode)" }
} finally {
    [IO.File]::WriteAllLines($csv, $rows)
    $process.Dispose()
}
Write-Output "$Name completed"
