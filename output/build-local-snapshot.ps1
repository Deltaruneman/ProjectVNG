Set-Location -LiteralPath 'D:\VNG\ProjectVNG'
$ErrorActionPreference='Stop'
$utf8=[Text.UTF8Encoding]::new($false)
$files=@(Get-Content -LiteralPath 'output/git-push-safety-2026-12-04/work-files.txt')+@('docs/validation/git-sync-2026-12-04/local-file-purposes.json')
$files=@($files | Sort-Object -Unique)
$streamPath='D:\VNG\ProjectVNG\output\git-push-safety-2026-12-04\local-snapshot.fi'
$stream=[IO.MemoryStream]::new()
function Write-Text([string]$value){$data=$utf8.GetBytes($value);$stream.Write($data,0,$data.Length)}
$entries=[Collections.Generic.List[string]]::new()
$count=0
foreach($file in $files){
 Write-Output "Reading $count $file"; $data=[IO.File]::ReadAllBytes((Join-Path (Get-Location).Path $file))
 $binary=$false
 $binary=[Array]::IndexOf[byte]($data,0,0,[Math]::Min(8000,$data.Length)) -ge 0
 if(-not $binary){$data=$utf8.GetBytes($utf8.GetString($data).Replace("`r`n","`n"))}
 $count++
 Write-Text "blob`nmark :$count`ndata $($data.Length)`n"
 $stream.Write($data,0,$data.Length)
 Write-Text "`n"
 $path=[char]34 + $file + [char]34
 $entries.Add("M 100644 :$count $path")
 if($count%200 -eq 0){Write-Output "Prepared $count files in single import stream"}
}
$message="feat(gameplay): nâng cấp quái tiến hóa, parry và trải nghiệm dungeon`n`nTích hợp các thay đổi local đã ghi nhận N179–N208; giữ nguyên phần gateway/chest/wall-break remote qua bước merge tiếp theo.`n"
$messageBytes=$utf8.GetBytes($message)
$timestamp=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
Write-Text "commit refs/heads/codex/local-visual-sync-20261204`ncommitter Hồ Gia Bảo <hogiabao3110@gmail.com> $timestamp +0700`ndata $($messageBytes.Length)`n"
$stream.Write($messageBytes,0,$messageBytes.Length)
Write-Text "`nfrom refs/heads/features/visualchanged`n"
foreach($entry in $entries){Write-Text "$entry`n"}
Write-Text "`ndone`n"
[IO.File]::WriteAllBytes($streamPath,$stream.ToArray());$stream.Dispose()
Write-Output "Prepared snapshot stream for $count files"
$process=[Diagnostics.Process]::new()
$process.StartInfo.FileName='C:\Program Files\Git\cmd\git.exe'
$process.StartInfo.ArgumentList.Add('fast-import')
$process.StartInfo.ArgumentList.Add('--quiet')
$process.StartInfo.ArgumentList.Add('--date-format=raw')
$process.StartInfo.UseShellExecute=$false
$process.StartInfo.CreateNoWindow=$true
$process.StartInfo.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
$process.StartInfo.RedirectStandardInput=$true
[void]$process.Start()
$input=[IO.File]::OpenRead($streamPath)
$input.CopyTo($process.StandardInput.BaseStream)
$input.Dispose()
$process.StandardInput.Close()
$process.WaitForExit()
Write-Output "FastImportExit=$($process.ExitCode)"
if($process.ExitCode -ne 0){exit $process.ExitCode}
& 'C:\Program Files\Git\cmd\git.exe' log -1 --oneline refs/heads/codex/local-visual-sync-20261204


