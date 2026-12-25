extends Node
func _ready() -> void:
	var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(2.5).timeout
	for b in g.menu.box.get_children(): if b is Button or (b is Label and b.text.begins_with("章節")): b.visible = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/ms/cover.png"); get_tree().quit()
