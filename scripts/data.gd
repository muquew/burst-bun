class_name Data
# 角色和场地。调数值只改这里和 sim.gd 开头的常量。

static var CHARS: Array = [
	{ id = "tuanzi", name = "白团子", fill = "红豆馅", tip = "接面团最稳，好上手", skin = Color("fff6ea"), fillc = Color("a3242f"), limit = 181.0, speed = 1.0, shot = "normal", cheek = Color("ff9d94"), window = 1.45, line = "请多指教" },
	{ id = "tangyuan", line = "追得上我吗", name = "汤圆", fill = "黑芝麻", tip = "跑得最快，炮也灵活", skin = Color("ff9fbb"), fillc = Color("2b2430"), limit = 184.0, speed = 1.22, shot = "normal", cheek = Color("f2557f") },
	{ id = "baozi", line = "我分量足", name = "肉包", fill = "肉汁", tip = "皮厚炮重，就是跑不动", skin = Color("f6dfb8"), fillc = Color("d8691c"), limit = 178.0, speed = .88, shot = "heavy", cheek = Color("f0a070") },
	{ id = "takoyaki", line = "三发，数好了", name = "章鱼烧", fill = "章鱼", tip = "一炮三发，近身很疼", skin = Color("d98a3d"), fillc = Color("8d2b52"), limit = 170.0, speed = 1.0, shot = "triple", cheek = Color("b9482a") },
	{ id = "qingtuan", line = "墙也帮我", name = "青团", fill = "咸蛋黄", tip = "炮弹能在墙上弹三回", skin = Color("6f9f45"), fillc = Color("ffab1f"), limit = 177.0, speed = 1.02, shot = "bounce", cheek = Color("4f7f35") },
	{ id = "maqiu", line = "碰我会掉渣", name = "麻球", fill = "豆沙", tip = "挨打会崩出一圈芝麻", skin = Color("dd9a45"), fillc = Color("5d2119"), limit = 166.0, speed = .98, shot = "normal", cheek = Color("b8612a"), thorns = true },
	{ id = "liulian", line = "闻到了吗", name = "榴莲酥", fill = "榴莲肉", tip = "蓄力时吸来面团，一起打出去", skin = Color("e9c45a"), fillc = Color("ffe25c"), limit = 176.0, speed = .98, shot = "normal", cheek = Color("d18a2c"), vacuum = true },
	{ id = "shoutao", line = "今天我过寿", name = "大寿桃", fill = "莲蓉", tip = "跺一脚，满地面团全飞起来", skin = Color("ffc2b8"), fillc = Color("f3d38a"), limit = 157.0, speed = .88, shot = "normal", cheek = Color("ff6f7d"), stomp = true },
]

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

# 闯关：对手、场地、电脑水平
static var LADDER: Array = [
	{ who = 1, arena = 0, skill = .04 }, { who = 2, arena = 1, skill = .1 }, { who = 3, arena = 2, skill = .17 }, { who = 4, arena = 5, skill = .25 },
	{ who = 5, arena = 3, skill = .32 }, { who = 6, arena = 4, skill = .4 }, { who = 0, arena = 6, skill = .47 }, { who = 7, arena = 7, skill = .5, boss = true },
]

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
static func add_of(id: String) -> Dictionary:
	for a in ADDS: if a.id == id: return a
	return {}

# 行头：达成条件就归你。key 是存档里的计数
static var FEATS: Array = [
	{ hat = "chef", name = "厨师帽", tip = "学完教学", key = "learn", need = 1 },
	{ hat = "flower", name = "小红花", tip = "闯过第一笼", key = "ladder", need = 1 },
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
	{ hat = "tiger", name = "虎头帽", tip = "八笼全过", key = "ladder", need = 8 },
	{ hat = "crown", name = "皇冠", tip = "加辣八笼全过", key = "hot", need = 8 },
]

# 加辣：八笼全过以后再来一遍，对手更凶，还自带配料
static var HOT: Array = [
	{ skill = .45, adds = { yeast = 1, fire = 1 } }, { skill = .5, adds = { lard = 1, yeast = 1 } }, { skill = .54, adds = { scallion = 1, fire = 1 } }, { skill = .58, adds = { tapioca = 1, sugar = 1 } },
	{ skill = .62, adds = { pepper = 1, chili = 1 } }, { skill = .66, adds = { leaven = 1, mint = 1 } }, { skill = .66, adds = { osmanthus = 1, fire = 1 } }, { skill = .6, adds = { shell = 1 } },
]
