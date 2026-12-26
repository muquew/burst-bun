extends Node
# 界面流程：标题、闯关、双人、对局、结算。每个界面都按当前屏幕大小现搭，转屏就重搭。

var stage := Stage.new()
var ctl := Controls.new()
var hud := Hud.new()
var layer := CanvasLayer.new()
var root := Control.new()        # 当前界面的控件都挂在这
var screen := ""
var pick := 0                    # 闯关选中的对手
var mode := ""                   # solo 闯关 / run 流水席 / duo 双人 / learn 教学
var wins := [0, 0]
var round_no := 0
var chars := [0, 1]
var arena := 0
var paused := false
var V := Vector2(1600, 900)      # 能放东西的范围（手机上已扣掉刘海）
var full := Vector2(1600, 900)   # 整块屏幕
var inset := Vector4.ZERO        # 左上右下各让开多少
var log := {}
var opt := { ai = .5, adds = [{}, {}], hats = ["", ""], boss = false, need = 2 } # 这一场的规矩
var pages := Pages.new(self)
var study: Lesson
var tips := Control.new()        # 飘下来的小条：得了新行头之类
var steam := Control.new()       # 换页时散开的蒸汽
var puff := 0.0
var last_result := {}
var mercy := 0                   # 同一关连输几场，对手就悄悄放点水
var mercy_at := -1
var run := 0                     # 每开一局或离开对局加一，作废还在等的倒计时

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Ink.setup(self); Ink.use(steam); tier = Save.d.tier
	UI.font = load("res://assets/kuaile.ttf")
	stage.font = UI.font; stage.ctl = ctl; hud.stage = stage; hud.ctl = ctl
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE # ctl 不停：暂停时松开的键也要知道
	add_child(ctl); add_child(stage); add_child(layer)
	for n in [stage.over_fx, hud, root]: layer.add_child(n)
	var top := CanvasLayer.new(); top.layer = 5; add_child(top)
	for n in [steam, tips, cursor]: n.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(n)
	steam.draw.connect(_steam); cursor.draw.connect(_cursor); ctl.swap = Save.d.swap; apply_lite()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.round_over.connect(_round_over); stage.hint.connect(_hint); stage.ko.connect(func(): hud.hint_t = minf(hud.hint_t, .3))
	stage.event.connect(func(e: Dictionary): if mode == "learn" and study: study.event(e))
	get_window().size_changed.connect(_resize); _measure(); pick = mini(Save.reached(), 7); title()

func _measure() -> void:
	var w := get_window(); var port := w.size.y > w.size.x
	var want := Vector2i(900, 1600) if port else Vector2i(1600, 900)
	if w.content_scale_size != want: w.content_scale_size = want
	full = get_viewport().get_visible_rect().size; inset = Vector4.ZERO
	if OS.has_feature("mobile"):
		var s := Rect2(DisplayServer.get_display_safe_area()); var k := full / Vector2(w.size)
		inset = Vector4(s.position.x * k.x, s.position.y * k.y, (w.size.x - s.end.x) * k.x, (w.size.y - s.end.y) * k.y).clamp(Vector4.ZERO, Vector4.ONE * 160)
	V = full - Vector2(inset.x + inset.z, inset.y + inset.w); stage.over_fx.size = full
	for n in [hud, root, tips]: n.position = Vector2(inset.x, inset.y); n.size = V
	steam.size = full; cursor.size = full

func port() -> bool: return full.y > full.x

func _resize() -> void:
	var was := full; _sharp(); _measure()
	if (was - full).length() < 12: stage.floor_key = ""; stage.wake = 3; return # 只是清晰度变了，手指按着的不能松
	ctl.reset(); ctl.portrait = port()
	if stage.sim and stage.sim.portrait != port(): stage.turn()
	_margins()
	match screen:
		"title": title(true)
		"ladder": ladder()
		"versus": versus()
		"feast": pages.feast()
		"pick": pages.pick()
		"closet": pages.closet()
		"options": pages.options()
		"fight": _fight_ui()
		"result": _result_ui()
	if paused: _pause_ui()

func _margins() -> void:
	stage.wake = 3
	if stage.cfg.get("demo", false): stage.margins = Vector4(-60, -60, -60, -60) if not port() else Vector4(0, V.y * .22, 0, V.y * .2)
	elif port(): stage.margins = Vector4(0, 126, 0, 126) if mode == "duo" else Vector4(0, 168, 0, 20)
	else: stage.margins = Vector4(20, 112, 20, 14)
	if not stage.cfg.get("demo", false): stage.margins += inset

func _clear() -> void:
	for c in root.get_children(): root.remove_child(c); c.queue_free()
	if root.has_meta("main"): root.remove_meta("main")

func page(n: String) -> void: # 菜单里的每一页都从这开始
	if screen != n: puff = 1.0; hand = null
	_clear(); run += 1; ctl.enabled = false; screen = n; hud.visible = false; get_tree().paused = false; Snd.music("menu"); marks_off()
	if n != "options": pages.sure = 0
	if not stage.cfg.get("demo", false) or stage.state == "off": _demo()
	_margins(); stage.nap = n != "title"
	if n != "title": shade_bg(.86)

func marks_off() -> void: hud.task = {}; hud.adds = [{}, {}]; mode = "" if mode == "learn" else mode; study = null

func _steam() -> void: # 掀笼盖那一下的白汽
	if puff <= 0: return
	var n := 7; var u := full.x / n; var m := ceili(full.y / u) + 1; var e := puff * puff
	for y in m: for x in n + 1: var k := fposmod(sin(x * 12.9 + y * 78.2) * 437.5, 1.0); Ink.dot(steam, Vector2((x + .5 * (y % 2)) * u, y * u - (1 - puff) * (120 + 160 * k)), u * 1.05 * clampf(e * (1.2 + k * .5) - .12, 0, 1), Color(1, .97, .9, minf(1, puff * 1.8)))

func toast(hat: String, s: String) -> void: # 一条一条排队落下来
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var w := UI.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + (190.0 if hat else 100.0); c.size = Vector2(w, 128); tips.add_child(c); c.position = Vector2(V.x / 2 - w / 2, -240)
	c.draw.connect(func():
		c.draw_style_box(UI.box(UI.PAPER, 40, 7), Rect2(Vector2.ZERO, c.size))
		UI.text(c, Vector2(150 if hat else 50, 76), s, 46, UI.INK, -1, 0))
	if hat: var v := _portrait(c, Save.d.who, Vector2(80, 74), 42); v.hat = hat; v.joy = 1
	var t := c.create_tween(); var i := tips.get_child_count() - 1; t.tween_interval(i * 2.5); t.tween_callback(func(): Snd.play("gift")); t.tween_property(c, "position:y", 24.0, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(1.9); t.tween_property(c, "position:y", -240.0, .25); t.tween_callback(c.queue_free)

func gifts() -> void: for f in Save.hats(): toast(f.hat, "得到%s！" % f.name)

func apply_lite() -> void: # 流畅优先：少放粒子，不画看热闹的，清晰度也低一档
	var low: bool = Save.d.lite; stage.fx.cap = 110 if low or tier >= 2 else 260; stage.crowd.visible = not low
	if stage.lite != low: stage.lite = low; stage.floor_key = ""; if stage.sim: stage._scene()
	_sharp()

var tier := 0                    # 清晰度降了几档
func _sharp() -> void:
	var t := maxi(tier, 1 if Save.d.lite else 0)
	if OS.has_feature("web"): JavaScriptBridge.eval("window.burstTier&&burstTier(%d)" % t); return # 网页上直接让画布少画点像素，见 tools/shell.html
	var w := get_window(); var big := minf(w.size.x, w.size.y) > 900 * 1.25; var want := Window.CONTENT_SCALE_MODE_VIEWPORT if t > 0 and big else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if w.content_scale_mode != want: w.content_scale_mode = want

# 对打时每两秒看一眼帧率。慢了就降一档清晰度；降了也没变快，说明不是画面的事（比如手机开了省电），就退回去不再动
var _pt := -1.0
var _pn := 0
var _was := 0.0
var _set := false
func _pace(dt: float) -> void:
	if _set or stage.state != "fight" or paused or stage.nap or dt > .25: _pt = -1.0; _pn = 0; return
	_pt += dt
	if _pt <= 0: return # 刚开打或刚换档，先不算
	_pn += 1
	if _pt < 2.0: return
	var ms := _pt / _pn * 1000; _pt = -.6; _pn = 0
	if _was > 0 and ms > _was * .93: tier -= 1; _set = true; _was = 0; apply_lite(); Save.d.tier = tier; Save.put(); return
	_was = 0
	if ms > 19.0 and tier < 3: _was = ms; tier += 1; apply_lite(); Save.d.tier = tier; Save.put()

func put(c: Control, center: Vector2, parent: Control = root) -> Control:
	parent.add_child(c); c.size = c.get_combined_minimum_size().max(c.size); c.position = center - c.size * .5; return c

func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size * .5; c.scale = Vector2.ONE * .01; var t := c.create_tween(); t.tween_interval(delay); t.tween_property(c, "scale", Vector2.ONE, .55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func shade_bg(a: float) -> void:
	var r := ColorRect.new(); r.color = Color(.20, .04, .03, a); r.size = full; r.position = -Vector2(inset.x, inset.y); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(r)

func _can_full() -> bool: # 手机 App 本来就全屏；有的页面框架不许全屏。这两种都不放按钮
	if OS.has_feature("mobile"): return false
	if not OS.has_feature("web"): return true
	var doc := JavaScriptBridge.get_interface("document")
	return doc != null and doc.fullscreenEnabled == true

func _full() -> void:
	var on := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)

# ---------------- 标题：后台两个电脑一直在打 ----------------
func title(keep := false) -> void:
	if not keep: stage.state = "off"
	page("title"); mode = ""; paused = false
	var l := Logo.new(); l.sz = 250.0 if port() else 270.0; root.add_child(l)
	var s := UI.label("子弹是你身上的肉，喂胖他，撑爆他", 44); var a := UI.btn("闯  关", 68, UI.YOLK, func(): _first(ladder)); var c := UI.btn("流水席", 68, UI.LEAF, func(): _first(pages.feast)); var b := UI.btn("双  人", 68, UI.RED, func(): versus())
	for k in [a, b, c]: k.custom_minimum_size = Vector2(400 if port() else 340, 146)
	var side := [UI.icon("gear", 92, pages.options), UI.icon("hat", 92, func(): pages.look = ""; pages.closet())]
	if _can_full(): side.append(UI.icon("full", 92, _full))
	if port():
		l.position = Vector2(V.x / 2, V.y * .15); put(s, Vector2(V.x / 2, V.y * .15 + 220))
		for i in 3: put([a, c, b][i], Vector2(V.x / 2, V.y - 640 + i * 174))
		for i in side.size(): put(side[i], Vector2(V.x / 2 + (i - (side.size() - 1) * .5) * 120, V.y - 110))
	else:
		l.position = Vector2(V.x / 2, V.y * .31); put(s, Vector2(V.x / 2, V.y * .31 + 220))
		for i in 3: put([a, c, b][i], Vector2(V.x / 2 + (i - 1) * 374, V.y - 160))
		for i in side.size(): put(side[i], Vector2(80 + i * 112, 80))
	root.set_meta("main", a)
	if not keep: pop_in(a, .15); pop_in(c, .22); pop_in(b, .29)

func _first(go: Callable) -> void: # 头一回玩，先学两分钟再说
	if Save.d.seen.has("learn") or Save.reached() > 0: go.call()
	else: after = go; lesson()

# ---------------- 教学 ----------------
var after := Callable()
func lesson() -> void:
	run += 1; puff = 1.0; hand = null; mode = "learn"; screen = "fight"; paused = false; hud.duo = false; ctl.duo = false; ctl.portrait = port(); ctl.reset(); hud.adds = [{}, {}]; hud.wins = [0, 0]; hud.need = 0; hud.names = ["我", "陪练"]; Snd.music("fight"); Save.d.seen["learn"] = true; Save.put()
	study = Lesson.new(self); study.start(); _margins(); _fight_ui()

func _learned() -> void:
	Save.top("learn", 1); Save.put(); stage.state = "off"; study = null; mode = ""; var go := after if after.is_valid() else ladder; after = Callable(); go.call(); gifts()

func _demo() -> void:
	var a := randi() % 8; var b := (a + 1 + randi() % 7) % 8; stage.quiet = true
	stage.start({ arena = randi() % 8, chars = [a, b], ai = [.75, .75], portrait = port(), demo = true }); stage.go()

# ---------------- 闯关：八笼点心 ----------------
func _basket(c: Control, r: float, on: bool, mark: bool) -> void:
	var o := Vector2(c.size.x / 2, r + 14)
	if mark: c.draw_circle(o, r + 14, UI.YOLK, true, -1, true)
	c.draw_circle(o + Vector2(0, 8), r + 5, UI.INK, true, -1, true); c.draw_circle(o, r, Color("d9a55c") if on else Color("7d5a43"), true, -1, true); c.draw_circle(o, r * .86, UI.INK, true, -1, true); c.draw_circle(o, r * .83, Color("f7e2b2") if on else Color("5a3a2c"), true, -1, true)
	for i in 9: var x := (i - 4) * r * .19; var h := sqrt(maxf(0, r * r * .66 - x * x)); c.draw_line(o + Vector2(x, -h), o + Vector2(x, h), Color(0, 0, 0, .07), 3)

func ladder() -> void:
	page("ladder"); var full_open := Save.reached() == 8
	if not full_open: Save.d.spicy = false
	var hot: bool = Save.d.spicy; var open := Save.reached(); var stars: Array = Save.d.hot if hot else Save.d.stars
	if hot: open = stars.find(0); open = 8 if open < 0 else open; pick = mini(pick, open)
	if not Save.has_char(Save.d.who): Save.d.who = 0
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80)); put(UI.label("挑一笼辣的" if hot else "挑一笼", 76, Color("ff7a4a") if hot else UI.YOLK), Vector2(V.x / 2, 86))
	if full_open: var h := UI.btn("不要辣" if hot else "加辣", 42, UI.PAPER if hot else UI.RED, func(): Save.d.spicy = not hot; Save.put(); Snd.play("fire"); pick = 0; ladder()); h.custom_minimum_size = Vector2(190, 92); put(h, Vector2(V.x - 124, 82))
	var cols := 2 if port() else 4; var rows := 8 / cols; var top := 160.0; var bot := (V.y - 440.0) if port() else (V.y - 236.0)
	var cw := minf((V.x - 80) / cols, 380.0); var chh := (bot - top) / rows; var r := minf(cw * .34, (chh - 74) * .5); var x0 := V.x / 2 - cw * cols / 2
	for i in 8:
		var L: Dictionary = Data.LADDER[i]; var ch: Dictionary = Data.CHARS[L.who]; var ok: bool = i <= open
		var c := Button.new(); c.focus_mode = Control.FOCUS_NONE; c.size = Vector2(cw, chh); c.position = Vector2(x0 + cw * (i % cols), top + chh * (i / cols)); root.add_child(c)
		for k in ["normal", "hover", "pressed", "disabled", "focus"]: c.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		c.disabled = not ok; c.draw.connect(func():
			_basket(c, r, ok, i == pick); var y := r * 2 + 62
			if ok: UI.text(c, Vector2(cw / 2, y), ch.name, 36, UI.YOLK if i == pick else UI.PAPER)
			else: UI.text(c, Vector2(cw / 2, r * 1.36 + 14), "?", int(r), Color("8a6552"), 0, 0)
			if stars[i] > 0:
				for k in 3: UI.star(c, Vector2(cw / 2 + (k - 1) * 44, r * 2 + 10), 17, k < stars[i]))
		if ok: var v := _portrait(c, L.who, Vector2(cw / 2, r + 14), r * .56); v.fat = .55 if hot else .0
		c.pressed.connect(func(): pick = i; Snd.play("eat"); ladder())
	# 下面一条：我用谁 + 开打
	var me: Dictionary = Data.CHARS[Save.d.who]; var L: Dictionary = Data.LADDER[pick]; var y := V.y - (330.0 if port() else 118.0)
	var cx := V.x / 2 if port() else 330.0; var half := 300.0 if port() else 240.0
	put(UI.icon("left", 88, func(): _swap(-1)), Vector2(cx - half, y)); put(UI.icon("right", 88, func(): _swap(1)), Vector2(cx + half, y))
	var hold := Control.new(); hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hold); _portrait(hold, Save.d.who, Vector2(cx - 120, y), 62).hat = Save.d.hat
	put(UI.label(me.name, 50), Vector2(cx + 60, y - 14)); put(UI.label("我", 30, UI.YOLK), Vector2(cx + 60, y + 38))
	var ar: Dictionary = Data.ARENAS[L.arena]
	var note := UI.label("%s%s" % [ar.name, "：" + ar.note if ar.note else ""], 34); var tip := UI.label(me.tip, 34, Color("ffd9a0"))
	var go := UI.btn("开  打", 72, UI.YOLK, _go_solo); go.custom_minimum_size = Vector2(380, 140); root.set_meta("main", go)
	if port(): put(tip, Vector2(V.x / 2, y + 94)); put(go, Vector2(V.x / 2, V.y - 120)); put(note, Vector2(V.x / 2, y - 100))
	else: put(tip, Vector2(V.x / 2 + 60, y - 26)); put(note, Vector2(V.x / 2 + 60, y + 30)); put(go, Vector2(V.x - 250, y))

func _swap(s: int) -> void: swap_who(s); ladder()

func swap_who(s: int) -> void:
	var i: int = Save.d.who
	for k in 8:
		i = posmod(i + s, 8)
		if Save.has_char(i): break
	Save.d.who = i; Save.put()

func _portrait(p: Control, who: int, at: Vector2, r: float) -> BlobView:
	var v := BlobView.new().init(Data.CHARS[who]); v.rd = r * .8; p.add_child(v); v.position = at; v.aim = Vector2(0, .3); v.set_meta("r", r); _live.append(v); return v

var _live: Array = []
func _process(dt: float) -> void:
	_live = _live.filter(func(v): return is_instance_valid(v) and v.is_inside_tree())
	for v in _live: v.animate(dt, v.get_meta("r"))
	if puff > 0: puff = maxf(0, puff - minf(dt, .04) * 2.6); steam.queue_redraw()
	if study and not paused: study.tick(dt)
	_pace(dt); _pad_nav(dt); cursor.queue_redraw()

# ---------------- 双人 ----------------
func versus() -> void:
	page("versus")
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80)); put(UI.label("各挑一个", 76, UI.YOLK), Vector2(V.x / 2, 86))
	var touch := DisplayServer.is_touchscreen_available()
	for i in 2:
		var key := "p1" if i == 0 else "p2"; var ch: Dictionary = Data.CHARS[Save.d[key]]
		var c := Vector2(V.x / 2, V.y * (.26 if i == 0 else .56)) if port() else Vector2(V.x * (.25 if i == 0 else .75), V.y * .38); var r := 118.0 if port() else 125.0
		var h := Control.new(); h.size = Vector2(r * 3, r * 3); h.position = c - Vector2(r * 1.5, r * 1.5 + 14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(h); h.draw.connect(func(): _basket(h, r * 1.42, true, false)); _portrait(h, Save.d[key], Vector2(r * 1.5, r * 1.42 + 14), r * .82).hat = Save.d["h%d" % (i + 1)]
		for s in [-1, 1]: put(UI.icon("left" if s < 0 else "right", 92, func(): Save.d[key] = posmod(Save.d[key] + s, 8); Save.put(); versus()), c + Vector2(s * r * 2.05, 0))
		if Save.d.hats.size(): put(UI.icon("hat", 76, func(): _next_hat("h%d" % (i + 1)); versus()), c + Vector2(r * 1.2, r * 1.12))
		put(UI.label(ch.name, 52), c + Vector2(0, r * 1.42 + 42)); put(UI.label(ch.tip, 32, Color("ffd9a0")), c + Vector2(0, r * 1.42 + 98))
		var how := ("左半边：按住走，松手打" if i == 0 else "右半边：按住走，松手打") if touch else ("WASD 走，空格打" if i == 0 else "方向键走，回车打")
		if touch and port(): how = "坐下面：按住走，松手打" if i == 0 else "坐对面：按住走，松手打"
		put(UI.label(how, 32, UI.YOLK), c + Vector2(0, -r * 1.42 - (40 if port() else 38)))
	var ar: Dictionary = Data.ARENAS[Save.d.arena] if Save.d.arena >= 0 else { name = "随便哪", note = "每场换一个" }; var ay := V.y - (300.0 if port() else 130.0); var ax := V.x / 2 if port() else V.x * .33
	for s in [-1, 1]: put(UI.icon("left" if s < 0 else "right", 88, func(): Save.d.arena = posmod(Save.d.arena + 1 + s, 9) - 1; Save.put(); versus()), Vector2(ax + s * 270, ay))
	put(UI.label(ar.name, 56), Vector2(ax, ay - (20 if ar.note else 0))); if ar.note: put(UI.label(ar.note, 32, Color("ffd9a0")), Vector2(ax, ay + 40))
	var go := UI.btn("开  打", 72, UI.YOLK, _go_duo); go.custom_minimum_size = Vector2(380, 140); root.set_meta("main", go); put(go, Vector2(V.x / 2, V.y - 130) if port() else Vector2(V.x * .75, V.y - 130))

# ---------------- 对局 ----------------
func _next_hat(k: String) -> void: var l: Array = [""] + Save.d.hats; Save.d[k] = l[(l.find(Save.d[k]) + 1) % l.size()]; Save.put(); Snd.play("eat")

func _go_duo() -> void: mode = "duo"; _match([Save.d.p1, Save.d.p2], Save.d.arena if Save.d.arena >= 0 else randi() % 8, { ai = -1.0, hats = [Save.d.h1, Save.d.h2] })

func _match(c: Array, a: int, o := {}) -> void:
	if mode == "solo" and mercy_at != pick: mercy_at = pick; mercy = 0
	if screen != "fight": puff = 1.0
	opt = { ai = .5, adds = [{}, {}], hats = ["", ""], boss = false, need = 2 }; opt.merge(o, true); hand = null; marks_off()
	chars = c; arena = a; wins = [0, 0]; round_no = 0; log = { lost = 0, hits = 0, shots = 0, saves = 0, catch = 0, max = 100.0, t = 0.0 }
	stage.quiet = false; hud.wins = wins; hud.need = opt.need; hud.adds = opt.adds; hud.duo = mode == "duo"; ctl.duo = mode == "duo"; hud.names = [Data.CHARS[c[0]].name, Data.CHARS[c[1]].name]; Snd.music("boss" if opt.boss else "fight2" if a % 2 else "fight"); _round()

var skip := false                # 亮相时按一下就跳过
func _round() -> void:
	round_no += 1; screen = "fight"; ctl.portrait = port(); ctl.reset(); ctl.enabled = false
	stage.start({ arena = arena, chars = chars, ai = [-1.0, -1.0 if mode == "duo" else maxf(.02, opt.ai - .05 * (mini(mercy, 6) if mode == "solo" else 0))], portrait = port(), keep = round_no > 1, boss = opt.boss, adds = opt.adds, hats = opt.hats })
	hud.show_m = [22.0, 22.0]; hud.show_l = [stage.sim.blobs[0].limit, stage.sim.blobs[1].limit]; _margins(); _fight_ui(); run += 1; var f := run
	var touch := DisplayServer.is_touchscreen_available()
	if round_no == 1:
		skip = false; var host := Control.new(); host.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(host); pages.vs(host); Snd.play("go", .75); var t0 := Time.get_ticks_msec(); var left := 1.8
		while left > 0 and not skip:
			await get_tree().process_frame
			if f != run: return
			if not paused: left -= get_process_delta_time()
			if not is_instance_valid(host): break
		if is_instance_valid(host): host.queue_free()
	if touch and mode != "duo" and round_no == 1 and Save.num("rounds") < 3: hud.touch_help = 7.0
	if opt.need > 1:
		var n := UI.label("第%s局" % ["一", "二", "三", "四", "五"][mini(round_no - 1, 4)], 130, UI.PAPER); put(n, V * .5); pop_in(n); Snd.play("tick")
		await get_tree().create_timer(.7, false).timeout
		if f != run: return
		if is_instance_valid(n): n.queue_free()
	var g := UI.label("开打！", 190, UI.YOLK); put(g, V * .5); pop_in(g); Snd.play("go"); stage.go(); ctl.enabled = true
	var t := g.create_tween(); t.tween_interval(.45); t.tween_property(g, "modulate:a", 0.0, .25); t.tween_callback(g.queue_free)

func _fight_ui() -> void:
	_clear(); hud.visible = true
	var p := UI.icon("pause", 88, _pause); put(p, Vector2(V.x / 2, 66) if not (port() and mode == "duo") else Vector2(V.x - 56, V.y / 2))
	if not (port() and mode == "duo"): p.position.y = 20
	if mode == "learn": put(UI.icon("skip", 88, func(): stage.state = "off"; study = null; mode = ""; var go := after if after.is_valid() else ladder; after = Callable(); go.call()), Vector2(V.x - 70, V.y - 80 if not port() else V.y - 90.0))

func _say(s: String, t := 4.0) -> void: hud.hint = s; hud.hint_t = t

func _hint(k: String) -> void: # 每条只教一次
	if not mode in ["solo", "run"] or stage.cfg.get("demo", false) or Save.d.seen.has(k): return
	Save.d.seen[k] = true; Save.put()
	if Hud.TIPS.has(k): _say(Hud.TIPS[k][0], Hud.TIPS[k][1])

func _round_over(w: int) -> void:
	if stage.cfg.get("demo", false):
		if screen != "fight": _demo(); _margins()
		return
	if mode == "learn":
		if study.over(w): _learned()
		return
	wins[w] += 1; hud.wins = wins; ctl.enabled = false; var st := stage.stats
	for k in ["hits", "shots", "saves", "catch"]: log[k] += st[k][0]
	log.max = maxf(log.max, st.max[0]); log.t += st.t; Save.add("rounds")
	if mode != "duo":
		for k in ["hits", "saves", "catch", "eat"]: Save.add(k, st[k][0])
		if w == 0:
			Save.add("wins")
			if st.t <= 20: Save.top("fast", 1)
			if not Save.d.cast.has(chars[0]): Save.d.cast.append(chars[0])
	if w == 1: log.lost += 1
	if wins[w] >= opt.need: _result(w)
	else: Save.put(); _round()

func _result(w: int) -> void:
	last_result = { w = w, stars = 0, fresh = -1 }
	if mode == "solo": mercy = mercy + 1 if w == 1 else 0
	if mode == "solo" and w == 0:
		var book: Array = Save.d.hot if Save.d.spicy else Save.d.stars; var had: bool = Save.d.stars[pick] > 0; var s: int = 1 + int(log.lost == 0) + int(log.saves == 0); last_result.stars = s
		if not had: last_result.fresh = Data.LADDER[pick].who
		book[pick] = maxi(book[pick], s)
	if mode == "duo": Save.add("duo")
	if mode == "run": pages.done(w)
	Save.put(); screen = "result"; hand = null; shown_at = Time.get_ticks_msec(); ctl.enabled = false; Snd.play("win" if w == 0 or mode == "duo" else "lose"); Snd.heat = 0; _result_ui(true); gifts()

func _result_ui(anim := false) -> void:
	_clear(); hud.visible = false; shade_bg(.62); var w: int = last_result.w; var win := w == 0 or mode == "duo"; var cx := V.x / 2; var cy := V.y / 2 + (0 if port() else 10)
	var head := "%s赢了" % Data.CHARS[chars[w]].name if mode == "duo" else ("撑爆他了" if win else "你被撑爆了")
	if mode == "solo" and win and pick == 7: head = "满汉全席！"
	if mode == "run" and not win and last_result.eaten == "": head = "散席了"
	var h := UI.label(head, 130 if port() else 140, UI.YOLK if win else UI.PAPER); put(h, Vector2(cx, cy - 300))
	var hold := Control.new(); hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hold); var v := _portrait(hold, chars[w], Vector2(cx, cy - 60), 118); v.joy = 1; v.hat = opt.hats[w]
	if mode == "solo" and win:
		var names := ["赢下来", "一局没丢", "没被逼到憋气"]; var got := [true, log.lost == 0, log.saves == 0]
		for k in 3:
			var c := Control.new(); c.size = Vector2(260, 130); root.add_child(c); c.position = Vector2(cx + (k - 1) * 270 - 130, cy + 92); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.draw.connect(func(): UI.star(c, Vector2(130, 44), 38, got[k]); UI.text(c, Vector2(130, 124), names[k], 34, UI.PAPER if got[k] else Color("b58b78")))
			if anim: pop_in(c, .25 + k * .22)
	elif mode == "run":
		if win:
			put(UI.label("吃下第 %d 桌" % _table_no(), 60), Vector2(cx, cy + 120))
			if last_result.best: put(UI.label("新纪录！", 50, Color("9be37a")), Vector2(cx, cy + 196))
		elif last_result.eaten != "":
			var a := Data.add_of(last_result.eaten); var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(n); n.position = Vector2(cx - 220, cy + 150); n.draw.connect(func(): Art.add(n, a.id, Vector2.ZERO, 58)); put(UI.label("%s吃掉了你的%s" % [Data.CHARS[chars[1]].name, a.name], 48, UI.YOLK), Vector2(cx + 60, cy + 126)); put(UI.label("他这桌会用上，小心", 36), Vector2(cx + 60, cy + 184))
		else: put(UI.label("一共吃了 %d 桌" % last_result.n, 64), Vector2(cx, cy + 124)); put(UI.label("最多 %d 桌" % (Save.d.daily.best if pages.day != "" else Save.d.best), 40, Color("ffd9a0")), Vector2(cx, cy + 196))
	elif mode == "solo": put(UI.label("最胖 %d 克    命中 %d%%    接住 %d 次" % [roundi(log.max), 100 * log.hits / maxi(1, log.shots), log.catch], 42), Vector2(cx, cy + 124)); put(UI.label(_advice(), 40, UI.YOLK), Vector2(cx, cy + 200))
	else: put(UI.label("%d : %d" % [wins[0], wins[1]], 90), Vector2(cx, cy + 130))
	if last_result.fresh >= 0: put(UI.label("%s归你了，下一场就能用" % Data.CHARS[last_result.fresh].name, 38, Color("9be37a")), Vector2(cx, cy + 254))
	var y := cy + (380 if port() else 345); var bs := []
	bs.append(UI.btn("回去", 54, UI.PAPER, _home))
	if mode == "run":
		if win: bs.append(UI.btn("挑配料", 54, UI.YOLK, pages.pick))
		elif last_result.eaten != "": bs.append(UI.btn("再战", 54, UI.YOLK, pages.fight))
		else: bs.append(UI.btn("再开一席", 54, UI.YOLK, func(): pages._sit(pages.day != "")))
	else:
		bs.append(UI.btn("再来", 54, UI.YOLK if not (mode == "solo" and win) else UI.PAPER, _again))
		if mode == "solo" and win and pick < 7: bs.append(UI.btn("下一笼", 54, UI.YOLK, func(): pick += 1; _go_solo()))
	root.set_meta("main", bs[-1])
	for i in bs.size(): bs[i].custom_minimum_size = Vector2(240, 116); put(bs[i], Vector2(cx + (i - (bs.size() - 1) * .5) * 268, y))
	if anim: pop_in(h)

func _table_no() -> int: return pages.run().n
func _home() -> void:
	match mode:
		"solo": ladder()
		"run": pages.feast()
		"duo": versus()
		_: title(true)
func _again() -> void: (_go_solo if mode == "solo" else _go_duo).call()
func _advice() -> String: # 输了给一句有用的
	if log.shots < 14: return "多开炮，别把肉憋在自己身上"
	if 100 * log.hits < 22 * log.shots: return "离他近一点再松手，更容易中"
	if log.catch == 0: return "他一鼓腮帮子，就准备接他的炮"
	return "胖了先开几炮减肥，再找他算账"

# ---------------- 暂停 ----------------
var pause_box: Control
func _pause() -> void:
	if screen != "fight" or paused: return
	paused = true; get_tree().paused = true; ctl.reset(); _pause_ui()

func _pause_ui() -> void:
	if is_instance_valid(pause_box): pause_box.queue_free()
	var keep := root; pause_box = Control.new(); pause_box.position = Vector2(inset.x, inset.y); pause_box.size = V; layer.add_child(pause_box); root = pause_box; shade_bg(.8); var c := V / 2
	put(UI.label("歇会儿", 110, UI.YOLK), Vector2(c.x, V.y * .13)); pages.knobs(Vector2(c.x, V.y * .45), V.x)
	var a := UI.btn("继续", 60, UI.YOLK, _resume); var b := UI.btn("不打了", 52, UI.PAPER, func(): _resume(); stage.state = "off"; _home())
	for k in [a, b]: k.custom_minimum_size = Vector2(320, 122)
	put(b, Vector2(c.x - 180, V.y * .84)); put(a, Vector2(c.x + 180, V.y * .84)); root.set_meta("main", a); root = keep; hand = null

func _resume() -> void:
	paused = false; get_tree().paused = false; ctl.reset()
	if is_instance_valid(pause_box): pause_box.queue_free()

func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT: _away()
	if n == NOTIFICATION_WM_WINDOW_FOCUS_OUT and OS.has_feature("web") and is_inside_tree(): # 网页只报这个，而且常常只是闪一下，等一会儿再看
		await get_tree().create_timer(.25, true, false, true).timeout
		if not JavaScriptBridge.eval("document.hasFocus()"): _away()
	if n == NOTIFICATION_WM_GO_BACK_REQUEST: _esc()

func _away() -> void: # 切走了：键全松开，正打着就暂停，免得回来时人已经没了
	ctl.let_go()
	if screen == "fight" and stage.state == "fight": _pause()

func _esc() -> void:
	if paused: _resume()
	elif screen == "fight": _pause()
	elif screen == "pick": pages.feast()
	elif screen == "result": _home()
	elif screen != "title": title(true)
	elif OS.has_feature("mobile"): get_tree().quit()

# ---------------- 键盘和手柄选按钮 ----------------
var cursor := Control.new()      # 选中哪个按钮的框
var hand: BaseButton
var hand_at := Vector2.ZERO
var nav := false                 # 用过方向键才显示框，一碰鼠标就收起来
var shown_at := 0

func _buttons() -> Array:
	var host: Control = pause_box if paused and is_instance_valid(pause_box) else root; var out := []; var q := [host]
	while q.size():
		var n: Node = q.pop_back()
		if n is BaseButton and not n.disabled and n.is_visible_in_tree(): out.append(n)
		q.append_array(n.get_children())
	return out

func _mid_of(b: Control) -> Vector2: return b.global_position + b.size * b.scale * .5

func _hand() -> BaseButton: # 页面重搭以后，手还停在原来那个位置附近
	var host: Control = pause_box if paused and is_instance_valid(pause_box) else root; var bs := _buttons()
	if is_instance_valid(hand) and hand in bs: return hand
	if hand_at != Vector2.ZERO and hand != null or not host.has_meta("main"):
		var best: BaseButton = null
		for b in bs: if best == null or _mid_of(b).distance_to(hand_at) < _mid_of(best).distance_to(hand_at): best = b
		hand = best
	else: hand = host.get_meta("main")
	return hand

func _move_hand(d: Vector2) -> void:
	var a := _hand()
	if a == null: return
	if not nav: nav = true; return
	var from := _mid_of(a); var best: BaseButton = null; var top := INF
	for b in _buttons():
		var q := _mid_of(b) - from; var along := q.dot(d)
		if b == a or along < 20: continue
		var s := along + absf(q.cross(d)) * 2.4
		if s < top: top = s; best = b
	if best: hand = best; hand_at = _mid_of(best); Snd.play("tick", 1.6, -8)

func _tap_hand() -> void:
	if screen == "result" and Time.get_ticks_msec() - shown_at < 1000: return # 刚打完手还按着键，等一秒再认
	var b := _hand()
	if b: hand_at = _mid_of(b); b.pressed.emit()

func _cursor() -> void:
	if not nav or screen == "fight" and not paused: return
	var b := _hand()
	if b == null: return
	var r := Rect2(b.global_position, b.size).grow(9 + 3 * sin(Time.get_ticks_msec() * .008)); var w := StyleBoxFlat.new(); w.draw_center = false; w.set_border_width_all(8); w.border_color = Color("8fe3ff"); w.set_corner_radius_all(34); cursor.draw_style_box(w, r)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventJoypadButton and e.pressed: skip = true
	if e is InputEventMouseMotion and e.relative.length() > 2 or e is InputEventScreenTouch: nav = false

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed: return
	var busy := screen == "fight" and not paused
	match e.physical_keycode:
		KEY_ESCAPE, KEY_P: if not e.is_echo(): _esc()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: if not busy and not e.is_echo(): _tap_hand()
		KEY_LEFT, KEY_A: if not busy: _move_hand(Vector2.LEFT)
		KEY_RIGHT, KEY_D: if not busy: _move_hand(Vector2.RIGHT)
		KEY_UP, KEY_W: if not busy: _move_hand(Vector2.UP)
		KEY_DOWN, KEY_S: if not busy: _move_hand(Vector2.DOWN)

var _stick_t := 0.0
func _pad_nav(dt: float) -> void: # 手柄左摇杆也能选
	_stick_t -= dt
	if screen == "fight" and not paused: return
	for d in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
		if v.length() < .5: continue
		if _stick_t <= 0: _stick_t = .24; _move_hand(Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y)))
		return
	_stick_t = minf(_stick_t, 0)

func _unhandled_input(e: InputEvent) -> void: # 手柄：A 确定，B 返回，Start 暂停
	if not e is InputEventJoypadButton or not e.pressed: return
	var busy := screen == "fight" and not paused
	match e.button_index:
		JOY_BUTTON_A: if not busy: _tap_hand()
		JOY_BUTTON_START: _esc() if screen == "fight" else _tap_hand()
		JOY_BUTTON_B: if not busy: _esc()
		JOY_BUTTON_DPAD_LEFT: if not busy: _move_hand(Vector2.LEFT)
		JOY_BUTTON_DPAD_RIGHT: if not busy: _move_hand(Vector2.RIGHT)
		JOY_BUTTON_DPAD_UP: if not busy: _move_hand(Vector2.UP)
		JOY_BUTTON_DPAD_DOWN: if not busy: _move_hand(Vector2.DOWN)

func _go_solo() -> void:
	var L: Dictionary = Data.LADDER[pick]; var hot: bool = Save.d.spicy; var H: Dictionary = Data.HOT[pick]; mode = "solo"
	_match([Save.d.who, L.who], L.arena, { ai = H.skill if hot else L.skill, adds = [{}, H.adds if hot else {}], hats = [Save.d.hat, ""], boss = L.get("boss", false) })
