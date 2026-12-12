extends Node

## QA utility: captures the title screen for layout review.

func _ready() -> void:
	get_window().size = Vector2i(1600, 900)
	var title = load("res://scenes/ui/title.tscn").instantiate()
	add_child(title)
	await get_tree().create_timer(2.2).timeout
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://docs/screenshots/00_title.png"))
	print("Captured title")
	get_tree().quit()
