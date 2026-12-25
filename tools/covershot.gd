extends Node
## 分享縮圖 web/cover.jpg 的原圖：只留標題與角色。-- 輸出檔名.png
func _ready() -> void:
	InkTitle.shown = true; var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(2.5).timeout
	for c in g.menu.box.get_children(): if not c is InkTitle: c.visible = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); get_tree().quit()
