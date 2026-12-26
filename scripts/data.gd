class_name Data
# 角色和场地。调数值只改这里和 sim.gd 开头的常量。

# ult 是绝活（规则在 ult.gd）；style 是电脑用它时的脾气：near 站多近，big 爱不爱憋大炮，eat 贪不贪吃，bank 爱打墙
static var CHARS: Array = [
	{ id = "tuanzi", name = "白团子", fill = "红豆馅", tip = "接面团最稳，好上手", skin = Color("fff6ea"), fillc = Color("a3242f"), limit = 178.0, speed = 1.0, shot = "normal", cheek = Color("ff9d94"), window = 1.45, line = "请多指教",
		ult = "一口闷", ultt = "面团全吸进嘴，一口吐回去", style = {} },
	{ id = "tangyuan", line = "追得上我吗", name = "汤圆", fill = "黑芝麻", tip = "跑得最快，炮也灵活", skin = Color("ff9fbb"), fillc = Color("2b2430"), limit = 184.0, speed = 1.22, shot = "normal", cheek = Color("f2557f"),
		ult = "滚元宵", ultt = "滚成一团，撞到谁谁胖", style = { near = -110.0, big = -.12 }, lose = "露馅了……带上我吧" },
	{ id = "baozi", line = "我分量足", name = "肉包", fill = "肉汁", tip = "皮厚炮重，就是跑不动", skin = Color("f6dfb8"), fillc = Color("d8691c"), limit = 176.0, speed = .85, shot = "heavy", cheek = Color("f0a070"),
		ult = "泰山压顶", ultt = "跳起来，砸在他头上", style = { near = 30.0, big = .25 }, lose = "痛快！算我一个" },
	{ id = "takoyaki", line = "三发，数好了", name = "章鱼烧", fill = "章鱼", tip = "一炮三发，近身很疼", skin = Color("d98a3d"), fillc = Color("8d2b52"), limit = 179.0, speed = 1.0, shot = "triple", cheek = Color("b9482a"),
		ult = "八爪乱打", ultt = "转着圈往四面八方吐", style = { near = -160.0 }, lose = "八只手都服了" },
	{ id = "qingtuan", line = "墙也帮我", name = "青团", fill = "咸蛋黄", tip = "炮弹会弹墙，弹过的更撑人", skin = Color("6f9f45"), fillc = Color("ffab1f"), limit = 186.0, speed = 1.07, shot = "bounce", cheek = Color("4f7f35"),
		ult = "满堂弹", ultt = "一颗大丸子，越弹越多", style = { near = 70.0, bank = true }, lose = "没算准这一下" },
	{ id = "maqiu", line = "碰我会掉渣", name = "麻球", fill = "豆沙", tip = "挨打会崩出一圈芝麻", skin = Color("dd9a45"), fillc = Color("5d2119"), limit = 166.0, speed = .98, shot = "normal", cheek = Color("b8612a"), thorns = true,
		ult = "炸开锅", ultt = "连炸三圈芝麻，自己还瘦了", style = { near = -190.0, big = -.05 }, lose = "渣都不剩了" },
	{ id = "liulian", line = "闻到了吗", name = "榴莲酥", fill = "榴莲肉", tip = "蓄力时吸来面团，一起打出去", skin = Color("e9c45a"), fillc = Color("ffe25c"), limit = 176.0, speed = .98, shot = "normal", cheek = Color("d18a2c"), vacuum = true,
		ult = "臭气熏天", ultt = "扔一团臭气，待在里面就发胀", style = { near = 20.0, eat = 30.0, big = .15 }, lose = "你不嫌我臭？" },
	{ id = "shoutao", line = "今天我过寿", name = "大寿桃", fill = "莲蓉", tip = "跺一脚，满地面团全飞起来", skin = Color("ffc2b8"), fillc = Color("f3d38a"), limit = 168.0, speed = .88, shot = "normal", cheek = Color("ff6f7d"), stomp = true,
		ult = "天降寿桃", ultt = "寿桃一个个往他头上掉", style = { near = 60.0, big = .1 }, lose = "好久没这么热闹了" },
]

# 花色：第一样是本来的样子，后面三样拿铜板买。影子那样买不到，和影子和好了才有
static var SKINS: Array = [
	[["红豆"], ["黑米", "5a4a6a", "e8d9ff", "9a7ab8", 60], ["桂花", "ffe08a", "d87a1c", "ffae4a", 120], ["海盐", "bfe4f2", "2f6fa8", "7ab8e0", 200], ["影子", "5e4a72", "c8a0ff", "8a6aa8", -1]],
	[["芝麻"], ["抹茶", "b9d98a", "3c5a1e", "7fae4a", 60], ["紫薯", "b48ae0", "4a1f7a", "8a5ac8", 120], ["花生", "f0d2a0", "8a5a24", "d8985a", 200]],
	[["鲜肉"], ["奶黄", "ffe27a", "ffa800", "ffb84a", 60], ["叉烧", "f7c4b4", "a81f2a", "e87a6a", 120], ["青菜", "dcebc4", "3f8a3a", "9ac87a", 200]],
	[["章鱼"], ["明太子", "ff9a7a", "d8321f", "ff6a4a", 60], ["芥末", "b8c85a", "4f7a1c", "8a9a3a", 120], ["墨鱼", "6a5a78", "1c1a2c", "9a7ab8", 200]],
	[["蛋黄"], ["红曲", "d84a5a", "5a0f1c", "a82a3a", 60], ["蓝莓", "6a7ad8", "2a1f6a", "4a5ab8", 120], ["椰丝", "eef2e4", "8fbf6a", "c8d8b0", 200]],
	[["豆沙"], ["南瓜", "ff9a2e", "b8430f", "e87a1c", 60], ["绿茶", "9ab85a", "3a4f1a", "7a983a", 120], ["黑金", "5a4a48", "f0b84a", "8a7060", 200]],
	[["榴莲"], ["菠萝", "ffcf3a", "ff8a1c", "f0a020", 60], ["椰子", "c99a6a", "fff4e0", "a87a4a", 120], ["火龙果", "ff6aa4", "fff0f6", "e84a84", 200]],
	[["莲蓉"], ["青桃", "c8e08a", "ffe9a0", "a8c86a", 60], ["蟠桃", "ff9a6a", "ffd23c", "ff7a4a", 120], ["夜桃", "9a8ae0", "ffc2f0", "7a6ac8", 200]],
]
static func look(who: int, k: int) -> Dictionary: # 换了花色的角色
	if k <= 0: return CHARS[who]
	var c: Dictionary = CHARS[who].duplicate(); var q: Array = SKINS[who][k]; c.skin = Color(q[1]); c.fillc = Color(q[2]); c.cheek = Color(q[3]); return c
static func twin(c: Dictionary, to := Color("6db7e8"), k := .5) -> Dictionary: # 撞脸了就换个色
	var t := c.duplicate(); t.skin = t.skin.lerp(to, k); t.cheek = t.cheek.lerp(to.darkened(.3), k); return t

# kind 给地面着色器用
static var ARENAS: Array = [
	{ id = "steamer", name = "蒸笼", kind = 0, note = "" },
	{ id = "board", name = "案板", kind = 1, note = "木桩挡炮，也能反弹" },
	{ id = "susan", name = "转盘桌", kind = 2, note = "中间的转盘一直在转" },
	{ id = "ice", name = "冰粉摊", kind = 3, note = "脚底打滑" },
	{ id = "sushi", name = "回转带", kind = 4, note = "两条带子往两头送" },
	{ id = "jelly", name = "果冻台", kind = 5, note = "撞上果冻会弹飞" },
	{ id = "stove", name = "灶台", kind = 6, note = "火眼会定时喷气" },
	{ id = "feast", name = "寿宴", kind = 7, note = "头顶会掉寿桃" },
]

# ---- 夜市：八个摊位，一摊四关 ----
# 每关：t 玩法（duel 对打 / wave 群殴 / serve 上菜 / ball 抢丸子 / boss 掌柜），who 对手，skill 电脑水平，goals 另外两颗星，其余原样交给 sim.gd 的 _rules()
# who = -1 是照着你捏的影子
static var STREET: Array = [
	{ name = "蒸笼铺", arena = 0, who = 1, cloth = Color("d8371f"), nodes = [
		{ t = "duel", who = 0, skill = .02, goals = ["ult", "catch:1"] },
		{ t = "wave", waves = [{ xiao = 4 }, { xiao = 7 }, { xiao = 10 }], goals = ["combo:3", "fast:36"] },
		{ t = "serve", serve = { need = 7, live = 2, wait = 16.0, hi = 17.0 }, goals = ["nomiss", "fast:25"] },
		{ t = "boss", who = 1, skill = .05, split = 3, limit = 0.0, rush = .02, goals = ["nosave", "fast:45"] }] },
	{ name = "案板铺", arena = 1, who = 2, cloth = Color("2f7a5f"), nodes = [
		{ t = "duel", who = 1, skill = .1, rule = "fat", goals = ["fast:20", "catch:1"] },
		{ t = "ball", who = 0, skill = .06, goals = ["clean", "ult"] },
		{ t = "wave", waves = [{ xiao = 6, pao = 1 }, { xiao = 8, pao = 2, dou = 1 }, { xiao = 10, pao = 3, dou = 2 }], goals = ["combo:5", "fast:42"] },
		{ t = "boss", who = 2, skill = .1, limit = 14.0, rush = .03, helper = { kinds = ["xiao"], n = 1, every = 8.0 }, goals = ["ult", "slim:165"] }] },
	{ name = "圆桌铺", arena = 2, who = 3, cloth = Color("e0852a"), nodes = [
		{ t = "serve", serve = { need = 9, live = 3, wait = 15.0 }, goals = ["nomiss", "fast:35"] },
		{ t = "duel", who = 2, skill = .17, rule = "glass", dishes = true, goals = ["nosave", "fast:36"] },
		{ t = "wave", pace = 1.05, waves = [{ xiao = 7, dou = 2 }, { xiao = 8, dou = 2, pao = 2 }, { xiao = 10, dou = 3, pao = 3 }], goals = ["combo:6", "fast:44"] },
		{ t = "boss", who = 3, skill = .16, limit = 26.0, rush = .045, dishes = true, helper = { kinds = ["pao"], n = 1, every = 8.0 }, goals = ["catch:2", "nosave"] }] },
	{ name = "果冻铺", arena = 5, who = 4, cloth = Color("8a5ac8"), nodes = [
		{ t = "duel", who = 3, skill = .2, rule = "big", dishes = true, goals = ["ult", "fast:42"] },
		{ t = "ball", who = 1, skill = .22, dishes = true, goals = ["clean", "fast:70"] },
		{ t = "wave", pace = 1.07, waves = [{ xiao = 7, gai = 2 }, { xiao = 8, gai = 2, dou = 2 }, { xiao = 10, gai = 3, dou = 2, pao = 2 }], goals = ["combo:7", "fast:54"] },
		{ t = "boss", who = 4, skill = .22, limit = 28.0, rush = .045, dishes = true, helper = { kinds = ["gai"], n = 1, every = 11.0 }, goals = ["catch:2", "slim:170"] }] },
	{ name = "冰粉摊", arena = 3, who = 5, cloth = Color("2f8fc0"), nodes = [
		{ t = "wave", pace = 1.1, waves = [{ xiao = 8, pao = 2, dou = 1 }, { xiao = 8, pao = 4, dou = 2 }, { xiao = 11, pao = 4, dou = 3, gai = 2 }], goals = ["combo:8", "slim:145"] },
		{ t = "serve", serve = { need = 10, live = 3, wait = 17.0 }, mix = [{ xiao = 2 }, { xiao = 2 }, { xiao = 3 }], goals = ["nomiss", "fast:42"] },
		{ t = "duel", who = 4, skill = .28, rule = "hot", dishes = true, goals = ["ult", "nosave"] },
		{ t = "boss", who = 5, skill = .27, limit = 34.0, rush = .05, dishes = true, helper = { kinds = ["dou"], n = 1, every = 9.0 }, goals = ["nosave", "fast:48"] }] },
	{ name = "回转铺", arena = 4, who = 6, cloth = Color("c8a020"), nodes = [
		{ t = "serve", serve = { need = 12, live = 4, wait = 18.5, every = 1.3 }, mix = [{ xiao = 2 }, { dou = 1, xiao = 1 }, { xiao = 3 }], goals = ["nomiss", "nosave"] },
		{ t = "ball", who = 5, skill = .36, dishes = true, goals = ["clean", "ult"] },
		{ t = "wave", pace = 1.1, waves = [{ xiao = 8, gao = 1 }, { xiao = 8, dou = 3, gao = 1 }, { xiao = 10, pao = 4, dou = 1, gao = 2 }], goals = ["combo:8", "nosave"] },
		{ t = "boss", who = 6, skill = .28, limit = 22.0, rush = .05, dishes = true, helper = { kinds = ["xiao", "pao"], n = 2, every = 10.0 }, goals = ["catch:2", "fast:36"] }] },
	{ name = "炒锅铺", arena = 6, who = -1, cloth = Color("3a3040"), nodes = [
		{ t = "duel", who = 6, skill = .36, rule = "rain", dishes = true, goals = ["nosave", "fast:32"] },
		{ t = "wave", pace = 1.14, waves = [{ xiao = 8, pao = 5, dou = 1 }, { xiao = 9, pao = 5, gai = 2, dou = 2 }, { xiao = 10, pao = 6, dou = 3, gao = 1 }], goals = ["combo:10", "slim:150"] },
		{ t = "ball", who = 3, skill = .45, dishes = true, goals = ["clean", "fast:80"] },
		{ t = "boss", who = -1, skill = .32, limit = 8.0, lives = 2, rush = .045, dishes = true, goals = ["ult", "slim:175"] }] },
	{ name = "寿宴", arena = 7, who = 7, cloth = Color("c4202a"), nodes = [
		{ t = "wave", pace = 1.12, waves = [{ xiao = 9, dou = 2 }, { xiao = 9, gai = 3, pao = 3 }, { xiao = 10, dou = 3, gao = 2 }, { xiao = 12, pao = 5, gai = 2, dou = 3 }], goals = ["combo:12", "nosave"] },
		{ t = "serve", serve = { need = 15, live = 4, wait = 18.0, every = 1.1 }, mix = [{ xiao = 3 }, { xiao = 2, dou = 1 }, { xiao = 4, pao = 1 }], goals = ["nomiss", "fast:42"] },
		{ t = "duel", who = 2, skill = .3, rule = "big", dishes = true, goals = ["catch:2", "fast:45"] },
		{ t = "boss", who = 7, skill = .34, limit = 16.0, lives = 2, rush = .045, dishes = true, helper = { kinds = ["xiao"], n = 2, every = 16.0 }, goals = ["nosave", "fast:42"] }] },
]
const KIND := { duel = "对打", wave = "群殴", serve = "上菜", ball = "抢丸子", boss = "掌柜" }
const HOW := { duel = "喂胖他，撑爆他", wave = "把扑上来的全打爆，挤在一起能连爆", serve = "把面团吐进盘子里，别让客人等急", ball = "把丸子顶进他的碗，先进三个", boss = "掌柜皮更厚，还有帮手" }
const RULE := { fat = "开局就胖", big = "他大一圈", glass = "皮都特别薄", rain = "满天掉面团", hot = "火候涨得飞快" }

static func node_name(L: Dictionary, me := 0, pal := false) -> String: # pal：对面是已经入伙的，那就是切磋
	if not L.t in ["duel", "boss"]: return KIND[L.t]
	if pal and L.t == "duel": return "和%s切磋" % CHARS[L.who].name
	return (rival(L.who, me) if L.who >= 0 else "影子" + CHARS[me].name) + ("掌柜" if L.t == "boss" else "")

static func rival(who: int, me: int) -> String: return ("隔壁" if who == me else "") + (CHARS[who].name.trim_prefix("白") if who == me else CHARS[who].name) # 同一种点心撞上了

static func goal(id: String) -> String:
	var a := id.split(":"); var v := a[1] if a.size() > 1 else ""
	match a[0]:
		"ult": return "放出一次绝活"
		"catch": return "接住 %s 炮" % v
		"nosave": return "一次都没撑过头"
		"combo": return "一串连爆 %s 个" % v
		"nomiss": return "没气走客人"
		"fast": return "%s 秒内赢下" % v
		"clean": return "自己碗里没进"
		"slim": return "没胖过 %s 克" % v
	return id

static func did(id: String, g: Dictionary) -> String: # 没拿到星的那条，这回实际是多少
	match id.split(":")[0]:
		"catch": return "接住 %d 炮" % g.catch
		"combo": return "最多连爆 %d 个" % g.combo
		"nomiss": return "气走 %d 位" % g.miss
		"fast": return "用了 %d 秒" % ceili(g.t)
		"clean": return "丢了 %d 个" % g.against
		"slim": return "最胖 %d 克" % ceili(g.max)
	return ""

static func met(id: String, g: Dictionary) -> bool: # g 是 main 里这一场的记录
	var a := id.split(":"); var v := float(a[1]) if a.size() > 1 else 0.0
	match a[0]:
		"ult": return g.ult > 0
		"catch": return g.catch >= v
		"nosave": return g.overs == 0 and g.lost == 0
		"combo": return g.combo >= v
		"nomiss": return g.miss == 0
		"fast": return g.t <= v
		"clean": return g.against == 0
		"slim": return g.max <= v
	return false

# 配料：流水席里赢一桌挑一样。max 是最多叠几层。数值怎么生效在 sim.gd 的 dress()
static var ADDS: Array = [
	{ id = "yeast", name = "酵母", tip = "皮能多撑 18 克", max = 3 },
	{ id = "chili", name = "辣椒", tip = "跑得更快", max = 2 },
	{ id = "fire", name = "大火", tip = "蓄力更快", max = 2 },
	{ id = "vinegar", name = "陈醋", tip = "挨打少胖一点", max = 2 },
	{ id = "leaven", name = "老面", tip = "大炮更撑人", max = 2 },
	{ id = "sugar", name = "冰糖", tip = "炮弹飞得更快", max = 2 },
	{ id = "mint", name = "薄荷", tip = "能多憋半秒", max = 2 },
	{ id = "haw", name = "山楂", tip = "胖了会自己消食", max = 2 },
	{ id = "lard", name = "猪油", tip = "憋回去，皮不会松", max = 1 },
	{ id = "tapioca", name = "木薯", tip = "弹过墙的炮更撑人", max = 1 },
	{ id = "scallion", name = "葱花", tip = "蓄过力的炮多带两粒", max = 1 },
	{ id = "sesame", name = "芝麻", tip = "挨打崩出一圈芝麻", max = 1 },
	{ id = "malt", name = "麦芽糖", tip = "蓄力时吸来面团", max = 1 },
	{ id = "osmanthus", name = "桂花", tip = "接住的时机更宽", max = 1 },
	{ id = "pepper", name = "花椒", tip = "打中他，他会麻一下", max = 1 },
	{ id = "shell", name = "糖壳", tip = "每局头一下不长肉", max = 1 },
]
const SITE := "https://muquew.github.io/burst-bun/"
static func add_of(id: String) -> Dictionary:
	for a in ADDS: if a.id == id: return a
	return {}

# 行头：达成条件就归你。key 是存档里的计数
static var FEATS: Array = [
	{ hat = "chef", name = "厨师帽", tip = "学完教学", key = "learn", need = 1 },
	{ hat = "flower", name = "小红花", tip = "闯过第一摊", key = "ladder", need = 1 },
	{ hat = "shades", name = "墨镜", tip = "接住 15 次", key = "catch", need = 15 },
	{ hat = "band", name = "头带", tip = "打中 200 炮", key = "hits", need = 200 },
	{ hat = "scarf", name = "围巾", tip = "憋回去 20 次", key = "saves", need = 20 },
	{ hat = "duck", name = "小黄鸭", tip = "捡 150 块面团", key = "eat", need = 150 },
	{ hat = "balloon", name = "气球", tip = "二十秒内撑爆对手", key = "fast", need = 1 },
	{ hat = "lid", name = "笼屉盖", tip = "流水席连吃 5 桌", key = "run", need = 5 },
	{ hat = "ingot", name = "金元宝", tip = "流水席连吃 12 桌", key = "run", need = 12 },
	{ hat = "lantern", name = "灯笼", tip = "吃过 3 天今日席", key = "days", need = 3 },
	{ hat = "cracker", name = "鞭炮", tip = "和朋友对打 5 场", key = "duo", need = 5 },
	{ hat = "scallion", name = "一根葱", tip = "八个角色都赢过", key = "cast", need = 8 },
	{ hat = "tanghulu", name = "糖葫芦", tip = "夜市拿到 24 颗星", key = "stars", need = 24 },
	{ hat = "mill", name = "风车", tip = "夜市拿到 48 颗星", key = "stars", need = 48 },
	{ hat = "horns", name = "龙角", tip = "夜市拿到 72 颗星", key = "stars", need = 72 },
	{ hat = "halo", name = "满天星", tip = "夜市 96 颗星全拿", key = "stars", need = 96 },
	{ hat = "wok", name = "铁锅", tip = "一起扛到第 8 波", key = "coop", need = 8 },
	{ hat = "tiger", name = "虎头帽", tip = "走完一条街", key = "ladder", need = 8 },
	{ hat = "crown", name = "皇冠", tip = "加辣走完一条街", key = "hot", need = 8 },
]

# 加辣：整条街走完再来一遍，对手更凶，还自带配料
static func hot(s: int, k: int) -> Dictionary:
	var L: Dictionary = STREET[s].nodes[k].duplicate(true); var n := s * 4 + k
	L.skill = minf(.86, L.get("skill", 0.0) * .6 + .3 + n * .006); L.tough = 1.12 + s * .02; L.pace = 1.14; L.dishes = true
	if L.t in ["boss", "duel"]:
		var a := {}
		for i in 1 + int(s > 2): a[ADDS[(n * 5 + i * 7) % ADDS.size()].id] = 1
		L.adds = a
	if L.has("waves"): for w in L.waves: w.xiao = int(w.get("xiao", 0)) + 2; if s > 1: w.pao = int(w.get("pao", 0)) + 1
	if L.has("serve"): L.serve.need += 3; L.serve.wait -= 1.5
	return L
