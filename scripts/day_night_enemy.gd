extends RefCounted
const BASEMENT_MOB_BALANCE := preload("res://scripts/basement_mob_balance.gd")
const CASTLE_MOB_BALANCE := preload("res://scripts/castle_mob_balance.gd")
## Per-instance phase profiles. Existing telegraphs, impacts and boss patterns stay native.
static func role(actor: EnemyCharacter) -> String:
	if "evolved_phase_role" in actor:
		var explicit_role:=str(actor.get("evolved_phase_role"))
		if explicit_role in ["knight","mage","heavy"]:return explicit_role
	var path := actor.scene_file_path
	if path.ends_with("skeleton_warrior.tscn"):
		return "knight"
	if path.ends_with("skeleton_mage.tscn"):
		return "mage"
	if "kind" in actor:
		if str(actor.get("kind")) == "wizard_1":
			return "mage"
		if str(actor.get("kind")) == "wizard_2":
			return "heavy"
	return ""

static func apply(actor: EnemyCharacter, night: bool) -> void:
	if not is_instance_valid(actor) or actor.health <= 0 or actor.is_queued_for_deletion():
		return
	var archetype := role(actor)
	if archetype.is_empty() or actor.is_in_group("bosses"):
		return
	# Every wave in an active room uses the same entry snapshot, even if the sky changes.
	if actor._combat_room != null and actor._combat_room._locked_in and not actor._combat_room.is_cleared:
		night = actor._combat_room.night_at_entry
		if actor.has_meta("phase_baseline"):
			return
	elif is_instance_valid(actor.found_player) and actor.has_meta("phase_baseline"):
		return # Preserve an already engaged non-room enemy's attack/stats as well.
	var original: Dictionary = actor.get_meta("phase_baseline", {})
	if original.is_empty():
		var base_hp := actor.regular_base_health
		if base_hp <= 0.0:
			base_hp = CASTLE_MOB_BALANCE.unscaled_health(actor, BASEMENT_MOB_BALANCE.unscaled_health(actor))
		original = {"speed": actor.movement_speed, "health": base_hp, "interval": float(actor.get("attack_cooldown"))}
		actor.set_meta("phase_baseline", original)
	var speed_scale := 1.0
	var interval_scale := 1.0
	var health_scale := 1.0
	var dash_scale := 1.0
	if night:
		match archetype:
			"knight":
				speed_scale = 1.20
				dash_scale = 1.20
				interval_scale = 1.15 # Faster approach, explicit recovery opportunity.
			"mage":
				interval_scale = 1.25
			"heavy":
				speed_scale = 1.25
				interval_scale = 0.90
				health_scale = 0.75
	var speed := float(original.speed) * speed_scale
	if actor.is_skill_slowed():
		actor._skill_slow_base_speed = speed
		actor.movement_speed = speed * actor._skill_slow_factor
	else:
		actor.movement_speed = speed
	actor.set("attack_cooldown", float(original.interval) * interval_scale)
	actor.set_meta("phase_dash_scale", dash_scale)
	actor.set_meta("phase_profile", archetype + ("_night" if night else "_day"))
	# Round the original phase first, then apply the stage-specific stat factor.
	var phase_hp := maxi(1, roundi(float(original.health) * health_scale))
	actor.max_health = actor.scaled_mob_health(BASEMENT_MOB_BALANCE.phase_health(actor, phase_hp) * CASTLE_MOB_BALANCE.multiplier(actor))
	actor.health = minf(actor.health, actor.max_health) # A phase flip never heals an existing enemy.
