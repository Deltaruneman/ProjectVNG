param([switch]$Rebuild)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath (Resolve-Path (Join-Path $PSScriptRoot '../../..'))
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public class NpcPngReport {
 public int Width, Height, Transparent, Partial, Solid, Visible, EdgeVisible, FaintSaturatedRed;
 public int[] VisibleBounds;
}
public static class NpcPng {
 static byte[] Read(Bitmap b) {
  var r = new Rectangle(0,0,b.Width,b.Height);
  var d = b.LockBits(r,ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
  try {
   var data = new byte[b.Width*b.Height*4];
   for(int y=0;y<b.Height;y++) Marshal.Copy(IntPtr.Add(d.Scan0,y*d.Stride),data,y*b.Width*4,b.Width*4);
   return data;
  } finally {b.UnlockBits(d);}
 }
 public static NpcPngReport Inspect(string path) {
  using(var b=new Bitmap(path)) {
   var data=Read(b); var r=new NpcPngReport{Width=b.Width,Height=b.Height};
   int minX=b.Width,minY=b.Height,maxX=-1,maxY=-1;
   for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++) {
    int i=(y*b.Width+x)*4,a=data[i+3];
    if(a==0) r.Transparent++; else if(a==255) r.Solid++; else r.Partial++;
    if(a>0 && a<=4 && data[i+2]>230 && data[i+1]<50 && data[i]<50) r.FaintSaturatedRed++;
    if(a>=128) {
     r.Visible++; minX=Math.Min(minX,x); minY=Math.Min(minY,y); maxX=Math.Max(maxX,x); maxY=Math.Max(maxY,y);
     if(x==0 || y==0 || x==b.Width-1 || y==b.Height-1) r.EdgeVisible++;
    }
   }
   r.VisibleBounds=new int[]{minX,minY,maxX,maxY};
   return r;
  }
 }
 public static bool ExactCrop(string source,string target,int x,int y,int w,int h) {
  using(var a=new Bitmap(source)) using(var b=new Bitmap(target)) {
   if(b.Width!=w || b.Height!=h) return false;
   var aa=Read(a); var bb=Read(b);
   for(int yy=0;yy<h;yy++) for(int xx=0;xx<w*4;xx++)
    if(aa[((y+yy)*a.Width+x)*4+xx]!=bb[yy*w*4+xx]) return false;
   return true;
  }
 }
 public static int[] RowCuts(string path) {
  using(var b=new Bitmap(path)) {
   var data=Read(b); var counts=new int[b.Height];
   for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++)
    if(data[(y*b.Width+x)*4+3]>=128) counts[y]++;
   var cuts=new int[]{0,0,0,0,b.Height};
   for(int row=1;row<4;row++) {
    int ideal=(int)Math.Floor(row*b.Height/4.0); bool found=false;
    for(int radius=0;radius<=48 && !found;radius++) {
     foreach(int candidate in new int[]{ideal-radius,ideal+radius}) {
      bool clear=candidate>2 && candidate<b.Height-3;
      for(int y=candidate-2;clear && y<=candidate+2;y++) if(counts[y]!=0) clear=false;
      if(clear) {cuts[row]=candidate;found=true;break;}
     }
    }
    if(!found) throw new Exception("Cannot find transparent row gutter near "+ideal);
   }
   return cuts;
  }
 }
}
'@ -ReferencedAssemblies System.Drawing.Common,System.Drawing.Primitives,System.Runtime.InteropServices,System.Private.Windows.GdiPlus,System.Private.Windows.Core
$docDir = 'docs/art/npc-expansion-2026-12-04'
$assetRoot = 'assets/npc/expansion_v1'
if ((Test-Path -LiteralPath $assetRoot) -and !$Rebuild) { throw "Refusing to overwrite $assetRoot without -Rebuild" }
$record = Get-Content "$docDir/prompts.json" -Raw | ConvertFrom-Json
$propNames = @{
 escaped_prisoner=@('prison_key','broken_cuff','escape_map','supply_crate')
 lost_scholar=@('research_journal','torn_manuscript','magnifying_glass','archive_chest')
 lantern_keeper=@('brass_lantern','unlit_torch','rune_tablet','lamp_oil')
 wandering_swordmaster=@('practice_sword','training_shield','training_dummy','training_medal')
 garden_alchemist=@('healing_potion','medicinal_herbs','mortar_pestle','herb_planter')
 lost_courier=@('sealed_letter','delivery_scroll','messenger_satchel','blank_signpost')
}
$files = [System.Collections.Generic.List[object]]::new()
$checks = [System.Collections.Generic.List[object]]::new()
$sources = [System.Collections.Generic.List[object]]::new()
$gallery = [System.Text.StringBuilder]::new()
[void]$gallery.AppendLine('<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>6 NPC — Tower of Arcana</title><style>body{margin:0;background:#151722;color:#eee6d7;font:16px system-ui}main{max-width:1100px;margin:auto;padding:28px}h1{font-size:30px}h2{margin-top:42px;color:#eed4a0}.grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}.tile{margin:0;background:#242837;border:1px solid #454250;border-radius:10px;overflow:hidden}.tile img{display:block;width:100%;aspect-ratio:1;object-fit:contain;image-rendering:pixelated;background-color:#353846;background-image:linear-gradient(45deg,#414452 25%,transparent 25%),linear-gradient(-45deg,#414452 25%,transparent 25%),linear-gradient(45deg,transparent 75%,#414452 75%),linear-gradient(-45deg,transparent 75%,#414452 75%);background-size:20px 20px;background-position:0 0,0 10px,10px -10px,-10px 0}figcaption{padding:9px;font-size:13px}p{color:#bfc1ce;line-height:1.6}a{color:#c4e5e2}@media(max-width:550px){main{padding:14px}.grid{gap:6px}figcaption{font-size:10px;padding:5px}}</style><main><h1>6 NPC — Tower of Arcana</h1><p>Sprite 4 hướng · 4 khung idle · 4 biểu cảm · 4 đạo cụ cho mỗi NPC. Bấm vào ảnh để mở PNG gốc.</p>')
foreach ($npc in $record.outputs) {
 $npcDir = "$assetRoot/$($npc.id)"
 foreach($folder in @('sprites','idle','portraits','props')) { New-Item -ItemType Directory -Path "$npcDir/$folder" -Force | Out-Null }
 $sheet = "$npcDir/sheet.png"
 Copy-Item -LiteralPath $npc.source -Destination $sheet
 $sourceHash = (Get-FileHash -LiteralPath $npc.source -Algorithm SHA256).Hash
 $sheetHash = (Get-FileHash -LiteralPath $sheet -Algorithm SHA256).Hash
 if ($sourceHash -ne $sheetHash) {throw "Sheet copy mismatch: $($npc.id)"}
 $files.Add([pscustomobject]@{path=$sheet;purpose="Original generated 4x4 atlas for $($npc.label), copied byte-for-byte";sha256=$sheetHash})
 $sources.Add([pscustomobject]@{id=$npc.id;source=$npc.source;destination=$sheet;sha256=$sheetHash;copyExact=$true})
 $bmp = [System.Drawing.Bitmap]::new((Join-Path (Get-Location) $sheet))
 $sheetStats = [NpcPng]::Inspect((Join-Path (Get-Location) $sheet))
 $rowCuts = [NpcPng]::RowCuts((Join-Path (Get-Location) $sheet))
 $rowNames = @(
  @('sprites/front','sprites/right','sprites/back','sprites/left'),
  @('idle/frame_01','idle/frame_02','idle/frame_03','idle/frame_04'),
  @('portraits/neutral','portraits/happy','portraits/concerned','portraits/determined'),
  @($propNames[$npc.id] | ForEach-Object {"props/$_"})
 )
 [void]$gallery.AppendLine("<section><h2>$($npc.label)</h2><p><a href='../../../$sheet'>Xem toàn bộ sheet</a></p><div class='grid'>")
 $covered = 0
 for ($row=0; $row -lt 4; $row++) { for ($col=0; $col -lt 4; $col++) {
  $x0 = [int][Math]::Floor($col*$bmp.Width/4.0)
  $y0 = $rowCuts[$row]
  $x1 = [int][Math]::Floor(($col+1)*$bmp.Width/4.0)
  $y1 = $rowCuts[$row+1]
  $rect = [System.Drawing.Rectangle]::new($x0,$y0,($x1-$x0),($y1-$y0))
  $target = "$npcDir/$($rowNames[$row][$col]).png"
  $crop = $bmp.Clone($rect,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  try {$crop.Save((Join-Path (Get-Location) $target),[System.Drawing.Imaging.ImageFormat]::Png)} finally {$crop.Dispose()}
  $stats = [NpcPng]::Inspect((Join-Path (Get-Location) $target))
  $exact = [NpcPng]::ExactCrop((Join-Path (Get-Location) $sheet),(Join-Path (Get-Location) $target),$rect.X,$rect.Y,$rect.Width,$rect.Height)
  if (!$exact -or $stats.Transparent -eq 0 -or $stats.Visible -eq 0) {throw "Invalid transparent crop: $target"}
  $purpose = switch ($row) {0 {"Standing direction: $($rowNames[$row][$col])"};1 {"Generated frontal idle frame $($col+1), alignment/loop review pending"};2 {"Dialogue expression: $($rowNames[$row][$col])"};3 {"Prop/icon: $($npc.props[$col])"}}
  $files.Add([pscustomobject]@{path=$target;purpose="$($npc.label) — $purpose";sha256=(Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash})
  $checks.Add([pscustomobject]@{path=$target;rect=@($rect.X,$rect.Y,$rect.Width,$rect.Height);exactDecodedCrop=$exact;stats=$stats})
  $covered += $rect.Width*$rect.Height
  $caption = $rowNames[$row][$col]
  [void]$gallery.AppendLine("<figure class='tile'><a href='../../../$target'><img src='../../../$target' alt='$($npc.label) $caption' loading='lazy'></a><figcaption>$caption</figcaption></figure>")
 }}
 [void]$gallery.AppendLine('</div></section>')
 if ($covered -ne $bmp.Width*$bmp.Height) {throw 'Atlas grid coverage mismatch'}
 $checks.Add([pscustomobject]@{path=$sheet;sheet=$true;stats=$sheetStats;rowCuts=$rowCuts;gridCoverageExact=$true;sourceCopyExact=$true})
 $bmp.Dispose()
}
[void]$gallery.AppendLine('<p>Ảnh tạo bằng imagegen. Các khung idle chưa được kiểm tra trong Godot; chưa có walk cycle hay nhiệm vụ được tích hợp.</p></main></html>')
$gallery.ToString() | Set-Content "$docDir/preview.html" -Encoding utf8
$validation = [ordered]@{date='2026-12-04';sheets=6;standalonePngs=96;copyAndCropValidation='All source sheets copied byte-for-byte; all 96 decoded crops match their source rectangles including alpha; every crop has transparent and visible pixels; crop rectangles cover every original pixel exactly once. Horizontal row boundaries use nearest transparent gutters to avoid clipping generated feet and portrait bases.';checks=$checks;limits=@('Image-only assets; no NPC scene, dialogue, quest, economy, map, save, combat or shared code integration.','AI-generated pixel-art style is not guaranteed to be an exact native 64x64 pixel grid. Original sheets are 1254x1254; PNG crop dimensions vary and exact rectangles are recorded.','Idle frames are generated proposals; body proportions, costume details, anchor alignment and animation smoothness require review before runtime use. No walking, attack or death cycles.','Original low-alpha pixels are preserved, including some saturated RGB at alpha 1-2; no thresholding, recoloring, resizing or cleanup.','No Godot import/playtest, exported build/device check, user aesthetic acceptance or independent reviewer sign-off asserted.')}
$validation | ConvertTo-Json -Depth 12 | Set-Content "$docDir/validation.json" -Encoding utf8
$sources | ConvertTo-Json -Depth 6 | Set-Content "$docDir/outputs.json" -Encoding utf8
$files | ConvertTo-Json -Depth 6 | Set-Content "$docDir/assets-manifest.json" -Encoding utf8
[pscustomobject]@{sheets=$sources.Count;pngs=$files.Count;standalone=$files.Count-$sources.Count;cellsTouchingStrongVisibleEdge=@($checks | Where-Object {!$_.sheet -and $_.stats.EdgeVisible -gt 0}).Count;preview="$docDir/preview.html"} | ConvertTo-Json

