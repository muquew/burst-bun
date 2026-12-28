class_name Lang
# 多语言。给玩家看的字都在 lang/text.txt 里，一行一条；代码里只写键，用 Lang.t("键") 取。
# 表头写了几种语言，设置里就有几个可选，不用改代码。
# 这里不能提到 Data、UI 这些类：它们一开张就要来取字，互相等着会取不到。
const FILE := "res://lang/text.txt"
static var codes: PackedStringArray = []  # zh、en……跟表头一样
static var rows := {}  # 键 -> 各种语言的字
static var now := 0  # 正在用第几种


static func _static_init() -> void:
	for l in FileAccess.get_file_as_string(FILE).split("\n"):
		if l == "" or l[0] == "#":
			continue
		var a := l.trim_suffix("\r").replace("\\n", "\n").split("|")
		if codes.is_empty():
			codes = a.slice(1)
		else:
			var r := a.slice(1)
			while r.size() < codes.size():
				r.append("")
			# 还没翻的先用英文顶着
			for i in r.size():
				if r[i] == "":
					r[i] = r[codes.find("en")]
			rows[a[0]] = r


static func code() -> String:
	return codes[now]


# 中文一个字顶英文两三个字母，折行和打字的快慢都不一样
static func cjk() -> bool:
	return code() in ["zh", "ja"]


# 没挑过就跟着系统走；系统是别的语言，给英文。只有 UI.speak() 该叫它
static func use(want := "") -> void:
	var own := OS.get_locale_language()
	if OS.has_feature("web"):  # 有的游戏平台规定一打开是哪种
		var said := str(JavaScriptBridge.eval("window.burstTongue||''"))
		own = said if said != "" else own
	var i := codes.find(want if want != "" else own)
	now = i if i >= 0 else maxi(0, codes.find("en"))


static func has(key: String) -> bool:
	return rows.has(key)


# args 是一个数、一段字，或者一串
static func t(key: String, args: Variant = null) -> String:
	if not rows.has(key):
		push_error("lang/text.txt 里没有：" + key)
		return key
	var s: String = rows[key][now]
	if args == null:
		return s
	var l: Array = args if args is Array else [args]
	while "{s}" in s:  # 前面紧挨着的那个数是 1，就不加 s
		var at := s.find("{s}")
		var n := s.left(at).replace("%%", "").count("%")
		s = s.left(at) + ("" if int(str(l[n - 1])) == 1 else "s") + s.substr(at + 3)
	return s % l


# 某一类字里都用到了哪些字，亮相时先描好
static func glyphs(head: String) -> String:
	var o := ""
	for k in rows:
		if k.begins_with(head):
			for c in rows[k][now]:
				if not c in o:
					o += c
	return o
