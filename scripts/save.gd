extends Node
# 存档：夜市走到哪、星星、铜板、花色、行头、战绩、设置
const PATH := "user://save.cfg"
var disk := true               # 测试时关掉，不碰玩家的存档
var d := fresh()

static func fresh() -> Dictionary:
	return { map = {}, hot = {}, at = "0-0", coin = 0, skins = {}, wear = [0, 0, 0, 0, 0, 0, 0, 0], music = true, sfx = true, mvol = .8, svol = .8, buzz = true, shake = true, swap = false, lite = false, tier = 0,
		who = 0, seen = {}, p1 = 0, p2 = 1, arena = 0, duo = 0, coop = 0, hat = "", h1 = "", h2 = "", hats = [], n = {}, cast = [], daily = {}, best = 0, run = {}, spicy = false }

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in d:
			var v: Variant = c.get_value("s", k, d[k])
			if typeof(v) == typeof(d[k]): d[k] = v # 存档坏了一项就用默认的，不连累别的
		_old(c)
	mend()

func _old(c: ConfigFile) -> void: # 旧版是八笼，现在是八个摊位：打过的那笼，整摊都算过
	var stars: Variant = c.get_value("s", "stars", [])
	if not stars is Array or not d.map.is_empty(): return
	for i in mini(stars.size(), 8): if int(stars[i]) > 0: for k in 4: d.map["%d-%d" % [i, k]] = 1
	var n := reached()
	if n > 0: d.seen["open"] = true; for i in n: d.seen["join%d" % i] = true
	if n > 0: d.coin += n * 40; d.at = "%d-0" % mini(n, 7)
	if n == 8: d.seen["end"] = true

func mend() -> void:
	d.who = clampi(d.who, 0, 7); d.p1 = clampi(d.p1, 0, 7); d.p2 = clampi(d.p2, 0, 7); d.arena = clampi(d.arena, -1, 7); d.tier = clampi(d.tier, 0, 3); d.duo = clampi(d.duo, 0, 2); d.coin = maxi(0, d.coin)
	if d.wear.size() != 8: d.wear = [0, 0, 0, 0, 0, 0, 0, 0]
	for i in 8: if not own_skin(i, int(d.wear[i])): d.wear[i] = 0
	var a: PackedStringArray = d.at.split("-")
	if a.size() != 2 or not a[0].is_valid_int() or not a[1].is_valid_int() or not open(clampi(int(a[0]), 0, 7), clampi(int(a[1]), 0, 3)): d.at = "0-0"
	if d.seen.has("lite"): d.seen.erase("lite"); d.lite = false # 旧版一卡就自动开了流畅优先，现在用不着了，还给玩家完整的画面
	hats()

func put() -> void:
	if not disk: return
	var c := ConfigFile.new(); for k in d: c.set_value("s", k, d[k])
	c.save(PATH)

func wipe() -> void:
	var keep := {}; for k in ["music", "sfx", "mvol", "svol", "buzz", "shake", "swap", "lite", "tier"]: keep[k] = d[k]
	d = fresh(); d.merge(keep, true); put()

# ---- 夜市 ---- 每关存一个三位的数：赢过、第一个小目标、第二个小目标
func book() -> Dictionary: return d.hot if d.spicy else d.map
func got(s: int, k: int) -> int: return int(book().get("%d-%d" % [s, k], 0))
static func count(v: int) -> int: return (v & 1) + (v >> 1 & 1) + (v >> 2 & 1)
func open(s: int, k: int) -> bool: # 前一关过了才开
	if k > 0: return got(s, k - 1) > 0
	return s == 0 or got(s - 1, 3) > 0
func reached() -> int: # 收服了几个摊位
	for i in 8: if int(d.map.get("%d-3" % i, 0)) == 0: return i
	return 8
func stars(hot := false) -> int:
	var n := 0; var b: Dictionary = d.hot if hot else d.map
	for k in b: n += count(b[k])
	return n
func at() -> Vector2i: var a: PackedStringArray = d.at.split("-"); return Vector2i(int(a[0]), int(a[1]))

func has_char(i: int) -> bool: # 打赢哪个掌柜，他就入伙
	if i == 0: return true
	for k in 8: if Data.STREET[k].who == i: return int(d.map.get("%d-3" % k, 0)) > 0
	return false

func own_skin(who: int, k: int) -> bool: return k == 0 or k in d.skins.get(who, []) or who == 0 and k == 4 and int(d.map.get("6-3", 0)) > 0
func look(who: int) -> Dictionary: return Data.look(who, int(d.wear[who]))

func add(k: String, v := 1) -> void: d.n[k] = int(d.n.get(k, 0)) + v
func top(k: String, v: int) -> void: d.n[k] = maxi(int(d.n.get(k, 0)), v)
func num(k: String) -> int:
	match k:
		"ladder": return reached()
		"stars": return stars()
		"coop": return d.coop
		"cast": return d.cast.size()
		"hot": return range(8).filter(func(i): return int(d.hot.get("%d-3" % i, 0)) > 0).size()
	return int(d.n.get(k, 0))

func hats() -> Array: # 新够格的行头，发一次就记下
	var out := []
	for f in Data.FEATS:
		if not d.hats.has(f.hat) and num(f.key) >= f.need: d.hats.append(f.hat); out.append(f)
	return out

static func today() -> String: var t := Time.get_date_dict_from_system(); return "%04d-%02d-%02d" % [t.year, t.month, t.day]
