extends Node
## Global in-game clock.
##
## The world's DayNightCycle, weather, HUD and save system all read from this
## singleton. One in-game day lasts `day_length_minutes` real minutes.

signal time_changed(day: int, hour: float)
signal day_started(day: int)

## Real-world minutes for a full 24 hour cycle.
@export var day_length_minutes: float = 20.0

## 8:00 AM start - bright morning light with long shadows.
@export var start_hour: float = 8.0

var day: int = 1
var hour: float = 8.0
var running := true

var _last_emitted_minute := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	hour = start_hour


func _process(delta: float) -> void:
	if running and GameState.game_active:
		advance(delta)


func advance(delta: float) -> void:
	if day_length_minutes <= 0.01:
		return
	hour += delta * (24.0 / (day_length_minutes * 60.0))
	while hour >= 24.0:
		hour -= 24.0
		day += 1
		day_started.emit(day)
	var minute := int(hour * 60.0)
	if minute != _last_emitted_minute:
		_last_emitted_minute = minute
		time_changed.emit(day, hour)


func set_time(new_hour: float, new_day: int = -1) -> void:
	if new_day > 0:
		day = new_day
	hour = fposmod(new_hour, 24.0)
	_last_emitted_minute = -1
	time_changed.emit(day, hour)


func skip_hours(amount: float) -> void:
	hour += amount
	while hour >= 24.0:
		hour -= 24.0
		day += 1
		day_started.emit(day)
	_last_emitted_minute = -1
	time_changed.emit(day, hour)


func get_clock_string() -> String:
	var total_minutes := int(hour * 60.0)
	var hours := total_minutes / 60
	var minutes := total_minutes % 60
	return "%02d:%02d" % [hours, minutes]


func get_day_phase() -> String:
	if hour < 5.0:
		return "Night"
	elif hour < 7.5:
		return "Dawn"
	elif hour < 11.0:
		return "Morning"
	elif hour < 15.0:
		return "Midday"
	elif hour < 18.0:
		return "Afternoon"
	elif hour < 20.5:
		return "Dusk"
	return "Night"


## Sun elevation in degrees: 0 at sunrise/sunset, ~70 at noon, negative at night.
func get_sun_elevation() -> float:
	return sin((hour - 6.0) / 12.0 * PI) * 70.0


func get_sun_azimuth() -> float:
	return 90.0 - (hour - 6.0) * 15.0


func serialize() -> Dictionary:
	return {"day": day, "hour": hour}


func deserialize(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	hour = float(data.get("hour", start_hour))
	_last_emitted_minute = -1
	time_changed.emit(day, hour)
