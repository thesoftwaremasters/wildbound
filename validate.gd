extends Node
## Headless integration test for WILDBOUND.
## Run: godot --headless --path . res://tests/validate.tscn
## Exits with the number of failures (0 = success).

var world: WildboundWorld
var player: WildboundPlayer
var terrain: WildTerrain
var failures := 0


func _ready() -> void:
	world = $World as WildboundWorld
	await get_tree().create_timer(2.5).timeout
	player = get_tree().get_first_node_in_group("player") as WildboundPlayer
	terrain = get_tree().get_first_node_in_group("terrain") as WildTerrain
	_check(player != null, "player spawned")
	_check(terrain != null, "terrain exists")
	if player == null or terrain == null:
		_finish()
		return
	var ground := terrain.get_height(player.global_position.x, player.global_position.z)
	_check(absf(player.global_position.y - ground) < 2.0, "player rests on terrain (y=%.2f, ground=%.2f)" % [player.global_position.y, ground])
	_check(player.is_on_floor() or player.global_position.y < ground + 1.0, "player has floor contact")

	var animals := get_tree().get_nodes_in_group("wildlife")
	_check(animals.size() >= 30, "wildlife spawned (%d)" % animals.size())
	var campfires := get_tree().get_nodes_in_group("campfires")
	_check(campfires.size() >= 1, "campfire exists")
	if campfires.size() > 0:
		var fire := campfires[0] as Campfire
		GameState.add_item("wood", 4)
		var wood_before := GameState.get_item_count("wood")
		fire.interact(player)
		_check(fire.lit, "campfire lights with wood")
		_check(GameState.get_item_count("wood") == wood_before - 2, "campfire consumes 2 wood")

	var berry: ResourcePickup = null
	for pickup in get_tree().get_nodes_in_group("resource_pickups"):
		if pickup is ResourcePickup and (pickup as ResourcePickup).resource_kind == "berries":
			berry = pickup
			break
	_check(berry != null, "berry pickup exists")
	if berry != null:
		var before := GameState.get_item_count("berries")
		berry.interact(player)
		_check(GameState.get_item_count("berries") > before, "berry pickup adds to inventory")

	var hud := world.get_node_or_null("HUD") as WildboundHUD
	_check(hud != null, "HUD exists")
	if hud != null:
		hud.show_message("Test", "Integration message")
		_check(hud._message_open, "message panel opens")
		hud._close_message()
		_check(not hud._message_open, "message panel closes")

	TimeSystem.set_time(12.0)
	await get_tree().process_frame
	var day_night := world.get_node_or_null("DayNightCycle") as DayNightCycle
	_check(day_night != null, "day-night cycle exists")
	if day_night != null and day_night.sun != null:
		_check(day_night.sun.light_energy > 0.5, "sun is lit at noon")

	_check(SaveSystem.save_game(), "save writes")
	var data := SaveSystem.load_game()
	_check(not data.is_empty(), "save reads back")
	_check(SaveSystem.apply_save(data), "save applies")
	await get_tree().process_frame

	var landmarks := world.get_node_or_null("Landmarks")
	_check(landmarks != null and landmarks.get_child_count() >= 7, "landmarks present (%d)" % (landmarks.get_child_count() if landmarks != null else 0))
	_check(GameState.discoveries.has("camp"), "camp discovery recorded")
	_finish()


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		print("FAIL: ", description)


func _finish() -> void:
	print("RESULT: %d failure(s)" % failures)
	get_tree().quit(failures)
