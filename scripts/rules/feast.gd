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
		bet = false,
		more = 0,
	}


# 存下来的席面还能不能接着吃
static func sound(r: Dictionary) -> bool:
	if r.is_empty():
		return true
	r.merge({bet = false, more = 0})  # 以前的存档没有这两样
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


# 第 n 桌玩什么、坐着谁、在哪打、多厉害、带了什么。
# 五桌一轮：对打、玩点别的、一窝小的或者伺候客人、再玩点别的、掌柜
static func table(run: Dictionary) -> Dictionary:
	var n: int = run.n
	var g := _g(run, 1000 + n)
	var bet: bool = run.get("bet", false)
	var turn := n % 5
	var stall: Dictionary = Data.street[g.randi() % (5 if n < 9 else 8)]
	var boss: Dictionary = stall.nodes[3] if turn == 4 else {}
	var who := (int(run.who) + 1 + g.randi() % 7) % 8
	if turn == 4:
		who = boss.who if boss.who >= 0 else int(run.who)
	# 重打同一桌时手下留情
	var skill: float = minf(0.1 + n * 0.045, 1.0) - 0.07 * run.taken.size() + (0.16 if bet else 0.0)
	var adds := {}
	var left := (n / 3 if n < 9 else n / 2 - 1) + int(bet)
	var luck := _g(run, 3000 + n)  # 单独抽，免得一加注，玩法和场地也跟着变
	while left > 0:
		_give(luck, adds, who)
		left -= 1
	for k in run.taken:
		adds[k] = int(adds.get(k, 0)) + int(run.taken[k])
	var o := {
		mode = "duel",
		boss = turn == 4,
		dishes = n > 1,
		limit = 3.5 * maxi(0, n - 7) + 3.0 * maxi(0, n - 15) + (8.0 if bet else 0.0),
		rush = 0.002 * maxi(0, n - 7),
		tough =
		(
			minf(2.6, 0.95 + n * 0.022 + 0.03 * maxi(0, n - 9))
			- 0.06 * run.taken.size()
			+ (0.15 if bet else 0.0)
		),
	}
	match turn:
		0:
			if n > 0:
				o.rule = ["fat", "glass", "big", "rain", "hot"][g.randi() % 5]
		1, 3:
			o.mode = _games(run, n / 5)[turn / 2]
			o.goals = Rally.WIN if o.mode == "rally" else 3  # 和说明上写的几分对得上
		2:
			o.merge(_crowd(_g(run, 4000 + n), n, bet), true)
		4:
			for k in ["fury", "split", "lives", "golden"]:
				if boss.has(k):
					o[k] = boss[k]
			o.limit += boss.limit * 0.6
			o.rush += boss.rush
			if n > 5 and boss.has("helper"):
				o.helper = boss.helper.duplicate(true)
	return {
		o = o,
		mode = o.mode,
		who = who,
		shadow = turn == 4 and boss.who < 0,
		arena = stall.arena if turn == 4 else g.randi() % 8,
		skill = clampf(skill, 0.02, 1.0),
		adds = adds,
		boss = turn == 4,
		hat =
		(
			"chef"
			if turn == 4
			else Data.feats[g.randi() % Data.feats.size()].hat if g.randf() < 0.6 else ""
		),
	}


# 这一轮玩哪两样：五样洗一遍，两轮里挑四样，不重样
static func _games(run: Dictionary, lap: int) -> Array:
	var g := _g(run, 5000 + lap / 2)
	var l := ["scale", "bomb", "ring", "ball", "rally"]
	for i in range(4, 0, -1):
		var k := g.randi() % (i + 1)
		var was: String = l[i]
		l[i] = l[k]
		l[k] = was
	return l.slice(lap % 2 * 2, lap % 2 * 2 + 2)


# 一窝小的，或者一桌客人
static func _crowd(g: RandomNumberGenerator, n: int, bet: bool) -> Dictionary:
	if g.randf() < 0.5:
		var from := 3 + n * 2 / 5 + (4 if bet else 0)
		return {mode = "wave", waves = range(3).map(func(k): return Horde.wave(from + k, g))}
	n += 4 if bet else 0
	return {
		mode = "serve",
		serve =
		{
			need = mini(9 + n / 2, 20),
			live = 2 + mini(n / 5, 2),
			wait = maxf(13, 16.5 - n * 0.1),
			cat = maxf(9, 13.5 - n * 0.15),
			taste = ["rush", "big", "picky"].slice(0, 1 + mini(n / 4, 2)),
		},
		mix = [{xiao = 1 + n / 6}, {xiao = 2 + n / 6}] if n > 5 else [],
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
	run.pick = int(run.get("more", 0)) > 0
	run.more = maxi(0, int(run.get("more", 0)) - 1)


# 加注：这一桌他更厉害，赢了多挑一样
static func won(run: Dictionary) -> void:
	run.n += 1
	run.taken = {}
	run.pick = true
	run.more = int(run.get("bet", false))
	run.bet = false


# 输一桌：最后加的那样归他，他这桌就用上。返回被吃掉的，空字符串就是散席了
static func lost(run: Dictionary) -> String:
	run.lost += 1
	run.bet = false
	if run.adds.is_empty():
		return ""
	var a: String = run.adds.pop_back()
	run.taken[a] = int(run.taken.get(a, 0)) + 1
	return a
