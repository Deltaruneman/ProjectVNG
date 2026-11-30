class_name WaveEnemyEntry
extends Resource

## One enemy prefab and its quantity in a wave.
@export var enemy_scene: PackedScene
@export_range(1, 64, 1) var count := 1
