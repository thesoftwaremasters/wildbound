extends Node

## Runtime performance snapshot. Run with a display:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-driver opengl3 res://tests/perf_probe.tscn

func _ready() -> void:
	await get_tree().create_timer(6.0).timeout
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var draw_calls := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var objects := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var primitives := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var static_mem := Performance.get_monitor(Performance.MEMORY_STATIC)
	print("PERF fps=%.1f draw_calls=%d objects=%d primitives=%d static_mem_mb=%.1f" % [fps, draw_calls, objects, primitives, static_mem / 1048576.0])
	get_tree().quit()
