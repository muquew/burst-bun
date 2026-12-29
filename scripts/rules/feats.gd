class_name Feats
# 成就。十组，一组八个。key 是 Save.num() 认得的数，need 是要到多少，pay 是领多少铜板。
# 带 hat 的顺便给一件行头，条件和 Data.feats 里那件一样，不用再写一遍。art 是图标："add:" 配料，"kind:" 玩法，"who:" 角色。
const SECRET := 9  # 这一组先不说是什么，只给一句提示
const BOOMS := [0, 8, 16, 26, 38, 50, 64]  # 攒够几个成就，多一种爆法

static var list: Array = [
	{id = "learn", g = 0, hat = "chef", pay = 10},
	{id = "first", g = 0, key = "won", need = 1, pay = 10, art = "who:0"},
	{id = "ult1", g = 0, key = "ult", need = 1, pay = 10, art = "add:fire"},
	{id = "catch1", g = 0, key = "catch", need = 1, pay = 10, art = "add:osmanthus"},
	{id = "save1", g = 0, key = "saves", need = 1, pay = 10, art = "add:vinegar"},
	{id = "stall1", g = 0, hat = "flower", pay = 15},
	{id = "combo5", g = 0, key = "combo", need = 5, pay = 15, art = "kind:1"},
	{id = "round50", g = 0, key = "rounds", need = 50, pay = 25, art = "add:yeast"},
	{id = "catch15", g = 1, hat = "shades", pay = 15},
	{id = "catch80", g = 1, key = "catch", need = 80, pay = 40, art = "add:shell"},
	{id = "hits200", g = 1, hat = "band", pay = 15},
	{id = "hits1200", g = 1, key = "hits", need = 1200, pay = 50, art = "add:leaven"},
	{id = "save20", g = 1, hat = "scarf", pay = 15},
	{id = "eat150", g = 1, hat = "duck", pay = 15},
	{id = "ult40", g = 1, key = "ult", need = 40, pay = 40, art = "add:fire"},
	{id = "ult8", g = 1, key = "ults", need = 8, pay = 40, art = "add:pepper"},
	{id = "fast", g = 2, hat = "balloon", pay = 20},
	{id = "clean", g = 2, key = "clean", need = 1, pay = 25, art = "add:lard"},
	{id = "sharp", g = 2, key = "sharp", need = 1, pay = 25, art = "add:sesame"},
	{id = "bankko", g = 2, key = "bankko", need = 1, pay = 25, art = "add:tapioca"},
	{id = "ultko", g = 2, key = "ultko", need = 1, pay = 20, art = "kind:4"},
	{id = "brink", g = 2, key = "brink", need = 1, pay = 40, art = "add:chili"},
	{id = "catch5", g = 2, key = "catchs", need = 5, pay = 30, art = "add:osmanthus"},
	{id = "combo12", g = 2, key = "combo", need = 12, pay = 40, art = "add:fire"},
	{id = "backko", g = 3, key = "backko", need = 1, pay = 30, art = "add:mint"},
	{id = "back3", g = 3, key = "backs", need = 3, pay = 25, art = "add:leaven"},
	{id = "tuck1", g = 3, key = "tucks", need = 1, pay = 10, art = "add:scallion"},
	{id = "tuck20", g = 3, hat = "bow", pay = 40},
	{id = "gold1", g = 3, key = "golds", need = 1, pay = 15, art = "coin"},
	{id = "daze8", g = 3, key = "dazes", need = 8, pay = 40, art = "star"},
	{id = "volley10", g = 3, hat = "paddle", pay = 25},
	{id = "rallykeep", g = 3, key = "rallykeep", need = 1, pay = 30, art = "kind:8"},
	# 编号里的数是当初定的，存档认它，不能改；要几颗星、几件行头看 need
	{id = "star24", g = 4, hat = "tanghulu", pay = 20},
	{id = "star48", g = 4, hat = "mill", pay = 30},
	{id = "star72", g = 4, hat = "horns", pay = 40},
	{id = "star96", g = 4, hat = "halo", pay = 60},
	{id = "street", g = 4, hat = "tiger", pay = 40},
	{id = "full", g = 4, key = "full", need = 1, pay = 25, art = "star"},
	{id = "hot", g = 4, hat = "crown", pay = 60},
	{id = "hot60", g = 4, key = "hotstars", need = 60, pay = 60, art = "add:chili"},
	{id = "run5", g = 5, hat = "lid", pay = 15},
	{id = "run12", g = 5, hat = "ingot", pay = 40},
	{id = "run20", g = 5, key = "run", need = 20, pay = 80, art = "add:malt"},
	{id = "adds8", g = 5, key = "adds", need = 8, pay = 30, art = "add:pepper"},
	{id = "day3", g = 5, hat = "lantern", pay = 20},
	{id = "day10", g = 5, key = "days", need = 10, pay = 60, art = "add:haw"},
	{id = "day8", g = 5, key = "dayrun", need = 8, pay = 40, art = "add:sugar"},
	{id = "bet5", g = 5, key = "bets", need = 5, pay = 40, art = "add:sugar"},
	{id = "duo5", g = 6, hat = "cracker", pay = 15},
	{id = "duo30", g = 6, key = "duo", need = 30, pay = 40, art = "kind:0"},
	{id = "coop8", g = 6, hat = "wok", pay = 20},
	{id = "coop15", g = 6, key = "coop", need = 15, pay = 60, art = "kind:1"},
	{id = "goal20", g = 6, key = "goals", need = 20, pay = 30, art = "kind:3"},
	{id = "shut", g = 6, key = "shut", need = 1, pay = 25, art = "kind:3"},
	{id = "pops300", g = 6, key = "pops", need = 300, pay = 40, art = "kind:1"},
	{id = "brutal", g = 6, key = "brutal", need = 1, pay = 50, art = "add:chili"},
	{id = "cast8", g = 7, hat = "scallion", pay = 30},
	{id = "main25", g = 7, key = "main", need = 25, pay = 40, art = "who:7"},
	{id = "skin4", g = 7, key = "skins", need = 4, pay = 30, art = "who:4"},
	{id = "skin24", g = 7, key = "skins", need = 24, pay = 100, art = "who:3"},
	{id = "hat10", g = 7, key = "hats", need = 10, pay = 40, art = "hat:crown"},
	{id = "hat19", g = 7, key = "hats", need = 23, pay = 80, art = "hat:tiger"},
	{id = "rich", g = 7, key = "earned", need = 1000, pay = 40, art = "coin"},
	{id = "heavy", g = 7, key = "heavy", need = 200, pay = 30, art = "add:yeast"},
	{id = "sunk1", g = 8, key = "sunk", need = 1, pay = 10, art = "kind:5"},
	{id = "sunk10", g = 8, key = "sunk", need = 10, pay = 40, art = "kind:5"},
	{id = "pass40", g = 8, key = "passes", need = 40, pay = 30, art = "kind:6"},
	{id = "bombkeep", g = 8, key = "bombkeep", need = 1, pay = 25, art = "kind:6"},
	{id = "dunk20", g = 8, key = "dunks", need = 20, pay = 30, art = "kind:7"},
	{id = "ringkeep", g = 8, key = "ringkeep", need = 1, pay = 25, art = "kind:7"},
	{id = "serve100", g = 8, hat = "cat", pay = 40},
	{id = "nomiss", g = 8, key = "nomiss", need = 1, pay = 20, art = "kind:2"},
	{id = "poke", g = 9, key = "poke", need = 1, pay = 10, art = "add:pepper"},
	{id = "night", g = 9, key = "night", need = 1, pay = 15, art = "add:malt"},
	{id = "greedy", g = 9, key = "greedy", need = 1, pay = 10, art = "add:yeast"},
	{id = "shade", g = 9, key = "shade", need = 1, pay = 10, art = "who:-1"},
	{id = "grit", g = 9, hat = "patch", pay = 40},
	{id = "peace", g = 9, key = "peace", need = 1, pay = 40, art = "add:osmanthus"},
	{id = "slim", g = 9, key = "slim", need = 1, pay = 25, art = "who:1"},
	{id = "own", g = 9, key = "own", need = 1, pay = 10, art = "kind:3"},
]


static func _static_init() -> void:
	for f in list:
		if not f.has("hat"):
			f.hat = ""
			continue
		for h in Data.feats:
			if h.hat == f.hat:
				f.key = h.key
				f.need = h.need
				f.art = "hat:" + h.hat
	speak()


# 名字和条件填成眼下的语言
static func speak() -> void:
	for f in list:
		f.name = Lang.t("feat." + f.id)
		f.tip = Lang.t("feat.%s.tip" % f.id if f.hat == "" else "hat.%s.tip" % f.hat)
		f.hint = Lang.t("feat.%s.hint" % f.id) if f.g == SECRET else ""


# 怪事那一组送的行头，到手之前不说是什么，只给提示
static func hidden(hat: String) -> bool:
	return hint_of(hat) != ""


static func hint_of(hat: String) -> String:
	for f in list:
		if hat != "" and f.hat == hat:
			return f.hint
	return ""


static func of(id: String) -> Dictionary:
	for f in list:
		if f.id == id:
			return f
	return {}


# 有几种爆法能用
static func booms(n: int) -> int:
	var k := 0
	for b in BOOMS:
		if n >= b:
			k += 1
	return k
