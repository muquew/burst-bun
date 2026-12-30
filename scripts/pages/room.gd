class_name Room
extends RefCounted
# 联机的房间页：开房、输房号、等人、选点心和玩法，两边都按了“开打”就开始。线上的事在 net.gd，这里只管摆出来

const SUB := Color("ffd9a0")
const KEYS := "ABCDEFGHJKMNPQRTUVWXY346789"  # 和 server/rooms.js 里的一样，没有容易看错的
const SLOW := 0.22  # 来回超过这么久，就提醒一句

var m: Node
var pg: Pages
var net: Net
var typing := false  # 正在输房号
var word := ""  # 输了几个了
var why := ""  # 上回是怎么断的
var last := ""  # 没进成的那间，留着再试一次，不用重新输
var from := Callable()  # 从哪来的
var spun := false  # 为了横着打，替他转过屏幕

var _back := false  # 正在接着等刚才那间
var _shown := 0  # 屏幕上写着的延迟
var _due := 0.0  # 过多久再改一回对局里的延迟


func _init(main: Node) -> void:
	m = main
	pg = main.pages
	net = main.net
	net.changed.connect(_changed)
	net.begin.connect(_begin)
	net.gone.connect(_gone)


# 从首页或者切磋页进来，回去也回到那儿
func enter(back_to: Callable) -> void:
	from = back_to
	typing = false
	why = ""
	last = ""
	show()


# 点朋友发来的链接进来
func arrive(code: String) -> void:
	from = m.title.bind(true)
	unspin()
	typing = false
	_join(code)


# 我开的房，网页被手机收走又重开了，接着等
func resume() -> void:
	from = m.title.bind(true)
	typing = false
	why = ""
	_back = true
	_hello()
	net.open(true)
	show()


func _join(code: String) -> void:
	why = ""
	last = code
	_hello()
	net.join(code)
	show()


# 打完了，屏幕转回他原来的样子
func unspin() -> void:
	if spun:
		spun = false
		m.apply_turn()


func show() -> void:
	m.page("room")
	pg._head(Lang.t("room.title"), back)
	match net.state:
		Net.OFF:
			if typing:
				_type()
			else:
				_doors()
		Net.LINKED:
			_inside()
		Net.WAITING:
			_waiting()
		_:
			_dialing()


func back() -> void:
	if net.state != Net.OFF:
		net.leave()
		why = ""
		last = ""
		show()
	elif typing:
		typing = false
		show()
	elif from.is_valid():
		from.call()
	else:
		m.versus()


# 报给对面：我是哪一版、用谁、穿什么
func _hello() -> void:
	var who: int = Save.d.p1
	net.me = {
		v = str(ProjectSettings.get_setting("application/config/version")),
		who = who,
		wear = int(Save.d.wear[who]),
		hat = Save.d.h1,
	}
	net.pick = {duo = Save.d.duo, arena = Save.d.arena}


# ---- 进门之前 ----
func _doors() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var sz := Vector2(minf(view.x - 80, 760), 300) if p else Vector2(minf(view.x * 0.4, 620), 380)
	var c := view * 0.5 + Vector2(0, 10)
	var go := [
		func():
			why = ""
			last = ""
			_hello()
			net.open()
			show(),
		func():
			if last:
				_join(last)
				return
			why = ""
			word = ""
			typing = true
			show(),
	]
	for i in 2:
		var at := c + (Vector2(0, (i - 0.5) * 340) if p else Vector2((i - 0.5) * (sz.x + 40), 0))
		var k: String = ["open", "retry" if last else "enter"][i]
		var b: Button = m.spar._card(
			"room." + k, at, sz, i == 0, go[i], func(b: Button): _door(b, sz, k, i)
		)
		if i == 0:
			m.root.set_meta("main", b)
	if why:  # 怎么断的，写在标题底下：刚点过的人眼睛在上半截
		var n := UI.note(Lang.t("gone." + why), 46, view.x - 60)
		m.put(n, Vector2(view.x / 2, 230.0 if p else 172.0))
		m.pop_in(n)
	else:
		_words(Lang.t("room.note"), 40, SUB, Vector2(view.x / 2, view.y - (150 if p else 86)))


func _door(b: Button, sz: Vector2, k: String, i: int) -> void:
	Bits.put(b, "things_node_" + ["net", "friend"][i], Vector2(sz.x / 2, sz.y * 0.32), sz.y / 300)
	UI.text(b, Vector2(sz.x / 2, sz.y * 0.7), Lang.t("room." + k), 58, UI.INK, 0, 0, sz.x - 50)
	UI.text(
		b,
		Vector2(sz.x / 2, sz.y * 0.85),
		Lang.t("room.retry.note", last) if k == "retry" else Lang.t("room.%s.note" % k),
		32,
		Color("7a4a38"),
		0,
		0,
		sz.x - 50
	)


# 房号四个格子，底下一排排字母。键盘也能直接敲
func _type() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var y := view.y * 0.24 if p else 250.0
	m.put(UI.label(Lang.t("room.type"), 44, SUB), Vector2(view.x / 2, y - 100))
	pg._draw(
		Vector2(view.x / 2, y),
		Vector2(560, 130),
		func(n: Control):
			for i in 4:
				var r := Rect2(i * 143, 0, 130, 130)
				n.draw_style_box(UI.box(UI.PAPER if i <= word.length() else UI.WOOD, 26, 6), r)
				if i < word.length():
					UI.text(n, r.get_center() + Vector2(0, 26), word[i], 84, UI.INK, 0, 0)
	)
	var cols := 6 if p else 10
	var w := minf(136, (view.x - 40) / cols)
	var l := Array(KEYS.split("")) + [""]
	var top := y + (170 if p else 160)
	for i in l.size():
		var k: String = l[i]
		var b := UI.btn("←" if k == "" else k, 54, UI.PAPER if k else UI.YOLK, _tap.bind(k))
		b.set_meta("k", "del" if k == "" else k)
		b.custom_minimum_size = Vector2(w - 14, 112)
		var row := i / cols
		var here := mini(cols, l.size() - row * cols)
		m.put(b, Vector2(view.x / 2 + (i % cols - (here - 1) * 0.5) * w, top + row * 126))
		if i == 0:
			m.root.set_meta("main", b)


func _tap(k: String) -> void:
	word = word.left(-1) if k == "" else (word + k).left(4)
	if word.length() == 4:
		typing = false
		_join(word)
	else:
		show()


# 键盘敲的房号。认了就返回 true，别再拿去当方向键
func typed(e: InputEventKey) -> bool:
	if not typing or net.state != Net.OFF:
		return false
	if e.keycode == KEY_BACKSPACE:
		_tap("")
		return true
	var c := OS.get_keycode_string(e.keycode).to_upper().trim_prefix("KP ")
	if c.length() != 1 or not c in KEYS or e.is_echo():
		return false
	_tap(c)
	return true


func _dialing() -> void:
	var c: Vector2 = m.view / 2
	var h := Control.new()
	m.root.add_child(h)
	m._portrait(h, Save.d.p1, c - Vector2(0, 70), 120).hat = Save.d.h1
	m.put(UI.label(Lang.t("room.dial"), 56, UI.YOLK), c + Vector2(0, 130))
	if net.state != Net.JOINING:
		return
	# 朋友发完链接可能还没切回来，那边的网页停着，得等他回来
	for l in _words(Lang.t("room.dial.long"), 38, SUB, c + Vector2(0, 210), true):
		l.modulate.a = 0
		var t: Tween = l.create_tween()
		t.tween_interval(5)
		t.tween_property(l, "modulate:a", 1.0, 0.4)


func _waiting() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var away: bool = m.host != ""  # 在别家平台上不放网址
	var c := view * 0.5
	var left := c if p or away else c - Vector2(330, -10)
	var up := view.y * 0.2 if p else 190.0
	var mid := c.x if p or away else c.x + 300
	m.put(UI.label(Lang.t("room.code"), 42, SUB), Vector2(mid, up))
	var code := UI.label(" ".join(net.code.split("")), 150, UI.YOLK)
	code.set_meta("k", "code")
	m.put(code, Vector2(mid, up + 120))
	# 刚才有人进来过，两边的网接不上：说一声，房间还在
	var said := Lang.t("gone." + net.miss) if net.miss else Lang.t("room.wait")
	var wait := UI.label(said, 40 if net.miss else 44, UI.YOLK if net.miss else UI.PAPER)
	m.put(wait, Vector2(mid, up + 250), m.root, view.x - 80 if p else 700.0)
	var b := UI.btn(
		Lang.t("room.send" if not away else "room.send.code"), 56, UI.YOLK, func(): pass
	)
	b.pressed.connect(func(): _send(b, away))
	b.custom_minimum_size = Vector2(520, 130)
	m.put(b, Vector2(mid, view.y - 220 if p else up + 400))
	m.root.set_meta("main", b)
	if away:
		return
	var grid := Qr.make(_url())
	var sz := Vector2(420, 480)
	pg._draw(
		Vector2(left.x, view.y * 0.56) if p else left,
		sz,
		func(n: Control):
			n.draw_style_box(UI.box(Color.WHITE, 40, 8), Rect2(Vector2.ZERO, sz))
			var u := floorf(340.0 / Qr.N)
			var o := Vector2((sz.x - Qr.N * u) * 0.5, 40)
			for y in Qr.N:
				for x in Qr.N:
					if grid[y][x]:
						n.draw_rect(Rect2(o + Vector2(x, y) * u, Vector2(u, u)), UI.INK)
			UI.text(n, Vector2(sz.x * 0.5, 432), Lang.t("room.scan"), 38, UI.INK, 0, 0, 380)
	)


func _url() -> String:
	return Data.SITE + "?room=" + net.code


func _send(b: Button, bare: bool) -> void:
	if bare:
		if await pg._copy(net.code) and is_instance_valid(b):
			b.text = Lang.t("word.copied")
		return
	await m.about.pass_on(Lang.t("room.text", net.code), _url(), b, "room")


# 一句话，窄屏上放不下就折成两行，别缩得看不清。at 是最后一行在哪；down 是第一行在哪，往下排
func _words(s: String, sz: int, tone: Color, at: Vector2, down := false) -> Array:
	var most: float = m.view.x - 70
	var l := UI.lines(s, sz, most)
	var out := []
	for i in l.size():
		var w := UI.label(l[i], sz, tone)
		var row := i if down else i - l.size() + 1
		out.append(m.put(w, at + Vector2(0, row * sz * 1.3), m.root, most))
	return out


# ---- 两个人都在 ----
func _inside() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	var host := net.seat == 0
	var c := view * 0.5
	var ay := view.y * 0.27 if p else 330.0
	var ax := view.x * 0.25 if p else minf(view.x * 0.3, 470)
	for i in 2:  # 开房的在左边，和台面上坐的一样
		var own: bool = i == net.seat
		var o: Dictionary = net.me if own else net.them
		if o.is_empty():
			continue
		var at := Vector2(c.x + (i * 2 - 1) * ax, ay)
		var r := 104.0
		pg._draw(
			at + Vector2(0, 12),
			Vector2(r * 3.2, r * 3.2),
			func(n: Control): m._basket(n, r * 1.42, true, false)
		)
		var v: BlobView = m._portrait(m.root, o.who, at, r * 0.86, dress(o))
		v.hat = o.hat
		v.joy = 1.0 if net.ready[i] else 0.0
		m.put(
			UI.label(Lang.t("hud.me" if own else "hud.them"), 48, UI.YOLK if own else UI.PAPER),
			at - Vector2(0, r * 1.42 + 44)
		)
		if own and Save.d.hats.size():
			m.put(UI.icon("hat", 80, _hat), at + Vector2(r * 1.2, r * 1.1))
	# 玩法和场地，开房的那边有箭头
	var y := view.y * 0.47 if p else 250.0
	var duo: String = m.DUO[net.pick.duo]
	m.art_icon(m.root, duo, Vector2(c.x, y - (0 if p else 30)), 62)
	_line(Vector2(c.x, y + 92 if p else y + 66), Lang.t("versus." + duo), host, _mode)
	var place: String = (
		Lang.t("arena.pot")
		if duo == "ring"
		else Lang.t("arena.any") if net.pick.arena < 0 else Data.arenas[net.pick.arena].name
	)
	_line(Vector2(c.x, y + 190 if p else y + 156), place, host and duo != "ring", _table)
	# 我用谁
	var fy := view.y * 0.7 if p else 604.0
	var cols := 4 if p else 8
	var d := 150.0 if p else 132.0
	for k in 8:
		var at := Vector2(
			c.x + (k % cols - (cols - 1) * 0.5) * d, fy + (k / cols - (0.5 if p else 0.0)) * d
		)
		var sz := Vector2(d - 14, d - 14)
		var b: Button = m.spar._card(
			"p1%d" % k, at, sz, k == Save.d.p1, _who.bind(k), func(_b): pass
		)
		m.spar._mini(b, Save.look(k), Vector2(sz.x, sz.y - 4) * 0.5, d * 0.29)
	var mine: bool = net.ready[net.seat]
	var theirs: bool = net.ready[1 - net.seat]
	var go := UI.btn(
		Lang.t("market.fight" if not mine else "room.ready"),
		66 if not mine else 48,
		UI.YOLK if not mine else UI.LEAF,
		func(): net.agree(not mine)
	)
	go.custom_minimum_size = Vector2(440, 130)
	m.put(go, Vector2(c.x, view.y - (130 if p else 88)))
	m.root.set_meta("main", go)
	# 点链接进来的朋友多半是头一回玩
	m.put(UI.icon("help", 88, m.show_keys.bind(show)), Vector2(80, view.y - (130 if p else 88)))
	var tip := ""
	if net.rtt > SLOW:
		tip = Lang.t("room.slow")
	elif net.away:
		tip = Lang.t("room.away")
	elif theirs and not mine:
		tip = Lang.t("room.they")
	elif not host:
		tip = Lang.t("room.host")
	if tip != "":
		var at := Vector2(c.x, view.y - 236) if p else Vector2(c.x, 706)
		if net.rtt > SLOW or theirs:
			m.put(UI.note(tip, 38, view.x - 40), at - Vector2(0, 8))
		else:
			_words(tip, 36, SUB, at)
	_shown = roundi(net.rtt * 1000)
	if _shown:
		var l := UI.label(Lang.t("room.ping", _shown), 32, SUB)
		m.put(l, Vector2(c.x, 156 if p else 150))


# 一行字，能换的话两头各一个箭头
func _line(at: Vector2, s: String, on: bool, turn: Callable) -> void:
	m.put(UI.label(s, 52), at, m.root, 300)
	if not on:
		return
	for k in 2:
		var b := UI.icon(["left", "right"][k], 76, turn.bind(k * 2 - 1))
		b.set_meta("lane", "pick")
		m.put(b, at + Vector2((k * 2 - 1) * 204, 0))


static func dress(o: Dictionary) -> Dictionary:
	return Data.look(o.who, mini(o.wear, Data.skins[o.who].size() - 1))


func _mode(step: int) -> void:
	var l: Array = m.spar.ORDER
	_put("duo", l[posmod(l.find(net.pick.duo) + step, l.size())])


func _table(step: int) -> void:
	_put("arena", posmod(net.pick.arena + 1 + step, 9) - 1)


func _put(k: String, v: int) -> void:
	net.pick[k] = v
	Save.d[k] = v
	_tell()


func _who(k: int) -> void:
	Save.d.p1 = k
	_tell()


func _hat() -> void:
	m._next_hat("h1")
	_tell()


# 换了什么，刚才按的“开打”就不算了
func _tell() -> void:
	Save.put()
	_hello()
	net.tell()
	if net.ready[net.seat]:
		net.agree(false)
	show()


# ---- 开打、打完 ----
func _changed() -> void:
	if m._next.is_valid():  # 正要开打，别再重摆
		return
	if m.screen == "room":
		show()
	elif m.screen == "result" and m.mode == "net":
		m._result_ui()


func _begin(go: Dictionary) -> void:
	why = ""
	m._go_net(go)


func again() -> void:
	net.agree(not net.ready[net.seat])


# 断了。正打着就收场，回房间页说明原因
func _gone(w: String) -> void:
	why = "" if _back and w == "gone" else w
	if not w in ["server", "path", "taken"]:  # 别的原因，再试也进不去
		last = ""
	_back = false
	typing = false
	while m._next.is_valid():
		await m.get_tree().process_frame
	if net.state != Net.OFF:  # 等的工夫又开了一间
		return
	if m.mode == "net" and m.screen in ["fight", "result", "wait"]:
		m.stage.state = "off"
		if m.paused:
			m._resume()
		if m.screen == "wait":
			unspin()
			show()
		else:
			m._home()
	elif m.screen == "room":
		show()


func tick(dt: float) -> void:
	if net.state != Net.LINKED or m._next.is_valid():
		return
	if m.screen == "room":  # 延迟变了一截才重写，免得数字一直跳
		var now := roundi(net.rtt * 1000)
		if absi(now - _shown) > maxi(8, _shown / 5):
			show()
		return
	if m.mode != "net" or m.screen != "fight":
		return
	_due -= dt
	if _due <= 0:  # 一秒改一回，不然数字乱跳看不清
		_due = 1.0
		m.hud.ping = roundi(net.rtt * 1000)
	var pair: Pair = m.stage.pair
	if pair and pair.torn:
		net._lost("torn")
	elif net.heard > Net.QUIET:
		var left := ceili(net.patience() - net.heard)
		m._say(Lang.t("net.away" if net.away else "net.quiet", left), 0.3)
	elif pair and m.stage.state == "fight" and pair.wait > 0.5:
		m._say(Lang.t("net.wait") if net.part < 0 else Lang.t("net.part", net.part), 0.3)
