extends Node
# 存档：夜市走到哪、星星、铜板、花色、行头、战绩、设置
const KEEP := [
	"music",
	"sfx",
	"mvol",
	"svol",
	"buzz",
	"shake",
	"swap",
	"stick",
	"spot",
	"two",
	"pic",
	"turn",
	"fps",
	"cap",
	"slow",
	"lang",
	"kept",
	"was",
]  # 这些跟着设备走，不搬

const CODE := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=."

var path := "user://save.cfg"
var disk := true  # 测试时关掉，不碰玩家的存档
var no := 0  # 第几次存。同一份存档有好几处，读的时候认最新的
var loose := false  # 这个浏览器哪儿都不让存，关掉就没了
var cloud := false  # 进度存在游戏平台的账号里，见 tools/crazy.js
var d := fresh()
var tricks := {}  # 后厨里开着的开关，见 secret.gd。关掉游戏就没了
var real := {}  # 开着开关时，真进度收在这，d 是一份草稿


static func fresh() -> Dictionary:
	return {
		map = {},
		hot = {},
		at = "0-0",
		coin = 0,
		skins = {},
		wear = [0, 0, 0, 0, 0, 0, 0, 0],
		music = true,
		sfx = true,
		mvol = 0.8,
		svol = 0.8,
		buzz = true,
		shake = true,
		swap = false,
		stick = Controls.FOLLOW,
		spot = Controls.SPOT.duplicate(),
		two = false,  # 同屏两个人，每人两根手指
		pic = 1,
		turn = "",  # 画面朝哪边：空着跟手机走，land 横着，port 竖着
		who = 0,
		seen = {},
		p1 = 0,
		p2 = 1,
		arena = 0,
		duo = 0,
		coop = 0,
		hat = "",
		h1 = "",
		h2 = "",
		hats = [],
		n = {},
		cast = [],
		daily = {},
		best = 0,
		run = {},
		spicy = false,
		feats = [],
		paid = [],
		by = {},
		boom = 0,
		versus = 0,
		fps = false,
		cap = 0,
		slow = false,  # 提醒过一回“觉得卡就调低画质”
		lang = "",
		kept = 0,  # 上回备份或者提醒备份时有几颗星
		was = "",  # 清空、换存档之前的那份，反悔时换回来
	}


func _ready() -> void:
	cloud = OS.has_feature("web") and JavaScriptBridge.eval("!!window.burstBag")
	load_all()
	if OS.has_feature("web") and not cloud:
		loose = not OS.is_userfs_persistent() and not JavaScriptBridge.eval("burstRoom()")


# 存档有四处：正本、写到一半的新本、上一本，网页里浏览器另存的一份。挑最新的那份完整的
func load_all() -> void:
	d = fresh()
	no = 0
	var best := {}
	var from := [_file(path), _file(path + ".new"), _file(path + ".old"), _web()]
	# 换了个账号登录，这台设备上留着的就是别人的进度，不能认
	for o in from.slice(3) if cloud else from:
		if not o.is_empty() and (best.is_empty() or o.no > best.no):
			best = o
	if not best.is_empty():
		no = maxi(0, best.no)
		for k in d:
			# 存档坏了一项就用默认的，不连累别的
			if best.has(k) and typeof(best[k]) == typeof(d[k]):
				d[k] = best[k]
		_old(best)
	if cloud:  # 设置还是跟着这台设备
		for k in KEEP:
			if not k in ["kept", "was"] and typeof(from[0].get(k)) == typeof(d[k]):
				d[k] = from[0][k]
	mend()


# 读一个文件。写全了的末尾有 end；没写全的记成 -1，别处都没有时，能捡回几项算几项
func _file(at_path: String) -> Dictionary:
	if not FileAccess.file_exists(at_path):
		return {}
	var c := ConfigFile.new()
	var ok := c.load(at_path) == OK
	var o := {}
	if c.has_section("s"):
		for k in c.get_section_keys("s"):
			o[k] = c.get_value("s", k)
	if o.is_empty():
		return {}
	# 旧版存的没有编号，也没有 end
	if o.has("no") and not (o.no is int and o.get("end") == true):
		ok = false
	o.no = int(o.get("no", 0)) if ok else -1
	return o


# 网页版：引擎的文件要过一会儿才真正落盘，关得快就丢了，所以在浏览器里当场另存一份
func _web() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var a := str(JavaScriptBridge.eval("burstLoad()")).split("|")
	var o := _open(a[1]) if a.size() == 2 and a[0].is_valid_int() else {}
	if not o.is_empty():
		o.no = int(a[0])
	return o


func _old(o: Dictionary) -> void:
	# 画质以前叫“流畅优先”，只有开和关。再早的版本一卡就自己打开它，还记了一笔，那种不算
	if not o.has("pic"):
		var low: bool = str(o.get("lite", false)) == "true"
		d.pic = 0 if low and not d.seen.has("lite") else 1
	# 旧版是八笼，现在是八个摊位：打过的那笼，整摊都算过
	var stars: Variant = o.get("stars", [])
	if not stars is Array or not d.map.is_empty():
		return
	for i in mini(stars.size(), 8):
		if int(stars[i]) > 0:
			for k in 4:
				d.map["%d-%d" % [i, k]] = 1
	var n := reached()
	if n > 0:
		d.seen["open"] = true
		for i in n:
			d.seen["join%d" % i] = true
	if n > 0:
		d.coin += n * 40
		d.at = "%d-0" % mini(n, 7)
	if n == 8:
		d.seen["end"] = true


# 里层也挨个查一遍，不对的扔掉。存档坏过、或者贴进来一份别人改过的，都不至于卡住哪一页
func _sane() -> void:
	for b in ["map", "hot"]:
		var o := {}
		for i in 8:
			for k in Data.EXTRA + 1:
				var q := "%d-%d" % [i, k]
				if d[b].get(q) is int and d[b][q] > 0:
					o[q] = d[b][q] & 7
		d[b] = o
	var sk := {}
	var by := {}
	var n := {}
	for i in 8:
		if d.skins.get(i) is Array:
			sk[i] = range(1, Data.skins[i].size()).filter(func(k): return k in d.skins[i])
		var a: Variant = d.by.get(i)
		if a is Array and a.size() == 3 and a.all(func(x): return x is int):
			by[i] = a
	for k in d.n:
		if k is String and (d.n[k] is int or d.n[k] is float):
			n[k] = int(d.n[k])
	if d.n.get("last_day") is String:  # 只有它是日期：今日席哪天来过
		n["last_day"] = d.n["last_day"]
	d.skins = sk
	d.by = by
	d.n = n
	d.cast = range(8).filter(func(i): return i in d.cast)
	d.hats = Data.feats.map(func(f): return f.hat).filter(func(h): return h in d.hats)
	var ids := Feats.list.map(func(f): return f.id)
	for k in ["feats", "paid"]:
		var l := []
		for id in d[k]:
			if id in ids and not id in l:
				l.append(id)
		d[k] = l
	for k in ["hat", "h1", "h2"]:
		if not d[k] in d.hats:
			d[k] = ""
	if not Feast.sound(d.run):
		d.run = {}
	if (
		not d.daily.is_empty()
		and not (
			d.daily.get("day") is String
			and d.daily.get("best") is int
			and d.daily.get("run") is Dictionary
			and Feast.sound(d.daily.run)
			and d.daily.get("trace", "") is String
			and d.daily.get("who", 0) is int
		)
	):
		d.daily = {}
	if not d.wear.all(func(x): return x is int or x is float):
		d.wear = []


func mend() -> void:
	_sane()
	d.versus = clampi(d.versus, 0, 4)
	d.who = clampi(d.who, 0, 7)
	d.p1 = clampi(d.p1, 0, 7)
	d.p2 = clampi(d.p2, 0, 7)
	d.arena = clampi(d.arena, -1, 7)
	d.pic = clampi(d.pic, 0, 2)
	d.stick = clampi(d.stick, 0, 2)
	d.turn = d.turn if d.turn in ["land", "port"] else ""
	if d.spot.size() != 4 or not d.spot.all(func(x): return x is float and x > 0 and x < 1):
		d.spot = Controls.SPOT.duplicate()
	d.cap = int(d.cap) if int(d.cap) in [0, 30, 60, 90, 120, 144] else 0
	d.duo = clampi(d.duo, 0, 6)
	d.coin = maxi(0, d.coin)
	d.kept = maxi(0, d.kept)
	# 空着就是跟系统走
	if not d.lang in Lang.codes:
		d.lang = ""
	if d.wear.size() != 8:
		d.wear = [0, 0, 0, 0, 0, 0, 0, 0]
	for i in 8:
		if not own_skin(i, int(d.wear[i])):
			d.wear[i] = 0
	var a: PackedStringArray = d.at.split("-")
	if (
		a.size() != 2
		or not a[0].is_valid_int()
		or not a[1].is_valid_int()
		or not open(clampi(int(a[0]), 0, 7), clampi(int(a[1]), 0, Data.EXTRA))
	):
		d.at = "0-0"
	d.seen.erase("lite")
	# 老存档没单独记过这两样，照已有的补上
	if not d.n.has("won") and num("wins") > 0:
		d.n["won"] = num("wins")
	if not d.n.has("earned") and d.coin > 0:
		d.n["earned"] = d.coin
	feats()
	d.boom = clampi(d.boom, 0, Feats.booms(d.feats.size()) - 1)


func put() -> void:
	if not disk:
		return
	var o := truth()
	# 同一个浏览器里又开了一个页面，这一页就不再写了，免得拿旧的盖掉新的
	if OS.has_feature("web") and not JavaScriptBridge.eval('burstStore(%d,"%s")' % [no, _seal(o)]):
		return
	no += 1
	var c := ConfigFile.new()
	c.set_value("s", "no", no)
	for k in o:
		c.set_value("s", k, o[k])
	c.set_value("s", "end", true)
	# 先写新本再换上去。写到一半断了电，原来那本还在
	if c.save(path + ".new") != OK:
		return
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".old")
	DirAccess.rename_absolute(path + ".new", path)


# 真正的进度。开着后厨时设置照样跟着改，别的不动
func truth() -> Dictionary:
	if real.is_empty():
		return d
	for k in KEEP:
		if not k in ["kept", "was"]:
			real[k] = d[k]
	return real


# 后厨的开关。开了哪个都只在草稿上玩，全关掉就把真进度换回来
func trick(id: String, on: bool) -> void:
	if tricks.has(id) == on:
		return
	if on and tricks.is_empty():
		real = d
		d = d.duplicate(true)
	if on:
		tricks[id] = true
	else:
		tricks.erase(id)
	if id == "rich":
		d.coin = 99999 if on else real.coin
	if tricks.is_empty():
		d = truth()
		real = {}


func wipe() -> void:
	_swap(fresh())


# 换成另一份进度。原来的留着，还能换回来；设置跟着设备走，不动
func _swap(o: Dictionary) -> void:
	for id in tricks.keys():
		trick(id, false)
	var old := pack() if any() else str(d.was)
	var n := fresh()
	for k in n:
		if k in KEEP:
			n[k] = d[k]
		elif o.has(k) and typeof(o[k]) == typeof(n[k]):
			n[k] = o[k]
	d = n
	mend()
	d.was = "" if old == pack() else old
	d.kept = stars() + stars(true)
	put()


# 有没有值得留的进度
func any() -> bool:
	return stars() + stars(true) + d.coin + d.feats.size() > 0


# 离上回备份又攒了一截，该提醒一声了。提醒过就算，不追着念
func nag() -> bool:
	var n := stars() + stars(true)
	if n - d.kept < 24:
		return false
	d.kept = n
	put()
	return true


func kept() -> void:
	d.kept = stars() + stars(true)
	put()


# ---- 夜市 ---- 每关存一个三位的数：赢过、第一个小目标、第二个小目标
func book() -> Dictionary:
	return d.hot if d.spicy else d.map


func got(s: int, k: int) -> int:
	return int(book().get("%d-%d" % [s, k], 0))


static func count(v: int) -> int:
	return (v & 1) + (v >> 1 & 1) + (v >> 2 & 1)


# 前一关过了才开
func open(s: int, k: int) -> bool:
	if tricks.has("open"):
		return true
	if k > 0:
		return got(s, k - 1) > 0
	return s == 0 or got(s - 1, 3) > 0


# 收服了几个摊位
func reached() -> int:
	for i in 8:
		if int(d.map.get("%d-3" % i, 0)) == 0:
			return i
	return 8


func stars(hot := false) -> int:
	var n := 0
	var b: Dictionary = d.hot if hot else d.map
	for k in b:
		n += count(b[k])
	return n


func at() -> Vector2i:
	var a: PackedStringArray = d.at.split("-")
	return Vector2i(int(a[0]), int(a[1]))


# 打赢哪个掌柜，他就入伙
func has_char(i: int) -> bool:
	if i == 0 or tricks.has("open"):
		return true
	for k in 8:
		if Data.street[k].who == i:
			return int(d.map.get("%d-3" % k, 0)) > 0
	return false


func own_skin(who: int, k: int) -> bool:
	return (
		k == 0 or k in d.skins.get(who, []) or who == 0 and k == 4 and int(d.map.get("6-3", 0)) > 0
	)


func look(who: int) -> Dictionary:
	return Data.look(who, int(d.wear[who]))


func earn(v: int) -> void:
	d.coin += v
	add("earned", v)


# 每个角色各记三个数：打了几局、赢了几局、放了几次绝活
func used(who: int, k: int) -> void:
	var a: Array = d.by.get(who, [0, 0, 0])
	a[k] += 1
	d.by[who] = a


func least(k: String, v: int) -> void:
	d.n[k] = v if not d.n.has(k) else mini(int(d.n[k]), v)


func add(k: String, v := 1) -> void:
	d.n[k] = int(d.n.get(k, 0)) + v


func top(k: String, v: int) -> void:
	d.n[k] = maxi(int(d.n.get(k, 0)), v)


func num(k: String) -> int:
	var n := 0
	match k:
		"ladder":
			n = reached()
		"stars":
			n = stars()
		"coop":
			n = d.coop
		"cast":
			n = d.cast.size()
		"hotstars":
			n = stars(true)
		"full":
			var full := func(i):
				return range(Data.EXTRA + 1).all(
					func(k): return count(int(d.map.get("%d-%d" % [i, k], 0))) == 3
				)
			n = range(8).filter(full).size()
		"ults":
			n = d.by.values().filter(func(a): return a[2] > 0).size()
		"main":
			n = d.by.values().reduce(func(m, a): return maxi(m, a[1]), 0)
		"skins":
			n = range(8).reduce(func(m, i): return m + d.skins.get(i, []).size(), 0)
		"hats":
			n = d.hats.size()
		"hot":
			n = range(8).filter(func(i): return int(d.hot.get("%d-3" % i, 0)) > 0).size()
		_:
			n = int(d.n.get(k, 0))
	return n


# 新达成的成就，记下再报出来。带行头的，行头一起到手
func feats() -> Array:
	for f in Data.feats:
		if not d.hats.has(f.hat) and num(f.key) >= f.need:
			d.hats.append(f.hat)
	var out := []
	for f in Feats.list:
		if not d.feats.has(f.id) and num(f.key) >= f.need:
			d.feats.append(f.id)
			out.append(f)
	return out


# 还没领铜板的
func due() -> Array:
	return Feats.list.filter(func(f): return d.feats.has(f.id) and not d.paid.has(f.id))


func claim(f: Dictionary) -> void:
	d.paid.append(f.id)
	earn(f.pay)


# ---- 存档搬家：整份进度压成一串字，换个设备贴回来 ----
func pack() -> String:
	var o := {}
	var t := truth()
	for k in t:
		if not k in KEEP:
			o[k] = t[k]
	return _seal(o)


func _seal(o: Dictionary) -> String:
	var raw := var_to_bytes(o)
	var z := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	return "BUN1.%d.%s.%s" % [raw.size(), Marshalls.raw_to_base64(z), str(hash(z) & 0xffffff)]


# 对不上号就给个空的。聊天软件会给长串折行，前后还可能带上别的话，先把码挑出来
func _open(s: String) -> Dictionary:
	var t := ""
	for ch in s:
		if ch in CODE:
			t += ch
	var a := t.substr(maxi(0, t.find("BUN1."))).split(".")
	if (
		a.size() < 4
		or a[0] != "BUN1"
		or not a[1].is_valid_int()
		or int(a[1]) < 8
		or int(a[1]) > 400000
	):
		return {}
	var z := Marshalls.base64_to_raw(a[2])
	# 后面可能紧跟着聊天时间之类的数字，开头对上就行
	if z.is_empty() or not a[3].begins_with(str(hash(z) & 0xffffff)):
		return {}
	var o: Variant = bytes_to_var(z.decompress(int(a[1]), FileAccess.COMPRESSION_DEFLATE))
	return o if o is Dictionary and o.get("map") is Dictionary and o.get("n") is Dictionary else {}


# 换之前先看看那份里有什么
func peek(s: String) -> Dictionary:
	var o := _open(s)
	if o.is_empty():
		return {}
	var n := 0
	for b in ["map", "hot"]:
		for k in o.get(b, {}):
			n += count(int(o[b][k]))
	return {stars = n, feats = o.get("feats", []).size(), coin = int(o.get("coin", 0))}


func unpack(s: String) -> bool:
	var o := _open(s)
	if o.is_empty():
		return false
	_swap(o)
	return true


static func today() -> String:
	var t := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [t.year, t.month, t.day]
