extends Node
## Central game state for WILDBOUND.
##
## Owns the player's survival vitals, inventory and user settings so that
## gameplay scenes, HUD, save system and future systems (crafting, building,
## trading) all share one authoritative source of truth.
##
## This autoload never touches the scene tree directly except for settings
## persistence. Gameplay scenes react to its signals.

signal vitals_changed
signal inventory_changed
signal settings_changed
signal notification_requested(text: String, kind: String)
signal player_died
signal discovery_made(id: String, title: String, body: String)

const SETTINGS_PATH := "user://wildbound_settings.cfg"

## Item definitions. New items (crafting materials, tools, food) can be added
## here without changing the HUD, inventory or save code.
const ITEMS := {
	"berries": {
		"name": "Wild Berries",
		"short": "Berries",
		"color": Color(0.86, 0.25, 0.33),
		"food": 14.0,
		"description": "Sweet forest berries. Press F to eat one.",
	},
	"wood": {
		"name": "Wood",
		"short": "Wood",
		"color": Color(0.62, 0.42, 0.24),
		"food": 0.0,
		"description": "Dry branches gathered from the forest floor.",
	},
	"stone": {
		"name": "Stone",
		"short": "Stone",
		"color": Color(0.62, 0.63, 0.6),
		"food": 0.0,
		"description": "A smooth river stone. Useful for tools and building.",
	},
}

const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const MAX_HUNGER := 100.0
const HUNGER_DRAIN_PER_SECOND := 0.055
const HEALTH_REGEN_PER_SECOND := 0.5

## Survival vitals.
var health := MAX_HEALTH
var stamina := MAX_STAMINA
var hunger := MAX_HUNGER

## item_id -> count
var inventory: Dictionary = {}

## id -> true for every landmark, vista or secret the player has found.
var discoveries: Dictionary = {}

## True while the player is actually in the world (not on the title screen).
var game_active := false

## Increments whenever a new game starts; future systems can use it to reset.
var session_id := 0

## User settings, applied by the HUD/camera/audio systems.
var settings := {
	"mouse_sensitivity": 0.0024,
	"invert_y": false,
	"master_volume": 0.9,
	"ambience_volume": 0.8,
	"sfx_volume": 0.85,
	"field_of_view": 72.0,
	"show_fps": false,
}

var _last_regen_tick := 0.0


func _ready() -> void:
	# Keep running on the title screen even if the world is paused, but the
	# hunger simulation is gated by game_active.
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	_reset_inventory()


func _process(delta: float) -> void:
	if not game_active:
		return
	# Hunger slowly falls. When starving, health drains.
	var previous_hunger := hunger
	hunger = maxf(0.0, hunger - HUNGER_DRAIN_PER_SECOND * delta)
	if previous_hunger > 0.0 and hunger <= 0.0:
		notify("You are starving. Find food.", "warning")
	if hunger <= 0.0:
		damage(2.0 * delta, false)
	# Slow natural regeneration when well fed.
	elif hunger > 45.0 and health < MAX_HEALTH:
		health = minf(MAX_HEALTH, health + HEALTH_REGEN_PER_SECOND * delta)
	if int(previous_hunger) != int(hunger):
		vitals_changed.emit()
	# Regenerate stamina after a short delay when not sprinting.
	_last_regen_tick += delta
	if stamina < MAX_STAMINA and _last_regen_tick > 0.8:
		stamina = minf(MAX_STAMINA, stamina + 16.0 * delta)
		vitals_changed.emit()


func reset_new_game() -> void:
	session_id += 1
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	hunger = MAX_HUNGER
	game_active = true
	discoveries.clear()
	_reset_inventory()
	vitals_changed.emit()
	inventory_changed.emit()


func end_game() -> void:
	game_active = false


func _reset_inventory() -> void:
	inventory.clear()
	for item_id in ITEMS:
		inventory[item_id] = 0


func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


func add_item(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	inventory[item_id] = get_item_count(item_id) + amount
	inventory_changed.emit()
	var data: Dictionary = ITEMS.get(item_id, {})
	if data.has("name"):
		notify("+%d %s" % [amount, data["name"]], "item")


func remove_item(item_id: String, amount: int = 1) -> bool:
	if get_item_count(item_id) < amount:
		return false
	inventory[item_id] = get_item_count(item_id) - amount
	inventory_changed.emit()
	return true


func has_item(item_id: String, amount: int = 1) -> bool:
	return get_item_count(item_id) >= amount


## Returns true if the item was edible and consumed.
func consume_item(item_id: String) -> bool:
	var data: Dictionary = ITEMS.get(item_id, {})
	if data.is_empty() or float(data.get("food", 0.0)) <= 0.0:
		return false
	if not remove_item(item_id, 1):
		notify("You have no %s." % data.get("short", item_id), "warning")
		return false
	hunger = minf(MAX_HUNGER, hunger + float(data["food"]))
	health = minf(MAX_HEALTH, health + 3.0)
	vitals_changed.emit()
	notify("You ate %s." % data.get("short", item_id), "item")
	AudioDirector.play_sfx("eat")
	return true


func use_stamina(amount: float) -> bool:
	if stamina <= 0.5:
		return false
	stamina = maxf(0.0, stamina - amount)
	_last_regen_tick = 0.0
	vitals_changed.emit()
	return true


func spend_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	_last_regen_tick = 0.0
	vitals_changed.emit()
	return true


func damage(amount: float, flash: bool = true) -> void:
	if not game_active or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	vitals_changed.emit()
	if flash:
		AudioDirector.play_sfx("hurt")
	if health <= 0.0:
		player_died.emit()


func heal(amount: float) -> void:
	health = minf(MAX_HEALTH, health + amount)
	vitals_changed.emit()


func notify(text: String, kind: String = "info") -> void:
	notification_requested.emit(text, kind)


## Records a discovery exactly once and lets the HUD celebrate it.
func discover(id: String, title: String, body: String = "") -> bool:
	if discoveries.has(id):
		return false
	discoveries[id] = true
	discovery_made.emit(id, title, body)
	notify("Discovered: %s" % title, "discovery")
	AudioDirector.play_sfx("discover", 1.0, -2.0)
	return true


func apply_settings() -> void:
	settings_changed.emit()
	save_settings()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for key in settings.keys():
		if config.has_section_key("settings", key):
			settings[key] = config.get_value("settings", key)


func save_settings() -> void:
	var config := ConfigFile.new()
	for key in settings.keys():
		config.set_value("settings", key, settings[key])
	config.save(SETTINGS_PATH)
