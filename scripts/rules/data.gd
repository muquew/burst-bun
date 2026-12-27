class_name Data

# 角色、场地、关卡、配料、行头的数值。名字和说明都在 lang/text.txt，由 speak() 填进来。
# 调数值只改这里和 sim.gd 开头的常量。

const SITE := "https://muquew.github.io/burst-bun/"

# ult 是绝活（规则在 ult.gd）；style 是电脑用它时的脾气：near 站多近，big 爱不爱憋大炮，eat 贪不贪吃，bank 爱打墙
static var chars: Array = [
	{
		id = "tuanzi",
		skin = Color("fff6ea"),
		fillc = Color("a3242f"),
		limit = 178.0,
		speed = 1.0,
		shot = "normal",
		cheek = Color("ff9d94"),
		window = 1.45,
		style = {},
	},  # 白团子
	{
		id = "tangyuan",
		skin = Color("ff9fbb"),
		fillc = Color("2b2430"),
		limit = 184.0,
		speed = 1.22,
		shot = "normal",
		cheek = Color("f2557f"),
		style = {near = -110.0, big = -0.12},
	},  # 汤圆
	{
		id = "baozi",
		skin = Color("f6dfb8"),
		fillc = Color("d8691c"),
		limit = 176.0,
		speed = 0.85,
		shot = "heavy",
		cheek = Color("f0a070"),
		style = {near = 30.0, big = 0.25},
	},  # 肉包
	{
		id = "takoyaki",
		skin = Color("d98a3d"),
		fillc = Color("8d2b52"),
		limit = 179.0,
		speed = 1.0,
		shot = "triple",
		cheek = Color("b9482a"),
		style = {near = -160.0},
	},  # 章鱼烧
	{
		id = "qingtuan",
		skin = Color("6f9f45"),
		fillc = Color("ffab1f"),
		limit = 186.0,
		speed = 1.07,
		shot = "bounce",
		cheek = Color("4f7f35"),
		style = {near = 70.0, bank = true},
	},  # 青团
	{
		id = "maqiu",
		skin = Color("dd9a45"),
		fillc = Color("5d2119"),
		limit = 166.0,
		speed = 0.98,
		shot = "normal",
		cheek = Color("b8612a"),
		thorns = true,
		style = {near = -190.0, big = -0.05},
	},  # 麻球
	{
		id = "liulian",
		skin = Color("e9c45a"),
		fillc = Color("ffe25c"),
		limit = 176.0,
		speed = 0.98,
		shot = "normal",
		cheek = Color("d18a2c"),
		vacuum = true,
		style = {near = 20.0, eat = 30.0, big = 0.15},
	},  # 榴莲酥
	{
		id = "shoutao",
		skin = Color("ffc2b8"),
		fillc = Color("f3d38a"),
		limit = 168.0,
		speed = 0.88,
		shot = "normal",
		cheek = Color("ff6f7d"),
		stomp = true,
		style = {near = 60.0, big = 0.1},
	},  # 大寿桃
]
# 花色：第一样是本来的样子，后面三样拿铜板买。影子那样买不到，和影子和好了才有
static var skins: Array = [
	[
		[],
		["5a4a6a", "e8d9ff", "9a7ab8", 60],
		["ffe08a", "d87a1c", "ffae4a", 120],
		["bfe4f2", "2f6fa8", "7ab8e0", 200],
		["5e4a72", "c8a0ff", "8a6aa8", -1],
	],
	[
		[],
		["b9d98a", "3c5a1e", "7fae4a", 60],
		["b48ae0", "4a1f7a", "8a5ac8", 120],
		["f0d2a0", "8a5a24", "d8985a", 200],
	],
	[
		[],
		["ffe27a", "ffa800", "ffb84a", 60],
		["f7c4b4", "a81f2a", "e87a6a", 120],
		["dcebc4", "3f8a3a", "9ac87a", 200],
	],
	[
		[],
		["ff9a7a", "d8321f", "ff6a4a", 60],
		["b8c85a", "4f7a1c", "8a9a3a", 120],
		["6a5a78", "1c1a2c", "9a7ab8", 200],
	],
	[
		[],
		["d84a5a", "5a0f1c", "a82a3a", 60],
		["6a7ad8", "2a1f6a", "4a5ab8", 120],
		["eef2e4", "8fbf6a", "c8d8b0", 200],
	],
	[
		[],
		["ff9a2e", "b8430f", "e87a1c", 60],
		["9ab85a", "3a4f1a", "7a983a", 120],
		["5a4a48", "f0b84a", "8a7060", 200],
	],
	[
		[],
		["ffcf3a", "ff8a1c", "f0a020", 60],
		["c99a6a", "fff4e0", "a87a4a", 120],
		["ff6aa4", "fff0f6", "e84a84", 200],
	],
	[
		[],
		["c8e08a", "ffe9a0", "a8c86a", 60],
		["ff9a6a", "ffd23c", "ff7a4a", 120],
		["9a8ae0", "ffc2f0", "7a6ac8", 200],
	],
]
# kind 给地面着色器用
static var arenas: Array = [
	{id = "steamer", kind = 0},
	{id = "board", kind = 1},
	{id = "susan", kind = 2},
	{id = "ice", kind = 3},
	{id = "sushi", kind = 4},
	{id = "jelly", kind = 5},
	{id = "stove", kind = 6},
	{id = "feast", kind = 7},
]
# ---- 夜市：八个摊位，一摊四关 ----
# 每关：t 玩法（duel 对打 / wave 群殴 / serve 上菜 / ball 抢丸子 / boss 掌柜），who 对手，
# skill 电脑水平，goals 另外两颗星，其余原样交给 sim.gd 的 _rules()
# who = -1 是照着你捏的影子。掌柜的 fury 是发飙用哪一招，见 fury.gd
static var street: Array = [
	{
		arena = 0,
		who = 1,
		cloth = Color("d8371f"),
		nodes =
		[
			{t = "duel", who = 0, skill = 0.02, goals = ["ult", "catch:1"]},
			{
				t = "wave",
				waves = [{xiao = 4}, {xiao = 7}, {xiao = 10}],
				goals = ["combo:3", "fast:36"],
			},
			{
				t = "serve",
				serve = {need = 7, live = 2, wait = 16.0, hi = 17.0},
				goals = ["nomiss", "fast:25"],
			},
			{
				t = "boss",
				fury = "guard",
				who = 1,
				skill = 0.05,
				split = 3,
				limit = 0.0,
				rush = 0.02,
				goals = ["nosave", "fast:45"],
			},
		],
	},
	{
		arena = 1,
		who = 2,
		cloth = Color("2f7a5f"),
		nodes =
		[
			{t = "duel", who = 1, skill = 0.1, rule = "fat", goals = ["fast:20", "catch:1"]},
			{t = "ball", who = 0, skill = 0.06, goals = ["clean", "ult"]},
			{
				t = "wave",
				waves =
				[{xiao = 6, pao = 1}, {xiao = 8, pao = 2, dou = 1}, {xiao = 10, pao = 3, dou = 2}],
				goals = ["combo:5", "fast:42"],
			},
			{
				t = "boss",
				fury = "tilt",
				who = 2,
				skill = 0.1,
				limit = 16.0,
				rush = 0.03,
				helper = {kinds = ["xiao"], n = 1, every = 8.0},
				goals = ["ult", "slim:165"],
			},
		],
	},
	{
		arena = 2,
		who = 3,
		cloth = Color("e0852a"),
		nodes =
		[
			{t = "serve", serve = {need = 9, live = 3, wait = 15.0}, goals = ["nomiss", "fast:35"]},
			{
				t = "duel",
				who = 2,
				skill = 0.17,
				rule = "glass",
				dishes = true,
				goals = ["nosave", "fast:36"],
			},
			{
				t = "wave",
				pace = 1.05,
				waves =
				[{xiao = 7, dou = 2}, {xiao = 8, dou = 2, pao = 2}, {xiao = 10, dou = 3, pao = 3}],
				goals = ["combo:6", "fast:44"],
			},
			{
				t = "boss",
				fury = "legs",
				who = 3,
				skill = 0.16,
				limit = 26.0,
				rush = 0.045,
				dishes = true,
				helper = {kinds = ["pao"], n = 1, every = 8.0},
				goals = ["catch:2", "nosave"],
			},
		],
	},
	{
		arena = 5,
		who = 4,
		cloth = Color("8a5ac8"),
		nodes =
		[
			{
				t = "duel",
				who = 3,
				skill = 0.2,
				rule = "big",
				dishes = true,
				goals = ["ult", "fast:42"],
			},
			{t = "ball", who = 1, skill = 0.22, dishes = true, goals = ["clean", "fast:70"]},
			{
				t = "wave",
				pace = 1.07,
				waves =
				[
					{xiao = 7, gai = 2},
					{xiao = 8, gai = 2, dou = 2},
					{xiao = 10, gai = 3, dou = 2, pao = 2},
				],
				goals = ["combo:7", "fast:54"],
			},
			{
				t = "boss",
				fury = "goo",
				who = 4,
				skill = 0.22,
				limit = 22.0,
				rush = 0.045,
				dishes = true,
				helper = {kinds = ["gai"], n = 1, every = 11.0},
				goals = ["catch:2", "slim:170"],
			},
		],
	},
	{
		arena = 3,
		who = 5,
		cloth = Color("2f8fc0"),
		nodes =
		[
			{
				t = "wave",
				pace = 1.1,
				waves =
				[
					{xiao = 8, pao = 2, dou = 1},
					{xiao = 8, pao = 4, dou = 2},
					{xiao = 11, pao = 4, dou = 3, gai = 2},
				],
				goals = ["combo:8", "slim:145"],
			},
			{
				t = "serve",
				serve = {need = 10, live = 3, wait = 17.0},
				mix = [{xiao = 2}, {xiao = 2}, {xiao = 3}],
				goals = ["nomiss", "fast:42"],
			},
			{
				t = "duel",
				who = 4,
				skill = 0.28,
				rule = "hot",
				dishes = true,
				goals = ["ult", "nosave"],
			},
			{
				t = "boss",
				fury = "dash",
				who = 5,
				skill = 0.33,
				limit = 34.0,
				rush = 0.05,
				dishes = true,
				helper = {kinds = ["dou"], n = 1, every = 8.0},
				goals = ["nosave", "fast:48"],
			},
		],
	},
	{
		arena = 4,
		who = 6,
		cloth = Color("c8a020"),
		nodes =
		[
			{
				t = "serve",
				serve = {need = 12, live = 4, wait = 18.5, every = 1.3},
				mix = [{xiao = 2}, {dou = 1, xiao = 1}, {xiao = 3}],
				goals = ["nomiss", "nosave"],
			},
			{t = "ball", who = 5, skill = 0.36, dishes = true, goals = ["clean", "ult"]},
			{
				t = "wave",
				pace = 1.1,
				waves =
				[
					{xiao = 8, gao = 1},
					{xiao = 8, dou = 3, gao = 1},
					{xiao = 10, pao = 4, dou = 1, gao = 2},
				],
				goals = ["combo:8", "nosave"],
			},
			{
				t = "boss",
				fury = "shed",
				who = 6,
				skill = 0.28,
				limit = 20.0,
				rush = 0.05,
				dishes = true,
				helper = {kinds = ["xiao", "pao"], n = 2, every = 10.0},
				goals = ["catch:2", "fast:36"],
			},
		],
	},
	{
		arena = 6,
		who = -1,
		cloth = Color("3a3040"),
		nodes =
		[
			{
				t = "duel",
				who = 6,
				skill = 0.36,
				rule = "rain",
				dishes = true,
				goals = ["nosave", "fast:32"],
			},
			{
				t = "wave",
				pace = 1.14,
				waves =
				[
					{xiao = 8, pao = 5, dou = 1},
					{xiao = 9, pao = 5, gai = 2, dou = 2},
					{xiao = 10, pao = 6, dou = 3, gao = 1},
				],
				goals = ["combo:10", "slim:150"],
			},
			{t = "ball", who = 3, skill = 0.45, dishes = true, goals = ["clean", "fast:80"]},
			{
				t = "boss",
				fury = "twins",
				who = -1,
				skill = 0.32,
				limit = 0.0,
				lives = 2,
				rush = 0.045,
				dishes = true,
				goals = ["ult", "slim:175"],
			},
		],
	},
	{
		arena = 7,
		who = 7,
		cloth = Color("c4202a"),
		nodes =
		[
			{
				t = "wave",
				pace = 1.12,
				waves =
				[
					{xiao = 9, dou = 2},
					{xiao = 9, gai = 3, pao = 3},
					{xiao = 10, dou = 3, gao = 2},
					{xiao = 12, pao = 5, gai = 2, dou = 3},
				],
				goals = ["combo:12", "nosave"],
			},
			{
				t = "serve",
				serve = {need = 15, live = 4, wait = 18.0, every = 1.1},
				mix = [{xiao = 3}, {xiao = 2, dou = 1}, {xiao = 4, pao = 1}],
				goals = ["nomiss", "fast:42"],
			},
			{
				t = "duel",
				who = 2,
				skill = 0.3,
				rule = "big",
				dishes = true,
				goals = ["catch:2", "fast:45"],
			},
			{
				t = "boss",
				fury = "noodle",
				who = 7,
				skill = 0.34,
				limit = 8.0,
				lives = 2,
				rush = 0.045,
				dishes = true,
				helper = {kinds = ["xiao"], n = 2, every = 16.0},
				goals = ["nosave", "fast:42"],
			},
		],
	},
]
# 配料：流水席里赢一桌挑一样。max 是最多叠几层。数值怎么生效在 sim.gd 的 dress()
static var adds: Array = [
	{id = "yeast", max = 3},
	{id = "chili", max = 2},
	{id = "fire", max = 2},
	{id = "vinegar", max = 2},
	{id = "leaven", max = 2},
	{id = "sugar", max = 2},
	{id = "mint", max = 2},
	{id = "haw", max = 2},
	{id = "lard", max = 1},
	{id = "tapioca", max = 1},
	{id = "scallion", max = 1},
	{id = "sesame", max = 1},
	{id = "malt", max = 1},
	{id = "osmanthus", max = 1},
	{id = "pepper", max = 1},
	{id = "shell", max = 1},
]
# 行头：达成条件就归你。key 是存档里的计数
static var feats: Array = [
	{hat = "chef", key = "learn", need = 1},
	{hat = "flower", key = "ladder", need = 1},
	{hat = "shades", key = "catch", need = 15},
	{hat = "band", key = "hits", need = 200},
	{hat = "scarf", key = "saves", need = 20},
	{hat = "duck", key = "eat", need = 150},
	{hat = "balloon", key = "fast", need = 1},
	{hat = "lid", key = "run", need = 5},
	{hat = "ingot", key = "run", need = 12},
	{hat = "lantern", key = "days", need = 3},
	{hat = "cracker", key = "duo", need = 5},
	{hat = "scallion", key = "cast", need = 8},
	{hat = "tanghulu", key = "stars", need = 24},
	{hat = "mill", key = "stars", need = 48},
	{hat = "horns", key = "stars", need = 72},
	{hat = "halo", key = "stars", need = 96},
	{hat = "wok", key = "coop", need = 8},
	{hat = "tiger", key = "ladder", need = 8},
	{hat = "crown", key = "hot", need = 8},
]


# 换了花色的角色
static func look(who: int, k: int) -> Dictionary:
	if k <= 0:
		return chars[who]
	var c: Dictionary = chars[who].duplicate()
	var q: Array = skins[who][k]
	c.skin = Color(q[0])
	c.fillc = Color(q[1])
	c.cheek = Color(q[2])
	return c


static func price(who: int, k: int) -> int:
	return skins[who][k][3]


# 撞脸了就换个色
static func twin(c: Dictionary, to := Color("6db7e8"), k := 0.5) -> Dictionary:
	var t := c.duplicate()
	t.skin = t.skin.lerp(to, k)
	t.cheek = t.cheek.lerp(to.darkened(0.3), k)
	return t


# pal：对面是已经入伙的，那就是切磋
static func node_name(level: Dictionary, me := 0, pal := false) -> String:
	if not level.t in ["duel", "boss"]:
		return Lang.t("kind." + level.t)
	if pal and level.t == "duel":
		return Lang.t("node.spar", chars[level.who].name)
	var n: String = (
		rival(level.who, me) if level.who >= 0 else Lang.t("node.shadow", chars[me].name)
	)
	return Lang.t("node.boss", n) if level.t == "boss" else n


# 同一种点心撞上了
static func rival(who: int, me: int) -> String:
	return (
		chars[who].name
		if who != me
		else Lang.t(
			"node.twin",
			(
				Lang.t("char.%s.short" % chars[who].id)
				if Lang.has("char.%s.short" % chars[who].id)
				else chars[who].name
			)
		)
	)


static func goal(id: String) -> String:
	var a := id.split(":")
	return Lang.t("goal." + a[0], a[1] if a.size() > 1 else null)


# 没拿到星的那条，这回实际是多少
static func did(id: String, g: Dictionary) -> String:
	var k := id.split(":")[0]
	var real := {
		catch = g.catch,
		combo = g.combo,
		nomiss = g.miss,
		fast = ceili(g.t),
		clean = g.against,
		slim = ceili(g.max),
	}
	return Lang.t("did." + k, real[k]) if real.has(k) else ""


# g 是 main 里这一场的记录
static func met(id: String, g: Dictionary) -> bool:
	var a := id.split(":")
	var v := float(a[1]) if a.size() > 1 else 0.0
	var ok := false
	match a[0]:
		"ult":
			ok = g.ult > 0
		"catch":
			ok = g.catch >= v
		"nosave":
			ok = g.overs == 0 and g.lost == 0
		"combo":
			ok = g.combo >= v
		"nomiss":
			ok = g.miss == 0
		"fast":
			ok = g.t <= v
		"clean":
			ok = g.against == 0
		"slim":
			ok = g.max <= v
	return ok


static func add_of(id: String) -> Dictionary:
	for a in adds:
		if a.id == id:
			return a
	return {}


# 加辣：整条街走完再来一遍，对手更凶，还自带配料
static func hot(s: int, k: int) -> Dictionary:
	var level: Dictionary = street[s].nodes[k].duplicate(true)
	var n := s * 4 + k
	level.skill = minf(0.86, level.get("skill", 0.0) * 0.6 + 0.3 + n * 0.006)
	level.tough = 1.12 + s * 0.02
	level.pace = 1.14
	level.dishes = true
	if level.t in ["boss", "duel"]:
		var a := {}
		for i in 1 + int(s > 2):
			a[adds[(n * 5 + i * 7) % adds.size()].id] = 1
		level.adds = a
	if level.has("waves"):
		for w in level.waves:
			w.xiao = int(w.get("xiao", 0)) + 2
			if s > 1:
				w.pao = int(w.get("pao", 0)) + 1
	if level.has("serve"):
		level.serve.need += 3
		level.serve.wait -= 1.5
	return level


# 换语言时把名字和说明填进各张表里，别处照旧写 chars[i].name
static func _static_init() -> void:
	speak()


static func speak() -> void:
	for c in chars:
		c.name = Lang.t("char." + c.id)
		for k in ["fill", "tip", "line", "ult", "ultt"]:
			c[k] = Lang.t("char.%s.%s" % [c.id, k])
	# 蒸笼没有机关，不用说
	for a in arenas:
		a.name = Lang.t("arena." + a.id)
		a.note = Lang.t("arena.%s.note" % a.id) if Lang.has("arena.%s.note" % a.id) else ""
	for i in street.size():
		street[i].name = Lang.t("stall.%d" % i)
	for a in adds:
		a.name = Lang.t("add." + a.id)
		a.tip = Lang.t("add.%s.tip" % a.id)
	for f in feats:
		f.name = Lang.t("hat." + f.hat)
		f.tip = Lang.t("hat.%s.tip" % f.hat)
