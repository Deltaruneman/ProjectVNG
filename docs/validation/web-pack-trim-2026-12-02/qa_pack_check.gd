extends Node
var checks := 0
var failures := 0
func verify(value: bool, label: String) -> void:
 checks += 1
 if not value: failures += 1
 print("PASS " if value else "FAIL ", label)
func _ready() -> void:
 if not "ArcanaWebTrimN157QA" in OS.get_user_data_dir():
  get_tree().quit(2)
  return
 run.call_deferred()
func run() -> void:
 for scene_name: String in ["basement_1", "basement_2", "basement_3", "castle", "garden"]:
  var resource = ResourceLoader.load("res://levels/level_1/" + scene_name + ".tscn")
  verify(resource is PackedScene, "packed current map " + scene_name)
 for resource_path: String in ["res://ui/main_menu.tscn", "res://ui/mobile_controls.tscn", "res://assets/vendor/Joystick Pack/Background/Background 3 Medium.png", "res://assets/vendor/Joystick Pack/Handles/Handle 3 Medium.png", "res://assets/sprites/item/RavenmoreIconPack2023/RavenmoreIconPack2023/64/Backpack.png", "res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/Chopping and Mining/chop 1.ogg", "res://assets/sfx/Free Fantasy SFX Pack By TomMusic/OGG Files/SFX/Spells/Fireball 1.ogg", "res://assets/effects/pixelfx/arcane/venom-zone.tres", "res://assets/effects/pixelfx/projectiles/orb-fire/orb-fire.png"]:
  verify(ResourceLoader.load(resource_path) != null, "packed dynamic " + resource_path)
 for resource_path: String in ["res://assets/effects/pixelfx/projectiles/orb-fire/orb-fire.json", "res://assets/vendor/pvfx-foundry-thirteen-spritesheets/effects/fire/meteor-strike/lit/grid/manifest.json", "res://dialog/timelines/basement_practice.dtl"]:
  verify(FileAccess.file_exists(resource_path) and FileAccess.get_file_as_string(resource_path).length() > 0, "packed metadata/dialogue " + resource_path)
 verify(not FileAccess.file_exists("res://tests/main_menu_check.gd.remap"), "test script absent")
 print("PACK_RESOURCE_RESULT ", checks-failures, "/", checks)
 get_tree().quit(0 if failures == 0 else 1)
