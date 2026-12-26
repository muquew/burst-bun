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


# 分三层：底板和名字变了才重画；体重条和摇杆每帧画，但都合成一次；体重数字变了才写。
var base := Control.new()
var bars := Control.new()
var nums := Control.new()
const TIPS := { hit = ["打中他，他就胖。胖到撑不住就爆", 5], fat = ["你快撑了！多开几炮减减肥", 4], over = ["一秒内把肉吐出去，还能憋回来！", 3], empty = ["没肉了，去地上捡点吃", 4], catch = ["嘴里含着他的炮，松手还给他！", 4] }
var tip := Control.new()       # 冒出来的提示，靠整体透明度淡掉
var kb := 0
var kn := 0
var said := ""

func _ready() -> void:
	Ink.use(bars); base.draw.connect(_base); bars.draw.connect(_bars); nums.draw.connect(_nums); tip.draw.connect(_tip)
	for n in [base, bars, nums, tip]: n.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(n)

func _off() -> bool: return stage.sim == null or stage.cfg.get("demo", false)

func _process(dt: float) -> void:
	time += dt; hint_t = maxf(0, hint_t - dt); touch_help = maxf(0, touch_help - dt)
	if not is_visible_in_tree() or _off(): return
	for i in 2: show_m[i] = lerpf(show_m[i], stage.sim.blobs[i].m, 1 - exp(-10 * dt)); show_l[i] = lerpf(show_l[i], stage.sim.blobs[i].limit, 1 - exp(-6 * dt))
	var a := hash([size, wins, names, need, duo, adds, task]); if a != kb: kb = a; kn = 0; base.queue_redraw()
	var b := hash([roundi(show_m[0]), roundi(show_m[1]), roundi(show_l[0]), roundi(show_l[1]), stage.sim.blobs[0].over > 0 and _blink(), stage.sim.blobs[1].over > 0 and _blink(), touch_help > 0 and ctl.touches.is_empty()]); if b != kn: kn = b; nums.queue_redraw()
	bars.queue_redraw(); tip.modulate.a = minf(1, hint_t * 3) if task.is_empty() else 0.0; tip.visible = tip.modulate.a > 0
	if tip.visible and said != hint + str(size): said = hint + str(size); tip.queue_redraw()

func _blink() -> bool: return fmod(time, .16) < .08

# 每边的条：起点、多宽、往哪边长。两人面对面坐时，上面那条倒过来给对面的人看
func _sides() -> Array:
	var v := size
	if v.y > v.x and duo: return [[Vector2(40, v.y - 116), v.x - 80, false, Transform2D()], [Vector2(40, 0), v.x - 80, false, Transform2D(PI, Vector2(v.x, 116))]]
	if v.y > v.x: return [[Vector2(36, 26), v.x * .5 - 100, false, Transform2D()], [Vector2(v.x - 36, 26), v.x * .5 - 100, true, Transform2D()]]
	return [[Vector2(44, 20), v.x * .5 - 130, false, Transform2D()], [Vector2(v.x - 44, 20), v.x * .5 - 130, true, Transform2D()]]

func _tint(i: int) -> Color:
	if stage.sim.blobs[i].over > 0: return Color.WHITE if _blink() else Color("ff3a22")
	var f := clampf(show_m[i] / show_l[i], 0, 1); return Color("fff1d6").lerp(Color("ffb52e"), smoothstep(.5, .75, f)).lerp(Color("ff3a22"), smoothstep(.75, .97, f))

func _base() -> void:
	if _off(): return
	var v := size; var port := v.y > v.x; var q := _sides()
	for i in 2:
		var o: Vector2 = q[i][0]; var w: float = q[i][1]; var rev: bool = q[i][2]; var s := -1.0 if rev else 1.0; base.draw_set_transform_matrix(q[i][3])
		var plate := StyleBoxFlat.new(); plate.bg_color = Color(.16, .05, .04, .62); plate.set_corner_radius_all(22); base.draw_style_box(plate, Rect2(o.x - 18 if not rev else o.x - w - 18, o.y - 14, w + 36, 116.0 if w > 420 else 150.0))
		UI.text(base, Vector2(o.x, o.y + 32), names[i], 36, UI.PAPER, 1 if rev else -1); var nx: float = o.x + s * (UI.font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 30)
		for k in need: var p := Vector2(nx + s * k * 38, o.y + 20); base.draw_circle(p, 16, UI.INK, true, -1, true); base.draw_circle(p, 11, UI.YOLK if k < wins[i] else Color("6b3a2c"), true, -1, true)
	base.draw_set_transform(Vector2.ZERO)
	for i in 2: # 配料排在体重条下面，叠了几层就标几
		var x := (44.0 if i == 0 else v.x - 44.0) if not port else (36.0 if i == 0 else v.x - 36.0); var y := 130.0 if not port else 178.0; var s := 1.0 if i == 0 else -1.0; var k := 0
		for id in adds[i]:
			var p := Vector2(x + s * (22 + (k % 7) * 50), y + (k / 7) * 52); Art.add(base, id, p, 21)
			if adds[i][id] > 1: UI.text(base, p + Vector2(17, 24), str(adds[i][id]), 26, UI.YOLK)
			k += 1
	if not task.is_empty():
		var sz := 44 if not port else 40; var w: float = UI.font.get_string_size(task.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 80; var y := v.y - 74.0 if not port else 250.0; base.draw_style_box(UI.box(UI.PAPER, 30, 5), Rect2(v.x / 2 - w / 2, y - 58, w, 88)); base.draw_string(UI.font, Vector2(v.x / 2 - w / 2 + 40, y), task.s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UI.INK)
		for k in task.need: var p := Vector2(v.x / 2 + (k - (task.need - 1) * .5) * 46, y - 88); base.draw_circle(p, 18, UI.INK, true, -1, true); base.draw_circle(p, 13, UI.YOLK if k < task.n else Color("6b3a2c"), true, -1, true)

func _spots() -> Array: return [[Vector2(size.x * (.78 if ctl.swap else .22), size.y - 190), "走"], [Vector2(size.x * (.22 if ctl.swap else .78), size.y - 190), "打"]]

func _bars() -> void:
	if _off(): return
	var q := _sides(); var n := bars
	for i in 2:
		var o: Vector2 = q[i][0]; var w: float = q[i][1]; var rev: bool = q[i][2]; var h := 34.0; var y := o.y + 50; var full: float = w * minf(1, show_l[i] / 212.0); var on := maxf(h, full * clampf(show_m[i] / show_l[i], 0, 1)); n.draw_set_transform_matrix(q[i][3])
		Ink.pill(n, Rect2(o.x - 6 if not rev else o.x - full - 6, y - 6, full + 12, h + 12), UI.INK); Ink.pill(n, Rect2(o.x if not rev else o.x - full, y, full, h), Color("6b3a2c"))
		Ink.pill(n, Rect2(o.x if not rev else o.x - on, y, on, h), _tint(i)); Ink.pill(n, Rect2(o.x + 8 if not rev else o.x - on + 8, y + 6, on - 16, 6), Color(1, 1, 1, .45))
	n.draw_set_transform(Vector2.ZERO)
	for k in ctl.touches:
		var t: Dictionary = ctl.touches[k]; var at: Vector2 = t.start - position; var to: Vector2 = t.pos - position; Ink.dot(n, at, Controls.STICK, Color(1, 1, 1, .26)); Ink.ring(n, at, Controls.STICK, 5, Color(1, 1, 1, .7)); Ink.dot(n, at + (to - at).limit_length(Controls.STICK), 34, Color(1, 1, 1, .85))
	if touch_help > 0 and ctl.touches.is_empty():
		var a := minf(1, touch_help) * (.75 + .25 * sin(time * 5)); for s in _spots(): Ink.dot(n, s[0], 82, Color(1, 1, 1, .22 * a)); Ink.ring(n, s[0], 82, 6, Color(1, 1, 1, .8 * a))

func _nums() -> void:
	if _off(): return
	var q := _sides()
	for i in 2: # 窄屏上名字和体重挤一行会叠，体重挪到条下面
		var o: Vector2 = q[i][0]; var w: float = q[i][1]; var rev: bool = q[i][2]; var s := -1.0 if rev else 1.0; var full: float = w * minf(1, show_l[i] / 212.0); nums.draw_set_transform_matrix(q[i][3])
		UI.text(nums, Vector2(o.x + s * full, o.y + 34) if w > 420 else Vector2(o.x, o.y + 126), "%d 克" % roundi(show_m[i]), 32, _tint(i), (-1 if rev else 1) if w > 420 else (1 if rev else -1))
	nums.draw_set_transform(Vector2.ZERO)
	if touch_help > 0 and ctl.touches.is_empty(): for s in _spots(): UI.text(nums, s[0] + Vector2(0, 20), s[1], 58, Color.WHITE, 0, 0)

func _tip() -> void:
	var v := size; var y := 226.0 if v.y > v.x else v.y - 60; var sz := 46; var w := UI.font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 80; tip.draw_style_box(UI.box(UI.PAPER, 30, 5), Rect2(v.x / 2 - w / 2, y - 56, w, 84)); tip.draw_string(UI.font, Vector2(v.x / 2 - w / 2 + 40, y), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UI.INK)
