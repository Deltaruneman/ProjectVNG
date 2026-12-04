# Read image bounds; author Godot text only. Never edits PNG pixels or source caches.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$result=@{}
foreach($kind in @('solar','lunar')){
 $name='wizard_grand'+$kind
 $rows=if($kind -eq 'solar'){5}else{6}
 $native=if($kind -eq 'solar'){1}else{2}
 $states=if($kind -eq 'solar'){@('idle','walk','attack','hurt','death')}else{@('idle','walk','attack','attack2','hurt','death')}
 $durations=if($kind -eq 'solar'){@(1.0,0.8,1.0,0.333333,0.625)}else{@(1.0,0.8,0.888889,0.888889,0.25,0.875)}
 $im=[Drawing.Bitmap]::new((Join-Path (Get-Location) "assets/monsters/arcane/evolved/$name.png"))
 $cells=@()
 for($row=0;$row -lt $rows;$row++){for($col=0;$col -lt 8;$col++){
  $left=[int][Math]::Round($col*$im.Width/8.0);$top=[int][Math]::Round($row*$im.Height/[double]$rows)
  $right=[int][Math]::Round(($col+1)*$im.Width/8.0);$bottom=[int][Math]::Round(($row+1)*$im.Height/[double]$rows)
  $minx=$right;$miny=$bottom;$maxx=$left;$maxy=$top;$opaque=0
  for($y=$top;$y -lt $bottom;$y++){for($x=$left;$x -lt $right;$x++){if($im.GetPixel($x,$y).A -ge 51){$opaque++;$minx=[Math]::Min($minx,$x);$miny=[Math]::Min($miny,$y);$maxx=[Math]::Max($maxx,$x);$maxy=[Math]::Max($maxy,$y)}}}
  if($opaque -eq 0){throw "Empty frame $name row$row col$col"}
  $cells+=@{frame=($row*8+$col);region=@($left,$top,($right-$left),($bottom-$top));bounds=@(($minx-$left),($miny-$top),($maxx-$left+1),($maxy-$top+1));opaque=$opaque}
 }}
 $nativePath=if($native -eq 1){'assets/monsters/Evil_wizard_1/Evil Wizard/Sprites/Idle.png'}else{'assets/monsters/Evil_wizard_2/EVil Wizard 2/Sprites/Idle.png'}
 $base=[Drawing.Bitmap]::new((Join-Path (Get-Location) $nativePath));$nmin=$base.Height;$nmax=0
 for($y=0;$y -lt $base.Height;$y++){for($x=0;$x -lt ($base.Width/8);$x++){if($base.GetPixel($x,$y).A -ge 51){$nmin=[Math]::Min($nmin,$y);$nmax=[Math]::Max($nmax,$y)}}}
 $basePixels=$nmax-$nmin+1;$basePixelSize=if($native -eq 1){0.035}else{0.032}
 $height=$cells[0].bounds[3]-$cells[0].bounds[1]
 $pixelSize=[Math]::Round(($basePixels*$basePixelSize*1.25/$height),6)
 $result[$name]=@{width=$im.Width;height=$im.Height;rows=$rows;cells=$cells;nativeVisibleHeight=($basePixels*$basePixelSize);evolvedVisibleHeight=($height*$pixelSize);pixelSize=$pixelSize}
 $im.Dispose();$base.Dispose()
 $lines=[Collections.Generic.List[string]]::new();$lines.Add('[gd_resource type="AnimationLibrary" format=3]')
 for($row=0;$row -lt $rows;$row++){
  $state=$states[$row];$length=$durations[$row]
  $times=(0..7 | ForEach-Object{($_*$length/8).ToString('0.######',[Globalization.CultureInfo]::InvariantCulture)}) -join ', '
  $rects=@();$offsets=@()
  foreach($cell in $cells[($row*8)..($row*8+7)]){
   $r=$cell.region;$b=$cell.bounds
   $rects+=('Rect2({0}, {1}, {2}, {3})' -f $r[0],$r[1],$r[2],$r[3])
   $offsets+=('Vector2(0, {0})' -f ($b[3]-$r[3]/2.0).ToString('0.0',[Globalization.CultureInfo]::InvariantCulture))
  }
  $lines.Add("`n[sub_resource type=`"Animation`" id=`"$state`"]`nresource_name = `"$state`"`nlength = $length")
  if($state -in @('idle','walk')){$lines.Add('loop_mode = 1')}
  for($track=0;$track -lt 2;$track++){
   $property=if($track -eq 0){'region_rect'}else{'offset'};$values=if($track -eq 0){$rects -join ', '}else{$offsets -join ', '}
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
  if($state -in @('attack','attack2')){
   $impact=if($native -eq 1){'0.625'}else{'0.555556'}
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
 $lines.Add('[resource]');$mapping=($states | ForEach-Object{'"'+$_+'": SubResource("'+$_+'")'}) -join ', ';$lines.Add('_data = {'+$mapping+'}')
 [IO.File]::WriteAllText((Join-Path (Get-Location) "scenes/enemies/arcane/${name}_anims.tres"),($lines -join "`n"),[Text.UTF8Encoding]::new($false))
 $r=$cells[0].region;$b=$cells[0].bounds;$offset=($b[3]-$r[3]/2.0).ToString('0.0',[Globalization.CultureInfo]::InvariantCulture)
 $nodeName=if($kind -eq 'solar'){'WizardGrandSolar'}else{'WizardGrandLunar'}
 @"
[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/enemies/arcane/evil_wizard_$native.tscn" id="base"]
[ext_resource type="Texture2D" path="res://assets/monsters/arcane/evolved/$name.png" id="art"]
[ext_resource type="AnimationLibrary" path="res://scenes/enemies/arcane/${name}_anims.tres" id="anims"]

[node name="$nodeName" instance=ExtResource("base")]

[node name="Sprite3D" parent="." index="0"]
position = Vector3(0, 0, 0)
pixel_size = $pixelSize
texture = ExtResource("art")
hframes = 1
vframes = 1
frame = 0
region_enabled = true
region_rect = Rect2($($r -join ', '))
offset = Vector2(0, $offset)
alpha_scissor_threshold = 0.2

[node name="AnimationPlayer" parent="." index="1"]
libraries/ = ExtResource("anims")
"@ | Set-Content "scenes/enemies/arcane/$name.tscn" -Encoding utf8
}
$result | ConvertTo-Json -Depth 8 | Set-Content docs/art/wizard-evolution-2026-12-04/grid-analysis.json
$result.GetEnumerator() | ForEach-Object{[pscustomobject]@{Asset=$_.Key;Frames=$_.Value.cells.Count;NativeHeight=$_.Value.nativeVisibleHeight;EvolvedHeight=$_.Value.evolvedVisibleHeight;PixelSize=$_.Value.pixelSize}}
