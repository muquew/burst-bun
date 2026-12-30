extends Node

# 界面流程：标题、夜市地图、双人、对局、结算。每个界面都按当前屏幕大小现搭，转屏就重搭。

const READ := 2.4  # 一条提示至少亮这么久，才算看过了
const OPT := {
	seed = 0,  # 联机时两边用同一个
	ai = 0.5,
	adds = [{}, {}],
	hats = ["", ""],
	need = 1,
	looks = [],
	shadow = false,
	pal = false,
	o = {},
	song = "",
	say = "",
}  # o 原样交给 sim.gd 的 _rules()
# 帧率档位：0 是跟着屏幕走。选得比屏幕还高，就等于跟着屏幕走
const CAPS := [0, 30, 60, 90, 120, 144]
const CODE_KEYS := {
	KEY_UP: "u", KEY_DOWN: "d", KEY_LEFT: "l", KEY_RIGHT: "r", KEY_B: "b", KEY_A: "a"
}  # 秘技，见 secret.gd
const CODE_PAD := {
	JOY_BUTTON_DPAD_UP: "u",
	JOY_BUTTON_DPAD_DOWN: "d",
	JOY_BUTTON_DPAD_LEFT: "l",
	JOY_BUTTON_DPAD_RIGHT: "r",
	JOY_BUTTON_B: "b",
	JOY_BUTTON_A: "a",
}
const PAD_WAYS := {
	JOY_BUTTON_DPAD_LEFT: Vector2.LEFT,
	JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT,
	JOY_BUTTON_DPAD_UP: Vector2.UP,
	JOY_BUTTON_DPAD_DOWN: Vector2.DOWN,
}
const RIM := 30.0  # 换场那个圈的笼屉边多宽
const DUO := ["duel", "ball", "coop", "scale", "bomb", "ring", "rally"]  # 存档里记的是第几个，只能往后加
const SONG := {
	wave = "wave",
	bomb = "wave",
	serve = "fight2",
	ring = "fight2",
	rally = "fight2",
	ball = "fight",
	boss = "boss"
}
# 输了的时候标题写什么，没列的就是“你被撑爆了”
const BAD := {
	serve = "gone",
	ball = "stolen",
	scale = "outweighed",
	bomb = "boom",
	ring = "fell",
	rally = "missed"
}

var stage := Stage.new()
var ctl := Controls.new()
var hud := Hud.new()
var layer := CanvasLayer.new()
var street := Street.new()  # 菜单背后的夜市
var cut := Cutin.new()  # 放绝活时的特写
var root := Control.new()  # 当前界面的控件都挂在这
var screen := ""
var at := Vector2i.ZERO  # 夜市里站在第几摊第几关
var mode := ""  # solo 夜市 / run 流水席 / duo 双人 / learn 教学
var wins := [0, 0]
var round_no := 0
var chars := [0, 1]
var arena := 0
var paused := false
var view := Vector2(1600, 900)  # 能放东西的范围（手机上已扣掉刘海）
var full := Vector2(1600, 900)  # 整块屏幕
var inset := Vector4.ZERO  # 左上右下各让开多少
var log := {}
var opt := OPT.duplicate(true)  # 这一场的规矩
var pages := Pages.new(self)
var study: Lesson
var tips := Control.new()  # 飘下来的小条：得了新行头之类
var steam := Control.new()  # 故事里掀笼盖冒的汽
var puff := 0.0
var lid := Control.new()  # 换场的圈，见 later()
var shut := 0.0  # 圈合上多少，1 是全黑
var dark := false  # 全黑着，正在换
var plain := DisplayServer.get_name() == "headless"  # 没有画面的测试里不等，直接换
var last_result := {}
var mercy := 0  # 同一关连输几场，对手就悄悄放点水
var mercy_at := Vector2i(-1, 0)
var run := 0  # 每开一局或离开对局加一，作废还在等的倒计时
var host := ""  # 放在哪家游戏平台上：itch、crazy，空的是自己的网站。那边不许带人离开
var told := false  # 跟平台说过正在打了
var quiet: JavaScriptObject  # 平台网页上的静音从这里传进来
var warned := false  # 这个浏览器存不住进度，说过一次了
var hid: JavaScriptObject  # 网页切到后台时会喊的那一声，得留着，不然就没了
var note: Control  # 盖在页面上的一张说明
var knock: JavaScriptObject
var deaf: JavaScriptObject
var flip: JavaScriptObject  # 手机横着掉头时，网页从这里告诉一声
var came: JavaScriptObject  # 第二份游戏包下好了，网页从这里告诉一声
var held := Callable()  # 等第二份包的那一局
var part: Button  # 右上角那个圈，第二份包下到哪了
var queue: Array = []  # 等着落下来的小条：[行头, 字, 图标]
var slip: Control  # 正挂着的那条
# 左下角的实时帧率，半秒换一次数
var dial := Label.new()
var after := Callable()
var story := Story.new(self)
var wall := Wall.new(self)
var about := About.new(self)
var spar := Versus.new(self)
var keys := Keys.new(self)
var secret := Secret.new(self)
var net := Net.new()  # 联机：和对面的那条线
var key_back := Callable()  # “怎么玩”看完回哪去
var room := Room.new(self)  # 联机的房间页
var skip := false  # 亮相时按一下就跳过
var teach := ["", 0.0]  # 正亮着的提示是哪条、亮了多久
var line := []  # 排着队的提示：[哪条, 等了多久]
var idle := false
var tally := [0, 0]  # 今天和朋友打成几比几
var pause_box: Control
var cursor := Control.new()  # 选中哪个按钮的框
var hand: BaseButton
var hand_at := Vector2.ZERO
var nav := false  # 用过方向键才显示框，一碰鼠标就收起来
var shown_at := 0
var drag := 0.0

var _late_turn := 0  # 转屏要等几帧，最多再等这么多
var _dt := 0.0
var _dn := 0
# 对打时数帧，见 _watch
var _pt := -1.0
var _pn := 0
var _mt := 0.0  # 菜单里也数一数
var _mn := 0
var _ml := 0  # 连着几回跑不动
var _framed := false
var _next := Callable()  # 圈合上以后要做的事
var _still := 0  # 换完先黑着停几帧，等新场景的图读好
var _live: Array = []
var _stick_t := 0.0
var _stick_to := Vector2.ZERO  # 正推着哪边


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# 直接画到屏幕上，不先画到中转画布再整屏拷一遍。靠 engine/direct.patch 才画得正
	if OS.has_feature("web"):
		RenderingServer.viewport_set_render_direct_to_screen(
			get_viewport().get_viewport_rid(), true
		)
	Ink.setup()
	Ink.use(steam)
	UI.speak(Save.d.lang)
	_title_bar.call_deferred()
	stage.font = UI.font
	stage.ctl = ctl
	hud.stage = stage
	hud.ctl = ctl
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE  # ctl 不停：暂停时松开的键也要知道
	add_child(ctl)
	add_child(stage)
	add_child(layer)
	_warm()
	for n in [street, stage.over_fx, hud, cut, root]:
		layer.add_child(n)
	stage.ult.connect(func(b: int): cut.show_ult(stage.sim.blobs[b].ch, opt.hats[b], b))
	var top := CanvasLayer.new()
	top.layer = 5
	add_child(top)
	for n in [lid, steam, tips, cursor]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(n)
	steam.draw.connect(_steam)
	lid.draw.connect(_lid)
	cursor.draw.connect(_cursor)
	dial.add_theme_font_override("font", UI.font)
	dial.add_theme_font_size_override("font_size", 26)
	dial.add_theme_color_override("font_color", Color("d8ffb0"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(8)
	dial.add_theme_stylebox_override("normal", bg)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(dial)
	apply_all()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.round_over.connect(_round_over)
	stage.hint.connect(_hint)
	stage.ko.connect(func(): hud.hint_t = minf(hud.hint_t, 0.3))
	stage.event.connect(
		func(e: Dictionary):
			if mode == "learn" and study:
				study.event(e)
	)
	get_window().size_changed.connect(_resize)
	if OS.has_feature("web"):
		hid = JavaScriptBridge.create_callback(func(_a): _away())
		JavaScriptBridge.get_interface("window").burstLeft = hid
		flip = JavaScriptBridge.create_callback(func(_a): _resize())
		JavaScriptBridge.get_interface("window").burstFlip = flip
		host = str(JavaScriptBridge.eval("window.burstHost||''"))
		if host == "crazy":
			quiet = JavaScriptBridge.create_callback(func(a): Snd.hush = bool(a[0]))
			JavaScriptBridge.get_interface("window").burstQuiet = quiet
			Snd.hush = bool(JavaScriptBridge.eval("!!window.burstMute"))
	_measure()
	at = Save.at()
	if OS.has_feature("web"):
		_late()
	title()
	if OS.has_feature("web"):
		knock = JavaScriptBridge.create_callback(func(_a): _knock())
		JavaScriptBridge.get_interface("window").burstKnock = knock
		deaf = JavaScriptBridge.create_callback(func(_a): _deaf())
		JavaScriptBridge.get_interface("window").burstDeaf = deaf
		_knock()


# 浏览器说有人按了键，可认不出是哪个：多半开着中文输入法
func _deaf() -> void:
	if screen == "fight":
		_say(Lang.t("tip.ime"), 5.0)
	else:
		toast("", Lang.t("tip.ime"))


# 点朋友发的链接来的：直接去那间房。游戏开着的时候又点了一条，也走这儿
func _knock() -> void:
	var code := str(JavaScriptBridge.eval("window.burstGuest()"))
	var back := false
	if code.length() != 4:
		back = Net.can(host) and bool(JavaScriptBridge.eval("window.burstNet.kept()"))
		if not back:
			return
	elif not Net.can(host):
		toast("", Lang.t("room.cant"))
		return
	while _next.is_valid():
		await get_tree().process_frame
	if paused:
		_resume()
	stage.state = "off"
	if back:
		room.resume()
	else:
		room.arrive(code)


# 网页版分两份下。第二份在后台下，台面和摊子先到，曲子后到；到了就接上，等着开打的接着开
func _late() -> void:
	if int(JavaScriptBridge.eval("'burstCame' in window?window.burstCame+1:0")) == 0:
		# 浏览器里存着旧网页，拿到的却是新的游戏包：对不上，刷新一次
		if not Bits.has("stall7", true):
			var js := "sessionStorage.burstAgain||(sessionStorage.burstAgain=1,location.reload())"
			JavaScriptBridge.eval(js)
		return
	Bits.late = true
	came = JavaScriptBridge.create_callback(func(_a): _more())
	JavaScriptBridge.get_interface("window").burstMore = came
	if int(JavaScriptBridge.eval("window.burstCame")) > 0:
		_more()
	await get_tree().create_timer(4).timeout
	if Bits.late:
		toast("", Lang.t("wait.tip"))


func _more() -> void:
	if int(JavaScriptBridge.eval("window.burstCame")) > 1:
		ProjectSettings.load_resource_pack("/tune.pck", false)
		Snd.more()
	if not Bits.late or not ProjectSettings.load_resource_pack("/more.pck", false):
		return
	Bits.late = false
	if is_instance_valid(part):
		part.queue_redraw()
	if screen == "versus":
		versus()
	elif screen == "wait":
		held.call_deferred()


# 要用的台面还没下到，先等一等。到了自己接着开，不想等就回去
func _hold(go: Callable) -> void:
	held = go
	page("wait")
	JavaScriptBridge.eval("burstHurry(1)")
	var c := view / 2
	corner()
	put(UI.icon("back", 92, _unhold), Vector2(80, 80))
	var h := Control.new()
	root.add_child(h)
	_portrait(h, Save.d.who, c - Vector2(0, 70), 120)
	var l := UI.label("", 64, UI.YOLK)
	put(l, c + Vector2(0, 130))
	var f := run
	while f == run:
		var part := int(JavaScriptBridge.eval("Math.floor(burstPart()*100)"))
		l.text = Lang.t("wait.more", part)
		if mode == "net" and part != net.mine:  # 告诉对面我在下东西，免得他干等
			net.mine = part
			net.say({part = part})
		l.position.x = c.x - l.get_minimum_size().x / 2
		await get_tree().create_timer(0.2).timeout
	JavaScriptBridge.eval("burstHurry(0)")


func _unhold() -> void:
	if mode == "net":  # 说好了又不打，就等于走了
		net.leave()
	_home()


# 着色器头一回用才编译，手机上会顿一下。趁加载页还盖着，每样先画一个点
func _warm() -> void:
	var c := CanvasLayer.new()
	c.layer = -9
	add_child(c)
	for s in [Stage.FLOOR, Stage.SPOT, BlobView.BODY, null]:
		var r := ColorRect.new()
		r.size = Vector2(3, 3)
		r.material = Ink.lay
		c.add_child(r)
		if s:
			var k := ShaderMaterial.new()
			k.shader = s
			r.material = k
	for own in [Ink.mat, Ink.lay, null]:
		var n := Node2D.new()
		n.material = own
		c.add_child(n)
		n.draw.connect(
			func():
				n.draw_rect(Rect2(0, 0, 2, 2), Color.BLACK)
				n.draw_colored_polygon(
					PackedVector2Array([Vector2(0, 0), Vector2(3, 0), Vector2(0, 3)]), Color.BLACK
				)
				n.draw_line(Vector2.ZERO, Vector2(3, 0), Color.BLACK)
				n.draw_polyline(
					PackedVector2Array([Vector2.ZERO, Vector2(3, 0), Vector2(3, 3)]),
					Color.BLACK,
					1.0,
					true
				)
		)
	for i in 4:
		await get_tree().process_frame
	c.queue_free()


func _measure() -> void:
	var w := get_window()
	var port := w.size.y > w.size.x
	var want := Vector2i(900, 1600) if port else Vector2i(1600, 900)
	if w.content_scale_size != want:
		w.content_scale_size = want
	full = get_viewport().get_visible_rect().size
	inset = Vector4.ZERO
	var dot := 160.0 if OS.has_feature("mobile") else 96.0
	ctl.unit = full.x / w.size.x * maxf(1, DisplayServer.screen_get_dpi() / dot)
	if OS.has_feature("web"):
		var a := str(JavaScriptBridge.eval("window.burstView?burstView():''")).split_floats(",")
		if a.size() == 6 and a[4] > 0:
			ctl.unit = full.x / a[4]
			inset = Vector4(a[0], a[1], a[2], a[3]) * ctl.unit
	if OS.has_feature("mobile"):
		var s := Rect2(DisplayServer.get_display_safe_area())
		var k := full / Vector2(w.size)
		var gap := (Vector2(w.size) - s.end) * k
		inset = Vector4(s.position.x * k.x, s.position.y * k.y, gap.x, gap.y)
	inset = inset.clamp(Vector4.ZERO, Vector4.ONE * 160)
	view = full - Vector2(inset.x + inset.z, inset.y + inset.w)
	stage.over_fx.size = full
	for n in [hud, root, tips]:
		n.position = Vector2(inset.x, inset.y)
		n.size = view
	steam.size = full
	lid.size = full
	cursor.size = full
	cut.size = full
	street.low = inset.w
	street.lay(full)


func port() -> bool:
	return full.y > full.x


func _resize() -> void:
	if is_instance_valid(note):
		note.queue_free()
	var was := full
	var edge := inset
	_sharp()
	_measure()
	# 只是清晰度变了，手指按着的不能松
	if (was - full).length() < 12 and (edge - inset).length() < 4:
		stage.floor_vp = Vector2.ZERO
		stage.wake = 3
		return
	ctl.reset()
	ctl.portrait = port()
	if stage.sim and stage.sim.portrait != port() and mode != "net":  # 联机一直横着打，两边才一样
		stage.turn()
	_margins()
	match screen:
		"title":
			title(true)
		"market":
			market()
		"story":
			story.show()
		"versus":
			versus()
		"room":
			room.show()
		"feast":
			pages.feast()
		"pick":
			pages.pick()
		"book":
			pages.book()
		"closet":
			pages.closet()
		"options":
			pages.options()
		"place":
			pages.place()
		"wait":
			_hold(held)
		"wall":
			wall.show()
		"about":
			about.show()
		"keys":
			show_keys()
		"cook":
			secret.show()
		"move":
			pages.move()
		"fight":
			_fight_ui()
		"result":
			_result_ui()
	if paused and pause_box.has_meta("keys"):
		show_keys()
	elif paused:
		_pause_ui()


func _margins() -> void:
	stage.wake = 3
	if port():
		stage.margins = Vector4(0, 140, 0, 140) if mode == "duo" else Vector4(0, 188, 0, 20)
	else:
		stage.margins = Vector4(20, 138, 20, 12)
	stage.margins += inset


func _clear() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()
	if root.has_meta("main"):
		root.remove_meta("main")


# 菜单里的每一页都从这开始
func page(n: String) -> void:
	if screen != n:
		hand = null
	_clear()
	run += 1
	ctl.enabled = false
	screen = n
	hud.visible = false
	get_tree().paused = false
	Snd.music("street" if n in ["title", "market"] else "menu")
	marks_off()
	if n != "options":
		pages.sure = 0
	stage.state = "off"
	stage.visible = false
	street.show_as({title = "title", market = "map"}.get(n, "menu"), dark)


func marks_off() -> void:
	hud.task = {}
	hud.demo = -1
	hud.adds = [{}, {}]
	mode = "" if mode == "learn" else mode
	study = null


# 换场：进出夜市、对局、故事、教学。圈先合上，黑着的时候换，换好再打开。
# 菜单之间背后是同一条街，直接换；页签更不用。
# 用法是写在开头：if later(自己): return。返回 true 就是先别做，圈合上了会再来叫一遍
func later(go: Callable) -> bool:
	if plain or dark:
		return false
	if not _next.is_valid():  # 正合着的时候又点了别的，不理
		_next = go
		run += 1
		lid.mouse_filter = Control.MOUSE_FILTER_STOP
	return true


func _change(dt: float) -> void:
	if _next.is_valid():
		if shut >= 1:  # 全黑的那一帧先画出来，再去读图
			var go := _next
			_next = Callable()
			dark = true
			go.call()
			dark = false
			_still = 2
			lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shut = minf(1, shut + minf(dt, 0.04) / 0.2)
	elif _still > 0:
		_still -= 1
	elif shut > 0:
		shut = maxf(0, shut - minf(dt, 0.04) / 0.32)
	else:
		return
	lid.queue_redraw()


func _lid() -> void:
	if shut <= 0:
		return
	var c := full * 0.5
	var most := c.length() + 20
	var e := smoothstep(0.0, 1.0, shut)
	var r := lerpf(most, -RIM, e)
	var night := Color("210a14")
	if r <= -RIM * 0.5:
		lid.draw_rect(Rect2(Vector2.ZERO, full), night)
		return
	var a := r + RIM - 4
	var b := most + RIM * 3
	lid.draw_arc(c, (a + b) * 0.5, 0, TAU, 73, night, b - a)
	var ring := func(at: float, w: float, k: Color):
		if r + at - w * 0.5 > 0:
			lid.draw_arc(c, r + at, 0, TAU, 73, k, w, true)
	ring.call(RIM * 0.5, RIM, UI.INK)
	ring.call(RIM * 0.5, RIM - 13, Color("d9a45c"))
	ring.call(RIM * 0.5 - 4, 4.0, Color("f0c98a"))


# 掀笼盖那一下的白汽：慢慢涌上来再散，别一下子满屏白
func _steam() -> void:
	if puff <= 0:
		return
	var n := 7
	var u := full.x / n
	var m := ceili(full.y / u) + 1
	var e := puff * puff
	for y in m:
		for x in n + 1:
			var k := fposmod(sin(x * 12.9 + y * 78.2) * 437.5, 1.0)
			Ink.dot(
				steam,
				Vector2((x + 0.5 * (y % 2)) * u, y * u - (1 - puff) * (120 + 160 * k)),
				u * 1.05 * clampf(e * (1.2 + k * 0.5) - 0.12, 0, 1),
				Color(1, 0.95, 0.88, 0.62 * smoothstep(1.0, 0.7, puff) * minf(1, puff * 1.8))
			)


# CrazyGames 要知道什么时候在打、什么时候停下了
func _tell() -> void:
	var on := screen == "fight" and not paused
	if host != "crazy" or on == told:
		return
	told = on
	JavaScriptBridge.eval("window.burstPlay&&burstPlay(%s)" % on)


# 一条一条排队落下来。打着的时候先攒着，别挡住体重条
func toast(hat: String, s: String, art := "") -> void:
	if queue.any(func(q): return q[1] == s) or is_instance_valid(slip) and slip.get_meta("s") == s:
		return
	queue.append([hat, s, art])


func _toasts() -> void:
	var busy := screen == "fight" and not paused
	if is_instance_valid(slip):
		if busy and not slip.has_meta("off"):
			slip.set_meta("off", 1)
			slip.get_meta("t").kill()
			var o := slip.create_tween()
			o.tween_property(slip, "position:y", -240.0, 0.15)
			o.tween_callback(slip.queue_free)
		return
	if busy or queue.is_empty():
		return
	var q: Array = queue.pop_front()
	var hat: String = q[0]
	var s: String = q[1]
	var art: String = q[2]
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := 190.0 if hat or art else 100.0
	var z := UI.fit(s, 46, view.x - 40 - pad)
	var w := UI.wide(s, z) + pad
	c.size = Vector2(w, 128)
	tips.add_child(c)
	c.position = Vector2(view.x / 2 - w / 2 if port() else view.x - w - 24, -240)
	c.draw.connect(
		func():
			c.draw_style_box(UI.box(UI.PAPER, 40, 7), Rect2(Vector2.ZERO, c.size))
			UI.text(c, Vector2(150 if hat or art else 50, 76), s, z, UI.INK, -1, 0)
	)
	if art and not hat:
		UI.badge(c, art, Vector2(82, 59), 40)
	if hat:
		var v := _portrait(c, Save.d.who, Vector2(80, 74), 42)
		v.hat = hat
		v.joy = 1
	var t := c.create_tween()
	Snd.play("gift")
	var top := 24.0 if port() or screen != "result" else 224.0
	var drop := t.tween_property(c, "position:y", top, 0.4)
	drop.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.7)
	t.tween_property(c, "position:y", -240.0, 0.2)
	t.tween_callback(c.queue_free)
	slip = c
	c.set_meta("s", s)
	c.set_meta("t", t)


# 刚拿到的成就，太多了就并成一条。开着后厨拿到的留不住，不报
func gifts() -> void:
	if not Save.tricks.is_empty():
		return
	var l := Save.feats()
	if l.is_empty():
		return
	Save.put()
	for i in l.size():
		if queue.size() >= 2 and l.size() - i > 1:
			toast("", Lang.t("wall.more", l.size() - i), "medal")
			break
		var f: Dictionary = l[i]
		toast(
			f.hat,
			(
				Lang.t("wall.got", f.name)
				if f.hat == ""
				else Lang.t("wall.gift", [f.name, Lang.t("hat." + f.hat)])
			),
			f.art
		)


# 画质：0 流畅（少放粒子，不画看热闹的，少画点像素）、1 自动（照屏幕最清楚的画，显卡跟不上才降，见 tools/shell.html）、
# 2 高清（一直照最清楚的画）
func apply_pic() -> void:
	var low: bool = Save.d.pic == 0
	stage.fx.cap = 110 if low else 260
	stage.crowd.visible = not low
	if stage.pic != Save.d.pic:
		stage.pic = Save.d.pic
		stage.floor_vp = Vector2.ZERO
		if stage.sim:
			stage._scene()
	_sharp()


# 设置照存档来一遍
func apply_all() -> void:
	ctl.swap = Save.d.swap
	ctl.stick_mode = Save.d.stick
	ctl.spot = Save.d.spot
	apply_turn()
	apply_pic()
	meter()
	pace_to()


func screen_hz() -> float:
	var h := (
		float(JavaScriptBridge.eval("window.burstTop?burstTop():60"))
		if OS.has_feature("web")
		else DisplayServer.screen_get_refresh_rate()
	)
	# 有的设备报不出来，给个怪数
	return h if h >= 24 and h < 1000 else 60.0


func pace_to() -> void:
	var c: int = Save.d.cap
	# 网页上按屏幕节拍挑着画，见 tools/shell.html
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.burstCap&&burstCap(%d)" % c)
	else:
		Engine.max_fps = c if c and c < screen_hz() * 0.95 else 0


func cap_to(c: int) -> void:
	Save.d.cap = c
	Save.put()
	pace_to()
	meter()


func meter() -> void:
	dial.visible = Save.d.fps
	_dt = 0.0
	_dn = 0


func _count(real: float) -> void:
	var ping: int = hud.ping if hud.visible else -1
	dial.visible = Save.d.fps or ping >= 0
	if not dial.visible:
		return
	_dt += real
	_dn += 1
	if _dt < 0.5:
		return
	var said := PackedStringArray()
	if ping >= 0:
		said.append(Lang.t("hud.ping", ping))
	if Save.d.fps:
		said.append("FPS %d" % roundi(_dn / _dt))
	dial.text = " %s " % "  ".join(said)
	dial.reset_size()  # 字短了，底下那块也跟着缩回来
	var tone := Color("d8ffb0") if ping < 120 else UI.YOLK if ping < 220 else Color("ff8a5a")
	dial.add_theme_color_override("font_color", tone)
	dial.position = Vector2(inset.x + 8, full.y - inset.w - 44)
	_dt = 0.0
	_dn = 0


func _sharp() -> void:
	# 网页上直接改画布画多少像素，见 tools/shell.html
	if OS.has_feature("web"):
		if JavaScriptBridge.eval("!!window.burstSoft&&burstSoft()"):
			street.tired()
		JavaScriptBridge.eval("window.burstPic&&burstPic(%d)" % Save.d.pic)
		return
	var w := get_window()
	var big := minf(w.size.x, w.size.y) > 900 * 1.25
	var want := (
		Window.CONTENT_SCALE_MODE_VIEWPORT
		if Save.d.pic == 0 and big
		else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	)
	if w.content_scale_mode != want:
		w.content_scale_mode = want


# 连着六秒掉到 45 帧以下（选 30 的是 23 以下），就提一句可以调画质，只提一回。清晰度是玩家选的，不背着他改
func _watch(dt: float) -> void:
	if street.visible and not street.weak and dt < 0.25:  # 菜单里慢得没法看，背景就省着画
		_mt += dt
		_mn += 1
		if _mt > 3:
			if _mn / _mt < 20:  # 手机省电时只给 30 帧，那不算
				_ml += 1
				if _ml == 3:  # 刚进来那几秒在读图，慢一下不算
					street.tired()
			else:
				_ml = 0
			_mt = 0.0
			_mn = 0
	if stage.state != "fight" or paused or stage.nap or dt > 0.25:
		_pt = -1.0
		_pn = 0
		return
	_pt += dt
	# 刚开打，先不算
	if _pt <= 0:
		return
	_pn += 1
	if _pt < 6.0:
		return
	var c: int = Save.d.cap
	var slow := _pn / _pt < 0.75 * minf(float(c) if c else 60.0, 60.0)
	_pt = 0.0
	_pn = 0
	if slow and Save.d.pic > 0 and not Save.d.slow:
		Save.d.slow = true
		Save.put()
		toast("", Lang.t("set.slow"))


# most 是最多能占多宽，不给就是整屏
func put(c: Control, center: Vector2, parent: Control = root, most := 0.0) -> Control:
	UI.snug(c, most if most > 0 else full.x - 40)
	parent.add_child(c)
	c.size = c.get_combined_minimum_size().max(c.size)
	c.position = center - c.size * 0.5
	return c


func pop_in(c: Control, delay := 0.0) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2.ONE * 0.01
	var t := c.create_tween()
	t.tween_interval(delay)
	t.tween_property(c, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(
		Tween.EASE_OUT
	)


func shade_bg(a: float, slow := false) -> void:
	var r := ColorRect.new()
	r.color = Color(0.20, 0.04, 0.03, a)
	r.size = full
	r.position = -Vector2(inset.x, inset.y)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	if slow:
		r.create_tween().tween_property(r, "color:a", a, 0.25).from(0.0)


# 手机 App 本来就全屏；有的页面框架不许全屏。这两种都不放按钮
func _can_full() -> bool:
	if OS.has_feature("mobile") or host == "crazy":  # CrazyGames 自己有全屏按钮
		return false
	if not OS.has_feature("web"):
		return true
	var doc := JavaScriptBridge.get_interface("document")
	return doc != null and doc.fullscreenEnabled == true


func _is_full() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


# 浏览器不让网页全屏：说一声为什么、怎么绕过去
func _no_full(why: String) -> void:
	if is_instance_valid(note):
		note.queue_free()
	note = Control.new()
	note.position = Vector2(inset.x, inset.y)
	note.size = view
	note.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(note)
	var keep := root
	root = note
	shade_bg(0.8)
	var z := 44 if port() else 48
	var wide := minf(view.x - 60, 1080)
	var l := PackedStringArray()
	var first := 0  # 头一句说的是为什么，用红字
	for s in Lang.t("full." + why).split("\n"):
		l.append_array(UI.lines(s, z, wide - 110))
		first = first if first else l.size()
	for s in l:  # 折行会多让几个字挤在一行，挤不下就整体缩一点
		z = mini(z, UI.fit(s, z, wide - 110))
	var sz := Vector2(wide, l.size() * z * 1.5 + 230)
	pages._draw(
		view / 2,
		sz,
		func(n: Control):
			n.draw_style_box(UI.box(UI.PAPER, 44, 9), Rect2(Vector2.ZERO, sz))
			for i in l.size():
				var tone := UI.RED if i < first else UI.INK
				UI.text(n, Vector2(55, 92 + i * z * 1.5), l[i], z, tone, -1, 0)
	)
	var ok := UI.btn(Lang.t("word.ok"), 54, UI.YOLK, func(): note.queue_free())
	ok.custom_minimum_size = Vector2(320, 118)
	put(ok, view / 2 + Vector2(0, sz.y / 2 - 86))
	root = keep


# 电脑上转屏没意义，只给手机和平板
func _can_turn() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches"))
	return OS.has_feature("mobile")


# 每一页的右上角都有全屏和转屏，用不上的不放。返回它们占到哪儿，页面好给它们让位。
# 竖着又窄的页面，down 是把转屏排到底下，lone 是只留一个
func corner(down := false, lone := false) -> float:
	var l := []
	var why := ""
	if OS.has_feature("web") and not _can_full():
		why = str(JavaScriptBridge.eval("window.burstNoFull?burstNoFull():'-'"))
	if _can_full():
		l.append(UI.icon("unfull" if _is_full() else "full", 92, _full))
	elif why in ["ios", "app"]:  # 浏览器不给全屏，也放着按钮，点了说清楚怎么办
		l.append(UI.icon("full", 92, _no_full.bind(why)))
	if _can_turn() and not (lone and port() and l.size()):
		l.append(UI.icon("turn", 92, _turn))
	if Bits.late:
		part = _ring()
		l.append(part)
	for i in l.size():
		put(l[i], Vector2(view.x - 80 - (0 if down else 112 * i), 80 + (112 * i if down else 0)))
	return view.x - (26 if l.is_empty() else 34 + 112 * (1 if down else l.size()))


# 剩下的摊子和场地还在后台下，下到几成了。下好了打个勾，过一会儿自己没了
func _ring() -> Button:
	var b := UI.icon("part", 92, func(): toast("", Lang.t("wait.tip")))
	b.draw.connect(
		func():
			var c := Vector2(46, 43)
			if not Bits.late:
				b.draw_polyline(
					[c + Vector2(-19, 1), c + Vector2(-5, 16), c + Vector2(21, -15)], UI.LEAF, 11
				)
				return
			var u := float(JavaScriptBridge.eval("burstPart()")) if OS.has_feature("web") else 0.43
			b.draw_arc(c, 32, 0, TAU, 40, Color(UI.INK, 0.18), 8, true)
			b.draw_arc(c, 32, -PI / 2, -PI / 2 + TAU * maxf(u, 0.02), 40, UI.YOLK, 8, true)
			UI.key(b, c, "%d%%" % (u * 100), 25, 46)
	)
	var t := b.create_tween().set_loops()
	t.tween_interval(0.25)
	t.tween_callback(
		func():
			b.queue_redraw()
			if not Bits.late:
				t.kill()
				var out := b.create_tween()
				out.tween_interval(1.2)
				out.tween_property(b, "modulate:a", 0.0, 0.4)
				out.tween_callback(b.hide)
	)
	return b


# 换个方向：现在横着就竖过来，竖着就横过来。转回手机本来的方向，就重新跟着手机走
func _turn() -> void:
	var to := "land" if port() else "port"
	if OS.has_feature("web"):
		if JavaScriptBridge.eval("innerHeight>innerWidth?'port':'land'") == to:
			to = ""
	Save.d.turn = to
	Save.put()
	apply_turn()


func apply_turn() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.burstTurn&&burstTurn('%s')" % Save.d.turn)
	elif OS.has_feature("mobile"):
		(
			DisplayServer
			. screen_set_orientation(
				(
					{
						land = DisplayServer.SCREEN_SENSOR_LANDSCAPE,
						port = DisplayServer.SCREEN_SENSOR_PORTRAIT,
					}
					. get(Save.d.turn, DisplayServer.SCREEN_SENSOR)
				)
			)
		)


func _full() -> void:
	var on := _is_full()
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if on else DisplayServer.WINDOW_MODE_FULLSCREEN
	)
	# 屏幕大小没变的话页面不会重摆，图标得自己换
	await get_tree().create_timer(0.4).timeout
	for b in _buttons():
		if b.get_meta("k", "") in ["full", "unfull"]:
			b.set_meta("k", "unfull" if _is_full() else "full")
			b.queue_redraw()


# ---------------- 语言 ----------------
# 换一种语言：记下来，眼前这页重新摆一遍
func speak(code: String) -> void:
	Save.d.lang = code
	Save.put()
	UI.speak(code)
	_title_bar()
	street.refresh()


# 窗口和网页的标题也跟着换；网页记下来，下次加载时那几句话就用这种语言
func _title_bar() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(
			(
				"window.burstLang&&burstLang(%s,%s)"
				% [JSON.stringify(Lang.code()), JSON.stringify(Lang.t("title.name"))]
			)
		)
	get_window().title = Lang.t("title.name")


# ---------------- 标题 ----------------
func title(keep := false) -> void:
	if screen in ["market", "fight", "result", "story"] and later(title.bind(keep)):
		return
	page("title")
	mode = ""
	tally = [0, 0]
	paused = false
	street.refresh()
	var l := Logo.new()
	l.sz = 250.0
	root.add_child(l)
	l.poked.connect(
		func():
			Save.top("poke", 1)
			Save.put()
			stage._buzz(120, 0.8)
			gifts()
	)
	var s := UI.label(Lang.t("title.sub"), 40)
	var wood := UI.plate(20)  # 底下是摊子，衬块木牌才看得清
	wood.set_content_margin_all(9)
	wood.content_margin_left = 26
	wood.content_margin_right = 26
	s.add_theme_stylebox_override("normal", wood)
	var a := UI.btn(Lang.t("title.market"), 68, UI.YOLK, func(): _first(market))
	var c := UI.btn(Lang.t("title.feast"), 60, UI.LEAF, func(): _first(pages.feast))
	var b := UI.btn(Lang.t("title.versus"), 60, UI.RED, func(): versus())
	var d := UI.btn(Lang.t("title.shelf"), 60, UI.PAPER, func(): pages.book())
	var row := [a, c, b, d]
	var web := Net.can(host)
	if web:  # 好友联机摆在首页，点一下就能开房、进房
		var e := UI.btn(Lang.t("title.online"), 60, UI.SEA, room.enter.bind(title.bind(true)))
		row.insert(3, e)
	for k in row.slice(1):
		k.custom_minimum_size = Vector2(396 if port() else 262 if web else 300, 132)
	UI.even(row.slice(1))
	a.custom_minimum_size = Vector2(816 if port() else 352 if web else 380, 156)
	d.draw.connect(  # 有成就的铜板没领
		func():
			if Save.due().size():
				Bits.put(d, "things_pip3", Vector2(d.size.x - 10, 12), 0.45)
	)
	var side := [
		UI.icon("gear", 92, pages.options),
		UI.icon("help", 92, show_keys.bind(title.bind(true))),
		UI.icon("info", 92, about.show),
	]
	corner()
	if Save.d.seen.has("cook"):  # 按出过一回秘技，后厨的门就留着
		put(
			UI.icon("cook", 92, secret.show),
			Vector2(80 if port() and not web else 80 + 3 * 112, 80)
		)
	if port():
		l.position = Vector2(view.x / 2, maxf(view.y * 0.15, 256))
		put(s, Vector2(view.x / 2, maxf(view.y * 0.15, 256) + 212), root, view.x - 100)
		put(a, Vector2(view.x / 2, view.y - 440))
		put(c, Vector2(view.x / 2 - 210, view.y - 280))
		put(b, Vector2(view.x / 2 + 210, view.y - 280))
		put(row[3], Vector2(view.x / 2 - 210, view.y - 132))
		if web:  # 五个按钮占满了，小图标挪到左上角
			put(d, Vector2(view.x / 2 + 210, view.y - 132))
		for i in side.size():
			var at_side := Vector2(view.x / 2 + 210 + (i - 1) * 120, view.y - 132)
			put(side[i], at_side if not web else Vector2(80 + i * 112, 80))
	else:
		l.position = Vector2(view.x / 2, view.y * 0.205)
		put(s, Vector2(view.x / 2, view.y * 0.205 + 194))
		var gap := 18.0 if web else 20.0
		var x := view.x / 2 + gap / 2
		for q in row:
			x -= (q.custom_minimum_size.x + gap) / 2
		for q in row:
			var w: float = q.custom_minimum_size.x
			put(q, Vector2(x + w / 2, view.y - 112))
			x += w + gap
		for i in side.size():
			put(side[i], Vector2(80 + i * 112, 80))
	root.set_meta("main", a)
	if Save.loose and not warned:
		warned = true
		toast("", Lang.t("move.none"))
	elif OS.has_feature("web") and not Save.cloud and Save.nag():
		toast("", Lang.t("move.nag"))
	if not keep:
		pop_in(a, 0.15)
		pop_in(c, 0.22)
		pop_in(b, 0.29)
		pop_in(d, 0.36)


# 头一回玩：先看看怎么回事，再学两分钟
func _first(go: Callable) -> void:
	var to := go
	if not Save.d.seen.has("learn") and Save.reached() == 0:
		if host == "crazy":  # CrazyGames 要点一下就能玩上：先学打，学完再讲故事
			after = _first.bind(go)
			lesson()
			return
		after = go
		to = lesson
	# 先去吃过流水席、先学过的，进夜市照样从头看起
	if go == Callable(market) and not Save.d.seen.has("open") and Save.d.map.is_empty():
		Save.d.seen["open"] = true
		Save.put()
		story.play("open", to)
	else:
		to.call()


# ---------------- 教学 ----------------
func arena_on() -> void:
	street.show_as("")
	stage.visible = true


func lesson() -> void:
	if later(lesson):
		return
	run += 1
	hand = null
	mode = "learn"
	screen = "fight"
	paused = false
	hud.duo = false
	ctl.duo = false
	ctl.portrait = port()
	ctl.reset()
	hud.adds = [{}, {}]
	hud.wins = [0, 0]
	hud.need = 0
	hud.clock = 0
	hud.names = [Lang.t("hud.me"), Lang.t("hud.dummy")]
	Snd.music("fight")
	Save.d.seen["learn"] = true
	Save.put()
	opt = OPT.duplicate(true)
	arena_on()
	study = Lesson.new(self)
	study.start()
	_margins()
	_fight_ui()


func _learned() -> void:
	Save.top("learn", 1)
	Save.put()
	_leave_lesson()
	toast("", Lang.t("learn.done"))
	gifts()


func _leave_lesson() -> void:
	if later(_leave_lesson):
		return
	stage.state = "off"
	study = null
	mode = ""
	var go := after if after.is_valid() else title
	after = Callable()
	go.call()


# ---------------- 夜市：八个摊，一摊四关 ----------------
func _basket(c: Control, r: float, on: bool, mark: bool) -> void:
	var o := Vector2(c.size.x / 2, r + 14)
	if mark:  # 正停在这儿：外头一圈亮边
		Bits.put(c, "things_basket1", o, (r + 15) / 104, Color(1.9, 1.35, 0.5))
	Bits.put(c, "things_basket%d" % int(on), o, r / 104)


# 玩法的小图标
func art_icon(p: Control, k: String, c: Vector2, r: float, dim := false) -> void:
	var n := Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(n)
	n.position = c
	n.draw.connect(
		func():
			Bits.put(
				n, "things_node_" + k, Vector2.ZERO, r / 62, Color.WHITE if not dim else Art.DIM
			)
	)


# 右上角的星星数、铜板数。返回占了多宽
func chip(right: Vector2, s: String, kind: String) -> float:
	var w := UI.font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x + 104
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	c.size = Vector2(w, 70)
	c.position = right - Vector2(w, 35)
	c.draw.connect(
		func():
			c.draw_style_box(UI.plate(30), Rect2(Vector2.ZERO, c.size))
			if kind == "star":
				UI.star(c, Vector2(42, 34), 20, true)
			elif kind == "chili":
				Art.add(c, "chili", Vector2(42, 35), 27, false)
			else:
				UI.coin(c, Vector2(42, 35), 20)
			UI.text(c, Vector2(76, 50), s, 42, UI.PAPER, -1, 0.2)
	)
	return w


# 收服了掌柜，那段戏却没看到（比如当时关掉了），补上最近的一段
func _owed() -> String:
	var out := ""
	var all := range(Save.reached()).map(func(i): return "end" if i == 7 else "join%d" % i)
	if int(Save.d.hot.get("7-3", 0)) > 0:
		all.append("hot")
	for id in all:
		if not Save.d.seen.has(id):
			Save.d.seen[id] = true
			out = id
	return out


func market() -> void:
	if screen in ["title", "fight", "result", "story"] and later(market):
		return
	var owe := _owed()
	if owe != "":
		last_result = {scene = owe}
		_scene_next()
		return
	page("market")
	if Save.reached() < 8:
		Save.d.spicy = false
	if not Save.open(at.x, at.y):
		at = _next_node()
	if not Save.has_char(Save.d.who):
		Save.d.who = 0
	Save.d.at = "%d-%d" % [at.x, at.y]
	var hot: bool = Save.d.spicy
	var s := at.x
	var level: Dictionary = Data.street[s].nodes[at.y]
	street.refresh()
	street.go(s, not is_instance_valid(street.walker) and absf(street.cam - s) > 1.5)
	var strip := Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(strip)
	strip.set_meta("x0", -inset.x)
	strip.position.y = -inset.y
	street.strip = strip
	street._step(0)
	var main: Button
	for i in range(maxi(0, s - 1), mini(8, s + 2)):
		for k in Data.EXTRA + 1:
			var ok := Save.open(i, k)
			var spot: Dictionary = Data.street[i].nodes[k]
			var boss: bool = spot.t == "boss"
			var radius := (58.0 if boss else 48.0) * (1.0 if not port() else 1.25)
			var b := Button.new()
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = not ok
			b.size = Vector2(radius * 2 + 16, radius * 2 + 60)
			b.position = street.node_at(i, k) - Vector2(radius + 8, radius + 8)
			for q in ["normal", "hover", "pressed", "disabled", "focus"]:
				b.add_theme_stylebox_override(q, StyleBoxEmpty.new())
			var got := Save.got(i, k)
			var here := at == Vector2i(i, k)
			b.draw.connect(
				func():
					var c := Vector2(radius + 8, radius + 8)
					var q := 0 if not ok else 2 if here else 3 if hot else 1
					Bits.put(b, "things_node%d" % q, c, radius / 100)
					if ok:
						for j in 3:
							UI.star(
								b,
								c + Vector2((j - 1) * radius * 0.68, radius * 0.8 + 22),
								radius * 0.25,
								(got >> j) & 1 == 1
							)
					if k == Data.EXTRA:  # 加菜那关，盘子顶上插个小牌
						_tag(b, c - Vector2(0, radius + 6), ok)
			)
			strip.add_child(b)
			art_icon(b, spot.t, Vector2(radius + 8, radius + 4), radius * 0.62, not ok)
			b.pressed.connect(
				func():
					Snd.play("eat")
					at = Vector2i(i, k)
					market()
			)
			if here:
				main = b
	street.hero(
		Save.look(Save.d.who),
		Save.d.hat,
		street.node_at(s, at.y) - Vector2(0, 38 if not port() else 48)
	)
	# 顶上一排
	put(UI.icon("back", 92, func(): title(true)), Vector2(80, 80))
	var x := corner(true)
	x -= chip(Vector2(x, 60), str(Save.d.coin), "coin") + 14
	chip(Vector2(x, 60), "%d/%d" % [Save.stars(hot), Data.STARS], "star" if not hot else "chili")
	put(UI.icon("book", 92, pages.book), Vector2(190, 80))
	var bl := UI.label(Lang.t("market.book"), 28)
	var dark := UI.plate(18)  # 底下可能正好是别家摊子的招牌
	dark.set_content_margin_all(4)
	dark.content_margin_left = 14
	dark.content_margin_right = 14
	bl.add_theme_stylebox_override("normal", dark)
	put(bl, Vector2(190, 146 + 14 * bl.text.count("\n")), root, 130)
	var hotb: Button
	if Save.reached() == 8:
		var h := UI.btn(
			Lang.t("market.mild" if hot else "market.spicy"),
			42,
			UI.PAPER if hot else UI.RED,
			func():
				Save.d.spicy = not hot
				Save.put()
				Snd.play("fire")
				at = _next_node()
				market()
		)
		h.custom_minimum_size = Vector2(180, 92)
		put(h, Vector2(346, 80) if not port() else Vector2(view.x - 134, view.y - 530 + 66))
		hotb = h
	for d in [-1, 1]:
		if s + d >= 0 and s + d < 8 and Save.open(s + d, 0):
			put(
				UI.icon("left" if d < 0 else "right", 96, func(): _stall(d)),
				Vector2(
					view.x / 2 + d * (view.x / 2 - 66),
					street.gy - inset.y - (150 if not port() else 250)
				)
			)
	# 下面一张卡：这一关是什么、我用谁
	var sz := Vector2(view.x - 32, 208) if not port() else Vector2(view.x - 32, 516)
	var y0 := view.y - sz.y - 14
	var card := Panel.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 34, 8))
	root.add_child(card)
	card.size = sz
	card.position = Vector2(16, y0)
	if hotb and port():
		root.move_child(hotb, -1)
	var tx := 392.0 if not port() else 40.0
	var got := Save.got(s, at.y)
	var who: int = Save.d.who
	var goals := [Lang.t("goal.win"), Data.goal(level.goals[0]), Data.goal(level.goals[1])]
	var name := Data.node_name(level, who, _pal(level, who))
	var sub := (
		Lang.t("how." + level.t)
		if level.get("rule", "") == ""
		else Lang.t("how.rule", [Lang.t("how." + level.t), Lang.t("rule." + level.rule)])
	)
	var wide := view.x - tx - 500 if not port() else view.x - 300
	var face := Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(face)
	var me := Control.new()
	me.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(me)
	var info := Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(info)
	info.position = Vector2(16 + tx, y0)
	# 三个目标排一行：按字的宽窄分，排不下就一起缩
	var gz := 32
	var span := func(z: int) -> float:
		return goals.reduce(func(q, g): return q + UI.wide(g, z), 0.0)
	var room := view.x - tx - 16 - 345 - 3 * 54
	while not port() and gz > 20 and span.call(gz) > room - 56:
		gz -= 1
	var gap := clampf((room - span.call(gz)) / 2, 28, 80)
	info.draw.connect(
		func():
			var gx := 20.0
			UI.text(
				info,
				Vector2(0, 66),
				(
					"%d-%d  %s" % [s + 1, at.y + 1, name]
					if at.y != Data.EXTRA
					else Lang.t("market.bonus", name)
				),
				52,
				UI.INK,
				-1,
				0,
				wide
			)
			var most := wide if not port() else view.x - 110 - (190 if hotb else 0)
			var sz1 := 34 if UI.wide(sub, 30) <= most else 28  # 太长就分两行
			UI.para(info, Vector2(0, 113), sub, sz1, Color("7a4a38"), -1, 0, most)
			for j in 3:
				var p := Vector2(gx, 164) if not port() else Vector2(20, 162 + j * 47)
				gx += 34 + UI.wide(goals[j], gz) + gap
				UI.star(info, p, 18, (got >> j) & 1 == 1)
				UI.text(
					info,
					p + Vector2(34, 12),
					goals[j],
					gz,
					UI.INK,
					-1,
					0,
					0.0 if not port() else 460.0
				)
	)
	var mc := Vector2(196, y0 + 88) if not port() else Vector2(214, y0 + 394)
	var v := _portrait(me, who, mc, 58)
	v.hat = Save.d.hat
	for d in [-1, 1]:
		var flip := func():
			swap_who(d)
			market()
		put(UI.icon("left" if d < 0 else "right", 80, flip), mc + Vector2(d * 122, 4))
	var nm := UI.label(Data.chars[who].name, 34, UI.INK, false)
	put(nm, mc + Vector2(0, 80 if not port() else 76), root, 300)
	if not level.t in ["wave", "serve"]:
		var o := _portrait(
			face,
			0,
			(
				Vector2(view.x - 130, y0 + (210 if not hotb else 232))
				if port()
				else Vector2(view.x - 392, y0 + 66)
			),
			66 if port() else 42,
			_foe_look(level, who)
		)
		if level.who < 0:
			o.tint(Color(0.35, 0.28, 0.5))
	var go := UI.btn(
		Lang.t("market.fight" if level.t != "serve" else "market.open"), 66, UI.YOLK, _go_solo
	)
	go.custom_minimum_size = Vector2(290, 132) if not port() else Vector2(400, 140)
	put(go, Vector2(view.x - 188, y0 + 100) if not port() else Vector2(view.x - 250, y0 + 402))
	root.set_meta("main", go)
	root.set_meta("node", main)


func _foe_look(level: Dictionary, who: int) -> Dictionary:
	return (
		Save.look(who)
		if level.who < 0
		else Data.twin(Data.chars[level.who]) if level.who == who else Data.chars[level.who]
	)


# 走到隔壁摊
func _stall(d: int) -> void:
	var s := clampi(at.x + d, 0, 7)
	if s == at.x or not Save.open(s, 0):
		return
	at = Vector2i(s, 0)
	for k in Data.EXTRA + 1:
		if Save.open(s, k):
			at.y = k
			if Save.got(s, k) == 0:
				break
	Snd.play("land", 1.3)
	market()


# 还没过的第一关。整条街走完了，再从头找没打的加菜
func _next_node() -> Vector2i:
	for s in 8:
		for k in Data.EXTRA:
			if Save.got(s, k) == 0:
				return Vector2i(s, k)
	for s in 8:
		if Save.got(s, Data.EXTRA) == 0:
			return Vector2i(s, Data.EXTRA)
	return Vector2i(7, Data.BOSS)


# 写着“加菜”的小牌子
func _tag(n: CanvasItem, at: Vector2, on: bool) -> void:
	var s := Lang.t("market.extra")
	var z := 26 if not port() else 30
	var w := UI.wide(s, z) + 26
	var r := Rect2(at - Vector2(w, z + 12) * 0.5, Vector2(w, z + 12))
	Ink.pill(n, r.grow(4), UI.INK)
	Ink.pill(n, r, UI.RED if on else Color("6a4038"))
	UI.text(n, at + Vector2(0, z * 0.36), s, z, UI.PAPER if on else Color("c8a898"), 0, 0.0)


func swap_who(s: int) -> void:
	var i: int = Save.d.who
	for k in 8:
		i = posmod(i + s, 8)
		if Save.has_char(i):
			break
	Save.d.who = i
	Save.put()


# 不给 ch 就是玩家自己的花色
func _portrait(p: Control, who: int, at: Vector2, r: float, ch := {}) -> BlobView:
	var v := BlobView.new().init(ch if ch else Save.look(who))
	v.rd = r
	# 页面点一下就整个重摆。原来就在的人接着原来的样子，不然点什么他都抖一下；换了人才蹦
	for o in _live:
		if not is_instance_valid(o) or o.is_inside_tree() or absf(o.get_meta("r") - r) > 1:
			continue
		if o.ch.id == v.ch.id:
			v.like(o)
			_live.erase(o)
			break
		v.rd = r * 0.8
	p.add_child(v)
	v.position = at
	v.aim = Vector2(0, 0.3)
	v.set_meta("r", r)
	_live.append(v)
	return v


func _process(dt: float) -> void:
	if _live.size():
		_live = _live.filter(func(v): return is_instance_valid(v) and v.is_inside_tree())
		for v in _live:
			v.animate(dt, v.get_meta("r"))
	if puff > 0:
		puff = maxf(0, puff - minf(dt, 0.04) * 2.6)
		steam.queue_redraw()
	_change(dt)
	net.tick(dt)
	room.tick(dt)
	if study and not paused and not _next.is_valid():
		study.tick(dt)
	if screen == "story":
		story.tick(dt)
	secret.tick(dt)
	if screen == "fight" and not paused:
		_lesson_line(dt)
	_watch(dt)
	_count(dt)
	_toasts()
	_tell()
	_pad_nav(dt)
	if nav or _framed:  # 收起来时也要重画一次，把框擦掉
		_framed = nav
		cursor.queue_redraw()


# ---------------- 双人 ----------------
func versus() -> void:
	spar.show()


# ---------------- 对局 ----------------
func _next_hat(k: String) -> void:
	var l: Array = [""] + Save.d.hats
	Save.d[k] = l[(l.find(Save.d[k]) + 1) % l.size()]
	Save.put()
	Snd.play("eat")


func _duo_rules(k: int) -> Dictionary:
	if k == 2:
		return {mode = "wave", coop = true, endless = true, dishes = true}
	var o := {mode = DUO[k], dishes = true}
	if k != 0:
		o.goals = 3 if DUO[k] != "rally" else Rally.WIN
	return o


# 联机开一局。两边拿到的 go 一样，摆出来才一样；左边坐的总是开房的
func _go_net(go: Dictionary) -> void:
	while _next.is_valid() and not dark:  # 正换着页，等换完
		await get_tree().process_frame
	if net.state != Net.LINKED or later(_go_net.bind(go)):
		return
	if paused:
		_resume()
	mode = "net"
	if not room.spun and _can_turn():  # 两边都横着打，看到的才一样多。打着打着手机竖过来，画面也还是横的
		room.spun = true
		_late_turn = 30
		JavaScriptBridge.eval("window.burstTurn&&burstTurn('land')")
	if port() and _can_turn():  # 趁黑着转，转好了再往下走
		_late_turn -= 1
		if _late_turn > 0:
			_next = _go_net.bind(go)
			return
	var o := _duo_rules(go.duo)
	_match(
		[go.who[0].who, go.who[1].who],
		go.arena,
		{
			need = 2 if go.duo == 0 else 1,
			o = o,
			song = SONG.get(o.mode, ""),
			hats = go.who.map(func(w: Dictionary) -> String: return w.hat),
			looks = go.who.map(func(w: Dictionary) -> Dictionary: return Room.dress(w)),
			seed = go.seed,
		}
	)


func _go_duo() -> void:
	var lv: int = Save.d.versus
	mode = "duo" if lv == 0 else "spar"
	var k: int = Save.d.duo
	var o := _duo_rules(k)
	_match(
		[Save.d.p1, Save.d.p2],
		Save.d.arena if Save.d.arena >= 0 else randi() % 8,
		{
			ai = [-1.0, 0.08, 0.4, 0.74, 1.0][lv],
			hats = [Save.d.h1, Save.d.h2],
			need = 2 if k == 0 else 1,
			o = o,
			song = SONG.get(o.mode, ""),
			looks =
			[Save.look(Save.d.p1), Save.look(Save.d.p2) if Save.d.p1 != Save.d.p2 else null],
		}
	)


# 把地图上选中的这一关开起来
func _go_solo() -> void:
	var hot: bool = Save.d.spicy
	var level: Dictionary = (
		Data.hot(at.x, at.y) if hot else Data.street[at.x].nodes[at.y].duplicate(true)
	)
	var who: int = Save.d.who
	mode = "solo"
	if mercy_at != at:
		mercy_at = at
		mercy = 0
	var o := level.duplicate(true)
	o.mode = "duel" if level.t == "boss" else level.t
	o.boss = level.t == "boss"
	o.erase("goals")
	var solo: bool = level.t in ["wave", "serve"]
	var foe: int = level.get("who", 0)
	var ease_off := mini(mercy, 8)
	var gear: Dictionary = level.get("adds", {}).duplicate()
	# 连输三场，少带一样配料；五场，一样都不带
	if ease_off >= 3 and gear.size():
		gear.erase(gear.keys()[0])
	if ease_off >= 5:
		gear = {}
	if level.t in ["ball", "bomb", "ring"]:
		o.goals = 3
	elif level.t == "rally":
		o.goals = Rally.WIN
	if ease_off and solo:
		o.tough = o.get("tough", 1.0) - 0.05 * ease_off
		o.pace = o.get("pace", 1.0) - 0.05 * ease_off
	if ease_off and o.boss:
		o.limit -= 5.0 * ease_off
		o.rush *= 1 - 0.1 * ease_off
		o.fury_k = 1 + 0.1 * ease_off
		if o.has("helper"):
			o.helper.every *= 1 + 0.12 * ease_off
	_match(
		[who] if solo else [who, foe if foe >= 0 else who],
		Data.street[at.x].arena,
		{
			ai = maxf(0.02, level.get("skill", 0.0) - 0.05 * ease_off),
			adds = [{}, gear],
			hats =
			[
				Save.d.hat,
				"crown" if level.t == "boss" and at.x == 7 else "chef" if level.t == "boss" else "",
			],
			o = o,
			looks = [Save.look(who)],
			shadow = foe < 0,
			pal = _pal(level, who),
			song = SONG.get(level.t, ""),
		}
	)


# 对面是已经入伙的
func _pal(level: Dictionary, who: int) -> bool:
	return (
		level.t in ["duel", "ball", "scale", "bomb", "ring", "rally"]
		and level.get("who", -1) >= 0
		and level.who != who
		and Save.has_char(level.who)
	)


func _match(c: Array, a: int, q := {}) -> void:
	if not Bits.has("top%d" % (8 if q.get("o", {}).get("mode", "") == "ring" else a)):
		_hold(_match.bind(c, a, q))
		return
	if later(_match.bind(c, a, q)):
		return
	if mode == "run":  # 上了桌才算数：今日席打到一半关掉算输，等台面的时候关掉不算
		pages.run().fight = true
		Save.put()
	opt = OPT.duplicate(true)
	opt.merge(q, true)
	hand = null
	marks_off()
	arena_on()
	opt.o = opt.o.duplicate()
	opt.o.perks = secret.perks(mode == "duo") if mode != "net" else [{}, {}]
	chars = c
	arena = a
	wins = [0, 0]
	round_no = 0
	log = {
		lost = 0,
		hits = 0,
		shots = 0,
		saves = 0,
		overs = 0,
		catch = 0,
		ult = 0,
		combo = 0,
		miss = 0,
		against = 0,
		wave = 0,
		max = 100.0,
		t = 0.0,
	}
	teach = ["", 0.0]
	line = []
	stage.quiet = false
	hud.wins = wins
	hud.clock = 0
	hud.ping = -1
	hud.hint2 = []
	hud.need = opt.need if opt.need > 1 else 0
	hud.adds = opt.adds
	hud.duo = mode == "duo"
	ctl.duo = mode == "duo"
	ctl.both = Save.d.two
	hud.names = c.map(func(i): return Data.chars[i].name)
	if c.size() < 2:
		hud.names.append("")
	if mode == "net":
		hud.names[net.seat] = Lang.t("hud.me")
		hud.names[1 - net.seat] = Lang.t("hud.pal" if opt.o.get("coop", false) else "hud.them")
	elif mode != "duo":
		hud.names[0] = Lang.t("hud.me")
		if c.size() > 1:
			hud.names[1] = Data.rival(c[1], c[0])
	elif hud.names[0] == hud.names[1]:
		var sides := ["versus.near", "versus.far"] if port() else ["versus.left", "versus.right"]
		hud.names = sides.map(func(k): return Lang.t(k))
	if opt.shadow:
		hud.names[1] = Lang.t("word.shadow")
	if mode == "solo":
		for g in Data.street[at.x].nodes[at.y].goals:
			if g.begins_with("fast:"):
				hud.clock = int(g.substr(5))
	Snd.music(opt.song if opt.song else "fight2" if a % 2 else "fight")
	_round()
	if opt.say:
		_say(opt.say, 7.0)


func _round() -> void:
	round_no += 1
	if mode == "net" and net.mine >= 0:
		net.mine = -1
		net.say({part = -1})
	screen = "fight"
	ctl.portrait = port()
	ctl.reset()
	ctl.enabled = false
	stage.start(
		{
			arena = arena,
			chars = chars,
			ai = [-1.0, -1.0 if mode in ["duo", "net"] else opt.ai],
			portrait = port() and mode != "net",
			keep = round_no > 1,
			me = net.seat if mode == "net" else 0,
			pair = net.pair(round_no) if mode == "net" else null,
			seed = opt.seed + round_no if mode == "net" else 0,
			adds = opt.adds,
			hats = opt.hats,
			looks = opt.looks,
			shadow = opt.shadow,
			o = opt.o
		}
	)
	hud.show_m = [22.0, 22.0]
	hud.show_h = [0.0, 0.0]
	hud.show_l = [stage.sim.blobs[0].limit, stage.sim.blobs[-1].limit]
	_margins()
	_fight_ui()
	run += 1
	var f := run
	var touch := ctl.by_hand
	if round_no == 1:
		skip = false
		var host := Control.new()
		host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(host)
		var brief: bool = chars.size() < 2 or opt.o.get("coop", false)
		if brief:
			pages.brief(host)
		else:
			pages.vs(host)
		Snd.play("go", 0.75)
		var left := pages.stay()
		while left > 0 and not skip:
			await get_tree().process_frame
			if f != run:
				return
			if not get_tree().paused:
				left -= get_process_delta_time()
			if not is_instance_valid(host):
				break
		if is_instance_valid(host):
			host.queue_free()
	if touch and round_no == 1 and (ctl.both if mode == "duo" else Save.num("rounds") < 3):
		hud.touch_help = 7.0
	if opt.need > 1:
		var n := _shout(Lang.t("call.%d" % mini(round_no, 5)), 130, UI.PAPER)
		Snd.play("tick")
		await get_tree().create_timer(0.7, false).timeout
		if f != run:
			return
		if is_instance_valid(n):
			n.queue_free()
	var g := _shout(
		Lang.t("call.fight" if opt.o.get("mode", "") != "serve" else "call.open"), 190, UI.YOLK
	)
	Snd.play("go")
	stage.go()
	ctl.enabled = true
	var t := g.create_tween()
	t.tween_interval(0.45)
	t.tween_property(g, "modulate:a", 0.0, 0.25)
	t.tween_callback(g.queue_free)
	if mode == "net" and round_no == 1 and not touch and not Save.d.seen.has("learn"):
		_say(Lang.t("tip.net"), 8.0)  # 点链接进来的，还没学过
	elif mode == "duo" and round_no == 1 and Save.num("duo") < 2:
		_say("", 7.0)
		hud.hint2 = (
			[Lang.t("tip.touch2" if ctl.both else "tip.touch")]
			if touch
			else [Lang.t("tip.keys_l"), Lang.t("tip.keys_r")]
		)
	elif opt.o.get("mode", "") in ["ball", "scale", "bomb", "ring", "rally"]:
		_hint(opt.o.mode)


# 两个人面对面坐，一人看一头
func facing() -> bool:
	return port() and mode == "duo"


func _shout(s: String, sz: int, c: Color) -> Control:
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(h)
	h.position = view * 0.5
	for i in 2 if facing() else 1:
		var g := Control.new()
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(g)
		g.rotation = PI * i
		var l := UI.label(s, sz, c)
		put(l, Vector2(0, sz * 0.75 if facing() else 0.0), g)
		pop_in(l)
	return h


func _fight_ui() -> void:
	_clear()
	hud.visible = true
	var p := UI.icon("pause", 88, _pause)
	put(
		p,
		(
			Vector2(view.x / 2, 66)
			if not (port() and mode == "duo")
			else Vector2(view.x - 56, view.y / 2)
		)
	)
	if not (port() and mode == "duo"):
		p.position.y = 20
	if mode == "learn":
		# 别放下面：那是拇指开炮的地方
		put(UI.icon("skip", 88, _leave_lesson), Vector2(view.x - 64, 330.0 if port() else 204.0))


func _say(s: String, t := 4.0) -> void:
	hud.hint = s
	hud.hint_t = t
	hud.hint2 = []
	hud.hot = mode == "net" and screen == "fight"  # 联机时的多半是出了状况
	teach = ["", 0.0]


# 每条教两场，一场只说一回。几条挤在一起就排队，看够了时间才算教过，不然后来的把前面的顶掉，那条就再也见不着了
func _hint(k: String) -> void:
	if mode == "learn" or hud.hint2.size() and hud.hint_t > 0 or not Hud.TIPS.has(k):
		return
	if k == "heat":  # 绝活最要紧：没放过就每场都提一回
		if Save.num("ult") > 0 or log.ult > 0:
			return
	elif Save.d.seen.get(k) is bool:  # 存着 true 是教完了，存着 1 是教过一场
		return
	if log.has("tip_" + k) or k == "tuck" and mode == "duo":
		return
	log["tip_" + k] = true
	if hud.hint_t > 0 and teach[0] != "" and teach[1] < READ:
		if not _urgent(k):
			line.append([k, 0.0])
			return
		line.push_front([teach[0], 0.0])  # 火烧眉毛的先说，刚才那条待会儿接着讲
	_teach(k)


func _urgent(k: String) -> bool:
	return k in ["over", "gold", "bomb", "revive"] or k.begins_with("fury_")


func _teach(k: String) -> void:
	_say(Lang.t("tip." + k + ("." + ctl.way() if k == "tuck" else "")), Hud.TIPS[k])
	hud.hot = _urgent(k)
	teach = [k, 0.0]


# 正说着的这条看了多久，下一条轮到没有。等太久的就算了，下一场再说
func _lesson_line(dt: float) -> void:
	if teach[0] != "" and hud.hint_t > 0:
		var had: float = teach[1]
		teach[1] += dt
		if had < READ and teach[1] >= READ and teach[0] != "heat":
			var k: String = teach[0]
			Save.d.seen[k] = true if Save.d.seen.has(k) else 1
			Save.put()
	else:
		teach = ["", 0.0]
	for a in line:
		a[1] += dt
	while line.size() and line[0][1] > 9:
		line.pop_front()
	if line.size() and (hud.hint_t <= 0 or teach[0] != "" and teach[1] >= READ + 0.8):
		_teach(line.pop_front()[0])


func _round_over(w: int) -> void:
	if mode == "learn":
		if study.over(w):
			_learned()
		return
	if mode == "net" and paused:
		_resume()
	wins[w] += 1
	ctl.enabled = false
	var st := stage.stats
	for k in ["hits", "shots", "saves", "catch", "ult"]:
		log[k] += st[k][stage.me]
	log.overs += stage.sim.blobs[stage.me].overs
	for k in ["miss", "against"]:
		log[k] += st[k]
	log.combo = maxi(log.combo, st.combo)
	log.wave = st.wave
	log.max = maxf(log.max, st.max[stage.me])
	log.t += st.t
	Save.add("rounds")
	Save.add("time", int(st.t))
	idle = mode == "spar" and stage.sim.coop and st.shots[0] < st.wave  # 搭档是电脑，自己没怎么开炮，这一局就不记功
	if not idle:
		if stage.sim.rally.is_empty():
			Save.top("combo", st.combo)
		Save.add("pops", stage.sim.pops)
	if not mode in ["duo", "net"]:
		for k in ["hits", "shots", "saves", "catch", "eat", "ult"]:
			Save.add(k, st[k][0])
		_deeds(w, st)
	if w == 1:
		log.lost += 1
	if wins[w] >= opt.need:
		_result(w)
	else:
		hud.wins = wins
		Save.put()
		_round()


# 这一局有没有做成什么了不起的事，成就要用
# 压秤、传炮仗、滚锅、打来回各记各的
func _games(s: Sim, w: int, st: Dictionary) -> void:
	if s.scale.size() and w == 0:
		Save.add("sunk")
	Save.add("passes", st.passed)
	if s.lid > 0:
		Save.add("dunks", s.slips[1])
	var kind := "bombkeep" if s.bomb.size() else "ringkeep" if s.lid > 0 else ""
	if s.rally.size():
		Save.top("volley", st.combo)
		kind = "rallykeep"
	if kind != "" and w == 0 and s.slips[0] == 0:
		Save.top(kind, 1)


func _deeds(w: int, st: Dictionary) -> void:
	var s := stage.sim
	var me := s.blobs[0]
	var who: int = chars[0]
	var duel: bool = opt.o.get("mode", "duel") == "duel" and not s.coop
	Save.used(who, 0)
	if st.ult[0] > 0:
		Save.used(who, 2)
	Save.top("catchs", st.catch[0])
	Save.add("tucks", st.tucked)
	Save.add("golds", st.golds)
	Save.add("dazes", st.dazes)
	Save.top("backs", st.backs)
	if Time.get_time_dict_from_system().hour < 5:
		Save.top("night", 1)
	if s.serve.size():
		Save.add("served", s.serve.get("done", 0))
		if w == 0 and st.miss == 0:
			Save.top("nomiss", 1)
	if s.ball:
		Save.add("goals", s.score[0])
		Save.top("own", mini(1, st.own))
		if w == 0 and s.score[1] == 0:
			Save.top("shut", 1)
	_games(s, w, st)
	if (
		w == 1
		and me.dead
		and s.fate in ["", "burst"]  # 炸在手里、掉锅里的不算撑的
		and st.t - maxf(st.hurt, me.stunk) > 2.5
		and st.ate_t > maxf(st.hurt, me.stunk)
	):
		Save.top("greedy", 1)
	if w == 1 and opt.shadow:
		Save.top("shade", 1)
	if duel:
		Save.add("aimed", st.shots[0])
		Save.add("landed", mini(st.hits[0], st.shots[0]))
	if w != 0:
		return
	Save.add("won")
	Save.used(who, 1)
	if st.shots[0] == 0 and st.ult[0] == 0 and not s.coop:
		Save.top("peace", 1)
	if not Save.d.cast.has(who):
		Save.d.cast.append(who)
	if not duel:
		return
	Save.add("wins")
	Save.least("quick", ceili(st.t))
	if st.t <= 20:
		Save.top("fast", 1)
	Save.top("heavy", int(st.max[0]))
	if me.m <= 45:
		Save.top("slim", 1)
	if st.taken == 0:
		Save.top("clean", 1)
	if st.shots[0] >= 8 and st.hits[0] >= st.shots[0] * 0.6:
		Save.top("sharp", 1)
	if me.over > 0:
		Save.top("brink", 1)
	for k in ["back", "bank", "ult"]:
		if k == st.last:
			Save.top(k + "ko", 1)


func _result(w: int) -> void:
	last_result = {w = w, got = 0, was = 0, coin = 0, scene = "", eaten = ""}
	var res := last_result
	var coop: bool = opt.o.get("coop", false)
	if mode in ["duo", "spar", "net"] and not coop:
		tally[w] += 1
	if mode == "solo":
		if w == 0 and mercy >= 5:
			Save.top("grit", 1)
		mercy = mercy + 1 if w == 1 else 0
		if w == 0:
			var level: Dictionary = Data.street[at.x].nodes[at.y]
			var got := (
				1
				+ (2 if Data.met(level.goals[0], log) else 0)
				+ (4 if Data.met(level.goals[1], log) else 0)
			)
			var key := "%d-%d" % [at.x, at.y]
			res.was = Save.got(at.x, at.y)
			res.got = got
			var fresh: int = Save.count(res.was | got) - Save.count(res.was)
			res.coin = 5 + fresh * 10 + (15 if res.was == 0 else 0) + (10 if Save.d.spicy else 0)
			Save.book()[key] = res.was | got
			if at.y == Data.BOSS:
				res.scene = (
					("hot" if at.x == 7 else "")
					if Save.d.spicy
					else "end" if at.x == 7 else "join%d" % at.x
				)
			if Save.d.seen.has(res.scene):
				res.scene = ""
			if Save.d.spicy and Save.d.map.has(key):
				Save.d.map[key] = int(Save.d.map[key]) | got
	if mode in ["duo", "spar", "net"] and not idle:
		Save.add("duo")
	if mode == "spar" and w == 0:
		res.coin = 3 * int(Save.d.versus)
		if Save.d.versus == 4:
			Save.top("brutal", 1)
	if coop and not idle:
		res.best = log.wave > Save.d.coop
		Save.d.coop = maxi(Save.d.coop, log.wave)
		res.coin = log.wave * 2
	if mode == "run":
		pages.done(w)
	Save.earn(res.coin)
	Save.put()
	screen = "result"
	hand = null
	shown_at = Time.get_ticks_msec()
	ctl.enabled = false
	Snd.play("win" if _won(w) or mode == "duo" or coop else "lose")
	Snd.heat = 0
	_result_ui(true)
	gifts()
	secret.remind()


# 赢的是不是坐在这台设备前面的人
func _won(w: int) -> bool:
	return w == (net.seat if mode == "net" else 0)


func _result_ui(anim := false) -> void:
	if facing() and not opt.o.get("coop", false):
		_result_facing(anim)
		return
	_clear()
	hud.visible = false
	shade_bg(0.74, anim)
	var res := last_result
	var w: int = res.w
	var coop: bool = opt.o.get("coop", false)
	var win := _won(w) or mode == "duo" or coop
	var cx := view.x / 2
	var cy := view.y / 2 + (0 if port() else 10)
	var o: Dictionary = opt.o
	var kind: String = o.get("mode", "duel")
	var popped := _popped()
	var head := Lang.t(
		(
			"end."
			+ (
				["left", "right"][w]
				if mode == "duo"
				else (
					("duel" if popped else kind)
					if win
					else "popped" if popped else BAD.get(kind, "popped")
				)
			)
		)
	)
	if coop:
		head = Lang.t("end.coop", log.wave)
	elif mode == "run" and not win and res.eaten == "":
		head = Lang.t("end.feast")
	var h := UI.label(head, 124 if port() else 136, UI.YOLK if win else UI.PAPER)
	put(h, Vector2(cx, cy - (322 if not port() else 350)))
	# 说明都写在一块木牌上，底下台面再花也看得清
	var stars := mode == "solo" and win
	var wood := Rect2(cx, cy + 56, 0, 236 if res.coin > 0 else 208 if stars else 184)
	wood = wood.grow_individual(minf(450, cx - 14), 0, minf(450, cx - 14), 0)
	pages._draw(
		wood.get_center(),
		wood.size,
		func(n: Control): n.draw_style_box(UI.box(UI.WOOD, 40, 8), Rect2(Vector2.ZERO, wood.size))
	)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hold)
	for i in 2 if coop else 1:
		var k := i if coop else w if w < chars.size() else 0
		var v := _portrait(
			hold,
			chars[k],
			Vector2(cx + ((i * 2 - 1) * 130 if coop else 0), cy - 58),
			112,
			stage.sim.blobs[k].ch
		)
		v.hat = opt.hats[k]
		v.joy = 1 if win or w < chars.size() else 0
		if not win and w >= chars.size():
			v.ouch = 9
	root.move_child(h, -1)
	if opt.shadow and w == 1:
		for v in hold.get_children():
			v.tint(Color(0.45, 0.36, 0.65))
	if stars:
		var level: Dictionary = Data.street[at.x].nodes[at.y]
		var names := [Lang.t("goal.win"), Data.goal(level.goals[0]), Data.goal(level.goals[1])]
		for k in 3:
			var on: bool = (res.got >> k) & 1 == 1
			var had: bool = (res.was >> k) & 1 == 1
			var real := "" if on or k == 0 else Data.did(level.goals[k - 1], log)
			var c := Control.new()
			c.size = Vector2(280, 130)
			root.add_child(c)
			c.position = Vector2(cx + (k - 1) * 286 - 140, cy + 68)
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.draw.connect(
				func():
					UI.star(c, Vector2(140, 40), 38, on or had)
					UI.text(
						c,
						Vector2(140, 112),
						names[k],
						32,
						UI.PAPER if on else Color("ecd0b4"),
						0,
						0.28,
						276
					)
					if real != "":
						UI.text(c, Vector2(140, 145), real, 28, Color("ffb27a"), 0, 0.28, 276)
			)
			if anim:
				pop_in(c, 0.25 + k * 0.22)
				if on:
					var t := c.create_tween()
					t.tween_interval(0.3 + k * 0.22)
					t.tween_callback(func(): Snd.play("full", 1.0 + k * 0.2, 6))
	elif mode == "run":
		if win:
			put(UI.label(Lang.t("end.table", _table_no()), 60), Vector2(cx, cy + 116))
			if res.best:
				put(UI.label(Lang.t("end.best"), 50, Color("9be37a")), Vector2(cx, cy + 180))
		elif res.eaten != "":
			var a := Data.add_of(res.eaten)
			var n := Control.new()
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(n)
			n.draw.connect(func(): Art.add(n, a.id, Vector2.ZERO, 58))
			var l1 := UI.label(
				Lang.t(
					"end.eaten",
					[
						Data.rival(chars[1], chars[0]) if chars.size() > 1 else Lang.t("end.they"),
						a.name
					]
				),
				48,
				UI.YOLK
			)
			var l2 := UI.label(
				Lang.t("end.eaten.foe" if chars.size() > 1 else "end.eaten.wave"), 36
			)
			put(l1, Vector2(cx + 60, cy + 126), root, view.x - 220)
			put(l2, Vector2(cx + 60, cy + 184), root, view.x - 220)
			n.position = Vector2(cx - 26 - maxf(l1.size.x, l2.size.x) / 2, cy + 150)
		else:
			put(UI.label(Lang.t("end.total", res.n), 64), Vector2(cx, cy + 114))
			put(
				UI.label(
					Lang.t("feast.best", Save.d.daily.best if pages.day != "" else Save.d.best),
					40,
					Color("ffd9a0")
				),
				Vector2(cx, cy + 182)
			)
	elif mode == "solo":
		var stat := [roundi(log.max), 100 * log.hits / maxi(1, log.shots), log.catch]
		match kind:
			"wave":
				stat = [log.wave, log.combo]
			"serve":
				stat = [stage.sim.serve.get("done", 0), log.miss]
			"ball", "bomb", "ring":
				stat = [log.against]
			"rally":
				stat = [log.combo, log.against]
		put(UI.label(Lang.t("end.stat." + kind, stat), 42), Vector2(cx, cy + 114))
		var l := UI.lines(_advice(), 42, wood.size.x - 60)
		for i in l.size():  # 窄屏上分两行，别缩成蚂蚁
			var y0 := cy + 186 + (i - (l.size() - 1) * 0.5) * 46
			put(UI.label(l[i], 42, UI.YOLK), Vector2(cx, y0), root, wood.size.x - 60)
	elif coop:
		put(
			UI.label(Lang.t("end.stat.coop", [stage.sim.pops, log.combo]), 46),
			Vector2(cx, cy + 110)
		)
		if res.get("best", false):
			put(UI.label(Lang.t("end.best"), 50, Color("9be37a")), Vector2(cx, cy + 180))
		if idle:
			put(UI.label(Lang.t("end.idle"), 40, UI.YOLK), Vector2(cx, cy + 180))
	else:
		var got: Array = stage.sim.score if Games.scored(stage.sim) else wins
		var said := "%d : %d" % [got[0], got[1]]
		var sum := [tally[0], tally[1]]
		if mode == "net":  # 自己的写在前头，说清楚哪边是谁
			said = "%s  %d : %d  %s"
			said %= [Lang.t("hud.me"), got[net.seat], got[1 - net.seat], Lang.t("hud.them")]
			sum = [tally[net.seat], tally[1 - net.seat]]
		put(UI.label(said, 90 if mode != "net" else 72), Vector2(cx, cy + 120))
		if tally[0] + tally[1] > 1:
			put(UI.label(Lang.t("end.sum", sum), 46, Color("ffd9a0")), Vector2(cx, cy + 204))
	if res.coin > 0:
		var c := Control.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(c)
		c.position = Vector2(cx, cy + 260)
		c.draw.connect(
			func():
				UI.coin(c, Vector2(-40, 0), 21)
				UI.text(c, Vector2(-8, 14), "+%d" % res.coin, 40, UI.YOLK, -1)
		)
		if anim:
			pop_in(c, 0.9)
			var t := c.create_tween()
			t.tween_interval(0.95)
			t.tween_callback(func(): Snd.play("coin"))
	var y := cy + (390 if port() else 364)
	var bs := []
	var waits: bool = mode == "net" and net.ready[net.seat]
	if mode == "net" and net.ready[1 - net.seat] and not waits:
		var again := UI.note(Lang.t("room.again"), 38, view.x - 40)
		var side := again.custom_minimum_size.x / 2 + 276  # 横屏上下挤，摆在按钮右边
		put(again, Vector2(cx, y - 104) if port() else Vector2(cx + side, y))
		pop_in(again)
	bs.append(UI.btn(Lang.t("word.back"), 54, UI.PAPER, _home))
	if mode == "run":
		if win:
			bs.append(UI.btn(Lang.t("end.pick"), 54, UI.YOLK, pages.pick))
		elif res.eaten != "":
			bs.append(UI.btn(Lang.t("end.rematch"), 54, UI.YOLK, pages.fight))
		else:
			if pages.day != "":
				bs.append(pages.share_btn(54))
			bs.append(UI.btn(Lang.t("end.new"), 54, UI.YOLK, func(): pages._sit(pages.day != "")))
	elif res.scene != "":
		bs = [UI.btn(Lang.t("word.go_on"), 60, UI.YOLK, _scene_next)]
	else:
		bs.append(
			UI.btn(
				Lang.t("word.again" if not waits else "room.ready"),
				54 if not waits else 44,
				UI.LEAF if waits else UI.YOLK if not (mode == "solo" and win) else UI.PAPER,
				_again
			)
		)
		if mode == "solo" and win and at != Vector2i(7, Data.BOSS):
			var go_on := func():
				_step_on()
				market()
			bs.append(UI.btn(Lang.t("word.next"), 54, UI.YOLK, go_on))
	root.set_meta("main", bs[-1])
	for i in bs.size():
		bs[i].custom_minimum_size = Vector2(240, 116)
		put(bs[i], Vector2(cx + (i - (bs.size() - 1) * 0.5) * 268, y))
	if anim:
		pop_in(h)


# 面对面坐：各看各的那一半
func _result_facing(anim: bool) -> void:
	_clear()
	hud.visible = false
	shade_bg(0.74, anim)
	var w: int = last_result.w
	var s := stage.sim
	var kind: String = opt.o.get("mode", "duel")
	var pts: Array = s.score if Games.scored(s) else wins
	var c := Vector2(view.x / 2, view.y / 2)
	for i in 2:
		var g := Control.new()
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(g)
		g.position = c
		g.rotation = PI * i
		var won := i == w
		var h := UI.label(
			Lang.t(
				(
					"end.you."
					+ (
						"win"
						if won
						else {ball = "ball", duel = "burst"}.get(
							"duel" if _popped() else kind, "lose"
						)
					)
				)
			),
			120,
			UI.YOLK if won else UI.PAPER
		)
		put(h, Vector2(0, 162), g)
		if anim:
			pop_in(h, 0.1 * i)
		var v := _portrait(g, chars[i], Vector2(0, 412), 118, s.blobs[i].ch)
		g.move_child(h, -1)
		v.hat = opt.hats[i]
		v.joy = 1.0 if won else 0.0
		if not won:
			v.ouch = 9
		put(UI.label("%d : %d" % [pts[i], pts[1 - i]], 90), Vector2(0, 592), g)
		if tally[0] + tally[1] > 1:
			put(
				UI.label(Lang.t("end.sum", [tally[i], tally[1 - i]]), 46, Color("ffd9a0")),
				Vector2(0, 672),
				g
			)
	var b := UI.btn(Lang.t("word.back"), 54, UI.PAPER, _home)
	var a := UI.btn(Lang.t("word.again"), 54, UI.YOLK, _again)
	root.set_meta("main", a)
	for q in [[b, -150], [a, 150]]:
		q[0].custom_minimum_size = Vector2(260, 116)
		put(q[0], c + Vector2(q[1], 0))


func _step_on() -> void:
	if at.y < Data.BOSS:
		at.y += 1
	elif at.y == Data.BOSS and at.x < 7:
		at = Vector2i(at.x + 1, 0)
	else:
		at = _next_node()


# 收服了掌柜：先演一段，再往下走
func _scene_next() -> void:
	var id: String = last_result.scene
	last_result.scene = ""
	Save.d.seen[id] = true
	Save.put()
	story.play(
		id,
		func():
			if id.begins_with("join"):
				at = Vector2i(int(id.substr(4)), Data.BOSS)
				_step_on()
				market()
			else:
				title(true)
	)


func _table_no() -> int:
	return pages.run().n


func _home() -> void:
	if screen in ["fight", "result"] and later(_home):
		return
	if screen == "result" and last_result.get("scene", "") != "":
		_scene_next()
		return
	match mode:
		"solo":
			market()
		"run":
			pages.feast()
		"duo", "spar":
			versus()
		"net":
			room.unspin()
			room.show()
		_:
			after = Callable()
			title(true)


func _again() -> void:
	if mode == "net":
		room.again()
		return
	(_go_solo if mode == "solo" else _go_duo).call()


# 上菜时是自己爆的，不是客人走光
# 不是对打，可这一下是自己撑爆的
func _popped() -> bool:
	var s := stage.sim
	match opt.o.get("mode", ""):
		"serve":
			return s.blobs[0].dead
		"bomb", "ring":
			return s.fate == "burst"
	return false


# 输了给一句有用的
func _advice() -> String:
	var k := "slim"
	match opt.o.get("mode", "duel"):
		"wave":
			k = "wave_low" if log.combo < 4 else "wave_full"
		"serve":
			k = "serve_burst" if _popped() else "serve_late" if log.miss else "serve_far"
		"ball", "scale", "bomb", "ring", "rally":
			k = opt.o.mode
		_:
			if opt.o.get("boss", false) and log.catch == 0:
				k = "boss"
			elif log.ult == 0 and log.t > 25:
				k = "ult"
			elif log.shots < 14:
				k = "more"
			elif 100 * log.hits < 22 * log.shots:
				k = "near"
			elif log.catch == 0:
				k = "catch"
	return Lang.t("advice." + k)


# ---------------- 暂停 ----------------
func _pause() -> void:
	if screen != "fight" or paused:
		return
	paused = true
	get_tree().paused = mode != "net"  # 联机停不下来，对面还在打
	if mode == "net":
		ctl.enabled = false
	ctl.reset()
	_pause_ui()


func _pause_ui() -> void:
	if is_instance_valid(pause_box):
		pause_box.queue_free()
		pause_box.hide()
	var keep := root
	pause_box = Control.new()
	pause_box.position = Vector2(inset.x, inset.y)
	pause_box.size = view
	layer.add_child(pause_box)
	hud.visible = false  # 血条和提示都让开，暂停页才清爽
	root.visible = false
	root = pause_box
	shade_bg(0.8)
	var c := view / 2
	corner()
	put(
		UI.label(Lang.t("pause.title"), 104, UI.YOLK),
		Vector2(c.x, view.y * 0.13 if port() else 86.0)
	)
	pages.knobs(Vector2(c.x, view.y * 0.45), view.x)
	var how := UI.btn(Lang.t("keys.title"), 42, UI.PAPER, show_keys)
	how.custom_minimum_size = Vector2(206, 92)
	put(how, Vector2(34 + how.custom_minimum_size.x * 0.5, 80), root, 260)
	var a := UI.btn(Lang.t("word.go_on"), 60, UI.YOLK, _resume)
	var b := UI.btn(
		Lang.t("pause.quit" if mode != "run" else "pause.give"),
		52,
		UI.PAPER,
		func():
			_resume()
			stage.state = "off"
			if mode == "net":
				net.leave()
			if mode == "run":
				run += 1
				_result(1)
			else:
				_home()
	)
	if mode in ["run", "net"]:
		var net_on := mode == "net"  # 联机时外头还在打，这句要紧，写在顶上
		var say := UI.note(Lang.t("pause.net" if net_on else "pause.cost"), 40, view.x - 40, net_on)
		put(say, Vector2(c.x, (206.0 if port() else 176.0) if net_on else view.y * 0.84 + 104))
	for k in [a, b]:
		k.custom_minimum_size = Vector2(320, 122)
	put(b, Vector2(c.x - 180, view.y * 0.84))
	put(a, Vector2(c.x + 180, view.y * 0.84))
	root.set_meta("main", a)
	root = keep
	hand = null


# 怎么玩。暂停时翻开，看完回暂停；从标题翻开，看完回标题
func show_keys(back := Callable()) -> void:
	if not paused:
		if back.is_valid():
			key_back = back
		elif not key_back.is_valid():
			key_back = title.bind(true)
		page("keys")
		keys.show(key_back)
		return
	var keep := root
	pause_box.queue_free()
	pause_box.hide()
	pause_box = Control.new()
	pause_box.position = Vector2(inset.x, inset.y)
	pause_box.size = view
	pause_box.set_meta("keys", true)
	layer.add_child(pause_box)
	root = pause_box
	shade_bg(0.86)
	keys.show(_pause_ui)
	root = keep
	hand = null


func _resume() -> void:
	paused = false
	get_tree().paused = false
	hud.visible = screen == "fight"
	root.visible = true
	ctl.reset()
	if mode == "net" and screen == "fight":
		ctl.enabled = stage.state == "fight"
	if is_instance_valid(pause_box):
		pause_box.queue_free()


func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away()
	# 网页只报这个，而且常常只是闪一下，等一会儿再看
	if n == NOTIFICATION_WM_WINDOW_FOCUS_OUT and OS.has_feature("web") and is_inside_tree():
		await get_tree().create_timer(0.25, true, false, true).timeout
		if not JavaScriptBridge.eval("document.hasFocus()"):
			_away()
	if n == NOTIFICATION_WM_GO_BACK_REQUEST:
		_esc()


# 切走了：键全松开，正打着就暂停，免得回来时人已经没了
func _away() -> void:
	ctl.let_go()
	if screen == "fight" and stage.state == "fight" and mode != "net":
		_pause()


func _esc() -> void:
	if _next.is_valid():
		return
	if paused and pause_box.has_meta("keys"):
		_pause_ui()
	elif paused:
		_resume()
	elif screen == "fight":
		_pause()
	elif screen == "pick":
		pages.feast()
	elif screen == "story":
		story.skip()
	elif screen in ["book", "closet", "wall"]:
		pages._back()
	elif screen == "room":
		room.back()
	elif screen == "keys":
		key_back.call()
	elif screen == "place":
		pages.options()
	elif screen == "wait":
		_unhold()
	elif screen == "move":
		pages.code = ""
		pages.options()
	elif screen == "result":
		_home()
	elif screen != "title":
		title(true)
	elif OS.has_feature("mobile"):
		get_tree().quit()


# ---------------- 键盘和手柄选按钮 ----------------
func _buttons() -> Array:
	var host: Control = pause_box if paused and is_instance_valid(pause_box) else root
	var out := []
	var q := [host]
	while q.size():
		var n: Node = q.pop_back()
		if n is BaseButton and not n.disabled and n.is_visible_in_tree():
			# 夜市里隔壁摊的关可能在屏幕外头，光标过去就看不见了
			if Rect2(Vector2.ZERO, full).has_point(_mid_of(n)):
				out.append(n)
		q.append_array(n.get_children())
	return out


func _mid_of(b: Control) -> Vector2:
	return b.global_position + b.size * b.scale * 0.5


# 页面重搭以后，手还停在原来那个位置附近
func _hand() -> BaseButton:
	var host: Control = pause_box if paused and is_instance_valid(pause_box) else root
	var bs := _buttons()
	if is_instance_valid(hand) and hand in bs:
		return hand
	if hand_at != Vector2.ZERO and hand != null or not host.has_meta("main"):
		var best: BaseButton = null
		for b in bs:
			if best == null or _mid_of(b).distance_to(hand_at) < _mid_of(best).distance_to(hand_at):
				best = b
		hand = best
	else:
		hand = host.get_meta("main")
	return hand


func _move_hand(d: Vector2) -> void:
	var a := _hand()
	if a == null:
		return
	if not nav:
		nav = true
		return
	# 音量、档位这些，左右键就地调；调到头了再往那边挪
	if d.x != 0 and a.has_meta("nudge") and a.get_meta("nudge").call(int(d.x)):
		hand_at = _mid_of(a)
		return
	var from := _mid_of(a)
	var best: BaseButton = null
	var top := INF
	for b in _buttons():
		var q := _mid_of(b) - from
		var along := q.dot(d)
		var off := absf(q.cross(d))
		# 往右按就在右边找，别斜着飞到右上角去
		if b == a or along < 20 or off > along * 2.5 + a.size.x * 0.5 * absf(d.y):
			continue
		var s := along + off * (2.4 if d.x else 0.9)  # 左右尽量在同一排里走，上下先到最近的一排
		if s < top:
			top = s
			best = b
	if best:
		_point_at(best)


func _point_at(b: BaseButton) -> void:
	hand = b
	hand_at = _mid_of(b)
	Snd.play("tick", 1.6, -8)


# Tab：照看书的顺序一个个走，到头了绕回来。头一下只亮出现在在哪
func _step_hand(d: int) -> void:
	var a := _hand()
	if a == null:
		return
	if not nav:
		nav = true
		return
	var l := _order(_buttons())
	_point_at(l[posmod(l.find(a) + d, l.size())])


# 看书的顺序：能横着一刀切开的，先上后下；切不开的竖着切，先左后右；切出来的每块再照样切
# 记了同一个 lane 的是一伙，比如选角色的那几格，走完一伙再去别处
static func _order(l: Array) -> Array:
	var lanes := {}
	var items := []
	for b in l:
		var k: Variant = b.get_meta("lane", b)
		if lanes.has(k):
			lanes[k][0] = lanes[k][0].merge(_slim(b))
			lanes[k][1].append(b)
		else:
			lanes[k] = [_slim(b), [b]]
			items.append(lanes[k])
	for q in items:
		if q[1].size() > 1:
			q[1] = _cut(q[1].map(func(b): return [_slim(b), [b]]))
	return _cut(items)


# items 里每样是 [占的地方, 里头的按钮]
static func _cut(items: Array) -> Array:
	var out := []
	if items.size() > 1:
		for axis in [1, 0]:
			items.sort_custom(func(a, b): return a[0].position[axis] < b[0].position[axis])
			var parts := [[]]
			var end := -INF
			for q in items:
				if q[0].position[axis] >= end and parts[-1].size():
					parts.append([])
				parts[-1].append(q)
				end = maxf(end, q[0].end[axis])
			if parts.size() > 1:
				for part in parts:
					out.append_array(_cut(part))
				return out
		items.sort_custom(func(a, b): return a[0].position < b[0].position)
	for q in items:
		out.append_array(q[1])
	return out


# 按钮的边框会互相压着一点，排顺序时四边各收进去一些
static func _slim(b: Control) -> Rect2:
	var r := Rect2(b.global_position, b.size * b.scale)
	return r.grow(-minf(r.size.x, r.size.y) * 0.16)


# 手柄的 LB、RB，键盘的 PageUp、PageDown：有页签的翻页签，夜市里换摊，别处就挪到前一个、后一个
func _flip(d: int) -> void:
	if screen == "market" and not paused:
		nav = true
		_stall(d)
		return
	var l := _order(_buttons()).filter(func(b): return b.has_meta("tab"))
	for i in l.size():
		if l[i].get_meta("tab"):
			nav = true
			_point_at(l[posmod(i + d, l.size())])
			_tap_hand()
			return
	_step_hand(d)


func _tap_hand() -> void:
	if _next.is_valid():
		return
	# 刚打完手还按着键，等一秒再认
	if screen == "result" and Time.get_ticks_msec() - shown_at < 1000:
		return
	if screen == "wait":  # 等着开打，手快多按一下别按成“返回”
		return
	var b := _hand()
	if b:
		hand_at = _mid_of(b)
		b.pressed.emit()


func _cursor() -> void:
	if not nav or screen == "wait" or screen == "fight" and not paused:
		return
	var b := _hand()
	if b == null or b.size.y > view.y * 0.6:  # 整个屏幕都是它，就不用圈了
		return
	var r := Rect2(b.global_position, b.size * b.scale)
	var room := Rect2(Vector2.ZERO, view).grow(-7)
	for a in [[15.0, UI.INK], [8.0, Color("8fe3ff")]]:  # 描一道墨边，深底浅底上都认得出
		var w := StyleBoxFlat.new()
		w.draw_center = false
		w.set_border_width_all(a[0])
		w.border_color = a[1]
		w.set_corner_radius_all(36)
		var g: float = 12 + (a[0] - 8) * 0.5 + 2.5 * sin(Time.get_ticks_msec() * 0.006)
		cursor.draw_style_box(w, r.grow(g).intersection(room.grow((a[0] - 8) * 0.5)))


func _input(e: InputEvent) -> void:
	if (
		e is InputEventScreenTouch and e.pressed
		or e is InputEventMouseButton and e.pressed
		or e is InputEventKey and e.pressed and not e.is_echo()
		or e is InputEventJoypadButton and e.pressed
	):
		skip = true
	if e is InputEventMouseMotion and e.relative.length() > 2 or e is InputEventScreenTouch:
		nav = false
	secret.input(e)
	if _next.is_valid():
		return
	# 左右一划就换摊
	if screen == "market" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = e.position.x
		elif absf(e.position.x - drag) > 110:
			_stall(-1 if e.position.x > drag else 1)
	if (
		screen == "market"
		and e is InputEventMouseButton
		and e.pressed
		and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	):
		_stall(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed:
		return
	if screen == "room" and room.typed(e):
		return
	var busy := screen == "fight" and not paused
	if CODE_KEYS.has(e.physical_keycode) and not e.is_echo():
		if secret.feed(CODE_KEYS[e.physical_keycode]):
			return
	match e.physical_keycode:
		KEY_ESCAPE, KEY_P:
			if not e.is_echo():
				_esc()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if not busy and not e.is_echo():
				_tap_hand()
		KEY_TAB:
			if not busy:
				_step_hand(-1 if e.shift_pressed else 1)
		KEY_PAGEUP:
			if not busy:
				_flip(-1)
		KEY_PAGEDOWN:
			if not busy:
				_flip(1)
		KEY_LEFT, KEY_A:
			if not busy:
				_move_hand(Vector2.LEFT)
		KEY_RIGHT, KEY_D:
			if not busy:
				_move_hand(Vector2.RIGHT)
		KEY_UP, KEY_W:
			if not busy:
				_move_hand(Vector2.UP)
		KEY_DOWN, KEY_S:
			if not busy:
				_move_hand(Vector2.DOWN)


# 手柄的左摇杆和十字键。推一下走一格，按住不放，停一停再连着走
func _pad_nav(dt: float) -> void:
	_stick_t -= dt
	if screen == "fight" and not paused:
		_stick_to = Vector2.ZERO
		return
	var to := Vector2.ZERO
	for d in Input.get_connected_joypads():
		var v := Vector2(
			Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)
		)
		for k in PAD_WAYS:
			if Input.is_joy_button_pressed(d, k):
				v = PAD_WAYS[k]
		if v.length() >= 0.5:
			to = Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
			break
	if to != Vector2.ZERO and (to != _stick_to or _stick_t <= 0):
		_stick_t = 0.14 if to == _stick_to else 0.38
		_move_hand(to)
	_stick_to = to


# 手柄：A 确定，B 返回，Start 暂停
func _unhandled_input(e: InputEvent) -> void:
	if not e is InputEventJoypadButton or not e.pressed:
		return
	var busy := screen == "fight" and not paused
	if CODE_PAD.has(e.button_index) and secret.feed(CODE_PAD[e.button_index]):
		return
	match e.button_index:
		JOY_BUTTON_A:
			if not busy:
				_tap_hand()
		JOY_BUTTON_START:
			if screen == "fight":
				_esc()
			else:
				_tap_hand()
		JOY_BUTTON_B:
			if not busy:
				_esc()
		JOY_BUTTON_LEFT_SHOULDER:
			if not busy:
				_flip(-1)
		JOY_BUTTON_RIGHT_SHOULDER:
			if not busy:
				_flip(1)
