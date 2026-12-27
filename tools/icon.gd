extends SceneTree
# 画应用图标：xvfb-run godot --rendering-driver opengl3 --path . -s tools/icon.gd
# 一只胖到把图标撑满的包子，顶上的褶子已经被馅顶开了。每种用处的底、圆角、留边不一样，都从这里出
const INK := Color("3a1712")
const FILL := Color("ffb52e")
const BODY := """shader_type canvas_item;

uniform float n = 2.7;
uniform vec2 half_px = vec2(400.0);
uniform float line = 26.0;
uniform bool mono = false;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * 1.15;
	float f = pow(pow(abs(p.x), n) + pow(abs(p.y), n), 1.0 / n);
	float d = (f - 1.0) * min(half_px.x, half_px.y);
	float a = 1.0 - smoothstep(-1.0, 1.0, d);
	float in_ = 1.0 - smoothstep(-1.0, 1.0, d + line);
	float low = smoothstep(-0.15, 1.15, p.y * 0.8 + f * f * 0.42);
	vec3 c = mix(vec3(1.0, 0.965, 0.885), vec3(0.955, 0.76, 0.56), low);
	float edge = smoothstep(0.80, 1.02, f) * 0.55 * smoothstep(-0.9, 0.5, p.y);
	c = mix(c, vec3(0.90, 0.62, 0.42), edge);
	float shine = length((p - vec2(-0.52, -0.50)) * vec2(1.0, 1.5));
	c = mix(c, vec3(1.0), 0.85 * smoothstep(0.30, 0.0, shine));
	COLOR = mono ? vec4(1.0, 1.0, 1.0, a) : vec4(mix(vec3(0.227, 0.09, 0.07), c, in_), a);
}"""


func _initialize() -> void:
	go.call_deferred()


# half 半宽、at 中心（都按 1024 的画布）；round 圆角占边长几成；bg、bun 要不要底和包子；mono 单色
func shot(n: String, px: int, o: Dictionary) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(2048, 2048)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var all := Node2D.new()
	all.scale = Vector2(2, 2)
	v.add_child(all)
	var h: float = o.get("half", 490.0)
	var at: Vector2 = o.get("at", Vector2(512, 640))
	var mono: bool = o.get("mono", false)
	if o.get("bg", true):
		var b := Node2D.new()
		all.add_child(b)
		var c := at - Vector2(0, h * 0.8)
		b.draw.connect(
			func():
				b.draw_rect(Rect2(0, 0, 1024, 1024), Color("cf2f1b"))
				for i in 16:
					var a := TAU * i / 16 + 0.1
					b.draw_colored_polygon(
						PackedVector2Array(
							[
								c,
								c + Vector2.from_angle(a) * 1500,
								c + Vector2.from_angle(a + TAU / 32) * 1500
							]
						),
						Color("f0562a")
					)
		)
	if o.get("bun", true):
		bun(all, at, h, mono)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(px, px, Image.INTERPOLATE_LANCZOS)
	if mono:  # 黑的地方镂空，颜色由手机按壁纸来配
		for y in px:
			for x in px:
				var c := im.get_pixel(x, y)
				im.set_pixel(x, y, Color(1, 1, 1, c.a * c.r))
	if o.get("round", 0.0) > 0:
		var q: float = o.round * px
		for y in px:
			for x in px:
				var e := (
					Vector2(absf(x + 0.5 - px * 0.5), absf(y + 0.5 - px * 0.5))
					- Vector2.ONE * (px * 0.5 - q)
				)
				var d := Vector2(maxf(e.x, 0), maxf(e.y, 0)).length() + minf(maxf(e.x, e.y), 0) - q
				if d > -1:
					var c := im.get_pixel(x, y)
					c.a *= clampf(0.5 - d, 0, 1)
					im.set_pixel(x, y, c)
	im.save_png("res://assets/icon/%s.png" % n)
	v.queue_free()


# 快撑爆的那只，h 是半宽
func bun(p: Node2D, at: Vector2, h: float, mono := false) -> void:
	var s := Node2D.new()
	s.position = at
	p.add_child(s)
	s.draw.connect(func(): _spurt(s, h, mono))
	var tall := h * 0.93
	var r := ColorRect.new()
	r.size = Vector2(h, tall) * 2 * 1.15
	r.position = at - r.size / 2
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = BODY
	m.set_shader_parameter("half_px", Vector2(h, tall))
	m.set_shader_parameter("line", h * 0.058)
	m.set_shader_parameter("mono", mono)
	r.material = m
	p.add_child(r)
	var f := Node2D.new()
	f.position = at
	p.add_child(f)
	f.draw.connect(func(): _face(f, h, mono))


# 从口子里往外喷的馅：几股粗的，外加甩出去的几滴
func _spurt(n: Node2D, h: float, mono: bool) -> void:
	var jets := [
		[-0.95, 0.54, 0.10],
		[-0.46, 0.61, 0.115],
		[0.04, 0.68, 0.13],
		[0.50, 0.60, 0.11],
		[1.0, 0.53, 0.095],
	]
	var drops := [
		[-1.12, 0.74, 0.06], [-0.70, 0.86, 0.05], [0.76, 0.84, 0.058], [1.16, 0.72, 0.053]
	]
	var c := Vector2(0, -0.55) * h
	for ply in [2] if mono else [0, 1, 2]:
		var col: Color = [INK, FILL, Color(1, 0.93, 0.68)][ply] if not mono else Color.WHITE
		var fat: float = [0.045, 0.0, 0.0][ply]
		for q in jets:
			var d := Vector2.from_angle(-PI / 2 + q[0])
			var tip: Vector2 = c + d * q[1] * h
			if ply == 2 and not mono:
				_ell(
					n,
					tip + Vector2(-0.03, -0.03) * h,
					Vector2(q[2] * 0.42, q[2] * 0.26) * h,
					col,
					-0.6
				)
				continue
			for t in 25:
				var u := t / 24.0
				n.draw_circle(
					c.lerp(tip, u),
					(
						(
							(
								lerpf(0.17, q[2] * 0.62, sin(u * PI * 0.5))
								if u < 0.8
								else lerpf(q[2] * 0.66, q[2], (u - 0.8) * 5)
							)
							* h
						)
						+ fat * h
					),
					col
				)
		for q in drops:
			var d := Vector2.from_angle(-PI / 2 + q[0])
			var o: Vector2 = c + d * q[1] * h
			if ply == 2 and not mono:
				continue
			for t in 9:
				n.draw_circle(o - d * h * 0.09 * t / 8.0, (q[2] * (1 - t / 11.0) + fat) * h, col)


func _ell(n: Node2D, c: Vector2, r: Vector2, col: Color, rot := 0.0) -> void:
	n.draw_set_transform(c, rot, Vector2(1, r.y / r.x))
	n.draw_circle(Vector2.ZERO, r.x, col)
	n.draw_set_transform(Vector2.ZERO)


func _bar(n: Node2D, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	n.draw_line(a, b, col, w)
	n.draw_circle(a, w / 2, col)
	n.draw_circle(b, w / 2, col)


func _face(n: Node2D, h: float, mono: bool) -> void:
	var ink := Color(0, 0, 0, 0) if mono else INK
	var rip := PackedVector2Array()
	for q in [
		[-0.30, -0.93],
		[-0.36, -0.88],
		[-0.25, -0.70],
		[-0.15, -0.80],
		[-0.03, -0.58],
		[0.07, -0.76],
		[0.17, -0.66],
		[0.27, -0.82],
		[0.36, -0.88],
		[0.30, -0.93],
		[0.13, -0.97],
		[-0.13, -0.97],
	]:
		rip.append(Vector2(q[0], q[1]) * h)
	n.draw_colored_polygon(rip, FILL if not mono else Color.WHITE)  # 撕开的口子
	for i in range(1, 8):
		_bar(
			n,
			rip[i],
			rip[i + 1],
			h * (0.05 if not mono else 0.07),
			INK if not mono else Color.BLACK
		)
	if not mono:
		# 绷出来的褶子
		for q in [
			[-0.52, -0.80, -0.70, -0.60],
			[0.52, -0.80, 0.70, -0.60],
			[-0.44, -0.70, -0.53, -0.52],
			[0.44, -0.72, 0.53, -0.54],
		]:
			_bar(
				n,
				Vector2(q[0], q[1]) * h,
				Vector2(q[2], q[3]) * h,
				h * 0.03,
				Color(0.74, 0.45, 0.30, 0.8)
			)
		for k in [-1, 1]:
			_ell(
				n,
				Vector2(k * 0.66, 0.31) * h,
				Vector2(0.17, 0.115) * h,
				Color(0.98, 0.45, 0.38, 0.62)
			)
	var look := Vector2(0.02, -0.06) * h
	for k in [-1, 1]:
		var e := Vector2(k * 0.315, -0.04) * h
		var r := 0.235 * h
		if mono:
			n.draw_circle(e, r * 0.9, Color.BLACK)
			n.draw_circle(e + look, r * 0.42, Color.WHITE)
			_bar(
				n,
				e + Vector2(-k * 0.12, -0.375) * h,
				e + Vector2(k * 0.12, -0.305) * h,
				h * 0.075,
				Color.BLACK
			)
			continue
		n.draw_circle(e, r + h * 0.036, ink)
		n.draw_circle(e, r, Color.WHITE)
		n.draw_circle(e + look, r * 0.40, ink)
		n.draw_circle(e + look + Vector2(-0.05, -0.06) * h, r * 0.16, Color.WHITE)
		_bar(
			n, e + Vector2(-k * 0.12, -0.375) * h, e + Vector2(k * 0.12, -0.305) * h, h * 0.062, ink
		)  # 八字眉
	# 咬着牙憋
	var m := Vector2(0, 0.42) * h
	var w := Vector2(0.27, 0.10) * h
	if mono:
		_bar(n, m - Vector2(w.x - w.y, 0), m + Vector2(w.x - w.y, 0), w.y * 2, Color.BLACK)
		n.draw_line(m - Vector2(w.x, 0), m + Vector2(w.x, 0), Color.WHITE, h * 0.034)
		for i in 3:
			var x := (i - 1) * w.x * 0.52
			n.draw_line(m + Vector2(x, -w.y), m + Vector2(x, w.y), Color.WHITE, h * 0.034)
		return
	_bar(n, m - Vector2(w.x - w.y, 0), m + Vector2(w.x - w.y, 0), (w.y + h * 0.036) * 2, ink)
	_bar(n, m - Vector2(w.x - w.y, 0), m + Vector2(w.x - w.y, 0), w.y * 2, Color.WHITE)
	for i in 3:
		var x := (i - 1) * w.x * 0.52
		n.draw_line(m + Vector2(x, -w.y), m + Vector2(x, w.y), ink, h * 0.026)
	n.draw_line(m - Vector2(w.x - w.y * 0.4, 0), m + Vector2(w.x - w.y * 0.4, 0), ink, h * 0.026)


func go() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/icon")
	# Windows、浏览器标签、安卓 7
	await shot("icon", 512, {round = 0.2})
	# 苹果桌面，圆角由系统切
	await shot("full", 512, {})
	# 装到安卓桌面的网页，四周会被裁成各种形状
	await shot("mask", 512, {half = 385.0, at = Vector2(512, 600)})
	# 安卓 8 起分两层，只看得见中间三分之二
	await shot("fore", 432, {bg = false, half = 292.0, at = Vector2(512, 566)})
	await shot("back", 432, {bun = false, half = 292.0, at = Vector2(512, 566)})
	# 安卓 13 的单色主题图标
	await shot("mono", 432, {bg = false, mono = true, half = 292.0, at = Vector2(512, 566)})
	quit()
