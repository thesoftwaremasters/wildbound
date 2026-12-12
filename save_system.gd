extends Node
## JSON save/load for WILDBOUND.
##
## The save format is intentionally small and versioned so future systems
## (building, tamed animals, village reputation) can extend it without breaking
## existing saves. Player-specific fields are gathered from the "player" group.

signal game_saved
signal game_loaded
signal save_failed(reason: String)

const SAVE_PATH := "user://wildbound_save.json"
const SAVE_VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		save_failed.emit("No player in the world.")
		return false
	var data := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"time": TimeSystem.serialize(),
		"stats": {
			"health": GameState.health,
			"stamina": GameState.stamina,
			"hunger": GameState.hunger,
		},
		"inventory": GameState.inventory.duplicate(),
		"discoveries": GameState.discoveries.duplicate(),
		"player": {
			"position": [player.global_position.x, player.global_position.y, player.global_position.z],
			"yaw": float(player.get("camera_yaw")),
		},
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		save_failed.emit("Could not open the save file.")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	game_saved.emit()
	return true


func load_game() -> Dictionary:
	if not has_save():
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) > SAVE_VERSION:
		return {}
	return data


func apply_save(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	var player := get_tree().get_first_node_in_group("player")
	TimeSystem.deserialize(data.get("time", {}))
	var stats: Dictionary = data.get("stats", {})
	GameState.health = clampf(float(stats.get("health", GameState.MAX_HEALTH)), 0.0, GameState.MAX_HEALTH)
	GameState.stamina = clampf(float(stats.get("stamina", GameState.MAX_STAMINA)), 0.0, GameState.MAX_STAMINA)
	GameState.hunger = clampf(float(stats.get("hunger", GameState.MAX_HUNGER)), 0.0, GameState.MAX_HUNGER)
	var saved_inventory: Dictionary = data.get("inventory", {})
	for item_id in GameState.inventory.keys():
		GameState.inventory[item_id] = int(saved_inventory.get(item_id, 0))
	GameState.discoveries.clear()
	var saved_discoveries: Dictionary = data.get("discoveries", {})
	for id in saved_discoveries:
		GameState.discoveries[str(id)] = true
	GameState.vitals_changed.emit()
	GameState.inventory_changed.emit()
	if player != null:
		var p: Dictionary = data.get("player", {})
		var pos: Array = p.get("position", [])
		if pos.size() == 3:
			player.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
			if player.has_method("set_velocity_safe"):
				player.set_velocity_safe(Vector3.ZERO)
		if player.has_method("set_camera_yaw"):
			player.set_camera_yaw(float(p.get("yaw", 0.0)))
	game_loaded.emit()
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
