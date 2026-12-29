class_name Secret
extends RefCounted

# 老秘技和它打开的“后厨”。标题页上按出 上下上下左右左右BABA，或者老前辈那串 上上下下左右左右BA。
# 键盘用方向键和 B、A，手柄用十字键和 B、A，手机上往八个方向划，划对了冒出 B、A 让人点。
# 后厨里的开关一开，玩的就是存档的一份草稿，全关掉就回到原来的进度，见 Save.trick()

const WAYS := ["ududlrlrbaba", "uuddlrlrba"]
const PATIENCE := 4.0  # 隔这么久没动静就从头来
const SWIPE := 60.0
const PERKS := ["open", "rich", "iron", "heat", "quick", "full"]

var m: Node
var got := ""  # 对上了的那一截
var left := 0.0
var from := Vector2.INF
var finger := -1  # 划的是哪根手指。网页里的编号不从零数起，iPhone 上每按一次都换个大数
var row: Control  # 冒出来的 B、A
var told := false


func _init(main: Node) -> void:
	m = main


# 按了一下：u d l r b a。轮到 B、A 的时候按键归秘技管，回 true，别再当成“返回”“确定”
func feed(k: String) -> bool:
	if m.screen != "title":
		return false
	var due := _due() != ""
	got += k
	while got != "" and not WAYS.any(func(w): return w.begins_with(got)):
		got = got.substr(1)
	left = PATIENCE
	if got.length() > 3:
		Snd.play("tick", 0.8 + got.length() * 0.09)
	if got in WAYS:
		got = ""
		_drop()
		Save.d.seen["cook"] = true
		Save.put()
		Snd.play("win")
		m.stage._buzz(120, 0.8)
		show()
		return true
	_offer()
	return due and k in ["b", "a"]


# 八个方向都对了，还差哪几个字母
func _due() -> String:
	for w in WAYS:
		if got.length() >= 8 and w.begins_with(got):
			return w.substr(got.length())
	return ""


func _drop() -> void:
	if is_instance_valid(row):
		row.queue_free()
	row = null


# 把 B、A 摆出来，按过的变淡。没有键盘的点它就行
func _offer() -> void:
	_drop()
	if _due() == "":
		return
	var word: String = WAYS.filter(func(w): return w.begins_with(got))[0].substr(8)
	row = Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.root.add_child(row)
	row.position = Vector2(m.view.x / 2, m.view.y * (0.56 if m.port() else 0.62))
	for i in word.length():
		var k := word[i]
		var b := UI.btn(k.to_upper(), 76, UI.YOLK if k == "b" else UI.RED, func(): feed(k))
		b.add_theme_font_override("font", UI.caps)
		b.custom_minimum_size = Vector2(150, 150)
		b.modulate.a = 1.0 if i >= got.length() - 8 else 0.35
		m.put(b, Vector2((i - (word.length() - 1) * 0.5) * 176, 0), row)


func tick(dt: float) -> void:
	if got == "":
		return
	left -= dt
	if left <= 0 or m.screen != "title":
		got = ""
		_drop()


func input(e: InputEvent) -> void:
	if m.screen != "title" or not e is InputEventScreenTouch:
		return
	if e.pressed:
		from = e.position
		finger = e.index
	elif from != Vector2.INF and e.index == finger:
		var v: Vector2 = e.position - from
		from = Vector2.INF
		if v.length() > SWIPE:
			if absf(v.x) > absf(v.y):
				feed("r" if v.x > 0 else "l")
			else:
				feed("d" if v.y > 0 else "u")


# ---------------- 后厨 ----------------
func show() -> void:
	m.page("cook")
	m.pages._head(Lang.t("cook.title"), func(): m.title(true))
	var view: Vector2 = m.view
	var p: bool = m.port()
	var cols := 1 if p else 2
	var w := minf(620, (view.x - 80) / cols)
	var step := 136.0 if p else 124.0
	var rows := PERKS.size() / cols
	var y := view.y * 0.5 - (rows - 1) * step * 0.5 + (0 if p else 24)
	var note := UI.label("\n".join(UI.lines(Lang.t("cook.note"), 38, view.x - 90)), 38)
	m.put(note, Vector2(view.x / 2, y - step * 0.5 - (100 if p else 62)), m.root, view.x - 60)
	for i in PERKS.size():
		var id: String = PERKS[i]
		var b := UI.toggle(Lang.t("cook." + id), 46, Save.tricks.has(id), _flip.bind(id))
		b.custom_minimum_size = Vector2(w - 24, 96)
		b.set_meta("k", id)
		var at := Vector2(i % cols - (cols - 1) * 0.5, i / cols)
		m.put(b, Vector2(view.x / 2, y) + at * Vector2(w, step))
	var off := UI.btn(Lang.t("cook.off"), 46, UI.PAPER, _off)
	off.disabled = Save.tricks.is_empty()
	off.modulate.a = 0.45 if off.disabled else 1.0
	var shut := UI.btn(Lang.t("cook.shut"), 46, UI.PAPER, _shut)
	for i in 2:
		var b: Button = [off, shut][i]
		b.custom_minimum_size = Vector2(340, 104)
		b.set_meta("k", ["off", "shut"][i])
		m.put(b, Vector2(view.x / 2 + (i * 2 - 1) * 186, y + rows * step + (20 if p else 6)))
	UI.even([off, shut])


func _flip(on: bool, id: String) -> void:
	Save.trick(id, on)
	_moved()


func _off() -> void:
	for id in PERKS:
		Save.trick(id, false)
	_moved()


# 首页那个入口不想要了：开关全关掉，门也收起来。再按一遍秘技就又有了
func _shut() -> void:
	_off()
	Save.d.seen.erase("cook")
	Save.put()
	m.title(true)
	m.toast("chef", Lang.t("cook.gone"))


# 换了一份进度，地图和设置都得照着它来
func _moved() -> void:
	m.at = Save.at()
	m.apply_all()
	show()


# 这一局要带上的：两个真人对打时两边一样，不然只给自己
func perks(two: bool) -> Array:
	var on := {}
	for id in ["iron", "heat", "quick", "full"]:
		if Save.tricks.has(id):
			on[id] = true
	return [on, on if two else {full = true} if on.has("full") else {}]


# 打完提醒一句这局不算数，开一次后厨只说一回
func remind() -> void:
	if Save.tricks.size() and not told:
		told = true
		m.toast("chef", Lang.t("cook.draft"))
	elif Save.tricks.is_empty():
		told = false
