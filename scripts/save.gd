extends Node
# 存档：星星、行头、战绩、设置
const PATH := "user://save.cfg"
var disk := true               # 测试时关掉，不碰玩家的存档
var d := fresh()

static func fresh() -> Dictionary:
	return { stars = [0, 0, 0, 0, 0, 0, 0, 0], hot = [0, 0, 0, 0, 0, 0, 0, 0], music = true, sfx = true, mvol = .8, svol = .8, buzz = true, shake = true, swap = false, lite = false, tier = 0,
		who = 0, seen = {}, p1 = 0, p2 = 1, arena = 0, hat = "", h1 = "", h2 = "", hats = [], n = {}, cast = [], daily = {}, best = 0, run = {}, spicy = false }

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		for k in d:
			var v: Variant = c.get_value("s", k, d[k])
			if typeof(v) == typeof(d[k]): d[k] = v # 存档坏了一项就用默认的，不连累别的
	for k in ["stars", "hot"]: if d[k].size() != 8: d[k] = [0, 0, 0, 0, 0, 0, 0, 0]
	d.who = clampi(d.who, 0, 7); d.p1 = clampi(d.p1, 0, 7); d.p2 = clampi(d.p2, 0, 7); d.arena = clampi(d.arena, -1, 7); d.tier = clampi(d.tier, 0, 3)
	if d.seen.has("lite"): d.seen.erase("lite"); d.lite = false # 旧版一卡就自动开了流畅优先，现在用不着了，还给玩家完整的画面
	hats()

func put() -> void:
	if not disk: return
	var c := ConfigFile.new(); for k in d: c.set_value("s", k, d[k])
	c.save(PATH)

func wipe() -> void:
	var keep := {}; for k in ["music", "sfx", "mvol", "svol", "buzz", "shake", "swap", "lite"]: keep[k] = d[k]
	d = fresh(); d.merge(keep, true); put()

func reached() -> int: # 打到第几关
	for i in 8: if d.stars[i] == 0: return i
	return 8

func has_char(i: int) -> bool: # 打赢谁就能用谁
	if i == 0: return true
	for k in 8: if Data.LADDER[k].who == i: return d.stars[k] > 0
	return false

func add(k: String, v := 1) -> void: d.n[k] = int(d.n.get(k, 0)) + v
func top(k: String, v: int) -> void: d.n[k] = maxi(int(d.n.get(k, 0)), v)
func num(k: String) -> int:
	match k:
		"ladder": return 8 - d.stars.count(0)
		"hot": return 8 - d.hot.count(0)
		"cast": return d.cast.size()
	return int(d.n.get(k, 0))

func hats() -> Array: # 新够格的行头，发一次就记下
	var out := []
	for f in Data.FEATS:
		if not d.hats.has(f.hat) and num(f.key) >= f.need: d.hats.append(f.hat); out.append(f)
	return out

static func today() -> String: var t := Time.get_date_dict_from_system(); return "%04d-%02d-%02d" % [t.year, t.month, t.day]
