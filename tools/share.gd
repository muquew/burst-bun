extends "res://tools/icon.gd"
# 画分享图：xvfb-run godot --rendering-driver opengl3 --path . -s tools/share.gd
# 三张，都是 1280x640：docs/images/share.png 两种语言都有，发链接和 GitHub 预览用；另两张放在两份说明的最上面
var zh: Font = load("res://assets/fonts/kuaile.ttf")
var en: Font = load("res://assets/fonts/lilita.ttf")


# at 是正中
func _word(
	n: Node2D, f: Font, s: String, at: Vector2, z: int, c: Color, rot := 0.0, sc := 1.0
) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var p := Vector2(-w * 0.5, z * 0.36)
	n.draw_set_transform(at + Vector2(0, z * 0.06), rot, Vector2(sc, sc))
	n.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * 0.26), INK)
	n.draw_set_transform(at, rot, Vector2(sc, sc))
	n.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * 0.26), INK)
	n.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
	n.draw_set_transform(Vector2.ZERO)


# 正在开炮的那只，瘦
func _thin(n: Node2D, c: Vector2, r: float) -> void:
	for k in [-1, 1]:
		_ell(n, c + Vector2(k * 0.42, 0.92) * r, Vector2(0.27, 0.17) * r, INK)
	_ell(n, c, Vector2(1.06, 1.12) * r, INK)
	_ell(n, c, Vector2(0.96, 1.02) * r, Color("fff3dc"))
	_ell(n, c + Vector2(-0.42, -0.52) * r, Vector2(0.24, 0.14) * r, Color.WHITE, -0.6)
	for k in [-1, 1]:
		var e := c + Vector2(0.22 + k * 0.32, -0.10) * r
		_ell(n, e, Vector2(0.13, 0.19) * r, INK)
		n.draw_circle(e + Vector2(0.02, -0.07) * r, 0.055 * r, Color.WHITE)
		_bar(n, e + Vector2(-k * 0.12, -0.24) * r, e + Vector2(k * 0.14, -0.36) * r, r * 0.10, INK)
		_ell(
			n,
			c + Vector2(0.22 + k * 0.56, 0.22) * r,
			Vector2(0.13, 0.085) * r,
			Color(0.98, 0.45, 0.38, 0.62)
		)
	_ell(n, c + Vector2(0.27, 0.36) * r, Vector2(0.17, 0.19) * r, INK)
	_ell(n, c + Vector2(0.27, 0.43) * r, Vector2(0.10, 0.09) * r, Color("e4555c"))


func card(file: String, lang: String) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(2560, 1280)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var all := Node2D.new()
	all.scale = Vector2(2, 2)
	v.add_child(all)
	var b := Node2D.new()
	all.add_child(b)
	var big := Vector2(952, 420)
	var c := big - Vector2(0, 230)
	b.draw.connect(
		func():
			b.draw_rect(Rect2(0, 0, 1280, 640), Color("cf2f1b"))
			for i in 18:
				var a := TAU * i / 18 + 0.06
				b.draw_colored_polygon(
					PackedVector2Array(
						[
							c,
							c + Vector2.from_angle(a) * 1700,
							c + Vector2.from_angle(a + TAU / 36) * 1700
						]
					),
					Color("f0562a")
				)
	)
	bun(all, big, 292)
	var t := Node2D.new()
	all.add_child(t)
	t.draw.connect(
		func():
			var k := [
				[246, 536, 15], [322, 512, 20], [410, 494, 26], [512, 482, 33], [622, 480, 40]
			]  # 一炮比一炮近、一炮比一炮大
			for q in k:
				var p := Vector2(q[0], q[1])
				for i in 3:
					_bar(
						t,
						p - Vector2(q[2] * 1.5 + i * 3, (i - 1) * q[2] * 0.62),
						p - Vector2(q[2] * (2.2 + (i % 2) * 0.5), (i - 1) * q[2] * 0.62),
						5,
						Color(1, 0.9, 0.7, 0.8)
					)
			for q in k:
				var p := Vector2(q[0], q[1])
				t.draw_circle(p, q[2] + 7, INK)
				t.draw_circle(p, q[2], Color("fff3dc"))
				t.draw_circle(p + Vector2(-0.3, -0.35) * q[2], q[2] * 0.24, Color.WHITE)
			_thin(t, Vector2(142, 532), 62)
			if lang == "en":
				_word(t, en, "BURST", Vector2(330, 130), 176, Color("fff3dc"), -0.05)
				_word(t, en, "BUN", Vector2(356, 290), 196, FILL, 0.04)
				_word(t, en, "Stuff them till they burst", Vector2(330, 420), 44, Color("fff3dc"))
			else:
				var y := 176.0 if lang == "zh" else 154.0
				var z := 230 if lang == "zh" else 204
				_word(t, zh, "撑", Vector2(330 - z * 0.5, y), z, Color("fff3dc"), -0.07)
				_word(t, zh, "爆", Vector2(330 + z * 0.5, y), z, FILL, 0.07, 1.08)
				if lang == "zh":
					_word(t, zh, "子弹是你身上的肉", Vector2(330, 342), 50, Color("fff3dc"))
					_word(t, zh, "喂胖他，撑爆他", Vector2(330, 412), 50, Color("fff3dc"))
				else:
					_word(t, en, "BURST BUN", Vector2(330, 318), 88, Color("fff3dc"))
					_word(t, zh, "喂胖他，撑爆他", Vector2(330, 408), 44, Color("fff3dc"))
	)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(1280, 640, Image.INTERPOLATE_LANCZOS)
	im.save_png("res://docs/images/" + file)
	v.queue_free()


func go() -> void:
	await card("share.png", "")
	await card("zh/banner.png", "zh")
	await card("en/banner.png", "en")
	quit()
