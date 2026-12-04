# Read-only image analysis, followed by Godot text-resource authoring. PNGs are not modified.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$result = @{}
foreach ($kind in @('warrior','mage')) {
 $name = 'skeleton_grand'+$kind
 $img = [System.Drawing.Bitmap]::new((Join-Path (Get-Location) "assets/monsters/skeleton/evolved/$name.png"))
 $cells = @()
 for ($row=0; $row -lt 5; $row++) { for ($col=0; $col -lt 8; $col++) {
  $left=[int][Math]::Round($col*$img.Width/8.0); $top=[int][Math]::Round($row*$img.Height/5.0)
  $right=[int][Math]::Round(($col+1)*$img.Width/8.0); $bottom=[int][Math]::Round(($row+1)*$img.Height/5.0)
  $minx=$right; $miny=$bottom; $maxx=$left; $maxy=$top; $opaque=0
  for ($y=$top; $y -lt $bottom; $y++) { for ($x=$left; $x -lt $right; $x++) { if ($img.GetPixel($x,$y).A -gt 32) { $opaque++; $minx=[Math]::Min($x,$minx); $miny=[Math]::Min($y,$miny); $maxx=[Math]::Max($x,$maxx); $maxy=[Math]::Max($y,$maxy) } } }
  $cells += @{frame=($row*8+$col);region=@($left,$top,($right-$left),($bottom-$top));bounds=@(($minx-$left),($miny-$top),($maxx-$left+1),($maxy-$top+1));opaque=$opaque}
 } }
 $result[$name]=@{width=$img.Width;height=$img.Height;cells=$cells}
 $img.Dispose()
 $lines = [Collections.Generic.List[string]]::new()
 $lines.Add('[gd_resource type="AnimationLibrary" format=3]')
 $states = @('idle','walk','attack','hurt','death')
 $durations = if ($kind -eq 'warrior') { @(0.8,0.8,1.3,0.5,1.2) } else { @(0.8,0.8,2.0,0.5,2.0) }
 for ($row=0; $row -lt 5; $row++) {
  $state=$states[$row]; $length=$durations[$row]
  $times = (0..7 | ForEach-Object { ($_*$length/8).ToString('0.####',[Globalization.CultureInfo]::InvariantCulture) }) -join ', '
  $rects = @(); $offsets = @()
  foreach ($cell in $cells[($row*8)..($row*8+7)]) {
   $r=$cell.region; $b=$cell.bounds
   $rects += ('Rect2({0}, {1}, {2}, {3})' -f $r[0],$r[1],$r[2],$r[3])
   $offsets += ('Vector2(0, {0})' -f ($b[3]-$r[3]/2.0).ToString('0.0',[Globalization.CultureInfo]::InvariantCulture))
  }
  $lines.Add(@"

[sub_resource type="Animation" id="$state"]
resource_name = "$state"
length = $length
"@)
  if ($row -lt 2) { $lines.Add('loop_mode = 1') }
  for ($track=0; $track -lt 2; $track++) {
   $property = if ($track -eq 0) { 'region_rect' } else { 'offset' }
   $values = if ($track -eq 0) { $rects -join ', ' } else { $offsets -join ', ' }
   $lines.Add(@"
tracks/$track/type = "value"
tracks/$track/path = NodePath("Sprite3D:$property")
tracks/$track/interp = 0
tracks/$track/keys = {
"times": PackedFloat32Array($times),
"transitions": PackedFloat32Array(1, 1, 1, 1, 1, 1, 1, 1),
"update": 1,
"values": [$values]
}
"@)
  }
  if ($row -eq 2) {
   $impact=if ($kind -eq 'warrior') { '0.7' } else { '1.0' }
   $lines.Add(@"
tracks/2/type = "method"
tracks/2/path = NodePath(".")
tracks/2/keys = {
"times": PackedFloat32Array($impact),
"transitions": PackedFloat32Array(1),
"values": [{"args": [], "method": &"attack"}]
}
"@)
  }
 }
 $lines.Add('[resource]')
 $lines.Add('_data = {"idle": SubResource("idle"), "walk": SubResource("walk"), "attack": SubResource("attack"), "hurt": SubResource("hurt"), "death": SubResource("death")}')
 [IO.File]::WriteAllText((Join-Path (Get-Location) "scenes/enemies/skeleton/${name}_anims.tres"), ($lines -join "`n"),[Text.UTF8Encoding]::new($false))
 # Inherit every native combat/body/detection contract; enlarge only the art.
 $c=$cells[0]; $r=$c.region; $b=$c.bounds
 $offset=($b[3]-$r[3]/2.0).ToString('0.0',[Globalization.CultureInfo]::InvariantCulture)
 $nodeName=if ($kind -eq 'warrior') { 'SkeletonGrandWarrior' } else { 'SkeletonGrandMage' }
 @"
[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/enemies/skeleton/skeleton_$kind.tscn" id="base"]
[ext_resource type="Texture2D" path="res://assets/monsters/skeleton/evolved/$name.png" id="art"]
[ext_resource type="AnimationLibrary" path="res://scenes/enemies/skeleton/${name}_anims.tres" id="anims"]

[node name="$nodeName" instance=ExtResource("base")]

[node name="Sprite3D" parent="." index="0"]
position = Vector3(0, 0, 0)
pixel_size = 0.014
texture = ExtResource("art")
hframes = 1
vframes = 1
frame = 0
region_enabled = true
region_rect = Rect2($($r -join ', '))
offset = Vector2(0, $offset)
alpha_cut = 1
alpha_scissor_threshold = 0.2

[node name="AnimationPlayer" parent="." index="1"]
libraries/ = ExtResource("anims")
"@ | Set-Content "scenes/enemies/skeleton/$name.tscn" -Encoding utf8
}
$result | ConvertTo-Json -Depth 8 | Set-Content docs/art/skeleton-evolution-2026-12-04/grid-analysis.json
$result.GetEnumerator() | ForEach-Object { [pscustomobject]@{Asset=$_.Key;Cells=$_.Value.cells.Count;Empty=@($_.Value.cells | Where-Object opaque -eq 0).Count;IdleBounds=($_.Value.cells[0].bounds -join ',')} }
