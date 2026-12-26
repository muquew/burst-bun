extends SceneTree
# 画应用图标：xvfb-run godot --rendering-driver opengl3 --path . -s tools/icon.gd
func _initialize() -> void: Ink.setup(root); go.call_deferred()

func shot(n: String, px: int, bg: bool, blob: bool, r: float) -> void:
	var v := SubViewport.new(); v.size = Vector2i(1024, 1024); v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	if bg:
		var b := Node2D.new(); v.add_child(b)
		b.draw.connect(func():
			b.draw_rect(Rect2(0, 0, 1024, 1024), Color("d8371f"))
			for i in 14: # 炸开的光
				var a := TAU * i / 14 + .1; b.draw_colored_polygon(PackedVector2Array([Vector2(512, 512), Vector2(512, 512) + Vector2.from_angle(a) * 900, Vector2(512, 512) + Vector2.from_angle(a + TAU / 28) * 900]), Color("ef5a2c")))
	if blob:
		var o := Node2D.new(); v.add_child(o); o.draw.connect(func(): o.draw_circle(Vector2(512, 520), r * 1.055, Color("3a1712"), true, -1, true)) # 描粗边，缩小了也清楚
		var s := BlobView.new().init(Data.CHARS[0]); v.add_child(s); s.position = Vector2(512, 520); s.aim = Vector2(0, .25); s.rd = r; s.fat = .8; s.over = .0; s.blink = 9; s.time = 1.1
		s.amp = Vector4.ZERO; s.animate(.0001, r)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); im.resize(px, px, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/icon/%s.png" % n); v.queue_free()

func go() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/icon")
	await shot("icon", 512, true, true, 350); await shot("launcher", 192, true, true, 330)
	await shot("fore", 432, false, true, 262); await shot("back", 432, true, false, 0) # 安卓自适应图标，四周会被裁
	quit()
