extends Node
## Central audio routing for WILDBOUND.
##
## Handles one-shot 2D/3D sound effects, bus volumes and gracefully tolerates
## missing optional assets (for example while a sound designer iterates).
## Continuous ambience is owned by scenes/environment/ambience.tscn.

const SFX_PATHS := {
	"ui_click": "res://assets/audio/ui_click.ogg",
	"ui_hover": "res://assets/audio/ui_hover.ogg",
	"footstep_grass_1": "res://assets/audio/footstep_grass_1.ogg",
	"footstep_grass_2": "res://assets/audio/footstep_grass_2.ogg",
	"footstep_grass_3": "res://assets/audio/footstep_grass_3.ogg",
	"footstep_grass_4": "res://assets/audio/footstep_grass_4.ogg",
	"footstep_water": "res://assets/audio/footstep_water.ogg",
	"jump": "res://assets/audio/jump.ogg",
	"land": "res://assets/audio/land.ogg",
	"pickup": "res://assets/audio/pickup.ogg",
	"eat": "res://assets/audio/eat.ogg",
	"hurt": "res://assets/audio/hurt.ogg",
	"fire_light": "res://assets/audio/fire_light.ogg",
	"discover": "res://assets/audio/discover.ogg",
	"error": "res://assets/audio/error.ogg",
	"sleep": "res://assets/audio/sleep.ogg",
}

const FOOTSTEP_KEYS := [
	"footstep_grass_1", "footstep_grass_2", "footstep_grass_3", "footstep_grass_4"
]

var _sfx: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index := 0
var _last_footstep := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_sounds()
	_create_pool()
	GameState.settings_changed.connect(apply_settings)
	apply_settings()


func _load_sounds() -> void:
	for key in SFX_PATHS:
		var path: String = SFX_PATHS[key]
		if not ResourceLoader.exists(path):
			continue
		var stream: Resource = load(path)
		if stream is AudioStream:
			if stream is AudioStreamOggVorbis:
				stream.loop = false
			_sfx[key] = stream


func _create_pool() -> void:
	for i in 8:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		_pool.append(player)


func apply_settings() -> void:
	var master: float = clampf(float(GameState.settings.get("master_volume", 0.9)), 0.0, 1.0)
	var ambience: float = clampf(float(GameState.settings.get("ambience_volume", 0.8)), 0.0, 1.0)
	var sfx: float = clampf(float(GameState.settings.get("sfx_volume", 0.85)), 0.0, 1.0)
	_set_bus_linear("Master", master)
	_set_bus_linear("Ambience", ambience)
	_set_bus_linear("SFX", sfx)
	_set_bus_linear("UI", sfx)


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)))


func play_sfx(key: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(key)
	if stream == null:
		return
	var player := _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func play_ui(key: String = "ui_click") -> void:
	var stream: AudioStream = _sfx.get(key)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "UI"
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func play_footstep(is_water: bool = false) -> void:
	if is_water:
		play_sfx("footstep_water", randf_range(0.92, 1.06), -6.0)
		return
	var index := randi() % FOOTSTEP_KEYS.size()
	if index == _last_footstep:
		index = (index + 1) % FOOTSTEP_KEYS.size()
	_last_footstep = index
	play_sfx(FOOTSTEP_KEYS[index], randf_range(0.9, 1.1), -5.0)


func play_3d(key: String, position: Vector3, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(key)
	if stream == null:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = "SFX"
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.unit_size = 12.0
	player.max_distance = 60.0
	scene.add_child(player)
	player.global_position = position
	player.finished.connect(player.queue_free)
	player.play()
