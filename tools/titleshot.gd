extends Node
func _ready() -> void:
	add_child(load("res://scenes/Main.tscn").instantiate()); await get_tree().create_timer(2.5).timeout
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/0.jpg", 0.9); get_tree().quit()
