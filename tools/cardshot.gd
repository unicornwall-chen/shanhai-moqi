extends Node
## 全部卡面一覽：godot --path . res://tools/cardshot.tscn -- 輸出資料夾
func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]; await get_tree().create_timer(0.3).timeout
	var bg := ColorRect.new(); bg.color = Color("3b2a2c"); bg.size = Vector2(1920, 1080); add_child(bg); var k := 0
	for id in Db.order:
		var c := TextureRect.new(); c.texture = Cards.tex(id); c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; c.size = Vector2(156, 215); c.position = Vector2(16 + (k % 12) * 158, 16 + int(k / 12) * 262); c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; add_child(c); k += 1
	await get_tree().create_timer(1.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(out + "/cards.jpg", 0.92); get_tree().quit()
