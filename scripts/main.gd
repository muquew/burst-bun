extends Node
# 界面流程：标题、夜市地图、双人、对局、结算。每个界面都按当前屏幕大小现搭，转屏就重搭。

var stage := Stage.new()
var ctl := Controls.new()
var hud := Hud.new()
var layer := CanvasLayer.new()
var street := Street.new()       # 菜单背后的夜市
var cut := Cutin.new()           # 放绝活时的特写
var root := Control.new()        # 当前界面的控件都挂在这
var screen := ""
var at := Vector2i.ZERO          # 夜市里站在第几摊第几关
var mode := ""                   # solo 夜市 / run 流水席 / duo 双人 / learn 教学
var wins := [0, 0]
var round_no := 0
var chars := [0, 1]
var arena := 0
var paused := false
var V := Vector2(1600, 900)      # 能放东西的范围（手机上已扣掉刘海）
var full := Vector2(1600, 900)   # 整块屏幕
var inset := Vector4.ZERO        # 左上右下各让开多少
var log := {}
const OPT := { ai = .5, adds = [{}, {}], hats = ["", ""], need = 1, looks = [], shadow = false, pal = false, o = {}, song = "" } # o 原样交给 sim.gd 的 _rules()
var opt := OPT.duplicate(true)   # 这一场的规矩
var pages := Pages.new(self)
var study: Lesson
var tips := Control.new()        # 飘下来的小条：得了新行头之类
var steam := Control.new()       # 换页时散开的蒸汽
var puff := 0.0
var last_result := {}
var mercy := 0                   # 同一关连输几场，对手就悄悄放点水
var mercy_at := Vector2i(-1, 0)
var run := 0                     # 每开一局或离开对局加一，作废还在等的倒计时

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Ink.setup(self); Ink.use(steam); tier = Save.d.tier
	UI.speak(Save.d.lang); _title_bar.call_deferred()
	stage.font = UI.font; stage.ctl = ctl; hud.stage = stage; hud.ctl = ctl
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE # ctl 不停：暂停时松开的键也要知道
	add_child(ctl); add_child(stage); add_child(layer); _warm()
	for n in [street, stage.over_fx, hud, cut, root]: layer.add_child(n)
	stage.ult.connect(func(b: int): cut.show_ult(stage.sim.blobs[b].ch, opt.hats[b], b))
	var top := CanvasLayer.new(); top.layer = 5; add_child(top)
	for n in [steam, tips, cursor]: n.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(n)
	steam.draw.connect(_steam); cursor.draw.connect(_cursor); dial.add_theme_font_override("font", UI.font); dial.add_theme_font_size_override("font_size", 26); dial.add_theme_color_override("font_color", Color("d8ffb0")); var bg := StyleBoxFlat.new(); bg.bg_color = Color(0, 0, 0, .55); bg.set_corner_radius_all(8); dial.add_theme_stylebox_override("normal", bg); dial.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(dial); apply_all()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.round_over.connect(_round_over); stage.hint.connect(_hint); stage.ko.connect(func(): hud.hint_t = minf(hud.hint_t, .3))
	stage.event.connect(func(e: Dictionary): if mode == "learn" and study: study.event(e))
	get_window().size_changed.connect(_resize); _measure(); at = Save.at(); title()

func _warm() -> void: # 着色器头一回用才编译，手机上会顿一下。趁加载页还盖着，每样先画一个点
	var c := CanvasLayer.new(); c.layer = -9; add_child(c)
	for s in [Stage.FLOOR, Stage.SPOT, BlobView.BODY, null]:
		var r := ColorRect.new(); r.size = Vector2(3, 3); r.material = Ink.lay; c.add_child(r)
		if s: var k := ShaderMaterial.new(); k.shader = s; r.material = k
	for own in [Ink.mat, Ink.lay, null]:
		var n := Node2D.new(); n.material = own; c.add_child(n)
		n.draw.connect(func(): n.draw_rect(Rect2(0, 0, 2, 2), Color.BLACK); n.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(3, 0), Vector2(0, 3)]), Color.BLACK); n.draw_line(Vector2.ZERO, Vector2(3, 0), Color.BLACK); n.draw_polyline(PackedVector2Array([Vector2.ZERO, Vector2(3, 0), Vector2(3, 3)]), Color.BLACK, 1.0, true))
	for i in 4: await get_tree().process_frame
	c.queue_free()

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
	steam.size = full; cursor.size = full; cut.size = full; street.lay(full)

func port() -> bool: return full.y > full.x

func _resize() -> void:
	var was := full; _sharp(); _measure()
	if (was - full).length() < 12: stage.floor_key = ""; stage.wake = 3; return # 只是清晰度变了，手指按着的不能松
	ctl.reset(); ctl.portrait = port()
	if stage.sim and stage.sim.portrait != port(): stage.turn()
	_margins()
	match screen:
		"title": title(true)
		"market": market()
		"story": story.show()
		"versus": versus()
		"feast": pages.feast()
		"pick": pages.pick()
		"book": pages.book()
		"closet": pages.closet()
		"options": pages.options()
		"wall": wall.show()
		"move": pages.move()
		"fight": _fight_ui()
		"result": _result_ui()
	if paused: _pause_ui()

func _margins() -> void:
	stage.wake = 3
	if port(): stage.margins = Vector4(0, 140, 0, 140) if mode == "duo" else Vector4(0, 188, 0, 20)
	else: stage.margins = Vector4(20, 138, 20, 12)
	stage.margins += inset

func _clear() -> void:
	for c in root.get_children(): root.remove_child(c); c.queue_free()
	if root.has_meta("main"): root.remove_meta("main")

func page(n: String) -> void: # 菜单里的每一页都从这开始
	if screen != n: puff = 1.0; hand = null
	_clear(); run += 1; ctl.enabled = false; screen = n; hud.visible = false; get_tree().paused = false; Snd.music("street" if n in ["title", "market"] else "menu"); marks_off()
	if n != "options": pages.sure = 0
	stage.state = "off"; stage.visible = false; street.show_as({ title = "title", market = "map" }.get(n, "menu"))

func marks_off() -> void: hud.task = {}; hud.adds = [{}, {}]; mode = "" if mode == "learn" else mode; study = null

func _steam() -> void: # 掀笼盖那一下的白汽
	if puff <= 0: return
	var n := 7; var u := full.x / n; var m := ceili(full.y / u) + 1; var e := puff * puff
	for y in m: for x in n + 1: var k := fposmod(sin(x * 12.9 + y * 78.2) * 437.5, 1.0); Ink.dot(steam, Vector2((x + .5 * (y % 2)) * u, y * u - (1 - puff) * (120 + 160 * k)), u * 1.05 * clampf(e * (1.2 + k * .5) - .12, 0, 1), Color(1, .97, .9, minf(1, puff * 1.8)))

var queue: Array = []            # 等着落下来的小条：[行头, 字, 图标]
var slip: Control                # 正挂着的那条
func toast(hat: String, s: String, art := "") -> void: # 一条一条排队落下来。打着的时候先攒着，别挡住体重条
	if queue.any(func(q): return q[1] == s) or is_instance_valid(slip) and slip.get_meta("s") == s: return
	queue.append([hat, s, art])

func _toasts() -> void:
	var busy := screen == "fight" and not paused
	if is_instance_valid(slip):
		if busy and not slip.has_meta("off"): slip.set_meta("off", 1); slip.get_meta("t").kill(); var o := slip.create_tween(); o.tween_property(slip, "position:y", -240.0, .15); o.tween_callback(slip.queue_free)
		return
	if busy or queue.is_empty(): return
	var q: Array = queue.pop_front(); var hat: String = q[0]; var s: String = q[1]; var art: String = q[2]
	var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var pad := 190.0 if hat or art else 100.0; var z := UI.fit(s, 46, V.x - 40 - pad); var w := UI.wide(s, z) + pad; c.size = Vector2(w, 128); tips.add_child(c); c.position = Vector2(V.x / 2 - w / 2 if port() else V.x - w - 24, -240)
	c.draw.connect(func():
		c.draw_style_box(UI.box(UI.PAPER, 40, 7), Rect2(Vector2.ZERO, c.size))
		UI.text(c, Vector2(150 if hat or art else 50, 76), s, z, UI.INK, -1, 0))
	if art and not hat: UI.badge(c, art, Vector2(82, 59), 40)
	if hat: var v := _portrait(c, Save.d.who, Vector2(80, 74), 42); v.hat = hat; v.joy = 1
	var t := c.create_tween(); Snd.play("gift"); t.tween_property(c, "position:y", 24.0 if port() or screen != "result" else 224.0, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); t.tween_interval(1.7); t.tween_property(c, "position:y", -240.0, .2); t.tween_callback(c.queue_free)
	slip = c; c.set_meta("s", s); c.set_meta("t", t)

func gifts() -> void: # 刚拿到的成就，太多了就并成一条
	var l := Save.feats()
	if l.is_empty(): return
	Save.put()
	for i in l.size():
		if queue.size() >= 2 and l.size() - i > 1: toast("", Lang.t("wall.more", l.size() - i), "medal"); break
		var f: Dictionary = l[i]; toast(f.hat, Lang.t("wall.got", f.name), f.art)

func apply_lite() -> void: # 流畅优先：少放粒子，不画看热闹的，清晰度也低一档
	var low: bool = Save.d.lite; stage.fx.cap = 110 if low or tier >= 2 else 260; stage.crowd.visible = not low
	if stage.lite != low: stage.lite = low; stage.floor_key = ""; if stage.sim: stage._scene()
	_sharp()

func apply_all() -> void: ctl.swap = Save.d.swap; tier = Save.d.tier; apply_lite(); meter(); pace_to() # 设置照存档来一遍

# 帧率档位：0 是跟着屏幕走。选得比屏幕还高，就等于跟着屏幕走
const CAPS := [0, 30, 60, 90, 120, 144]
var top_hz := 60.0               # 见过的最高刷新率。卡的时候量出来会偏低，所以记最高的
func screen_hz() -> float:
	var h := float(JavaScriptBridge.eval("window.burstHz?burstHz():60")) if OS.has_feature("web") else DisplayServer.screen_get_refresh_rate()
	if not (h >= 24 and h < 1000): h = 60 # 有的设备报不出来，给个怪数
	top_hz = maxf(top_hz, h); return h
func pace_to() -> void:
	var c: int = Save.d.cap
	if OS.has_feature("web"): JavaScriptBridge.eval("window.burstCap&&burstCap(%d)" % c) # 网页上按屏幕节拍挑着画，见 tools/shell.html
	else: Engine.max_fps = c if c and c < screen_hz() * .95 else 0
func cap_to(c: int) -> void: # 换了档，清晰度从头再试：低档用不着降，高档要重新看看够不够快
	Save.d.cap = c; tier = 0; Save.d.tier = 0; _set = false; _was = 0; _pt = -1.0; _pn = 0; Save.put(); apply_lite(); pace_to(); meter()
func goal() -> float: # 对打时每秒该有多少帧。跟着屏幕走时，保住 60 就不降清晰度
	var c: int = Save.d.cap
	return 60.0 if c == 0 else float(c) if c <= 60 else clampf(c, 60, top_hz)

# 左下角的实时帧率，半秒换一次数
var dial := Label.new()
var _dt := 0.0
var _dn := 0
func meter() -> void: dial.visible = Save.d.fps; _dt = 0.0; _dn = 0
func _count(real: float) -> void:
	if not dial.visible: return
	_dt += real; _dn += 1
	if _dt < .5: return
	dial.text = " FPS %d " % roundi(_dn / _dt); dial.position = Vector2(inset.x + 8, full.y - inset.w - 44); _dt = 0.0; _dn = 0

var tier := 0                    # 清晰度降了几档
func _sharp() -> void:
	var t := maxi(tier, 1 if Save.d.lite else 0)
	if OS.has_feature("web"): JavaScriptBridge.eval("window.burstTier&&burstTier(%d)" % t); return # 网页上直接让画布少画点像素，见 tools/shell.html
	var w := get_window(); var big := minf(w.size.x, w.size.y) > 900 * 1.25; var want := Window.CONTENT_SCALE_MODE_VIEWPORT if t > 0 and big else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if w.content_scale_mode != want: w.content_scale_mode = want

# 对打时每两秒看一眼帧率。到不了选的那档就降一档清晰度；降了也没变快，说明不是画面的事（比如手机开了省电），就退回去不再动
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
	screen_hz(); var want := goal()
	if ms > 1140.0 / want and tier < (3 if want <= 60 else 2): _was = ms; tier += 1; apply_lite(); Save.d.tier = tier; Save.put()

func put(c: Control, center: Vector2, parent: Control = root, most := 0.0) -> Control: # most 是最多能占多宽，不给就是整屏
	UI.snug(c, most if most > 0 else full.x - 40); parent.add_child(c); c.size = c.get_combined_minimum_size().max(c.size); c.position = center - c.size * .5; return c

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

# ---------------- 语言 ----------------
func speak(code: String) -> void: # 换一种语言：记下来，眼前这页重新摆一遍
	Save.d.lang = code; Save.put(); UI.speak(code); _title_bar(); street.shown = -1; street.refresh()

func _title_bar() -> void: # 窗口和网页的标题也跟着换；网页记下来，下次加载时那几句话就用这种语言
	if OS.has_feature("web"): JavaScriptBridge.eval("window.burstLang&&burstLang(%s,%s)" % [JSON.stringify(Lang.code()), JSON.stringify(Lang.t("title.name"))])
	get_window().title = Lang.t("title.name")

# ---------------- 标题 ----------------
func title(keep := false) -> void:
	page("title"); mode = ""; tally = [0, 0]; paused = false; street.refresh()
	var l := Logo.new(); l.sz = 250.0; root.add_child(l); l.poked.connect(func(): Save.top("poke", 1); Save.put(); stage._buzz(120, .8); gifts())
	var s := UI.label(Lang.t("title.sub"), 44 if not port() else 42); var a := UI.btn(Lang.t("title.market"), 68, UI.YOLK, func(): _first(market)); var c := UI.btn(Lang.t("title.feast"), 60, UI.LEAF, func(): _first(pages.feast)); var b := UI.btn(Lang.t("title.versus"), 60, UI.RED, func(): versus()); var d := UI.btn(Lang.t("title.book"), 60, UI.PAPER, func(): pages.book())
	for k in [b, c, d]: k.custom_minimum_size = Vector2(396 if port() else 300, 132)
	UI.even([b, c, d])
	a.custom_minimum_size = Vector2(816 if port() else 380, 156)
	var cup := UI.icon("medal", 92, _cup); cup.draw.connect(func(): if Save.due().size(): cup.draw_circle(Vector2(84, 10), 19, UI.INK, true, -1, true); cup.draw_circle(Vector2(84, 10), 15, UI.RED, true, -1, true))
	var side := [UI.icon("gear", 92, pages.options), cup]
	if _can_full(): side.append(UI.icon("full", 92, _full))
	if port():
		l.position = Vector2(V.x / 2, V.y * .15); put(s, Vector2(V.x / 2, V.y * .15 + 205)); put(a, Vector2(V.x / 2, V.y - 440)); put(c, Vector2(V.x / 2 - 210, V.y - 280)); put(b, Vector2(V.x / 2 + 210, V.y - 280)); put(d, Vector2(V.x / 2 - 210, V.y - 132))
		for i in side.size(): put(side[i], Vector2(V.x / 2 + 210 + (i - (side.size() - 1) * .5) * 120, V.y - 132))
	else:
		l.position = Vector2(V.x / 2, V.y * .22); put(s, Vector2(V.x / 2, V.y * .22 + 200))
		var x := V.x / 2 - 480.0
		for q in [a, c, b, d]: put(q, Vector2(x, V.y - 112)); x += 340.0 if q == a else 315.0
		for i in side.size(): put(side[i], Vector2(80 + i * 112, 80))
	root.set_meta("main", a)
	if not keep: pop_in(a, .15); pop_in(c, .22); pop_in(b, .29); pop_in(d, .36)

func _cup() -> void: # 有能领的，就直接翻到那一组
	var l := Save.due(); wall.nums = false
	if l.size(): wall.group = l[0].g
	wall.show()

func _first(go: Callable) -> void: # 头一回玩：先看看怎么回事，再学两分钟
	var to := go
	if not Save.d.seen.has("learn") and Save.reached() == 0: after = go; to = lesson
	if go == Callable(market) and not Save.d.seen.has("open") and Save.d.map.is_empty(): Save.d.seen["open"] = true; Save.put(); story.play("open", to) # 先去吃过流水席、先学过的，进夜市照样从头看起
	else: to.call()

# ---------------- 教学 ----------------
var after := Callable()
var story := Story.new(self)
var wall := Wall.new(self)
func arena_on() -> void: street.show_as(""); stage.visible = true

func lesson() -> void:
	run += 1; puff = 1.0; hand = null; mode = "learn"; screen = "fight"; paused = false; hud.duo = false; ctl.duo = false; ctl.portrait = port(); ctl.reset(); hud.adds = [{}, {}]; hud.wins = [0, 0]; hud.need = 0; hud.clock = 0; hud.names = [Lang.t("hud.me"), Lang.t("hud.dummy")]; Snd.music("fight"); Save.d.seen["learn"] = true; Save.put(); opt = OPT.duplicate(true); arena_on()
	study = Lesson.new(self); study.start(); _margins(); _fight_ui()

func _learned() -> void: Save.top("learn", 1); Save.put(); _leave_lesson(); gifts()
func _leave_lesson() -> void: stage.state = "off"; study = null; mode = ""; var go := after if after.is_valid() else title; after = Callable(); go.call()

# ---------------- 夜市：八个摊，一摊四关 ----------------
func _basket(c: Control, r: float, on: bool, mark: bool) -> void:
	var o := Vector2(c.size.x / 2, r + 14)
	if mark: c.draw_circle(o, r + 14, UI.YOLK, true, -1, true)
	c.draw_circle(o + Vector2(0, 8), r + 5, UI.INK, true, -1, true); c.draw_circle(o, r, Color("d9a55c") if on else Color("7d5a43"), true, -1, true); c.draw_circle(o, r * .86, UI.INK, true, -1, true); c.draw_circle(o, r * .83, Color("f7e2b2") if on else Color("5a3a2c"), true, -1, true)
	for i in 9: var x := (i - 4) * r * .19; var h := sqrt(maxf(0, r * r * .66 - x * x)); c.draw_line(o + Vector2(x, -h), o + Vector2(x, h), Color(0, 0, 0, .07), 3)

const ICONS := ["duel", "wave", "serve", "ball", "boss"]
func art_icon(p: Control, k: String, c: Vector2, r: float, dim := false) -> void: # 玩法的小图标
	var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; n.material = Ink.lay; p.add_child(n); n.position = c; n.draw.connect(func(): stage.art.cell(n, ICONS.find(k), 7, Vector2.ZERO, r * .75, Color.WHITE if not dim else Color(.45, .38, .42)))

func chip(right: Vector2, s: String, kind: String) -> float: # 右上角的星星数、铜板数。返回占了多宽
	var w := UI.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x + 104; var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(c); c.size = Vector2(w, 70); c.position = right - Vector2(w, 35)
	c.draw.connect(func():
		var b := StyleBoxFlat.new(); b.bg_color = Color(.16, .05, .04, .72); b.set_corner_radius_all(35); c.draw_style_box(b, Rect2(Vector2.ZERO, c.size))
		if kind == "star": UI.star(c, Vector2(42, 34), 20, true)
		elif kind == "chili": Art.add(c, "chili", Vector2(42, 35), 27, false)
		else: UI.coin(c, Vector2(42, 35), 20)
		UI.text(c, Vector2(76, 50), s, 42, UI.PAPER, -1, .2))
	return w

func _owed() -> String: # 收服了掌柜，那段戏却没看到（比如当时关掉了），补上最近的一段
	var out := ""; var all := range(Save.reached()).map(func(i): return "end" if i == 7 else "join%d" % i)
	if int(Save.d.hot.get("7-3", 0)) > 0: all.append("hot")
	for id in all: if not Save.d.seen.has(id): Save.d.seen[id] = true; out = id
	return out

func market() -> void:
	var owe := _owed()
	if owe != "": last_result = { scene = owe }; _scene_next(); return
	page("market"); if Save.reached() < 8: Save.d.spicy = false
	if not Save.open(at.x, at.y): at = _next_node()
	if not Save.has_char(Save.d.who): Save.d.who = 0
	Save.d.at = "%d-%d" % [at.x, at.y]; var hot: bool = Save.d.spicy; var s := at.x; var L: Dictionary = Data.STREET[s].nodes[at.y]
	street.refresh(); street.go(s, not is_instance_valid(street.walker) and absf(street.cam - s) > 1.5)
	var strip := Control.new(); strip.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(strip); strip.set_meta("x0", -inset.x); strip.position.y = -inset.y; street.strip = strip; street._step(0); var main: Button
	for i in range(maxi(0, s - 1), mini(8, s + 2)):
		for k in 4:
			var ok := Save.open(i, k); var N: Dictionary = Data.STREET[i].nodes[k]; var boss: bool = N.t == "boss"; var R := (58.0 if boss else 48.0) * (1.0 if not port() else 1.25); var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.disabled = not ok; b.size = Vector2(R * 2 + 16, R * 2 + 60); b.position = street.node_at(i, k) - Vector2(R + 8, R + 8)
			for q in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
			var got := Save.got(i, k); var here := at == Vector2i(i, k); b.draw.connect(func():
				var c := Vector2(R + 8, R + 8); b.draw_set_transform(c + Vector2(0, 8), 0, Vector2(1, .8)); b.draw_circle(Vector2.ZERO, R + 6, UI.INK, true, -1, true); b.draw_set_transform(c, 0, Vector2(1, .8)); b.draw_circle(Vector2.ZERO, R + 2, UI.INK, true, -1, true); b.draw_circle(Vector2.ZERO, R - 3, UI.YOLK if here else Color("fffaf0") if ok else Color("6a4a48"), true, -1, true); b.draw_circle(Vector2.ZERO, R * .78, (Color("ffd98a") if here else Color("ffe3dc") if hot else Color("efe2cc")) if ok else Color("543634"), true, -1, true); b.draw_set_transform(Vector2.ZERO)
				if ok: for j in 3: UI.star(b, c + Vector2((j - 1) * R * .68, R * .8 + 22), R * .25, (got >> j) & 1 == 1))
			strip.add_child(b); art_icon(b, N.t, Vector2(R + 8, R + 4), R * .62, not ok); b.pressed.connect(func(): Snd.play("eat"); at = Vector2i(i, k); market())
			if here: main = b
	street.hero(Save.look(Save.d.who), Save.d.hat, street.node_at(s, at.y) - Vector2(0, 38 if not port() else 48))
	# 顶上一排
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80)); var x := V.x - 26
	x -= chip(Vector2(x, 60), str(Save.d.coin), "coin") + 14; chip(Vector2(x, 60), "%d/96" % Save.stars(hot), "star" if not hot else "chili")
	put(UI.icon("book", 92, pages.book), Vector2(190, 80)); var bl := UI.label(Lang.t("market.book"), 28); put(bl, Vector2(190, 146 + 14 * bl.text.count("\n")), root, 130)
	var hotb: Button
	if Save.reached() == 8: var h := UI.btn(Lang.t("market.mild" if hot else "market.spicy"), 42, UI.PAPER if hot else UI.RED, func(): Save.d.spicy = not hot; Save.put(); Snd.play("fire"); at = _next_node(); market()); h.custom_minimum_size = Vector2(180, 92); put(h, Vector2(344, 80) if not port() else Vector2(V.x - 134, V.y - 514 + 66)); hotb = h
	for d in [-1, 1]: if s + d >= 0 and s + d < 8 and Save.open(s + d, 0): put(UI.icon("left" if d < 0 else "right", 96, func(): _stall(d)), Vector2(V.x / 2 + d * (V.x / 2 - 66), street.gy - inset.y - (150 if not port() else 250)))
	# 下面一张卡：这一关是什么、我用谁
	var sz := Vector2(V.x - 32, 208) if not port() else Vector2(V.x - 32, 500); var y0 := V.y - sz.y - 14; var card := Panel.new(); card.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 34, 8)); root.add_child(card); card.size = sz; card.position = Vector2(16, y0)
	if hotb and port(): root.move_child(hotb, -1)
	var tx := 392.0 if not port() else 40.0; var got := Save.got(s, at.y); var who: int = Save.d.who; var goals := [Lang.t("goal.win"), Data.goal(L.goals[0]), Data.goal(L.goals[1])]; var name := Data.node_name(L, who, _pal(L, who)); var sub := Lang.t("how." + L.t) if L.get("rule", "") == "" else Lang.t("how.rule", [Lang.t("how." + L.t), Lang.t("rule." + L.rule)]); var wide := V.x - tx - 500 if not port() else V.x - 300
	var face := Control.new(); face.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(face); var me := Control.new(); me.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(me)
	var info := Control.new(); info.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(info); info.position = Vector2(16 + tx, y0); info.draw.connect(func():
		UI.text(info, Vector2(0, 66), "%d-%d  %s" % [s + 1, at.y + 1, name], 52, UI.INK, -1, 0, wide); UI.text(info, Vector2(0, 114), sub, 34, Color("7a4a38"), -1, 0, wide if not port() else V.x - 110 - (190 if hotb else 0))
		for j in 3: var p := Vector2(20 + j * 284, 164) if not port() else Vector2(20, 164 + j * 52); UI.star(info, p, 18, (got >> j) & 1 == 1); UI.text(info, p + Vector2(34, 12), goals[j], 32, UI.INK, -1, 0, 236 if not port() else 460))
	var mc := Vector2(196, y0 + 88) if not port() else Vector2(214, y0 + 384); var v := _portrait(me, who, mc, 58); v.hat = Save.d.hat
	for d in [-1, 1]: put(UI.icon("left" if d < 0 else "right", 80, func(): swap_who(d); market()), mc + Vector2(d * 122, 4))
	var nm := UI.label(Data.CHARS[who].name, 34, UI.INK, false); put(nm, mc + Vector2(0, 80), root, 300)
	if L.t in ["duel", "boss", "ball"]: var o := _portrait(face, 0, Vector2(V.x - 130, y0 + (210 if not hotb else 232)) if port() else Vector2(V.x - 392, y0 + 66), 66 if port() else 42, _foe_look(L, who)); if L.who < 0: o.tint(Color(.35, .28, .5))
	var go := UI.btn(Lang.t("market.fight" if L.t != "serve" else "market.open"), 66, UI.YOLK, _go_solo); go.custom_minimum_size = Vector2(290, 132) if not port() else Vector2(400, 140); put(go, Vector2(V.x - 188, y0 + 100) if not port() else Vector2(V.x - 250, y0 + 402)); root.set_meta("main", go); root.set_meta("node", main)

func _foe_look(L: Dictionary, who: int) -> Dictionary: return Save.look(who) if L.who < 0 else Data.twin(Data.CHARS[L.who]) if L.who == who else Data.CHARS[L.who]

func _stall(d: int) -> void: # 走到隔壁摊
	var s := clampi(at.x + d, 0, 7)
	if s == at.x or not Save.open(s, 0): return
	at = Vector2i(s, 0); for k in 4: if Save.open(s, k): at.y = k; if Save.got(s, k) == 0: break
	Snd.play("land", 1.3); market()

func _next_node() -> Vector2i: # 还没过的第一关
	for s in 8: for k in 4: if Save.got(s, k) == 0: return Vector2i(s, k)
	return Vector2i(7, 3)

func swap_who(s: int) -> void:
	var i: int = Save.d.who
	for k in 8:
		i = posmod(i + s, 8)
		if Save.has_char(i): break
	Save.d.who = i; Save.put()

func _portrait(p: Control, who: int, at: Vector2, r: float, ch := {}) -> BlobView: # 不给 ch 就是玩家自己的花色
	var v := BlobView.new().init(ch if ch else Save.look(who)); v.rd = r * .8; p.add_child(v); v.position = at; v.aim = Vector2(0, .3); v.set_meta("r", r); _live.append(v); return v

var _live: Array = []
func _process(dt: float) -> void:
	_live = _live.filter(func(v): return is_instance_valid(v) and v.is_inside_tree())
	for v in _live: v.animate(dt, v.get_meta("r"))
	if puff > 0: puff = maxf(0, puff - minf(dt, .04) * 2.6); steam.queue_redraw()
	if study and not paused: study.tick(dt)
	if screen == "story": story.tick(dt)
	_pace(dt); _count(dt); _toasts(); _pad_nav(dt); cursor.queue_redraw()

# ---------------- 双人 ----------------
const DUO := ["duel", "ball", "coop"]
func versus() -> void:
	page("versus"); var coop: bool = Save.d.duo == 2
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80)); var touch := DisplayServer.is_touchscreen_available(); var bw := 224.0
	for i in 3: var b := UI.btn(Lang.t("versus." + DUO[i]), 46, UI.YOLK if Save.d.duo == i else UI.PAPER, func(): Save.d.duo = i; Save.put(); versus()); b.custom_minimum_size = Vector2(bw, 96); put(b, Vector2(V.x / 2 + (i - 1) * (bw + 14) + (60 if port() else 0), 80))
	put(UI.label(Lang.t("versus.%s.how" % DUO[Save.d.duo]) if not coop or Save.d.coop == 0 else Lang.t("versus.coop.best", Save.d.coop), 38, Color("ffd9a0")), Vector2(V.x / 2, 172))
	for i in 2:
		var key := "p1" if i == 0 else "p2"; var ch: Dictionary = Data.CHARS[Save.d[key]]
		var c := Vector2(V.x / 2, V.y * (.6 if i == 0 else .285)) if port() else Vector2(V.x * (.25 if i == 0 else .75), V.y * .46); var r := 108.0 if port() else 112.0
		var h := Control.new(); h.size = Vector2(r * 3, r * 3); h.position = c - Vector2(r * 1.5, r * 1.5 + 14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(h); h.draw.connect(func(): _basket(h, r * 1.42, true, false)); _portrait(h, Save.d[key], Vector2(r * 1.5, r * 1.42 + 14), r * .82).hat = Save.d["h%d" % (i + 1)]
		for s in [-1, 1]: put(UI.icon("left" if s < 0 else "right", 92, func(): Save.d[key] = posmod(Save.d[key] + s, 8); Save.put(); versus()), c + Vector2(s * r * 2.05, 0))
		if Save.d.hats.size(): put(UI.icon("hat", 76, func(): _next_hat("h%d" % (i + 1)); versus()), c + Vector2(r * 1.2, r * 1.12))
		put(UI.label(ch.name, 50), c + Vector2(0, r * 1.42 + 38)); put(UI.label(Lang.t("ult.line", [ch.ult, ch.ultt]), 34, Color("ffd9a0")), c + Vector2(0, r * 1.42 + 90), root, V.x * .47 if not port() else 0.0)
		var how := Lang.t("versus." + (["touch_l", "touch_r"] if touch else ["keys_l", "keys_r"])[i])
		if Save.d.versus > 0: how = Lang.t("word.you") if i == 0 else ""
		elif touch and port(): how = Lang.t("versus." + ["touch_near", "touch_far"][i])
		if how: put(UI.label(how, 32, UI.YOLK), c + Vector2(0, -r * 1.42 - 34), root, V.x * .27 if not port() else 0.0)
	var ar: Dictionary = Data.ARENAS[Save.d.arena] if Save.d.arena >= 0 else { name = Lang.t("arena.any"), note = Lang.t("arena.any.note") }; var ay := V.y - (276.0 if port() else 112.0); var ax := V.x / 2 if port() else V.x * .33
	for s in [-1, 1]: put(UI.icon("left" if s < 0 else "right", 88, func(): Save.d.arena = posmod(Save.d.arena + 1 + s, 9) - 1; Save.put(); versus()), Vector2(ax + s * 270, ay))
	put(UI.label(ar.name, 54), Vector2(ax, ay - (20 if ar.note else 0)), root, 430); if ar.note: put(UI.label(ar.note, 32, Color("ffd9a0")), Vector2(ax, ay + 36))
	var vb := UI.btn(Lang.t("versus.mate" if Save.d.duo == 2 else "versus.rival", Lang.t("versus.%d" % Save.d.versus)), 38, UI.LEAF if Save.d.versus else UI.PAPER, func(): Save.d.versus = (Save.d.versus + 1) % 4; tally = [0, 0]; Save.put(); versus()); vb.custom_minimum_size = Vector2(350, 84); put(vb, Vector2(V.x * .25, V.y - 120) if port() else Vector2(V.x / 2, 262))
	var go := UI.btn(Lang.t("market.fight"), 72, UI.YOLK, _go_duo); go.custom_minimum_size = Vector2(380, 136); root.set_meta("main", go); put(go, Vector2(V.x * .73, V.y - 120) if port() else Vector2(V.x * .75, V.y - 112))

# ---------------- 对局 ----------------
func _next_hat(k: String) -> void: var l: Array = [""] + Save.d.hats; Save.d[k] = l[(l.find(Save.d[k]) + 1) % l.size()]; Save.put(); Snd.play("eat")

func _go_duo() -> void:
	var lv: int = Save.d.versus; mode = "duo" if lv == 0 else "spar"; var k: int = Save.d.duo; var o: Dictionary = [{ mode = "duel", dishes = true }, { mode = "ball", dishes = true, goals = 3 }, { mode = "wave", coop = true, endless = true, dishes = true }][k]
	_match([Save.d.p1, Save.d.p2], Save.d.arena if Save.d.arena >= 0 else randi() % 8, { ai = [-1.0, .08, .4, .74][lv], hats = [Save.d.h1, Save.d.h2], need = 2 if k == 0 else 1, o = o, song = "wave" if k == 2 else "", looks = [Save.look(Save.d.p1), Save.look(Save.d.p2) if Save.d.p1 != Save.d.p2 else null] })

func _go_solo() -> void: # 把地图上选中的这一关开起来
	var hot: bool = Save.d.spicy; var L: Dictionary = Data.hot(at.x, at.y) if hot else Data.STREET[at.x].nodes[at.y].duplicate(true); var who: int = Save.d.who; mode = "solo"
	if mercy_at != at: mercy_at = at; mercy = 0
	var o := L.duplicate(true); o.mode = "duel" if L.t == "boss" else L.t; o.boss = L.t == "boss"; o.erase("goals"); var solo: bool = L.t in ["wave", "serve"]; var foe: int = L.get("who", 0); var ease_off := mini(mercy, 8); var gear: Dictionary = L.get("adds", {}).duplicate()
	if ease_off >= 3 and gear.size(): gear.erase(gear.keys()[0]) # 连输三场，少带一样配料；五场，一样都不带
	if ease_off >= 5: gear = {}
	if L.t == "ball": o.goals = 3
	if ease_off and solo: o.tough = o.get("tough", 1.0) - .05 * ease_off; o.pace = o.get("pace", 1.0) - .05 * ease_off
	if ease_off and o.boss:
		o.limit -= 5.0 * ease_off; o.rush *= 1 - .1 * ease_off
		if o.has("helper"): o.helper.every *= 1 + .12 * ease_off
	_match([who] if solo else [who, foe if foe >= 0 else who], Data.STREET[at.x].arena, { ai = maxf(.02, L.get("skill", 0.0) - .05 * ease_off), adds = [{}, gear], hats = [Save.d.hat, "crown" if L.t == "boss" and at.x == 7 else "chef" if L.t == "boss" else ""], o = o, looks = [Save.look(who)], shadow = foe < 0, pal = _pal(L, who), song = { wave = "wave", serve = "fight2", ball = "fight", boss = "boss" }.get(L.t, "") })

func _pal(L: Dictionary, who: int) -> bool: return L.t in ["duel", "ball"] and L.get("who", -1) >= 0 and L.who != who and Save.has_char(L.who) # 对面是已经入伙的

func _match(c: Array, a: int, q := {}) -> void:
	if screen != "fight": puff = 1.0
	opt = OPT.duplicate(true); opt.merge(q, true); hand = null; marks_off(); arena_on()
	chars = c; arena = a; wins = [0, 0]; round_no = 0; log = { lost = 0, hits = 0, shots = 0, saves = 0, overs = 0, catch = 0, ult = 0, combo = 0, miss = 0, against = 0, wave = 0, max = 100.0, t = 0.0 }
	stage.quiet = false; hud.wins = wins; hud.clock = 0; hud.hint2 = []; hud.need = opt.need if opt.need > 1 else 0; hud.adds = opt.adds; hud.duo = mode == "duo"; ctl.duo = mode == "duo"; hud.names = c.map(func(i): return Data.CHARS[i].name); if c.size() < 2: hud.names.append("")
	if mode != "duo":
		hud.names[0] = Lang.t("hud.me")
		if c.size() > 1: hud.names[1] = Data.rival(c[1], c[0])
	elif hud.names[0] == hud.names[1]: hud.names = (["versus.left", "versus.right"] if not port() else ["versus.near", "versus.far"]).map(func(k): return Lang.t(k))
	if opt.shadow: hud.names[1] = Lang.t("word.shadow")
	if mode == "solo": for g in Data.STREET[at.x].nodes[at.y].goals: if g.begins_with("fast:"): hud.clock = int(g.substr(5))
	Snd.music(opt.song if opt.song else "fight2" if a % 2 else "fight"); _round()

var skip := false                # 亮相时按一下就跳过
func _round() -> void:
	round_no += 1; screen = "fight"; ctl.portrait = port(); ctl.reset(); ctl.enabled = false
	stage.start({ arena = arena, chars = chars, ai = [-1.0, -1.0 if mode == "duo" else opt.ai], portrait = port(), keep = round_no > 1, adds = opt.adds, hats = opt.hats, looks = opt.looks, shadow = opt.shadow, o = opt.o })
	hud.show_m = [22.0, 22.0]; hud.show_h = [0.0, 0.0]; hud.show_l = [stage.sim.blobs[0].limit, stage.sim.blobs[-1].limit]; _margins(); _fight_ui(); run += 1; var f := run
	var touch := DisplayServer.is_touchscreen_available()
	if round_no == 1:
		skip = false; var host := Control.new(); host.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(host); var brief: bool = chars.size() < 2 or opt.o.get("coop", false)
		if brief: pages.brief(host)
		else: pages.vs(host)
		Snd.play("go", .75); var left := 1.8 if not brief else 2.1
		while left > 0 and not skip:
			await get_tree().process_frame
			if f != run: return
			if not paused: left -= get_process_delta_time()
			if not is_instance_valid(host): break
		if is_instance_valid(host): host.queue_free()
	if touch and mode != "duo" and round_no == 1 and Save.num("rounds") < 3: hud.touch_help = 7.0
	if opt.need > 1:
		var n := _shout(Lang.t("call.%d" % mini(round_no, 5)), 130, UI.PAPER); Snd.play("tick")
		await get_tree().create_timer(.7, false).timeout
		if f != run: return
		if is_instance_valid(n): n.queue_free()
	var g := _shout(Lang.t("call.fight" if opt.o.get("mode", "") != "serve" else "call.open"), 190, UI.YOLK); Snd.play("go"); stage.go(); ctl.enabled = true
	var t := g.create_tween(); t.tween_interval(.45); t.tween_property(g, "modulate:a", 0.0, .25); t.tween_callback(g.queue_free)
	if mode == "duo" and round_no == 1 and Save.num("duo") < 2: _say("", 7.0); hud.hint2 = [Lang.t("tip.touch")] if touch else [Lang.t("tip.keys_l"), Lang.t("tip.keys_r")]
	elif opt.o.get("mode", "") == "ball": _hint("ball")

func facing() -> bool: return port() and mode == "duo" # 两个人面对面坐，一人看一头

func _shout(s: String, sz: int, c: Color) -> Control:
	var h := Control.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(h); h.position = V * .5
	for i in 2 if facing() else 1: var g := Control.new(); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(g); g.rotation = PI * i; var l := UI.label(s, sz, c); put(l, Vector2(0, sz * .75 if facing() else 0.0), g); pop_in(l)
	return h

func _fight_ui() -> void:
	_clear(); hud.visible = true
	var p := UI.icon("pause", 88, _pause); put(p, Vector2(V.x / 2, 66) if not (port() and mode == "duo") else Vector2(V.x - 56, V.y / 2))
	if not (port() and mode == "duo"): p.position.y = 20
	if mode == "learn": put(UI.icon("skip", 88, _leave_lesson), Vector2(V.x - 70, V.y - 80 if not port() else V.y - 90.0))

func _say(s: String, t := 4.0) -> void: hud.hint = s; hud.hint_t = t; hud.hint2 = []

func _hint(k: String) -> void: # 每条只教一次
	if mode == "learn" or hud.hint2.size() and hud.hint_t > 0: return
	if k == "heat": # 绝活最要紧：没放过就每场都提一回
		if Save.num("ult") > 0 or log.ult > 0 or log.has("told"): return
		log.told = true; Save.d.seen.erase(k)
	if Save.d.seen.has(k): return
	Save.d.seen[k] = true; Save.put()
	if Hud.TIPS.has(k): _say(Lang.t("tip." + k), Hud.TIPS[k])

var idle := false
func _round_over(w: int) -> void:
	if mode == "learn":
		if study.over(w): _learned()
		return
	wins[w] += 1; ctl.enabled = false; var st := stage.stats
	for k in ["hits", "shots", "saves", "catch", "ult"]: log[k] += st[k][0]
	log.overs += stage.sim.blobs[0].overs
	for k in ["miss", "against"]: log[k] += st[k]
	log.combo = maxi(log.combo, st.combo); log.wave = st.wave; log.max = maxf(log.max, st.max[0]); log.t += st.t; Save.add("rounds"); Save.add("time", int(st.t))
	idle = mode == "spar" and stage.sim.coop and st.shots[0] < st.wave # 搭档是电脑，自己没怎么开炮，这一局就不记功
	if not idle: Save.top("combo", st.combo); Save.add("pops", stage.sim.pops)
	if mode != "duo":
		for k in ["hits", "shots", "saves", "catch", "eat", "ult"]: Save.add(k, st[k][0])
		_deeds(w, st)
	if w == 1: log.lost += 1
	if wins[w] >= opt.need: _result(w)
	else: hud.wins = wins; Save.put(); _round()

func _deeds(w: int, st: Dictionary) -> void: # 这一局有没有做成什么了不起的事，成就要用
	var s := stage.sim; var me := s.blobs[0]; var who: int = chars[0]; var duel: bool = chars.size() > 1 and not s.ball and not s.coop
	Save.used(who, 0); if st.ult[0] > 0: Save.used(who, 2)
	Save.top("catchs", st.catch[0]); if Time.get_time_dict_from_system().hour < 5: Save.top("night", 1)
	if s.serve.size(): Save.add("served", s.serve.get("done", 0)); if w == 0 and st.miss == 0: Save.top("nomiss", 1)
	if s.ball: Save.add("goals", s.score[0]); Save.top("own", mini(1, st.own)); if w == 0 and s.score[1] == 0: Save.top("shut", 1)
	if w == 1 and me.dead and st.t - maxf(st.hurt, me.stunk) > 2.5 and st.ate_t > maxf(st.hurt, me.stunk): Save.top("greedy", 1)
	if w == 1 and opt.shadow: Save.top("shade", 1)
	if duel: Save.add("aimed", st.shots[0]); Save.add("landed", mini(st.hits[0], st.shots[0]))
	if w != 0: return
	Save.add("won"); Save.used(who, 1)
	if st.shots[0] == 0 and st.ult[0] == 0 and not s.coop: Save.top("peace", 1)
	if not Save.d.cast.has(who): Save.d.cast.append(who)
	if not duel: return
	Save.add("wins"); Save.least("quick", ceili(st.t)); if st.t <= 20: Save.top("fast", 1)
	Save.top("heavy", int(st.max[0])); if me.m <= 45: Save.top("slim", 1)
	if st.taken == 0: Save.top("clean", 1)
	if st.shots[0] >= 8 and st.hits[0] >= st.shots[0] * .6: Save.top("sharp", 1)
	if me.over > 0: Save.top("brink", 1)
	for k in ["back", "bank", "ult"]: if k == st.last: Save.top(k + "ko", 1)

func _result(w: int) -> void:
	last_result = { w = w, got = 0, was = 0, coin = 0, scene = "", eaten = "" }; var R := last_result; var coop: bool = opt.o.get("coop", false); if mode in ["duo", "spar"] and not coop: tally[w] += 1
	if mode == "solo":
		if w == 0 and mercy >= 5: Save.top("grit", 1)
		mercy = mercy + 1 if w == 1 else 0
		if w == 0:
			var L: Dictionary = Data.STREET[at.x].nodes[at.y]; var got := 1 + (2 if Data.met(L.goals[0], log) else 0) + (4 if Data.met(L.goals[1], log) else 0); var key := "%d-%d" % [at.x, at.y]; R.was = Save.got(at.x, at.y); R.got = got; var fresh: int = Save.count(R.was | got) - Save.count(R.was)
			R.coin = 5 + fresh * 10 + (15 if R.was == 0 else 0) + (10 if Save.d.spicy else 0); Save.book()[key] = R.was | got
			if at.y == 3: R.scene = ("hot" if at.x == 7 else "") if Save.d.spicy else "end" if at.x == 7 else "join%d" % at.x
			if Save.d.seen.has(R.scene): R.scene = ""
			if Save.d.spicy and Save.d.map.has(key): Save.d.map[key] = int(Save.d.map[key]) | got
	if mode in ["duo", "spar"] and not idle: Save.add("duo")
	if mode == "spar" and w == 0: R.coin = 3 * int(Save.d.versus)
	if coop and not idle: R.best = log.wave > Save.d.coop; Save.d.coop = maxi(Save.d.coop, log.wave); R.coin = log.wave * 2
	if mode == "run": pages.done(w)
	Save.earn(R.coin); Save.put(); screen = "result"; hand = null; shown_at = Time.get_ticks_msec(); ctl.enabled = false; Snd.play("win" if w == 0 or mode == "duo" or coop else "lose"); Snd.heat = 0; _result_ui(true); gifts()

func _result_ui(anim := false) -> void:
	if facing() and not opt.o.get("coop", false): _result_facing(anim); return
	_clear(); hud.visible = false; shade_bg(.62); var R := last_result; var w: int = R.w; var coop: bool = opt.o.get("coop", false); var win := w == 0 or mode == "duo" or coop; var cx := V.x / 2; var cy := V.y / 2 + (0 if port() else 10); var o: Dictionary = opt.o; var kind: String = o.get("mode", "duel"); var popped := _popped()
	var head := Lang.t("end." + (["left", "right"][w] if mode == "duo" else kind if win else "popped" if popped else { serve = "gone", ball = "stolen" }.get(kind, "popped")))
	if coop: head = Lang.t("end.coop", log.wave)
	elif mode == "run" and not win and R.eaten == "": head = Lang.t("end.feast")
	var h := UI.label(head, 124 if port() else 136, UI.YOLK if win else UI.PAPER); put(h, Vector2(cx, cy - (318 if not port() else 350)))
	var hold := Control.new(); hold.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hold)
	for i in 2 if coop else 1: var k := i if coop else w if w < chars.size() else 0; var v := _portrait(hold, chars[k], Vector2(cx + ((i * 2 - 1) * 130 if coop else 0), cy - 58), 112, stage.sim.blobs[k].ch); v.hat = opt.hats[k]; v.joy = 1 if win or w < chars.size() else 0; if not win and w >= chars.size(): v.ouch = 9
	root.move_child(h, -1)
	if opt.shadow and w == 1: for v in hold.get_children(): v.tint(Color(.45, .36, .65))
	if mode == "solo" and win:
		var L: Dictionary = Data.STREET[at.x].nodes[at.y]; var names := [Lang.t("goal.win"), Data.goal(L.goals[0]), Data.goal(L.goals[1])]
		for k in 3:
			var on: bool = (R.got >> k) & 1 == 1; var had: bool = (R.was >> k) & 1 == 1; var real := "" if on or k == 0 else Data.did(L.goals[k - 1], log); var c := Control.new(); c.size = Vector2(280, 130); root.add_child(c); c.position = Vector2(cx + (k - 1) * 286 - 140, cy + 82); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.draw.connect(func(): UI.star(c, Vector2(140, 44), 38, on or had); UI.text(c, Vector2(140, 124), names[k], 32, UI.PAPER if on else Color("ecd0b4"), 0, .28, 276); if real != "": UI.text(c, Vector2(140, 158), real, 28, Color("ffb27a"), 0, .28, 276))
			if anim: pop_in(c, .25 + k * .22); if on: var t := c.create_tween(); t.tween_interval(.3 + k * .22); t.tween_callback(func(): Snd.play("full", 1.0 + k * .2, 6))
	elif mode == "run":
		if win:
			put(UI.label(Lang.t("end.table", _table_no()), 60), Vector2(cx, cy + 110))
			if R.best: put(UI.label(Lang.t("end.best"), 50, Color("9be37a")), Vector2(cx, cy + 180))
		elif R.eaten != "":
			var a := Data.add_of(R.eaten); var n := Control.new(); n.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(n); n.draw.connect(func(): Art.add(n, a.id, Vector2.ZERO, 58)); var l1 := UI.label(Lang.t("end.eaten", [Data.CHARS[chars[1]].name if chars.size() > 1 else Lang.t("end.they"), a.name]), 48, UI.YOLK); var l2 := UI.label(Lang.t("end.eaten.foe" if chars.size() > 1 else "end.eaten.wave"), 36); put(l1, Vector2(cx + 60, cy + 126), root, V.x - 220); put(l2, Vector2(cx + 60, cy + 184), root, V.x - 220); n.position = Vector2(cx - 26 - maxf(l1.size.x, l2.size.x) / 2, cy + 150)
		else: put(UI.label(Lang.t("end.total", R.n), 64), Vector2(cx, cy + 114)); put(UI.label(Lang.t("feast.best", Save.d.daily.best if pages.day != "" else Save.d.best), 40, Color("ffd9a0")), Vector2(cx, cy + 182))
	elif mode == "solo": put(UI.label(Lang.t("end.stat." + kind, { wave = [log.wave, log.combo], serve = [stage.sim.serve.get("done", 0), log.miss], ball = [log.against] }.get(kind, [roundi(log.max), 100 * log.hits / maxi(1, log.shots), log.catch])), 42), Vector2(cx, cy + 114)); put(UI.label(_advice(), 40, UI.YOLK), Vector2(cx, cy + 186))
	elif coop:
		put(UI.label(Lang.t("end.stat.coop", [stage.sim.pops, log.combo]), 46), Vector2(cx, cy + 110))
		if R.get("best", false): put(UI.label(Lang.t("end.best"), 50, Color("9be37a")), Vector2(cx, cy + 180))
		if idle: put(UI.label(Lang.t("end.idle"), 40, UI.YOLK), Vector2(cx, cy + 180))
	else: put(UI.label("%d : %d" % ([stage.sim.score[0], stage.sim.score[1]] if kind == "ball" else [wins[0], wins[1]]), 90), Vector2(cx, cy + 120)); if tally[0] + tally[1] > 1: put(UI.label(Lang.t("end.sum", tally), 46, Color("ffd9a0")), Vector2(cx, cy + 204))
	if R.coin > 0: var c := Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(c); c.position = Vector2(cx, cy + 270); c.draw.connect(func(): UI.coin(c, Vector2(-40, 0), 21); UI.text(c, Vector2(-8, 14), "+%d" % R.coin, 40, UI.YOLK, -1)); if anim: pop_in(c, .9); var t := c.create_tween(); t.tween_interval(.95); t.tween_callback(func(): Snd.play("coin"))
	var y := cy + (390 if port() else 364); var bs := []
	bs.append(UI.btn(Lang.t("word.back"), 54, UI.PAPER, _home))
	if mode == "run":
		if win: bs.append(UI.btn(Lang.t("end.pick"), 54, UI.YOLK, pages.pick))
		elif R.eaten != "": bs.append(UI.btn(Lang.t("end.rematch"), 54, UI.YOLK, pages.fight))
		else:
			if pages.day != "": bs.append(pages.share_btn(54))
			bs.append(UI.btn(Lang.t("end.new"), 54, UI.YOLK, func(): pages._sit(pages.day != "")))
	elif R.scene != "": bs = [UI.btn(Lang.t("word.go_on"), 60, UI.YOLK, _scene_next)]
	else:
		bs.append(UI.btn(Lang.t("word.again"), 54, UI.YOLK if not (mode == "solo" and win) else UI.PAPER, _again))
		if mode == "solo" and win and at != Vector2i(7, 3): bs.append(UI.btn(Lang.t("word.next"), 54, UI.YOLK, func(): _step_on(); market()))
	root.set_meta("main", bs[-1])
	for i in bs.size(): bs[i].custom_minimum_size = Vector2(240, 116); put(bs[i], Vector2(cx + (i - (bs.size() - 1) * .5) * 268, y))
	if anim: pop_in(h)

var tally := [0, 0]              # 今天和朋友打成几比几
func _result_facing(anim: bool) -> void: # 面对面坐：各看各的那一半
	_clear(); hud.visible = false; shade_bg(.62); var w: int = last_result.w; var s := stage.sim; var ball: bool = s.ball != null; var pts: Array = s.score if ball else wins; var c := Vector2(V.x / 2, V.y / 2)
	for i in 2:
		var g := Control.new(); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(g); g.position = c; g.rotation = PI * i; var won := i == w
		var h := UI.label(Lang.t("end.you." + ("win" if won else "ball" if ball else "burst")), 120, UI.YOLK if won else UI.PAPER); put(h, Vector2(0, 162), g); if anim: pop_in(h, .1 * i)
		var v := _portrait(g, chars[i], Vector2(0, 412), 118, s.blobs[i].ch); g.move_child(h, -1); v.hat = opt.hats[i]; v.joy = 1.0 if won else 0.0; if not won: v.ouch = 9
		put(UI.label("%d : %d" % [pts[i], pts[1 - i]], 90), Vector2(0, 592), g)
		if tally[0] + tally[1] > 1: put(UI.label(Lang.t("end.sum", [tally[i], tally[1 - i]]), 46, Color("ffd9a0")), Vector2(0, 672), g)
	var b := UI.btn(Lang.t("word.back"), 54, UI.PAPER, _home); var a := UI.btn(Lang.t("word.again"), 54, UI.YOLK, _again); root.set_meta("main", a)
	for q in [[b, -150], [a, 150]]: q[0].custom_minimum_size = Vector2(260, 116); put(q[0], c + Vector2(q[1], 0))

func _step_on() -> void: at = Vector2i(at.x, at.y + 1) if at.y < 3 else Vector2i(mini(at.x + 1, 7), 0)
func _scene_next() -> void: # 收服了掌柜：先演一段，再往下走
	var id: String = last_result.scene; last_result.scene = ""; Save.d.seen[id] = true; Save.put(); story.play(id, func(): if id.begins_with("join"): at = Vector2i(int(id.substr(4)), 3); _step_on(); market() else: title(true))

func _table_no() -> int: return pages.run().n
func _home() -> void:
	if screen == "result" and last_result.get("scene", "") != "": _scene_next(); return
	match mode:
		"solo": market()
		"run": pages.feast()
		"duo", "spar": versus()
		_: after = Callable(); title(true)
func _again() -> void: (_go_solo if mode == "solo" else _go_duo).call()
func _popped() -> bool: return opt.o.get("mode", "") == "serve" and stage.sim.blobs[0].dead # 上菜时是自己爆的，不是客人走光
func _advice() -> String: # 输了给一句有用的
	var k := "slim"
	match opt.o.get("mode", "duel"):
		"wave": k = "wave_low" if log.combo < 4 else "wave_full"
		"serve": k = "serve_burst" if _popped() else "serve_late" if log.miss else "serve_far"
		"ball": k = "ball"
		_:
			if log.ult == 0 and log.t > 25: k = "ult"
			elif log.shots < 14: k = "more"
			elif 100 * log.hits < 22 * log.shots: k = "near"
			elif log.catch == 0: k = "catch"
	return Lang.t("advice." + k)

# ---------------- 暂停 ----------------
var pause_box: Control
func _pause() -> void:
	if screen != "fight" or paused: return
	paused = true; get_tree().paused = true; ctl.reset(); _pause_ui()

func _pause_ui() -> void:
	if is_instance_valid(pause_box): pause_box.queue_free()
	var keep := root; pause_box = Control.new(); pause_box.position = Vector2(inset.x, inset.y); pause_box.size = V; layer.add_child(pause_box); root = pause_box; shade_bg(.8); var c := V / 2
	put(UI.label(Lang.t("pause.title"), 110, UI.YOLK), Vector2(c.x, V.y * .13)); pages.knobs(Vector2(c.x, V.y * .45), V.x)
	var a := UI.btn(Lang.t("word.go_on"), 60, UI.YOLK, _resume); var b := UI.btn(Lang.t("pause.quit" if mode != "run" else "pause.give"), 52, UI.PAPER, func(): _resume(); stage.state = "off"; if mode == "run": run += 1; _result(1) else: _home())
	if mode == "run": put(UI.label(Lang.t("pause.cost"), 34, Color("ffd9a0")), Vector2(c.x, V.y * .84 + 92))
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
	elif screen == "story": story.skip()
	elif screen == "closet": pages.book()
	elif screen == "move": pages.code = ""; pages.options()
	elif screen == "book" and pages.from == "market": market()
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
	if b == null or b.size.x > V.x * .9: return
	var r := Rect2(b.global_position, b.size).grow(9 + 3 * sin(Time.get_ticks_msec() * .008)); var w := StyleBoxFlat.new(); w.draw_center = false; w.set_border_width_all(8); w.border_color = Color("8fe3ff"); w.set_corner_radius_all(34); cursor.draw_style_box(w, r)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventKey and e.pressed and not e.is_echo() or e is InputEventJoypadButton and e.pressed: skip = true
	if e is InputEventMouseMotion and e.relative.length() > 2 or e is InputEventScreenTouch: nav = false
	if screen == "market" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: # 左右一划就换摊
		if e.pressed: drag = e.position.x
		elif absf(e.position.x - drag) > 110: _stall(-1 if e.position.x > drag else 1)
	if screen == "market" and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _stall(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)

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

var drag := 0.0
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

