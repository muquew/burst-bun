class_name Feats
# 成就。八组，一组八个。key 是 Save.num() 认得的数，need 是要到多少，pay 是领多少铜板。
# 带 hat 的顺便给一件行头，条件和 Data.FEATS 里那件一样，不用再写一遍。art 是图标："add:" 配料，"kind:" 玩法，"who:" 角色。
const GROUPS := ["学徒", "手艺", "高招", "夜市", "宴席", "切磋", "家当", "怪事"]
const SECRET := 7              # 这一组先不说是什么，只给一句提示
const BOOMS := [["原汁", 0], ["撒花", 8], ["铜钱雨", 16], ["爆米花", 26], ["墨宝", 38], ["烟花", 50], ["满堂彩", 64]] # 攒够几个成就，多一种爆法

static var LIST: Array = [
	{ id = "learn", g = 0, name = "出师", hat = "chef", pay = 10 },
	{ id = "first", g = 0, name = "开张大吉", tip = "赢下第一局", key = "won", need = 1, pay = 10, art = "who:0" },
	{ id = "ult1", g = 0, name = "亮一手", tip = "放出一次绝活", key = "ult", need = 1, pay = 10, art = "add:fire" },
	{ id = "catch1", g = 0, name = "张嘴就来", tip = "接住一炮", key = "catch", need = 1, pay = 10, art = "add:osmanthus" },
	{ id = "save1", g = 0, name = "憋住了", tip = "撑过头，又憋了回去", key = "saves", need = 1, pay = 10, art = "add:vinegar" },
	{ id = "stall1", g = 0, name = "头一个摊", hat = "flower", pay = 15 },
	{ id = "combo5", g = 0, name = "噼里啪啦", tip = "一串连爆 5 个", key = "combo", need = 5, pay = 15, art = "kind:1" },
	{ id = "round50", g = 0, name = "熟客", tip = "打满 50 局", key = "rounds", need = 50, pay = 25, art = "add:yeast" },

	{ id = "catch15", g = 1, name = "眼疾嘴快", hat = "shades", pay = 15 },
	{ id = "catch80", g = 1, name = "铁嘴", tip = "一共接住 80 炮", key = "catch", need = 80, pay = 40, art = "add:shell" },
	{ id = "hits200", g = 1, name = "手热了", hat = "band", pay = 15 },
	{ id = "hits1200", g = 1, name = "千锤百炼", tip = "一共打中 1200 炮", key = "hits", need = 1200, pay = 50, art = "add:leaven" },
	{ id = "save20", g = 1, name = "好肚量", hat = "scarf", pay = 15 },
	{ id = "eat150", g = 1, name = "颗粒归仓", hat = "duck", pay = 15 },
	{ id = "ult40", g = 1, name = "拿手好戏", tip = "一共放 40 次绝活", key = "ult", need = 40, pay = 40, art = "add:fire" },
	{ id = "ult8", g = 1, name = "十八般武艺", tip = "八个角色的绝活都放过", key = "ults", need = 8, pay = 40, art = "add:pepper" },

	{ id = "fast", g = 2, name = "一口气", hat = "balloon", pay = 20 },
	{ id = "clean", g = 2, name = "滴水不漏", tip = "一炮没挨就撑爆他", key = "clean", need = 1, pay = 25, art = "add:lard" },
	{ id = "sharp", g = 2, name = "弹无虚发", tip = "开八炮以上，中六成还赢了", key = "sharp", need = 1, pay = 25, art = "add:sesame" },
	{ id = "backko", g = 2, name = "原样奉还", tip = "接住他的炮，还回去撑爆他", key = "backko", need = 1, pay = 30, art = "add:mint" },
	{ id = "bankko", g = 2, name = "拐弯抹角", tip = "用弹过墙的炮撑爆他", key = "bankko", need = 1, pay = 25, art = "add:tapioca" },
	{ id = "ultko", g = 2, name = "一锤定音", tip = "放绝活撑爆他", key = "ultko", need = 1, pay = 20, art = "kind:4" },
	{ id = "brink", g = 2, name = "命悬一线", tip = "自己正憋着，先把他撑爆", key = "brink", need = 1, pay = 40, art = "add:chili" },
	{ id = "catch5", g = 2, name = "来者不拒", tip = "一局接住 5 炮", key = "catchs", need = 5, pay = 30, art = "add:osmanthus" },

	{ id = "star24", g = 3, name = "尝到甜头", hat = "tanghulu", pay = 20 },
	{ id = "star48", g = 3, name = "顺风顺水", hat = "mill", pay = 30 },
	{ id = "star72", g = 3, name = "龙抬头", hat = "horns", pay = 40 },
	{ id = "star96", g = 3, name = "摘星星", hat = "halo", pay = 60 },
	{ id = "street", g = 3, name = "虎虎生威", hat = "tiger", pay = 40 },
	{ id = "full", g = 3, name = "整整齐齐", tip = "一个摊的十二颗星全拿", key = "full", need = 1, pay = 25, art = "star" },
	{ id = "hot", g = 3, name = "辣到底", hat = "crown", pay = 60 },
	{ id = "hot60", g = 3, name = "无辣不欢", tip = "加辣拿到 60 颗星", key = "hotstars", need = 60, pay = 60, art = "add:chili" },

	{ id = "run5", g = 4, name = "垫垫肚子", hat = "lid", pay = 15 },
	{ id = "run12", g = 4, name = "金玉满堂", hat = "ingot", pay = 40 },
	{ id = "run20", g = 4, name = "吃到打烊", tip = "流水席连吃 20 桌", key = "run", need = 20, pay = 80, art = "add:malt" },
	{ id = "day3", g = 4, name = "又来了", hat = "lantern", pay = 20 },
	{ id = "day10", g = 4, name = "老主顾", tip = "吃过 10 天今日席", key = "days", need = 10, pay = 60, art = "add:haw" },
	{ id = "day8", g = 4, name = "今日有口福", tip = "今日席吃下 8 桌", key = "dayrun", need = 8, pay = 40, art = "add:sugar" },
	{ id = "serve100", g = 4, name = "跑堂的", tip = "一共端上 100 盘菜", key = "served", need = 100, pay = 40, art = "kind:2" },
	{ id = "nomiss", g = 4, name = "宾至如归", tip = "上菜一位客人都没气走", key = "nomiss", need = 1, pay = 20, art = "kind:2" },

	{ id = "duo5", g = 5, name = "凑热闹", hat = "cracker", pay = 15 },
	{ id = "duo30", g = 5, name = "老对手", tip = "切磋 30 场", key = "duo", need = 30, pay = 40, art = "kind:0" },
	{ id = "coop8", g = 5, name = "背靠背", hat = "wok", pay = 20 },
	{ id = "coop15", g = 5, name = "铜墙铁壁", tip = "一起扛到第 15 波", key = "coop", need = 15, pay = 60, art = "kind:1" },
	{ id = "goal20", g = 5, name = "前锋", tip = "一共顶进 20 个丸子", key = "goals", need = 20, pay = 30, art = "kind:3" },
	{ id = "shut", g = 5, name = "剃光头", tip = "抢丸子赢他三比零", key = "shut", need = 1, pay = 25, art = "kind:3" },
	{ id = "pops300", g = 5, name = "扫街", tip = "一共爆掉 300 个小怪", key = "pops", need = 300, pay = 40, art = "kind:1" },
	{ id = "combo12", g = 5, name = "一点就着", tip = "一串连爆 12 个", key = "combo", need = 12, pay = 40, art = "add:fire" },

	{ id = "cast8", g = 6, name = "八仙过海", hat = "scallion", pay = 30 },
	{ id = "main25", g = 6, name = "招牌点心", tip = "用同一个角色赢 25 局", key = "main", need = 25, pay = 40, art = "who:7" },
	{ id = "skin4", g = 6, name = "爱打扮", tip = "买下 4 种花色", key = "skins", need = 4, pay = 30, art = "who:4" },
	{ id = "skin24", g = 6, name = "开染坊", tip = "二十四种花色全买下", key = "skins", need = 24, pay = 100, art = "who:3" },
	{ id = "hat10", g = 6, name = "帽子戏法", tip = "攒到 10 件行头", key = "hats", need = 10, pay = 40, art = "hat:crown" },
	{ id = "hat19", g = 6, name = "满满一柜子", tip = "十九件行头全到手", key = "hats", need = 19, pay = 80, art = "hat:tiger" },
	{ id = "rich", g = 6, name = "攒钱罐", tip = "一共挣到 1000 个铜板", key = "earned", need = 1000, pay = 40, art = "coin" },
	{ id = "heavy", g = 6, name = "大肚能容", tip = "胖到 200 克，照样赢了", key = "heavy", need = 200, pay = 30, art = "add:yeast" },

	{ id = "poke", g = 7, name = "手欠", tip = "把标题上的“爆”字戳爆了", hint = "标题上有个字快憋不住了", key = "poke", need = 1, pay = 10, art = "add:pepper" },
	{ id = "night", g = 7, name = "宵夜", tip = "半夜十二点以后还在打", hint = "别人都睡了", key = "night", need = 1, pay = 15, art = "add:malt" },
	{ id = "greedy", g = 7, name = "撑死自己", tip = "没人打你，自己捡面团捡爆了", hint = "地上的也不能乱捡", key = "greedy", need = 1, pay = 10, art = "add:yeast" },
	{ id = "shade", g = 7, name = "输给自己", tip = "被影子撑爆了", hint = "有个家伙长得和你一样", key = "shade", need = 1, pay = 10, art = "who:-1" },
	{ id = "grit", g = 7, name = "越挫越勇", tip = "一关连输五场，还是打过了", hint = "输得够多，才拿得到", key = "grit", need = 1, pay = 40, art = "add:vinegar" },
	{ id = "peace", g = 7, name = "动口不动手", tip = "一炮没开，就赢下一局", hint = "君子不开炮", key = "peace", need = 1, pay = 40, art = "add:osmanthus" },
	{ id = "slim", g = 7, name = "皮包骨", tip = "只剩不到 45 克，还是赢了", hint = "瘦成一张皮", key = "slim", need = 1, pay = 25, art = "who:1" },
	{ id = "own", g = 7, name = "乌龙", tip = "把丸子顶进了自己碗里", hint = "看清楚哪边是自己的碗", key = "own", need = 1, pay = 10, art = "kind:3" },
]

static func _static_init() -> void:
	for f in LIST:
		if not f.has("hat"): f.hat = ""; continue
		for h in Data.FEATS: if h.hat == f.hat: f.tip = h.tip; f.key = h.key; f.need = h.need; f.art = "hat:" + h.hat

static func of(id: String) -> Dictionary:
	for f in LIST: if f.id == id: return f
	return {}

static func booms(n: int) -> int: # 有几种爆法能用
	var k := 0
	for b in BOOMS: if n >= b[1]: k += 1
	return k
