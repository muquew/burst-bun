class_name Data
# 角色和场地。调数值只改这里和 sim.gd 开头的常量。

static var CHARS: Array = [
	{ id = "tuanzi", name = "白团子", fill = "红豆馅", tip = "不偏科，什么都会一点", skin = Color("fff6ea"), fillc = Color("a3242f"), limit = 176.0, speed = 1.0, shot = "normal", cheek = Color("ff9d94") },
	{ id = "tangyuan", name = "汤圆", fill = "黑芝麻", tip = "跑得最快，炮也灵活", skin = Color("ff9fbb"), fillc = Color("2b2430"), limit = 175.0, speed = 1.2, shot = "normal", cheek = Color("f2557f") },
	{ id = "baozi", name = "肉包", fill = "肉汁", tip = "皮厚炮重，就是跑不动", skin = Color("f6dfb8"), fillc = Color("d8691c"), limit = 178.0, speed = .88, shot = "heavy", cheek = Color("f0a070") },
	{ id = "takoyaki", name = "章鱼烧", fill = "章鱼", tip = "一炮三发，近身很疼", skin = Color("d98a3d"), fillc = Color("8d2b52"), limit = 170.0, speed = 1.0, shot = "triple", cheek = Color("b9482a") },
	{ id = "qingtuan", name = "青团", fill = "咸蛋黄", tip = "炮弹能在墙上弹三回", skin = Color("6f9f45"), fillc = Color("ffab1f"), limit = 177.0, speed = 1.02, shot = "bounce", cheek = Color("4f7f35") },
	{ id = "maqiu", name = "麻球", fill = "豆沙", tip = "挨打会崩出一圈芝麻", skin = Color("dd9a45"), fillc = Color("5d2119"), limit = 166.0, speed = .98, shot = "normal", cheek = Color("b8612a"), thorns = true },
	{ id = "liulian", name = "榴莲酥", fill = "榴莲肉", tip = "蓄力时吸来面团，一起打出去", skin = Color("e9c45a"), fillc = Color("ffe25c"), limit = 176.0, speed = .98, shot = "normal", cheek = Color("d18a2c"), vacuum = true },
	{ id = "shoutao", name = "大寿桃", fill = "莲蓉", tip = "跺一脚，满地面团全飞起来", skin = Color("ffc2b8"), fillc = Color("f3d38a"), limit = 162.0, speed = .88, shot = "normal", cheek = Color("ff6f7d"), stomp = true },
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
