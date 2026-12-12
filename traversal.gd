extends Node

## Headless movement test: walks the player across the old bridge and through
## the cabin doorway. Run:
##   godot --headless --path . res://tests/traversal.tscn
## Exits with the number of failures.

var world: WildboundWorld
var player: WildboundPlayer
var terrain: WildTerrain
var failures := 0


func _ready() -> void:
	world = $World as WildboundWorld
	await get_tree().create_timer(2.5).timeout
	player = get_tree().get_first_node_in_group("player") as WildboundPlayer
	terrain = get_tree().get_first_node_in_group("terrain") as WildTerrain
	if player == null or terrain == null:
		print("FAIL: missing player or terrain")
		get_tree().quit(1)
		return
	GameState.game_active = true
	GameState.stamina = 100.0
	TimeSystem.set_time(10.0)
	await _walk_bridge()
	await _walk_cabin()
	print("RESULT: %d failure(s)" % failures)
	get_tree().quit(failures)


func _walk_bridge() -> void:
	var start := Vector3(14.0, terrain.get_height(14.0, 60.0) + 1.0, 60.0)
	player.global_position = start
	player.velocity = Vector3.ZERO
	player.set_camera_yaw(-PI * 0.5)  # face east, along the bridge
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_forward")
	for i in 420:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().create_timer(0.4).timeout
	var p := player.global_position
	print("bridge end: ", p)
	_check(p.x > 44.0, "player crossed the bridge (x=%.2f)" % p.x)
	_check(p.y > 1.0, "player stayed on the deck (y=%.2f)" % p.y)


func _walk_cabin() -> void:
	var start := Vector3(186.0, terrain.get_height(186.0, 55.0) + 1.0, 55.0)
	player.global_position = start
	player.velocity = Vector3.ZERO
	player.set_camera_yaw(0.0)  # face north, toward the cabin door
	await get_tree().create_timer(0.5).timeout
	Input.action_press("move_forward")
	for i in 200:
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await get_tree().create_timer(0.4).timeout
	var p := player.global_position
	print("cabin end: ", p)
	_check(p.z < 50.0, "player entered the cabin (z=%.2f)" % p.z)
	_check(p.y > 18.4, "player is on the cabin floor (y=%.2f)" % p.y)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		print("FAIL: ", description)
