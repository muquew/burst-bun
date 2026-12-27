class_name Feast
# 流水席：一桌接一桌，赢了挑一样配料，输了被对手吃掉一样，吃光就散席。
# 一次席面全由种子决定，所以“今日席”人人一样，中途退出也能接着吃。


static func open(who: int, sd: int, day := "") -> Dictionary:
	return {
		seed = sd,
		who = who,
		n = 0,
		picks = 0,
		adds = [],
		taken = {},
		day = day,
		pick = true,
		lost = 0,
	}


# 存下来的席面还能不能接着吃
static func sound(r: Dictionary) -> bool:
	if r.is_empty():
		return true
	var o := open(0, 0)
	var ids := Data.adds.map(func(a): return a.id)
	return (
		o.keys().all(func(k): return typeof(r.get(k)) == typeof(o[k]))
		and r.who >= 0
		and r.who < 8
		and r.n >= 0
		and r.n < 1000
		and r.adds.all(func(a): return a in ids)
		and r.taken.keys().all(func(a): return a in ids and r.taken[a] is int)
	)


# “撑爆”是随机数的种子，不翻译：不管用哪种语言，今天都是同一席
static func daily(day: String) -> Dictionary:
	var g := RandomNumberGenerator.new()
	g.seed = hash(day + "撑爆")
	return open(g.randi() % 8, g.randi(), day)


static func bag(list: Array) -> Dictionary:
	var o := {}
	for a in list:
		o[a] = int(o.get(a, 0)) + 1
	return o


static func _g(run: Dictionary, salt: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = hash([run.seed, salt])
	return g


# 第 n 桌坐着谁、在哪打、多厉害、带了什么
static func table(run: Dictionary) -> Dictionary:
	var n: int = run.n
	var g := _g(run, 1000 + n)
	var boss := n % 5 == 4
	var who := 7 if boss else (int(run.who) + 1 + g.randi() % 7) % 8
	var arena := 7 if boss else g.randi() % 8
	# 重打同一桌时手下留情
	var skill: float = minf(0.03 + n * 0.043, 0.92) - 0.07 * run.taken.size()
	var adds := {}
	var left := n / 3 if n < 9 else n / 2 - 1
	while left > 0:
		_give(g, adds, who)
		left -= 1
	for k in run.taken:
		adds[k] = int(adds.get(k, 0)) + int(run.taken[k])
	# 每五桌有一桌是一窝小的
	var mode := "wave" if n % 5 == 2 and n > 1 else "duel"
	var waves := []
	if mode == "wave":
		for k in 3:
			waves.append(Horde.wave(n / 2 + k, g))
	return {
		mode = mode,
		waves = waves,
		limit = (16.0 if boss else 0.0) + 3.5 * maxi(0, n - 7) + 3.0 * maxi(0, n - 15),
		rush = (0.04 if boss else 0.0) + 0.002 * maxi(0, n - 7),
		tough = minf(2.6, 0.92 + n * 0.02 + 0.03 * maxi(0, n - 9)) - 0.06 * run.taken.size(),
		who = who,
		arena = arena,
		skill = skill,
		adds = adds,
		boss = boss,
		hat = Data.feats[g.randi() % Data.feats.size()].hat if g.randf() < 0.6 else "",
	}


static func _give(g: RandomNumberGenerator, adds: Dictionary, who: int) -> void:
	for t in 30:
		var a: Dictionary = Data.adds[g.randi() % Data.adds.size()]
		if fits(a, adds, who):
			adds[a.id] = int(adds.get(a.id, 0)) + 1
			return


# 自己本来就会的，不再给
static func fits(a: Dictionary, adds: Dictionary, who: int) -> bool:
	var c: Dictionary = Data.chars[who]
	if a.id == "sesame" and c.get("thorns", false) or a.id == "malt" and c.get("vacuum", false):
		return false
	return int(adds.get(a.id, 0)) < a.max


static func offers(run: Dictionary) -> Array:
	var g := _g(run, 7 + int(run.picks))
	var mine := bag(run.adds)
	var out := []
	for t in 200:
		if out.size() == 3:
			break
		var a: Dictionary = Data.adds[g.randi() % Data.adds.size()]
		if not out.has(a) and fits(a, mine, run.who):
			out.append(a)
	return out


static func take(run: Dictionary, id: String) -> void:
	run.adds.append(id)
	run.picks += 1
	run.pick = false


static func won(run: Dictionary) -> void:
	run.n += 1
	run.taken = {}
	run.pick = true


# 输一桌：最后加的那样归他，他这桌就用上。返回被吃掉的，空字符串就是散席了
static func lost(run: Dictionary) -> String:
	run.lost += 1
	if run.adds.is_empty():
		return ""
	var a: String = run.adds.pop_back()
	run.taken[a] = int(run.taken.get(a, 0)) + 1
	return a
