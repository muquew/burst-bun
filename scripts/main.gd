extends Node
# 界面流程：标题、闯关、双人、对局、结算。每个界面都按当前屏幕大小现搭，转屏就重搭。

var stage := Stage.new()
var ctl := Controls.new()
var hud := Hud.new()
var layer := CanvasLayer.new()
var root := Control.new()        # 当前界面的控件都挂在这
var screen := ""
var pick := 0                    # 闯关选中的对手
var mode := ""                   # solo / duo
var wins := [0, 0]
var round_no := 0
var chars := [0, 1]
var arena := 0
var paused := false
var V := Vector2(1600, 900)      # 能放东西的范围（手机上已扣掉刘海）
var full := Vector2(1600, 900)   # 整块屏幕
var inset := Vector4.ZERO        # 左上右下各让开多少
var log := { held = 0, lost = 0, hits = 0, shots = 0, saves = 0, max = 100.0, t = 0.0 }
var told := {}
var last_result := {}
var mercy := 0                   # 同一关连输几场，对手就悄悄放点水
var mercy_at := -1
var run := 0                     # 每开一局或离开对局加一，作废还在等的倒计时

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UI.font = load("res://assets/kuaile.ttf")
	stage.font = UI.font; stage.ctl = ctl; hud.stage = stage; hud.ctl = ctl
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE; ctl.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ctl); add_child(stage); add_child(layer)
	for n in [stage.over_fx, hud, root]: layer.add_child(n)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.round_over.connect(_round_over); stage.hint.connect(_hint); stage.ko.connect(func(): hud.hint_t = minf(hud.hint_t, .3))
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
	for n in [hud, root]: n.position = Vector2(inset.x, inset.y); n.size = V

func port() -> bool: return full.y > full.x

func _resize() -> void:
	_measure(); ctl.reset(); ctl.portrait = port()
	if stage.sim and stage.sim.portrait != port(): stage.turn()
	_margins()
	match screen:
		"title": title(true)
		"ladder": ladder()
		"versus": versus()
		"fight": _fight_ui()
		"result": _result_ui()
	if paused: _pause_ui()

func _margins() -> void:
	if stage.cfg.get("demo", false): stage.margins = Vector4(-60, -60, -60, -60) if not port() else Vector4(0, V.y * .22, 0, V.y * .2)
	elif port(): stage.margins = Vector4(0, 126, 0, 126) if mode == "duo" else Vector4(0, 168, 0, 20)
	else: stage.margins = Vector4(20, 112, 20, 14)
	if not stage.cfg.get("demo", false): stage.margins += inset

func _clear() -> void:
	for c in root.get_children(): root.remove_child(c); c.queue_free()

func put(c: Control, center: Vector2, parent: Control = root) -> Control:
	parent.add_child(c); c.size = c.get_combined_minimum_size().max(c.size); c.position = center - c.size * .5; return c

func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size * .5; c.scale = Vector2.ONE * .01; var t := c.create_tween(); t.tween_interval(delay); t.tween_property(c, "scale", Vector2.ONE, .55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func shade_bg(a: float) -> void:
	var r := ColorRect.new(); r.color = Color(.20, .04, .03, a); r.size = full; r.position = -Vector2(inset.x, inset.y); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(r)

func toggles(p: Vector2, step: Vector2) -> void:
	var a := UI.icon("music" if Save.d.music else "music_off", 84, func(): pass); a.pressed.connect(func(): Save.d.music = not Save.d.music; Save.put(); Snd.refresh(); a.set_meta("k", "music" if Save.d.music else "music_off"); a.queue_redraw()); put(a, p)
	var b := UI.icon("sfx" if Save.d.sfx else "sfx_off", 84, func(): pass); b.pressed.connect(func(): Save.d.sfx = not Save.d.sfx; Save.put(); b.set_meta("k", "sfx" if Save.d.sfx else "sfx_off"); b.queue_redraw()); put(b, p + step)
	if _can_full(): put(UI.icon("full", 84, _full), p + step * 2)

func _mid(step: float) -> float: return step if _can_full() else step * .5 # 一排小按钮居中时，第一个往左挪多少

func _can_full() -> bool: # 手机 App 本来就全屏；有的页面框架不许全屏。这两种都不放按钮
	if OS.has_feature("mobile"): return false
	if not OS.has_feature("web"): return true
	var doc := JavaScriptBridge.get_interface("document")
	return doc != null and doc.fullscreenEnabled == true

func _full() -> void:
	var on := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN; DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN)

# ---------------- 标题：后台两个电脑一直在打 ----------------
func title(keep := false) -> void:
	_clear(); run += 1; screen = "title"; mode = ""; ctl.enabled = false; get_tree().paused = false; paused = false; Snd.music("menu")
	if not keep: _demo()
	_margins(); hud.visible = false
	var l := Logo.new(); l.sz = 250.0 if port() else 270.0; root.add_child(l)
	var s := UI.label("子弹是你身上的肉，喂胖他，撑爆他", 44); var a := UI.btn("闯  关", 72, UI.YOLK, func(): ladder()); var b := UI.btn("双  人", 72, UI.RED, func(): versus())
	a.custom_minimum_size = Vector2(400, 150); b.custom_minimum_size = Vector2(400, 150)
	if port():
		l.position = Vector2(V.x / 2, V.y * .15); put(s, Vector2(V.x / 2, V.y * .15 + 220)); put(a, Vector2(V.x / 2, V.y - 480)); put(b, Vector2(V.x / 2, V.y - 300)); toggles(Vector2(V.x / 2 - _mid(110), V.y - 130), Vector2(110, 0))
	else:
		l.position = Vector2(V.x / 2, V.y * .31); put(s, Vector2(V.x / 2, V.y * .31 + 220)); put(a, Vector2(V.x / 2 - 230, V.y - 160)); put(b, Vector2(V.x / 2 + 230, V.y - 160)); toggles(Vector2(76, V.y - 76), Vector2(104, 0))
	if not keep: pop_in(a, .15); pop_in(b, .25)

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
	_clear(); run += 1; ctl.enabled = false; screen = "ladder"; Snd.music("menu"); hud.visible = false; get_tree().paused = false
	if not stage.cfg.get("demo", false): _demo()
	_margins(); shade_bg(.86); var open := Save.reached()
	if not Save.has_char(Save.d.who): Save.d.who = 0
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80)); put(UI.label("挑一笼", 76, UI.YOLK), Vector2(V.x / 2, 86))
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
			if Save.d.stars[i] > 0:
				for k in 3: UI.star(c, Vector2(cw / 2 + (k - 1) * 44, r * 2 + 10), 17, k < Save.d.stars[i]))
		if ok: var v := _portrait(c, L.who, Vector2(cw / 2, r + 14), r * .56); v.fat = .0
		c.pressed.connect(func(): pick = i; Snd.play("eat"); ladder())
	# 下面一条：我用谁 + 开打
	var me: Dictionary = Data.CHARS[Save.d.who]; var L: Dictionary = Data.LADDER[pick]; var y := V.y - (330.0 if port() else 118.0)
	var cx := V.x / 2 if port() else 330.0; var half := 300.0 if port() else 240.0
	put(UI.icon("left", 88, func(): _swap(-1)), Vector2(cx - half, y)); put(UI.icon("right", 88, func(): _swap(1)), Vector2(cx + half, y))
	var hold := Control.new(); hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hold); _portrait(hold, Save.d.who, Vector2(cx - 120, y), 62)
	put(UI.label(me.name, 50), Vector2(cx + 60, y - 14)); put(UI.label("我", 30, UI.YOLK), Vector2(cx + 60, y + 38))
	var ar: Dictionary = Data.ARENAS[L.arena]
	var note := UI.label("%s%s" % [ar.name, "：" + ar.note if ar.note else ""], 34); var tip := UI.label(me.tip, 34, Color("ffd9a0"))
	var go := UI.btn("开  打", 72, UI.YOLK, _go_solo); go.custom_minimum_size = Vector2(380, 140)
	if port(): put(tip, Vector2(V.x / 2, y + 94)); put(go, Vector2(V.x / 2, V.y - 120)); put(note, Vector2(V.x / 2, y - 100))
	else: put(tip, Vector2(V.x / 2 + 60, y - 26)); put(note, Vector2(V.x / 2 + 60, y + 30)); put(go, Vector2(V.x - 250, y))

func _swap(s: int) -> void:
	var i: int = Save.d.who
	for k in 8:
		i = posmod(i + s, 8)
		if Save.has_char(i): break
	Save.d.who = i; Save.put(); ladder()

func _portrait(p: Control, who: int, at: Vector2, r: float) -> BlobView:
	var v := BlobView.new().init(Data.CHARS[who]); v.rd = r * .8; p.add_child(v); v.position = at; v.aim = Vector2(0, .3); v.set_meta("r", r); _live.append(v); return v

var _live: Array = []
func _process(dt: float) -> void:
	_live = _live.filter(func(v): return is_instance_valid(v) and v.is_inside_tree())
	for v in _live: v.animate(dt, v.get_meta("r"))

# ---------------- 双人 ----------------
func versus() -> void:
	_clear(); run += 1; ctl.enabled = false; screen = "versus"; Snd.music("menu"); hud.visible = false; get_tree().paused = false
	if not stage.cfg.get("demo", false): _demo()
	_margins(); shade_bg(.86)
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80)); put(UI.label("各挑一个", 76, UI.YOLK), Vector2(V.x / 2, 86))
	var touch := DisplayServer.is_touchscreen_available()
	for i in 2:
		var key := "p1" if i == 0 else "p2"; var ch: Dictionary = Data.CHARS[Save.d[key]]
		var c := Vector2(V.x / 2, V.y * (.26 if i == 0 else .56)) if port() else Vector2(V.x * (.25 if i == 0 else .75), V.y * .38); var r := 118.0 if port() else 125.0
		var h := Control.new(); h.size = Vector2(r * 3, r * 3); h.position = c - Vector2(r * 1.5, r * 1.5 + 14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(h); h.draw.connect(func(): _basket(h, r * 1.42, true, false)); _portrait(h, Save.d[key], Vector2(r * 1.5, r * 1.42 + 14), r * .82)
		for s in [-1, 1]: put(UI.icon("left" if s < 0 else "right", 92, func(): Save.d[key] = posmod(Save.d[key] + s, 8); Save.put(); versus()), c + Vector2(s * r * 2.05, 0))
		put(UI.label(ch.name, 52), c + Vector2(0, r * 1.42 + 42)); put(UI.label(ch.tip, 32, Color("ffd9a0")), c + Vector2(0, r * 1.42 + 98))
		var how := ("左半边：按住走，松手打" if i == 0 else "右半边：按住走，松手打") if touch else ("WASD 走，空格打" if i == 0 else "方向键走，回车打")
		if touch and port(): how = "坐下面：按住走，松手打" if i == 0 else "坐对面：按住走，松手打"
		put(UI.label(how, 32, UI.YOLK), c + Vector2(0, -r * 1.42 - (40 if port() else 38)))
	var ar: Dictionary = Data.ARENAS[Save.d.arena]; var ay := V.y - (300.0 if port() else 130.0); var ax := V.x / 2 if port() else V.x * .33
	for s in [-1, 1]: put(UI.icon("left" if s < 0 else "right", 88, func(): Save.d.arena = posmod(Save.d.arena + s, 8); Save.put(); versus()), Vector2(ax + s * 270, ay))
	put(UI.label(ar.name, 56), Vector2(ax, ay - (20 if ar.note else 0))); if ar.note: put(UI.label(ar.note, 32, Color("ffd9a0")), Vector2(ax, ay + 40))
	var go := UI.btn("开  打", 72, UI.YOLK, func(): mode = "duo"; _match([Save.d.p1, Save.d.p2], Save.d.arena)); go.custom_minimum_size = Vector2(380, 140); put(go, Vector2(V.x / 2, V.y - 130) if port() else Vector2(V.x * .75, V.y - 130))

# ---------------- 对局 ----------------
func _match(c: Array, a: int) -> void:
	if mercy_at != pick: mercy_at = pick; mercy = 0
	chars = c; arena = a; wins = [0, 0]; round_no = 0; log = { held = 0, lost = 0, hits = 0, shots = 0, saves = 0, max = 100.0, t = 0.0 }
	stage.quiet = false; hud.wins = wins; hud.duo = mode == "duo"; ctl.duo = mode == "duo"; hud.names = [Data.CHARS[c[0]].name, Data.CHARS[c[1]].name]; Snd.music("fight"); _round()

func _round() -> void:
	round_no += 1; screen = "fight"; ctl.portrait = port(); ctl.reset(); ctl.enabled = false
	var L: Dictionary = Data.LADDER[pick]
	stage.start({ arena = arena, chars = chars, ai = [-1.0, -1.0 if mode == "duo" else maxf(.03, L.skill - .05 * mini(mercy, 6))], portrait = port(), keep = round_no > 1, boss = mode == "solo" and L.get("boss", false) })
	hud.show_m = [22.0, 22.0]; hud.show_l = [stage.sim.blobs[0].limit, stage.sim.blobs[1].limit]; _margins(); _fight_ui(); run += 1; var f := run
	var touch := DisplayServer.is_touchscreen_available()
	if touch and mode == "solo" and round_no == 1: hud.touch_help = 7.0
	var n := UI.label("第%s局" % ["一", "二", "三"][mini(round_no - 1, 2)], 130, UI.PAPER); put(n, V * .5); pop_in(n); Snd.play("tick")
	await get_tree().create_timer(.85, false).timeout
	if f != run: return
	if is_instance_valid(n): n.queue_free()
	var g := UI.label("开打！", 190, UI.YOLK); put(g, V * .5); pop_in(g); Snd.play("go"); stage.go(); ctl.enabled = true
	if mode == "solo" and not Save.d.seen.has("shot"): _say("按住蓄力，松手开炮", 9)
	var t := g.create_tween(); t.tween_interval(.45); t.tween_property(g, "modulate:a", 0.0, .25); t.tween_callback(g.queue_free)

func _fight_ui() -> void:
	_clear(); hud.visible = true
	var p := UI.icon("pause", 88, _pause); put(p, Vector2(V.x / 2, 66) if not (port() and mode == "duo") else Vector2(V.x - 56, V.y / 2))
	if not (port() and mode == "duo"): p.position.y = 20

func _say(s: String, t := 4.0) -> void: hud.hint = s; hud.hint_t = t

func _hint(k: String) -> void: # 每条只教一次
	if mode != "solo" or stage.cfg.get("demo", false) or Save.d.seen.has(k): return
	Save.d.seen[k] = true; Save.put()
	match k:
		"shot": _say("打中他，他就胖。胖到撑不住就爆", 5)
		"hit": _say("你在变瘦。地上的面团能吃回来", 5)
		"fat": _say("你快撑了！多开几炮减减肥", 4)
		"over": _say("一秒内把肉吐出去，还能憋回来！", 3)
		"empty": _say("没肉了，去地上捡点吃", 4)

func _round_over(w: int) -> void:
	if stage.cfg.get("demo", false):
		if screen in ["title", "ladder", "versus"]: _demo(); _margins()
		return
	wins[w] += 1; hud.wins = wins; ctl.enabled = false
	log.hits += stage.stats.hits[0]; log.shots += stage.stats.shots[0]; log.saves += stage.stats.saves[0]; log.max = maxf(log.max, stage.stats.max[0]); log.t += stage.stats.t
	if w == 1: log.lost += 1
	if wins[w] >= hud.need: _result(w)
	else: _round()

func _result(w: int) -> void:
	last_result = { w = w, stars = 0, fresh = -1 }
	if mode == "solo": mercy = mercy + 1 if w == 1 else 0
	if mode == "solo" and w == 0:
		var had: bool = Save.d.stars[pick] > 0; var s: int = 1 + int(log.lost == 0) + int(log.saves == 0); last_result.stars = s
		if not had: last_result.fresh = Data.LADDER[pick].who
		Save.d.stars[pick] = maxi(Save.d.stars[pick], s); Save.put()
	screen = "result"; shown_at = Time.get_ticks_msec(); ctl.enabled = false; Snd.play("win" if w == 0 or mode == "duo" else "lose"); _result_ui(true)

func _result_ui(anim := false) -> void:
	_clear(); hud.visible = false; shade_bg(.62); var w: int = last_result.w; var win := w == 0 or mode == "duo"; var cx := V.x / 2; var cy := V.y / 2 + (0 if port() else 10)
	var head := "%s赢了" % Data.CHARS[chars[w]].name if mode == "duo" else ("撑爆他了" if win else "你被撑爆了")
	if mode == "solo" and win and pick == 7: head = "满汉全席！"
	var h := UI.label(head, 130 if port() else 140, UI.YOLK if win else UI.PAPER); put(h, Vector2(cx, cy - 300))
	var hold := Control.new(); hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hold); var v := _portrait(hold, chars[w], Vector2(cx, cy - 60), 118); v.joy = 1
	if mode == "solo" and win:
		var names := ["赢下来", "一局没丢", "没被逼到憋气"]; var got := [true, log.lost == 0, log.saves == 0]
		for k in 3:
			var c := Control.new(); c.size = Vector2(260, 130); root.add_child(c); c.position = Vector2(cx + (k - 1) * 270 - 130, cy + 92); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.draw.connect(func(): UI.star(c, Vector2(130, 44), 38, got[k]); UI.text(c, Vector2(130, 124), names[k], 34, UI.PAPER if got[k] else Color("b58b78")))
			if anim: pop_in(c, .25 + k * .22)
	elif mode == "solo": put(UI.label("最胖 %d 克    命中 %d%%" % [roundi(log.max), 100 * log.hits / maxi(1, log.shots)], 42), Vector2(cx, cy + 130))
	else: put(UI.label("%d : %d" % [wins[0], wins[1]], 90), Vector2(cx, cy + 130))
	if last_result.fresh >= 0: put(UI.label("%s归你了，下一场就能用" % Data.CHARS[last_result.fresh].name, 38, Color("9be37a")), Vector2(cx, cy + 254))
	var y := cy + (380 if port() else 345); var bs := []
	bs.append(UI.btn("回去", 54, UI.PAPER, func(): (ladder if mode == "solo" else versus).call()))
	bs.append(UI.btn("再来", 54, UI.YOLK if not (mode == "solo" and win) else UI.PAPER, func(): _match(chars, arena)))
	if mode == "solo" and win and pick < 7: bs.append(UI.btn("下一笼", 54, UI.YOLK, func(): pick += 1; _go_solo()))
	for i in bs.size(): bs[i].custom_minimum_size = Vector2(240, 116); put(bs[i], Vector2(cx + (i - (bs.size() - 1) * .5) * 268, y))
	if anim: pop_in(h)

# ---------------- 暂停 ----------------
var pause_box: Control
func _pause() -> void:
	if screen != "fight" or paused: return
	paused = true; get_tree().paused = true; ctl.reset(); _pause_ui()

func _pause_ui() -> void:
	if is_instance_valid(pause_box): pause_box.queue_free()
	var keep := root; pause_box = Control.new(); pause_box.position = Vector2(inset.x, inset.y); pause_box.size = V; layer.add_child(pause_box); root = pause_box; shade_bg(.7)
	var c := V / 2; put(UI.label("歇会儿", 120, UI.YOLK), c - Vector2(0, 270)); var a := UI.btn("继续", 64, UI.YOLK, _resume); a.custom_minimum_size = Vector2(360, 130); put(a, c - Vector2(0, 80))
	var b := UI.btn("不打了", 54, UI.PAPER, func(): _resume(); stage.state = "off"; (ladder if mode == "solo" else versus).call()); b.custom_minimum_size = Vector2(360, 116); put(b, c + Vector2(0, 75)); toggles(c + Vector2(-_mid(104), 220), Vector2(104, 0)); root = keep

func _resume() -> void:
	paused = false; get_tree().paused = false; ctl.reset()
	if is_instance_valid(pause_box): pause_box.queue_free()

func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "fight" and stage.state == "fight": _pause()
	if n == NOTIFICATION_WM_GO_BACK_REQUEST: _esc()

func _esc() -> void:
	if paused: _resume()
	elif screen == "fight": _pause()
	elif screen in ["ladder", "versus"]: title(true)
	elif screen == "result": (ladder if mode == "solo" else versus).call()
	elif screen == "title" and OS.has_feature("mobile"): get_tree().quit()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo(): return
	match e.physical_keycode:
		KEY_ESCAPE, KEY_P: _esc()
		KEY_SPACE, KEY_ENTER: _primary()

func _unhandled_input(e: InputEvent) -> void: # 手柄：A 是主按钮，B 返回，Start 暂停
	if not e is InputEventJoypadButton or not e.pressed: return
	match e.button_index:
		JOY_BUTTON_A: _resume() if paused else _primary()
		JOY_BUTTON_START: _esc() if screen == "fight" else _primary()
		JOY_BUTTON_B: if screen != "fight" or paused: _esc()
		JOY_BUTTON_DPAD_LEFT: _step(-1)
		JOY_BUTTON_DPAD_RIGHT: _step(1)

var shown_at := 0
func _primary() -> void:
	match screen:
		"title": ladder()
		"ladder": _go_solo()
		"versus": mode = "duo"; _match([Save.d.p1, Save.d.p2], Save.d.arena)
		"result": # 刚打完手还按着键，等一秒再认
			if Time.get_ticks_msec() - shown_at > 1000:
				if mode == "solo" and last_result.w == 0 and pick < 7: pick += 1; _go_solo()
				else: _match(chars, arena)

func _go_solo() -> void: var L: Dictionary = Data.LADDER[pick]; mode = "solo"; _match([Save.d.who, L.who], L.arena)

func _step(s: int) -> void:
	if screen == "ladder": pick = clampi(pick + s, 0, mini(Save.reached(), 7)); ladder()
	elif screen == "versus": Save.d.p1 = posmod(Save.d.p1 + s, 8); Save.put(); versus()
