class_name Hud
extends Control
# 两根体重条、局数、摇杆。体重条的长度就是皮能撑多大，憋回去一次就短一截。

var stage: Stage
var ctl: Controls
var wins := [0, 0]
var need := 2
var names := ["", ""]
var duo := false
var show_m := [100.0, 100.0]
var show_l := [170.0, 170.0]
var hint := ""
var hint_t := 0.0
var touch_help := 0.0
var task := {}                 # 教学里正在做的事
var adds := [{}, {}]           # 流水席两边各带了什么配料
var time := 0.0

func _process(dt: float) -> void:
	time += dt; hint_t = maxf(0, hint_t - dt); touch_help = maxf(0, touch_help - dt)
	if stage.sim:
		for i in 2: show_m[i] = lerpf(show_m[i], stage.sim.blobs[i].m, 1 - exp(-10 * dt)); show_l[i] = lerpf(show_l[i], stage.sim.blobs[i].limit, 1 - exp(-6 * dt))
	queue_redraw()

func bar(i: int, o: Vector2, w: float, rev: bool) -> void:
	var b := stage.sim.blobs[i]; var h := 34.0; var full: float = w * minf(1, show_l[i] / 212.0); var f := clampf(show_m[i] / show_l[i], 0, 1); var s := -1.0 if rev else 1.0
	var y := o.y + 50
	var r := func(x0: float, x1: float, yy: float, hh: float, c: Color) -> void:
		var a := minf(o.x + s * x0, o.x + s * x1); var sb := StyleBoxFlat.new(); sb.bg_color = c; sb.set_corner_radius_all(int(hh / 2)); draw_style_box(sb, Rect2(a, yy, absf(x1 - x0), hh))
	var plate := StyleBoxFlat.new(); plate.bg_color = Color(.16, .05, .04, .62); plate.set_corner_radius_all(22); draw_style_box(plate, Rect2(o.x - 18 if not rev else o.x - w - 18, o.y - 14, w + 36, 116.0 if w > 420 else 150.0))
	r.call(-6.0, full + 6, y - 6, h + 12, UI.INK); r.call(0.0, full, y, h, Color("6b3a2c"))
	var c := Color("fff1d6").lerp(Color("ffb52e"), smoothstep(.5, .75, f)).lerp(Color("ff3a22"), smoothstep(.75, .97, f))
	if b.over > 0: c = Color.WHITE if fmod(time, .16) < .08 else Color("ff3a22")
	r.call(0.0, maxf(h, full * f), y, h, c); r.call(8.0, maxf(h, full * f) - 8, y + 6, 6.0, Color(1, 1, 1, .45))
	UI.text(self, Vector2(o.x, o.y + 32), names[i], 36, UI.PAPER, 1 if rev else -1)
	var nx: float = o.x + s * (UI.font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 30)
	for k in need: var p := Vector2(nx + s * k * 38, o.y + 20); draw_circle(p, 16, UI.INK, true, -1, true); draw_circle(p, 11, UI.YOLK if k < wins[i] else Color("6b3a2c"), true, -1, true)
	# 窄屏上名字和体重挤一行会叠，体重挪到条下面
	UI.text(self, Vector2(o.x + s * full, o.y + 34) if w > 420 else Vector2(o.x, o.y + 126), "%d 克" % roundi(show_m[i]), 32, c, (-1 if rev else 1) if w > 420 else (1 if rev else -1))

func _draw() -> void:
	if stage.sim == null or stage.cfg.get("demo", false): return
	var v := size; var port := v.y > v.x
	if port and duo: # 两人面对面坐，上面那条倒过来给对面的人看
		bar(0, Vector2(40, v.y - 116), v.x - 80, false); draw_set_transform(Vector2(v.x, 116), PI); bar(1, Vector2(40, 0), v.x - 80, false); draw_set_transform(Vector2.ZERO)
	elif port: bar(0, Vector2(36, 26), v.x * .5 - 100, false); bar(1, Vector2(v.x - 36, 26), v.x * .5 - 100, true)
	else: bar(0, Vector2(44, 20), v.x * .5 - 130, false); bar(1, Vector2(v.x - 44, 20), v.x * .5 - 130, true)
	for i in 2: # 配料排在体重条下面，叠了几层就标几
		var x := (44.0 if i == 0 else v.x - 44.0) if not port else (36.0 if i == 0 else v.x - 36.0); var y := 130.0 if not port else 178.0; var s := 1.0 if i == 0 else -1.0; var q := 0
		for id in adds[i]:
			var p := Vector2(x + s * (22 + (q % 7) * 50), y + (q / 7) * 52); Art.add(self, id, p, 21)
			if adds[i][id] > 1: UI.text(self, p + Vector2(17, 24), str(adds[i][id]), 26, UI.YOLK)
			q += 1
	if not task.is_empty():
		var sz := 44 if not port else 40; var w: float = UI.font.get_string_size(task.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 80; var y := v.y - 74.0 if not port else 250.0; draw_style_box(UI.box(UI.PAPER, 30, 5), Rect2(v.x / 2 - w / 2, y - 58, w, 88)); draw_string(UI.font, Vector2(v.x / 2 - w / 2 + 40, y), task.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UI.INK)
		for k in task.need: var p := Vector2(v.x / 2 + (k - (task.need - 1) * .5) * 46, y - 88); draw_circle(p, 18, UI.INK, true, -1, true); draw_circle(p, 13, UI.YOLK if k < task.n else Color("6b3a2c"), true, -1, true)
	for k in ctl.touches:
		var t: Dictionary = ctl.touches[k]; var at: Vector2 = t.start - position; var to: Vector2 = t.pos - position; var a := Color(1, 1, 1, .26); draw_circle(at, Controls.STICK, a); draw_arc(at, Controls.STICK, 0, TAU, 40, Color(1, 1, 1, .7), 5, true); draw_circle(at + (to - at).limit_length(Controls.STICK), 34, Color(1, 1, 1, .85), true, -1, true)
	if touch_help > 0 and ctl.touches.is_empty():
		var a := minf(1, touch_help) * (.75 + .25 * sin(time * 5)); var spots := [[Vector2(v.x * (.78 if ctl.swap else .22), v.y - 190), "走"], [Vector2(v.x * (.22 if ctl.swap else .78), v.y - 190), "打"]]
		for s in spots: draw_circle(s[0], 82, Color(1, 1, 1, .22 * a)); draw_arc(s[0], 82, 0, TAU, 40, Color(1, 1, 1, .8 * a), 6, true); UI.text(self, s[0] + Vector2(0, 20), s[1], 58, Color(1, 1, 1, a), 0, 0)
	if hint_t > 0 and task.is_empty():
		var a := minf(1, hint_t * 3); var y := 226.0 if port else v.y - 60; var sz := 46; var w := UI.font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 80; var sb := UI.box(Color(UI.PAPER, a), 30, 5); sb.border_color = Color(UI.INK, a); draw_style_box(sb, Rect2(v.x / 2 - w / 2, y - 56, w, 84)); draw_string(UI.font, Vector2(v.x / 2 - w / 2 + 40, y), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(UI.INK, a))
