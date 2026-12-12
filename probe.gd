extends SceneTree
func _init() -> void:
	var terrain: WildTerrain = load("res://scenes/world/terrain.tscn").instantiate()
	root.add_child(terrain)
	await process_frame
	print("terrain global ", terrain.global_position)
	print("height_at 65,70 ", terrain._height_at(65.0, 70.0))
	for p in [Vector2(15, 60), Vector2(20, 60), Vector2(31, 60), Vector2(40, 60), Vector2(48, 60), Vector2(55, 60), Vector2(60, 65), Vector2(65, 70), Vector2(10, 60), Vector2(5, 60), Vector2(32, 58), Vector2(32, 62)]:
		print("%s h=%.2f slope=%.3f" % [p, terrain.get_height(p.x, p.y), terrain.get_slope(p.x, p.y)])
	quit()
