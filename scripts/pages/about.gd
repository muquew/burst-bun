class_name About
extends RefCounted

# 作者页：谁做的、去哪玩、怎么转给朋友，还有字体和引擎的署名。

const AUTHOR := "muquew"
const REPO := "https://github.com/muquew/burst-bun"
# Data.SITE 的二维码，一行一个十六进制数，从左往右是高位到低位。网址变了要重新生成：
# python3 -c "import segno; print(*('%x' % int(''.join(map(str, r)), 2)
#   for r in segno.make('网址', error='m', micro=False).matrix))"
const CODE := (
	"1fda87f 105e141 175ae5d 174bd5d 1755d5d 104fc41 1fd557f fd00 13f6697 e8f6be 56ff49 "
	+ "1fba54f cc0261 1b91712 1d7069f 113502d 1363bf6 16b16 1fd1951 1052b12 175f3f3 1759f43 "
	+ "174b99f 1043437 1fdbd89"
)
const SUB := Color("ffd9a0")

var m: Node
var pg: Pages


func _init(main: Node) -> void:
	m = main
	pg = main.pages


func show() -> void:
	m.page("about")
	var view: Vector2 = m.view
	var p: bool = m.port()
	pg._head(Lang.t("about.title"), func(): m.title(true))
	# 高屏幕上整块往下挪一点，别都挤在顶上
	var low := clampf((view.y - 1200) * 0.35, 0, 260)
	var at := Vector2(view.x / 2, 540 + low) if p else Vector2(view.x / 2 - 300, 400)
	var c := Vector2(view.x / 2, 200 + low) if p else Vector2(view.x / 2 + 230, 210)
	if m.host:
		c.x = view.x / 2
	m.put(UI.label(AUTHOR, 110, UI.YOLK), c)
	m.put(UI.label(Lang.t("about.by"), 42, SUB), c + Vector2(0, 82))
	_sign()
	if m.host:  # 游戏平台上不放二维码和外链，请八个点心出来站一排
		var row := 4 if p else 8
		for i in Data.chars.size():
			var x := (i % row - (row - 1) * 0.5) * (206 if p else 176)
			var y := 620 + low + i / row * 230 if p else 510.0
			pg._face(i, Vector2(view.x / 2 + x, y), 80 if p else 68)
		return
	_card(at)
	pg._face(Save.d.who, at + Vector2(-206, 178), 62, Save.d.hat)
	var share := UI.btn(Lang.t("about.share"), 62, UI.YOLK, func(): pass)
	share.pressed.connect(func(): _share(share))
	share.custom_minimum_size = Vector2(500, 136)
	var repo := UI.btn("GitHub", 46, UI.PAPER, func(): _open(REPO))
	var say := UI.btn(Lang.t("about.say"), 46, UI.PAPER, func(): _open(REPO + "/issues"))
	var y := at.y + 312 if p else 402.0
	m.put(share, Vector2(c.x, y))
	for q in [[repo, -1], [say, 1]]:
		q[0].custom_minimum_size = Vector2(240, 104)
		m.put(q[0], Vector2(c.x + q[1] * 130, y + 136))
	# 应用商店要求游戏里也找得到隐私政策
	var law := UI.btn(
		Lang.t("about.privacy"),
		34,
		UI.PAPER,
		func(): _open(Data.SITE + "privacy.html#" + Lang.code().left(2))
	)
	law.custom_minimum_size = Vector2(240, 80)
	m.put(law, Vector2(c.x, y + 250))
	m.root.set_meta("main", share)


# 最底下两行：哪一版、用了谁的字体和引擎
func _sign() -> void:
	var view: Vector2 = m.view
	var p: bool = m.port()
	# 版本号和发布日期写在 project.godot。朋友报毛病时，靠它知道玩的是哪一版
	var made := "v%s  ·  %s"
	made %= ["version", "date"].map(
		func(k: String): return ProjectSettings.get_setting("application/config/" + k)
	)
	m.put(UI.label(made, 34, SUB), Vector2(view.x / 2, view.y - (164 if p else 88)))
	var s := Lang.t("about.credit")
	m.put(
		UI.label(s if p else s.replace("\n", "    "), 28, Color("c49a80")),
		Vector2(view.x / 2, view.y - (70 if p else 40))
	)


func _card(at: Vector2) -> void:
	var sz := Vector2(400, 440)
	pg._draw(
		at,
		sz,
		func(n: Control):
			n.draw_style_box(UI.box(Color.WHITE, 40, 8), Rect2(Vector2.ZERO, sz))
			var rows := CODE.split(" ")
			var u := floorf(300.0 / rows.size())  # 一格多大，凑整数才锐利
			var o := Vector2((sz.x - rows.size() * u) * 0.5, 44)
			for i in rows.size():
				var bits := rows[i].hex_to_int()
				for k in rows.size():
					if (bits >> (rows.size() - 1 - k)) & 1:
						n.draw_rect(Rect2(o + Vector2(k, i) * u, Vector2(u, u)), UI.INK)
			UI.text(n, Vector2(sz.x * 0.5, 396), Lang.t("about.scan"), 40, UI.INK, 0, 0, 360)
	)


# 手机上弹出系统的分享面板，发给谁自己挑；电脑上复制一段话，贴到哪都行
func _share(b: Button) -> void:
	await pass_on(Lang.t("about.text"), Data.SITE, b, "about")


# 联机发房间链接也走这里。from 是在哪一页按的，换了页就不等了
func pass_on(s: String, url: String, b: Button, from: String) -> void:
	if OS.has_feature("web"):
		var a := "%s,%s" % [JSON.stringify(s), JSON.stringify(url)]
		if JavaScriptBridge.eval("burstShare(%s)" % a):
			while m.screen == from and not JavaScriptBridge.eval("window.burstShared||0"):
				await m.get_tree().create_timer(0.15).timeout
			if int(JavaScriptBridge.eval("window.burstShared||0")) != 3:
				return
	var ok: bool = await pg._copy(s + "\n" + url)
	if is_instance_valid(b):
		b.text = Lang.t("word.copied" if ok else "feast.nocopy")
		UI.snug(b, 0)


# 浏览器不让开新窗口，就把网址复制下来
func _open(url: String) -> void:
	if not OS.has_feature("web"):
		OS.shell_open(url)
	elif not JavaScriptBridge.eval("burstOpen(%s)" % JSON.stringify(url)):
		if await pg._copy(url):
			m.toast("", Lang.t("about.shut"))
