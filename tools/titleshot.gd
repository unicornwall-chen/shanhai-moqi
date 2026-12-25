extends Node
## 標題動畫逐格截圖：-- 輸出資料夾 [動畫秒數,…]（99＝演完）
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var g = load("res://scenes/Main.tscn").instantiate(); add_child(g); await get_tree().create_timer(0.5).timeout
	var ti: InkTitle = g.menu.box.get_children().filter(func(c): return c is InkTitle)[0]; ti.set_process(false); var i := 0
	for x in (a[1] if a.size() > 1 else "0.3,0.5,0.6,0.8,1.2,1.9,2.6,3.4,99").split(","):
		if float(x) > 90.0: ti._end(); await get_tree().create_timer(2.5).timeout
		else: ti.t = float(x); ti._step()
		for k in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/t%d.jpg" % [a[0], i], 0.92); i += 1
	get_tree().quit()
