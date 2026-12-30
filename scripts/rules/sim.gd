class_name Sim
extends RefCounted

# 整局规则。不碰任何画面，所以能在命令行里成千上万局地跑。

const START := 100.0
const MINM := 22.0  # 再瘦就没肉可打了
const GAIN_TAP := 0.92  # 点射打进去几乎不发胖
const GAIN_FULL := 2.0  # 蓄满的大炮打进去胖得厉害，总重量越打越多
const CHARGE := 0.85  # 蓄满要多久
const HOLD_T := 1.0  # 超重后还能憋多久
const SKIN_LOSS := 12.0  # 每憋回去一次，皮松一点
const SHOT_V := 1080.0
const GAPE := 0.14  # 张嘴头这么一会儿，飞来的面团能接住
const REST := 0.42  # 嘴得先闭上这么久，连点不算
const TUCK := 0.15  # 蓄到这么多才能收炮
const TUCK_GAPE := 0.06  # 收炮时嘴多张这么一会儿
const TUCK_COOL := 0.5  # 收了没接着，这么久不能再蓄
const MOUTH := 160.0  # 碗口的一半宽
const THICK := 0.5
const PEACH := 340.0
const MILD := 0.75  # 打掌柜时自己也少胖一点：两边都耐打，才看得全他的招
const GILT := 1.5  # 金炮还回去，再疼这么多
const FAN := 0.13  # 章鱼烧三颗之间岔开多少
const BANK := 0.4  # 青团的炮每弹一次多撑人这么多
const STILL := {move = Vector2.ZERO, aim = Vector2.ZERO, hold = false}
const DISH := ["chili", "fire", "shell", "haw", "pepper"]

var size := Vector2(1600, 900)
var arena := {}
var portrait := false
var blobs: Array[Blob] = []
var doughs: Array[Dough] = []
var posts: Array = []  # {pos, r, k} k=反弹力度
var vents: Array = []  # {pos, t}
var t := 0.0
var sky := 14.0
var over := false
var winner := -1
var events: Array = []  # 交给画面和音效
var rng := RandomNumberGenerator.new()
var uid := 0
var spin := 0.0
var boss := false  # 最后一关的寿桃跺脚管大半场
var calm := false  # 教学用：天上不掉东西，也不会越打越狠
var lit := false  # 加火了没有
var raged := false  # 掌柜半饱以后会发一次飙
# ---- 对打以外的玩法，见 horde.gd ----
var mobs: Array[Mob] = []
var newborn: Array = []
var waves: Array = []
var wave := 0
var queue: Array = []
var gap := 1.0
var endless := false
var hunt := false  # 把小怪清干净就赢
var coop := false  # 两个人一边
var tough := 1.0
var pace := 1.0
var combo := 0
var combo_t := 0.0
var top := 0  # 最长一串连爆
var pops := 0
var serve := {}  # 上菜：{need, hearts, done, miss, live, every, wait, lo, hi, gap}
var ball: Ball = null  # 抢丸子
var mouth := MOUTH  # 碗口半宽
var dry := 0.0  # 多久没进球了
var score := [0, 0]
var goals := 3
var rest := 0.0  # 进球以后歇一下
var fate := ""  # 最近那一分是怎么丢的，见 games.gd 的 lose
var slips := [0, 0]  # 各被炸了、掉锅里几回，自己撑爆的不算
var scale := {}  # 压秤：{at}，1 是自己这头沉到底。这三样见 games.gd
var bomb := {}  # 传炮仗：{on 在谁头上, t 还剩几秒, full, lock}
var lid := 0.0  # 滚锅：锅盖现在多大，0 就是没有
var puff := {}  # 锅盖正中的气孔：{t 还有多久喷, on 正在喷, r 多大}
var soup: Array = []  # 掉进汤里正煮着的：[还煮多久, 几克]
var soft := 1.0  # 挨打长多少肉。不靠撑爆定输赢的玩法里打折
var round_t := 0.0  # 上次得分到现在多久
var zones: Array = []  # 榴莲酥的臭气
var dishes: Array = []  # 天上端下来的小碟
var dish_t := INF
var helper := {}  # 掌柜喊帮手：{kinds, n, every}
var help_t := 6.0
var split := 0  # 汤圆掌柜爆了会裂成几个
var heat_k := 1.0
var volley := 0
var rain := 1.0
var fixed := false  # 天上掉面团的快慢不随时间变
var tick := 0
var ghost := Blob.new()  # 场上没人时瞄这儿
var raging := false  # 这个掌柜会发飙
var thick := 1.0  # 掌柜皮厚，普通的炮打在他身上打几折。接住了再还回去的、绝活，都不打折
var fury := ""  # 发飙用哪一招，见 fury.gd
var fury_t := 0.0  # 离下一回还有多久
var fury_k := 1.0  # 连输了就隔久一点
var props: Array = []  # 发飙带出来的：章鱼腿、刺、面条
var tilt := Vector2.ZERO  # 桌子正往哪边歪，长度 0~1
var dash := {}  # 正在冲撞或者掀桌
var gold := {}  # 掌柜的金炮：{every 隔多久, m 多重, t 离下一炮多久, aim 正在瞄，还剩多久}，见 fury.gd
var rally := {}  # 打来回：{n 这一球接了几下, v 飞多快, on 在谁嘴里, hold 还能含多久}，见 rally.gd

var _spawn: Array[Dough] = []


class Blob:
	var id := 0
	var ch: Dictionary
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var m := START
	var limit := 170.0
	var aim := Vector2.RIGHT
	var charge := -1.0  # <0 没在蓄力
	var cool := 0.0
	var over := 0.0  # 超重计时
	var dead := false
	var stomp := 6.0
	var went := Vector2.ZERO  # 上一步走完时的速度。和现在差得多，就是挨了一下
	var shove := 0.0  # 刚被撞飞，这么久里站不稳
	var still := 0.0  # 站着不动多久了，站久了大家都来欺负
	var overs := 0  # 撑过头几回
	var flash := 0.0
	var saves := 0
	var ammo := 0.0  # 榴莲酥蓄力时吸进嘴里、还没吐出去的
	var fat := 0.0  # 0~1，离撑爆多近
	var gape := 0.0  # >0 时正张着嘴，能接
	var idle := 1.0  # 闭着嘴多久了
	var tucked := false  # 收了炮，手还没松：等松开再按才重新蓄
	var tuck_on := false  # 收炮的键还按着，按一下只算一回
	var tuck_t := 0.0  # >0 时这一口是收炮张的
	var caught := false  # 嘴里是刚接住的，下一炮几乎不费自己的肉
	var golden := false  # 接住的是金炮，还回去他会晕
	var numb := 0.0
	var stunk := -9.0  # 上一回被臭气熏着是什么时候
	var shell := false
	# 角色底子加配料，开局由 dress() 算好
	var adds := {}
	var perks := {}  # 后厨给的：iron 撑不爆、heat 火候常满、quick 蓄力快，见 secret.gd
	var speed := 1.0
	var charge_t := 1.0
	var gain := 1.0
	var nibble := 1.0  # 吃地上的面团长多少肉
	var power := 1.0
	var shot_v := 1.0
	var hold_t := HOLD_T
	var loss := SKIN_LOSS
	var window := GAPE
	var digest := 0.0
	var bounce := 1
	var bank := false  # 弹过墙的更撑人
	var side := false
	var thorns := false
	var vacuum := false
	var pepper := false
	# 绝活
	var heat := 0.0  # 火候，满 1 就能放
	var rush := 0.0  # 掌柜的火候自己涨
	var ult_t := 0.0  # 正在放，还剩多久
	var ult_n := 0
	var ult_c := 0.0
	var air := 0.0  # 跳在半空，谁也打不着
	var land := Vector2.ZERO
	var buff := {}  # 小碟的效果：名字 -> 还剩几秒
	var lives := 1
	var back_t := 0.0  # 爆了以后还有多久揉回来
	var fresh := 0.0  # 刚揉回来，这么久之内撑不着他
	var skin := 0.0  # 皮原来有多厚，揉回来时照这个
	var stuck := false  # 踩在黏的东西上
	var was := Vector2.ZERO  # 见 Stage._ahead

	func r() -> float:
		return 62.0 * pow(m / 100.0, 0.8)

	func mob() -> bool:
		return false


class Mob:
	extends Blob  # 小怪和客人，走法在 horde.gd
	var kind := ""
	var uid := 0
	var m0 := 20.0
	var r0 := 30.0
	var t := 0.0
	var want := Vector2.ZERO
	var doom := 0.0  # 被旁边的溅到，马上要爆
	var fuse := 0.0
	var came := false  # 进场了没有
	var wait := 0.0
	var wait0 := 1.0
	var look := 0
	var taste := ""  # 难伺候的客人：rush 急 / big 大胃王 / picky 只要大块的
	var guard := -1.0  # >=0 是正绕着掌柜转的，0~1 慢慢转出去
	var ang := 0.0

	func r() -> float:
		return r0 if kind == "ke" else r0 * pow(m / m0, 0.55)

	func mob() -> bool:
		return true


class Ball:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var r := 66.0
	var spin := 0.0
	var by := -1  # 最后谁碰的
	var was := Vector2.ZERO  # 见 Stage._ahead


class Dough:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var m := 8.0
	var all := 0.0  # 这一炮一共多重。章鱼烧一炮分三颗，论打不打得穿得看整炮
	var g := 1.0  # 打进身体后胖几倍
	var kick := 1.0  # 顶人的劲，几倍
	var hot := true  # 还在飞，会打疼人
	var own := 0
	var bounced := 0
	var maxb := 0
	var age := 0.0
	var z := 0.0  # 从天上掉下来的高度
	var uid := 0
	var back := false  # 接住后还回来的
	var magic := false  # 青团的绝活：越弹越多
	var peach := false
	var gold := false  # 掌柜的金炮：追着人拐弯，躲不掉，只能接。接住还回去的也是金的
	var volley := 0  # 哪一炮打出来的，一炮几颗也只算一炮
	var off := false  # 吃掉或者化了，这一步算完就拿走
	# 各有各的炮，见 shots.gd
	var look := -1  # 飞着的时候什么样。落了地都是一块面团
	var way := ""  # 还剩什么脾气没使，使过就空了
	var curl := 0.0  # 每走一点距离拐多少
	var left := 0.0  # 还要拐这么远
	var fly := 0.0  # 抛在半空，还有多久落下来
	var span := 1.0  # 一共飞多久
	var load := 0  # 粘了几块
	var was := Vector2.ZERO  # 舞台借去补画半步时，真正的位置存在这，见 Stage._ahead
	var was_z := 0.0

	func r() -> float:
		return 9.0 + 4.4 * sqrt(m)

	# 躺着的又被踢飞起来
	func kicked(by: int, fill: float, walls := 0) -> void:
		hot = true
		own = by
		g = fill
		bounced = 0
		maxb = walls
		age = 0.0
		look = -1
		way = ""
		curl = 0.0


# 场地用横屏坐标写，竖屏时整体转置
func spot(x: float, y: float) -> Vector2:
	return Vector2(y, x) if portrait else Vector2(x, y)


func dress(b: Blob) -> void:
	var c := b.ch
	var n := func(k: String) -> float: return float(b.adds.get(k, 0))
	b.limit = c.limit + 18.0 * n.call("yeast")
	b.speed = c.speed * (1.0 + 0.11 * n.call("chili"))
	b.charge_t = pow(0.76, n.call("fire")) * (0.4 if b.perks.has("quick") else 1.0)
	b.gain = pow(0.87, n.call("vinegar"))
	b.power = 1.0 + 0.16 * n.call("leaven")
	b.shot_v = 1.0 + 0.17 * n.call("sugar")
	b.hold_t = HOLD_T + 0.5 * n.call("mint")
	b.digest = 1.0 * n.call("haw")
	b.loss = 0.0 if n.call("lard") > 0 else SKIN_LOSS
	b.bounce = (3 if c.shot == "bounce" else 1) + int(n.call("tapioca"))
	b.bank = n.call("tapioca") > 0
	b.side = n.call("scallion") > 0
	b.thorns = c.get("thorns", false) or n.call("sesame") > 0
	b.vacuum = c.get("vacuum", false) or n.call("malt") > 0
	b.window = GAPE * c.get("window", 1.0) * (1.8 if n.call("osmanthus") > 0 else 1.0)
	b.pepper = n.call("pepper") > 0
	b.shell = n.call("shell") > 0


# 球门要分左右，竖屏时自己在下面，所以和 spot 不一样
func gate(x: float, y: float) -> Vector2:
	return Vector2(y, 1600 - x) if portrait else Vector2(x, y)


# o：mode 玩法（duel 对打 / wave 群殴 / serve 上菜 / ball 抢丸子），其余见 data.gd 里每一关
func setup(a: int, c: Array, port := false, seed_v := 0, adds: Array = [{}, {}], o := {}) -> void:
	arena = Data.arenas[a if o.get("mode", "") != "ring" else 8]  # 滚锅只在锅里打
	portrait = port
	size = Vector2(900, 1600) if port else Vector2(1600, 900)
	if seed_v:
		rng.seed = seed_v
	else:
		rng.randomize()
	for i in c.size():
		var b := Blob.new()
		b.id = i
		b.ch = Data.chars[c[i]]
		b.adds = adds[i]
		b.perks = o.get("perks", [{}, {}])[i]
		dress(b)
		b.pos = seat(i, c.size())
		blobs.append(b)
	ghost.pos = size * 0.5
	_rules(o)
	for b in blobs:
		b.skin = b.limit
		b.pos = seat(b.id, blobs.size())
		b.aim = (foe(b).pos - b.pos).normalized()
		if b.perks.has("full") and rally.is_empty():  # 打来回吐不了肉，一开局就快爆的话没法玩
			b.m = lerpf(START, b.limit, 0.85)
	match arena.id:
		"board":
			for p in [[560, 250], [1040, 250], [560, 650], [1040, 650]]:
				posts.append({pos = spot(p[0], p[1]), r = 58.0, k = 0.75, hit = 0.0})
		"jelly":
			for p in [[800, 200], [800, 700], [480, 450], [1120, 450]]:
				posts.append({pos = spot(p[0], p[1]), r = 66.0, k = 1.9, hit = 0.0})
		"stove":
			for p in [[500, 270], [1100, 630], [1100, 270], [500, 630]]:
				vents.append({pos = spot(p[0], p[1]), t = 3.0 + vents.size() * 1.3, on = 0.0})
	# 踢丸子、压秤、滚锅时场子得空着
	if ball or lid > 0 or scale.size() or rally.size():
		posts.clear()
	if rally.size():
		vents.clear()
	for i in 4 if rally.is_empty() else 0:  # 开局地上就有几块，先给手感
		add_dough(spot(800, 170 + i * 187), 7.0)


func seat(i: int, n: int) -> Vector2:
	if n == 1:
		return size * 0.5
	if coop:
		return (
			Vector2(450, 960 if i == 0 else 640)
			if portrait
			else Vector2(660 if i == 0 else 940, 450)
		)
	var off := 460.0 if lid <= 0 else 250.0  # 滚锅时都得站在锅盖上
	return (
		Vector2(450, 800 + (off if i == 0 else -off))
		if portrait
		else Vector2(800 + (-off if i == 0 else off), 450)
	)  # 竖屏时自己在下面


func _rules(o: Dictionary) -> void:
	var mode: String = o.get("mode", "duel")
	coop = o.get("coop", false)
	tough = o.get("tough", 1.0)
	pace = o.get("pace", 1.0)
	heat_k = o.get("heat", 1.0)
	rain = o.get("rain", 1.0)
	if o.get("dishes", false):
		dish_t = 9.0
	match mode:
		"wave":
			hunt = true
			fixed = true
			endless = o.get("endless", false)
			waves = o.get("waves", []).duplicate()
		"serve":
			fixed = true
			serve = {
				need = 10,
				hearts = 3,
				done = 0,
				miss = 0,
				live = 3,
				every = 1.6,
				wait = 14.0,
				lo = 11.0,
				hi = 20.0,
				gap = 0.4,
				taste = [],  # 会来哪几种难伺候的
				cat = 0.0,  # 馋猫隔多久来一回，0 就不来
				cat_t = 9.0,
				sat = 0,
				run = 0,
				run_t = 0.0,
				last = false,
			}
			serve.merge(o.get("serve", {}), true)
			helper = {}
		"ball":
			ball = Ball.new()
			ball.pos = size * 0.5
			goals = o.get("goals", 3)
			fixed = true
		"scale", "bomb", "ring":
			Games.setup(self, o)
		"rally":
			Rally.setup(self, o)
	# 上菜时顺便来捣乱的
	if o.has("mix"):
		waves = o.mix.duplicate()
		gap = 9.0
	if blobs.size() < 2:
		return
	var b := blobs[1]
	match o.get("rule", ""):
		"fat":
			for q in blobs:
				q.m = 122.0
		"big":
			b.m = 135.0
			b.limit += 34
		"glass":
			for q in blobs:
				q.limit *= 0.82
		"rain":
			fixed = true
			rain = 2.6
		"hot":
			heat_k = 2.6
	for q in blobs:  # 两边都耐打一点，免得一两炮就完
		q.gain *= o.get("firm", 1.0)
	if blobs.size() > 1 and not coop and not o.get("boss", false):
		blobs[1].limit += o.get("limit", 0.0)
		blobs[1].rush = o.get("rush", 0.0)
	if o.get("boss", false):
		boss = b.ch.get("stomp", false)
		b.limit += o.get("limit", 20.0)
		b.m = 108.0
		b.lives = o.get("lives", 1)
		b.rush = o.get("rush", 0.03)
		helper = o.get("helper", {})
		help_t = 7.0
		split = o.get("split", 0)
		raging = true
		thick = o.get("thick", THICK)
		blobs[0].gain *= o.get("mild", MILD)
		if o.get("gold", true):
			gold = {every = 8.0, m = 14.0, t = 6.0, aim = 0.0, daze = 0.0}
			gold.merge(o.get("golden", {}), true)
		fury = o.get("fury", "noodle")
		fury_k = o.get("fury_k", 1.0)
		fury_t = 11.0


# 该打谁：对手还在就是他，不然是最近的小怪
func foe(b: Blob) -> Blob:
	if not coop and blobs.size() > 1 and not (hunt and blobs[1 - b.id].dead):
		return blobs[1 - b.id]
	return near(b.pos)


func near(p: Vector2) -> Blob:
	var best: Blob = ghost
	var l := INF
	for q in mobs:
		var d := q.pos.distance_squared_to(p)
		if d < l and not q.dead:
			l = d
			best = q
	return best


# 绝活能扫到的所有人
func rivals(b: Blob) -> Array:
	var out: Array = []
	if not coop and blobs.size() > 1 and not blobs[1 - b.id].dead:
		out.append(blobs[1 - b.id])
	if b.id == 0 or coop:
		for q in mobs:
			if not q.dead and q.kind != "ke":
				out.append(q)
	return out


# 自动瞄准该瞄谁：抢丸子瞄丸子，小怪贴脸时先顾小怪
func mark(b: Blob) -> Blob:
	if ball:
		ghost.pos = ball.pos
		ghost.vel = ball.vel
		return ghost
	if rally.size():
		ghost.pos = Rally.gap(self, b)
		ghost.vel = Vector2.ZERO
		return ghost
	var f := foe(b)
	if mobs.size() and not f.mob():
		var q := near(b.pos)
		if q.kind == "ying":  # 真假分不出来，就瞄最近的那个
			return q if q.pos.distance_to(b.pos) < f.pos.distance_to(b.pos) else f
		if q.pos.distance_to(b.pos) < f.pos.distance_to(b.pos) * 0.6:
			return q
	return f


func add_dough(p: Vector2, m: float, z := 0.0) -> Dough:
	var d := Dough.new()
	d.pos = p
	d.m = m
	d.hot = false
	d.own = -1
	d.z = z
	d.age = 1.0
	uid += 1
	d.uid = uid
	doughs.append(d)
	return d


func shoot(b: Blob, c: float) -> void:
	if rally.size():
		Rally.shoot(self, b)
		return
	var big: float = Shots.BIG.get(b.ch.shot, 1.0)
	var mass: float = minf(
		b.m * lerpf(0.055, 0.235, c) * big * (0.35 if b.caught else 1.0), b.m - MINM
	)
	# 接住再还回去的，又快又撑人
	var back := b.caught
	b.caught = false
	var gild := b.golden
	b.golden = false
	if mass + b.ammo < 1.5:
		events.append({k = "empty", b = b.id})
		b.cool = 0.18
		return
	b.m -= mass
	b.cool = 0.2 + 0.12 * c
	mass += b.ammo
	b.ammo = 0.0
	var n := 3 if b.ch.shot == "triple" else 1
	var fan := FAN if ball == null and lid <= 0 else FAN * 0.4  # 顶丸子、往锅外推，得三颗一起使劲
	volley += 1
	for i in n:
		var d := Dough.new()
		uid += 1
		d.uid = uid
		d.own = b.id
		d.m = mass / n
		d.all = mass
		d.g = lerpf(GAIN_TAP, GAIN_FULL * b.power, c) * (1.2 if back else 1.0)
		d.back = back
		d.gold = gild
		var dir := b.aim.rotated((i - (n - 1) * 0.5) * fan)
		d.pos = b.pos + dir * (b.r() + d.r() * 0.6)
		d.vel = dir * Shots.speed(b, c, back) + b.vel * 0.15
		d.maxb = b.bounce
		d.volley = volley
		b.charge = c  # 抛多远、拐多大还要看蓄了多少
		Shots.launch(self, b, d)
		b.charge = -1.0
		doughs.append(d)
	if b.side and c > 0.25:  # 葱花：两边各带一粒，不花自己的肉
		for k in [-1, 1]:
			var d := Dough.new()
			uid += 1
			d.uid = uid
			d.own = b.id
			d.m = 0.8 + c
			var dir := b.aim.rotated(k * 0.3)
			d.pos = b.pos + dir * (b.r() + 12)
			d.vel = dir * SHOT_V * b.shot_v
			d.maxb = 0
			d.look = Shots.LOOK[b.ch.id]
			doughs.append(d)
	b.vel -= b.aim * mass / b.m * 900.0
	events.append(
		{
			k = "shoot",
			b = b.id,
			back = back,
			c = c,
			m = mass,
			pos = b.pos + b.aim * b.r(),
			dir = b.aim
		}
	)


# inputs: 每人一份 {move:Vector2, aim:Vector2, hold:bool, tuck:bool}，tuck 是收炮，可以不给
func step(dt: float, inputs: Array) -> void:
	if over:
		return
	t += dt
	spin += dt * 0.55
	tick += 1
	rest = maxf(0, rest - dt)
	for i in blobs.size():
		if blobs[i].dead:
			_wake(blobs[i], dt)
		else:
			var inp: Dictionary = inputs[i] if rest <= 0 else STILL
			_blob(blobs[i], inp if i == 0 or not raging else Fury.grip(self, inp), dt)
	_bodies()
	if scale.size() or bomb.size() or lid > 0:
		Games.step(self, dt)
	if rally.size():
		Rally.step(self, dt)
	if raging:
		Fury.step(self, dt)
	_doughs(dt)
	if mobs.size() or waves.size() or serve.size() or helper.size() or endless or hunt:
		Horde.step(self, dt)
	if ball:
		_ball(dt)
	if zones.size():
		_stink(dt)
	_dish(dt)
	_arena(dt)
	for b in blobs:
		if b.dead:
			continue
		if b.perks.has("iron"):
			b.m = minf(b.m, b.limit - 1.0)
		b.fat = clampf((b.m - START) / (b.limit - START), 0, 1)
		if raging and not raged and b.id == 1:  # 挨了几下，或者打了一阵，就发飙，见 fury.gd
			fury_t -= dt
			if b.fat < 0.4 and fury_t > 0 or b.air > 0 or b.over > 0:
				continue
			raged = true
			b.m = maxf(80, b.m - 12)
			b.rush *= 1.3
			events.append({k = "rage", b = 1, id = fury, pos = b.pos})
			Fury.start(self)
		if b.m >= b.limit:
			if b.over <= 0.0:
				b.overs += 1
				b.tucked = false  # 这会儿只有吐肉能救命，收空了的罚也免了
				b.cool = minf(b.cool, 0.0)
				events.append({k = "over", b = b.id})
			b.over += dt
			if b.over >= b.hold_t:
				_burst(b)
		elif b.over > 0.0:
			b.over = 0.0
			b.saves += 1
			b.heat = minf(1, b.heat + 0.15 * heat_k)
			b.limit = maxf(b.limit - b.loss, 116.0)
			events.append({k = "saved", b = b.id, pos = b.pos})
		if over:
			return


func _burst(b: Blob) -> void:
	if over or b.dead:
		return
	b.over = 0.0
	if b.lives > 1:  # 掌柜还有一条命
		b.lives -= 1
		b.m = 112.0
		b.heat = 1.0
		b.rush *= 1.4
		raged = false
		fury_t = 4.0
		Fury.clear(self)
		b.air = 0.0
		b.ult_t = 0.0
		events.append({k = "revive", b = b.id, pos = b.pos})
		for i in 18:
			var d := Dough.new()
			uid += 1
			d.uid = uid
			d.own = b.id
			d.m = 3.0
			d.g = 1.2
			d.vel = Vector2.from_angle(TAU * i / 18) * 560
			d.pos = b.pos + d.vel.normalized() * (b.r() + 14)
			_spawn.append(d)
		for o in blobs:
			if o != b:
				var n := (o.pos - b.pos).normalized()
				o.vel += n * 900
		return
	b.dead = true
	b.charge = -1.0
	b.ult_t = 0.0
	b.air = 0.0
	if split > 0 and b.id == 1:  # 裂开了，还没完
		for i in split:
			newborn.append(["tang", b.pos + Vector2.from_angle(TAU * i / split) * 60])
		split = 0
		hunt = true
		Fury.clear(self)
		helper = {}
		events.append({k = "split", b = b.id, pos = b.pos, r = b.r()})
		return
	if scale.size() or bomb.size() or lid > 0:
		events.append({k = "bust", b = b.id, pos = b.pos, r = b.r()})
		Games.lose(self, b, "burst", 2.0 if scale.size() else 1.3)
		return
	if ball:
		b.back_t = 2.6
		events.append({k = "bust", b = b.id, pos = b.pos, r = b.r()})
		return
	if coop and not blobs[1 - b.id].dead:
		b.back_t = 7.0
		events.append({k = "bust", b = b.id, pos = b.pos, r = b.r()})
		return
	over = true
	winner = 1 if blobs.size() == 1 or coop else 1 - b.id
	if raging and b.id == 1:
		Fury.clear(self)
	events.append({k = "burst", b = b.id, pos = b.pos, r = b.r()})


# 重新揉一个
func _wake(b: Blob, dt: float) -> void:
	if b.back_t <= 0:
		return
	b.back_t -= dt
	if b.back_t <= 0:
		b.dead = false
		b.m = START if scale.is_empty() else Games.SLIM
		b.ammo = 0.0
		b.caught = false
		b.gape = 0.0
		b.vel = Vector2.ZERO
		b.pos = seat(b.id, blobs.size())
		b.numb = 0.0
		b.shell = lid <= 0 and bomb.is_empty()
		b.limit = b.skin  # 重新揉的，皮也是新的。不然憋过几回再爆，回来差几克就又爆了
		b.fresh = 2.5 if coop else 1.2
		if coop:
			_land(b)
		events.append({k = "back", b = b.id, pos = b.pos})


# 一起扛时别落在怪堆里：搭档身边挑个最空的地方，再把旁边的震开
func _land(b: Blob) -> void:
	var pal: Vector2 = blobs[1 - b.id].pos
	var best := -1.0
	for i in 9:
		var p := b.pos if i == 0 else pal + Vector2.from_angle(TAU * i / 8) * 280
		p = _wall(p, b.r() + 20)
		var gap := 9999.0
		for q in mobs:
			if not q.dead:
				gap = minf(gap, q.pos.distance_to(p) - q.r())
		if gap > best + 1:
			best = gap
			b.pos = p
	for q in mobs:
		var d := q.pos - b.pos
		if not q.dead and d.length() < 360:
			q.vel += d.normalized() * 900


func _blob(b: Blob, inp: Dictionary, dt: float) -> void:
	b.cool -= dt
	b.flash = maxf(0, b.flash - dt * 4)
	b.gape = maxf(0, b.gape - dt)
	b.numb = maxf(0, b.numb - dt)
	b.fresh = maxf(0, b.fresh - dt)
	if b.charge < 0:
		b.idle += dt
	b.still = b.still + dt if inp.move.length_squared() < 0.06 else maxf(0, b.still - dt * 5)
	if b.digest > 0 and b.fat > 0.2:
		b.m -= b.digest * dt
	if inp.aim.length_squared() > 0.01:
		b.aim = inp.aim.normalized()
	b.heat = minf(1, b.heat + dt * (0.007 + b.rush) * heat_k)
	if b.perks.has("heat") and rally.is_empty():
		b.heat = 1.0
	for k in b.buff.keys():
		b.buff[k] -= dt
		if b.buff[k] <= 0:
			b.buff.erase(k)
	if b.ult_t > 0:
		Ult.tick(self, b, dt)
	var hold: bool = inp.hold and b.ult_t <= 0
	var tuck: bool = inp.get("tuck", false)
	b.tuck_t = maxf(0, b.tuck_t - dt)
	if not inp.hold and b.charge < 0:
		b.tucked = false
	if tuck and not b.tuck_on and can_tuck(b):
		b.tuck_on = true
		_tuck(b)
	elif not tuck:
		b.tuck_on = false
	elif b.charge < 0:  # 还没蓄就按着“收”的不算，不然一蓄就被收走
		b.tuck_on = true
	if b.tucked and b.charge < 0:
		hold = false
	if hold and b.charge < 0 and b.cool <= 0:
		b.charge = 0.0
		b.gape = b.window if b.idle >= REST and not inp.get("mum", false) else 0.0
		if b.gape > 0 and _golden(b):  # 金炮又大又亮，容得人早一点点
			b.gape *= 1.4
		b.idle = 0.0
		events.append({k = "charge", b = b.id})
	elif hold and b.charge >= 0:
		var up := dt / (CHARGE * b.charge_t * (0.6 if b.buff.has("fire") else 1.0))
		if b.heat >= 1 and b.charge < 1 and b.charge + up >= 1:
			events.append({k = "primed", b = b.id})
		b.charge = minf(1.0, b.charge + up)
	elif not hold and b.charge >= 0:
		var c := b.charge
		b.charge = -1.0
		if c >= 1.0 and b.heat >= 1.0 and not b.golden:  # 嘴里含着金炮就先还回去，绝活留着
			Ult.fire(self, b)
		else:
			shoot(b, c)
	var top := top_speed(b)
	var grip := grip_of(b)
	var want: Vector2 = inp.move.limit_length(1.0) * top
	if not Ult.rolling(b) and b.air <= 0 and not Fury.rushing(self, b):
		# 松手、掉头时抓得更牢，停得住；被打飞的那一阵不算，该滑多远还是多远
		if b.vel.distance_squared_to(b.went) > 100 * 100:
			b.shove = 0.35
		b.shove = maxf(0, b.shove - dt)
		if b.shove <= 0:
			grip *= 1.0 + minf(1.0 - want.normalized().dot(b.vel.normalized()), 1.0)
		b.vel = b.vel.lerp(want, 1.0 - exp(-grip * dt))
	b.went = b.vel
	b.pos += b.vel * dt
	if b.vacuum and b.charge > 0.15:
		for d in doughs:
			if not d.hot and d.z <= 0:
				var v := b.pos - d.pos
				var l := v.length()
				if l < 420:
					d.vel += v / l * 1500.0 * dt * b.charge
	if b.ch.get("stomp", false) and rest <= 0:
		b.stomp -= dt
		if b.stomp <= 0:
			b.stomp = 9.0 if boss else 6.5
			events.append({k = "stomp", b = b.id, pos = b.pos})
			for d in doughs:
				if not d.hot and d.z <= 0 and d.pos.distance_to(b.pos) < (620 if boss else 300):
					var v := foe(b).pos - d.pos
					d.vel = v.normalized().rotated(rng.randf_range(-0.3, 0.3)) * 700.0
					d.kicked(b.id, 0.6)


# 蓄着力时能不能收回来。已经撑过头的不行：那会儿只有开炮能保命，误碰一下就完了
func can_tuck(b: Blob) -> bool:
	return b.charge >= TUCK and b.over <= 0 and b.ult_t <= 0


# 收炮：不打出去，肉、嘴里含着的、火候都留着，顺势张嘴。这一口接住了，马上又是快蓄满的一炮
func _tuck(b: Blob) -> void:
	events.append({k = "tuck", b = b.id, c = b.charge, pos = b.pos})
	b.charge = -1.0
	b.tucked = true
	b.gape = (b.window + TUCK_GAPE) * (1.4 if _golden(b) else 1.0)
	b.tuck_t = b.gape
	b.cool = TUCK_COOL
	b.idle = b.gape - REST  # 收完马上又按，嘴是闭着的


# 有没有金炮正冲我来
func _golden(b: Blob) -> bool:
	return doughs.any(func(d: Dough) -> bool: return d.gold and d.hot and d.own != b.id)


# 眼下最快能跑多快。电脑算自己躲不躲得开也用它
func top_speed(b: Blob) -> float:
	return (
		430.0
		* pow(100.0 / b.m, 0.42)
		* (b.speed if lid <= 0 else sqrt(b.speed))  # 锅盖小，跑得快的太占便宜
		* (1.0 - 0.52 * maxf(b.charge, 0))
		* (0.5 if b.numb > 0 else 1.0)
		* (0.5 if b.stuck else 1.0)
		* (1.3 if b.buff.has("chili") else 1.0)
		* (1.14 if bomb.size() and bomb.on == b.id else 1.0)
	)  # 头上顶着炮仗，跑得快一点


# 脚下多抓地，越大越能急停急转
func grip_of(b: Blob) -> float:
	return (
		8.5
		* pow(100.0 / b.m, 0.5)
		* (0.2 if arena.id == "ice" and lid <= 0 else 1.0)
		* (0.55 if lid > 0 else 1.0)
	)  # 锅盖上有油，挨一下能滑出去老远


func _wall(p: Vector2, r: float) -> Vector2:
	return Vector2(clampf(p.x, r, size.x - r), clampf(p.y, r, size.y - r))


func _bodies() -> void:
	if (
		blobs.size() > 1
		and not blobs[0].dead
		and not blobs[1].dead
		and blobs[0].air <= 0
		and blobs[1].air <= 0
	):
		_pair(blobs[0], blobs[1])
	for o in blobs:
		if o.dead or o.air > 0:
			continue
		var roll := Ult.rolling(o)
		for p in posts:
			var d: Vector2 = o.pos - p.pos
			var dl := d.length()
			var m: float = o.r() + p.r
			if dl < m and dl > 0.01:
				var n := d / dl
				o.pos = p.pos + n * m
				var vn := o.vel.dot(n)
				if roll:
					o.vel = o.vel.bounce(n)
					p.hit = 1.0
					events.append({k = "boing", pos = p.pos + n * p.r})
				elif p.k > 1.0:
					o.vel += n * (maxf(-vn, 0) * 1.0 + 620.0)
					p.hit = 1.0
					events.append({k = "boing", pos = p.pos + n * p.r})
				elif vn < 0:
					o.vel -= n * vn * 1.2
		var c := _wall(o.pos, o.r())
		var k := -1.0 if roll else -0.35
		if c.x != o.pos.x:
			o.vel.x *= k
		if c.y != o.pos.y:
			o.vel.y *= k
		if roll and c != o.pos:
			events.append({k = "bump", pos = c, v = 400.0})
		o.pos = c


func _pair(a: Blob, b: Blob) -> void:
	var v := b.pos - a.pos
	var l := v.length()
	var rr := a.r() + b.r()
	if l < rr and l > 0.01:
		var n := v / l
		var push := rr - l
		var wa := b.m / (a.m + b.m)
		a.pos -= n * push * wa
		b.pos += n * push * (1.0 - wa)
		var rel := (b.vel - a.vel).dot(n)
		if rel < 0:
			a.vel += n * rel * 1.5 * wa
			b.vel -= n * rel * 1.5 * (1.0 - wa)
			if rel < -260:
				events.append({k = "bump", pos = a.pos + n * a.r(), v = -rel})
		for q in [a, b]:
			if not coop and Ult.rolling(q) and q.ult_c <= 0:
				var o: Blob = b if q == a else a
				var w := n if q == a else -n
				q.ult_c = 0.4
				o.vel += w * (950.0 if lid <= 0 else 200.0)  # 锅盖那么小，照原样撞谁都得下锅
				q.vel = q.vel.bounce(w)
				_gain(o, 24.0, q.id, o.pos - w * o.r(), w)


# 一秒跑 120 遍，所以半径先算好存着，躺着不动的面团走近路
func _doughs(dt: float) -> void:
	var lost := false
	var bn := blobs.size()
	var br := PackedFloat64Array()
	for b in blobs:
		br.append(b.r())
	var pn := posts.size()
	var pp := PackedVector2Array()
	var pr := PackedFloat64Array()
	for p in posts:
		pp.append(p.pos)
		pr.append(p.r)
	var hot_k := exp(-0.55 * dt)
	var cold_k := exp(-3.2 * dt)
	var w := size.x
	var h := size.y
	for d in doughs:
		if d.off:
			lost = true
			continue
		d.age += dt
		if d.fly > 0:
			d.fly -= dt
			d.pos = _wall(d.pos + d.vel * dt, d.r())
			d.z = Shots.height(d) if d.fly > 0 else 0.0
			if d.fly <= 0 and _drop(d):
				d.off = true
				lost = true
			continue
		if d.z > 0:
			d.z -= dt * 620.0
			if d.z <= 0:
				d.z = 0
				events.append({k = "land", pos = d.pos, m = d.m})
				for b in blobs:
					if b.dead or b.air > 0 or b.id == d.own or d.m <= 0 or coop and d.own >= 0:
						continue
					if b.pos.distance_to(d.pos) < b.r() + d.r() * 0.5:
						_hit(b, d, Vector2.ZERO)
						if d.peach and lid > 0:  # 滚锅里天降寿桃也得顶得动人
							b.vel += (b.pos - blobs[d.own].pos).normalized() * PEACH
						d.m = 0
						br[b.id] = b.r()
				if d.own >= 0 and mobs.size():
					for q in mobs:
						if d.m <= 0 or q.pos.distance_to(d.pos) >= q.r() + d.r():
							continue
						if q.kind == "ke":
							Horde.hit(self, q, d)
						else:
							Horde.feed(self, q, d.m * d.g, Vector2.ZERO)
						d.m = 0
			if d.m <= 0:
				d.off = true
				lost = true
			continue
		if d.gold and d.hot and not d.back:
			Fury.chase(self, d, dt)
		elif not d.magic:
			d.vel *= hot_k if d.hot else cold_k
		elif d.age > 6.0:
			d.magic = false
		if d.hot and d.curl != 0:
			Shots.steer(d, dt)
		elif d.hot and d.way == "snow" and Shots.roll(self, d):
			lost = true
		# 飞得快时分几小步走，免得穿过去
		var n := maxi(1, ceili(d.vel.length() * dt / 14.0))
		var gone := false
		var dr := d.r()
		for s in n:
			var q := d.pos + d.vel * dt / n
			if q.x < dr or q.y < dr or q.x > w - dr or q.y > h - dr:
				var c := _wall(q, dr)
				d.pos = c
				if c.x != q.x:
					d.vel.x *= -1
				if c.y != q.y:
					d.vel.y *= -1
				if c != q and d.hot:
					_bounce(d, 1.0 if d.magic else 0.8)
				q = c
			else:
				d.pos = q
			if pn and posts.size() == pn:  # 掌柜就在这一步爆了的话，章鱼腿已经收走了
				for i in pn:
					var v := q - pp[i]
					var l := v.length()
					if l < pr[i] + dr and l > 0.01:
						var p: Dictionary = posts[i]
						var nn := v / l
						q = pp[i] + nn * (pr[i] + dr + 0.5)
						d.pos = q
						# 躺着的面团只挪开，不弹
						if not d.hot and d.vel.length() < 90:
							continue
						d.vel = d.vel.bounce(nn)
						d.curl = 0.0
						if p.k > 1.0:
							d.vel = d.vel.normalized() * maxf(d.vel.length() * 1.05, 700.0)
							d.hot = true
							p.hit = 1.0
							d.age = 0.0
							events.append({k = "boing", pos = d.pos})
						elif d.hot:
							_bounce(d, 0.85)
			for i in bn:
				var b := blobs[i]
				if b.dead or b.air > 0:
					continue
				if b.pos.distance_to(q) >= br[i] + dr * 0.55:
					continue
				if i == d.own and d.hot and (d.bounced == 0 and d.age < 0.5 or d.magic):
					continue
				if i == d.own and rally.size():  # 打来回：自己打出去的，碰到自己就穿过去
					continue
				# 自己人的炮不伤自己人
				if coop and d.hot and d.own >= 0 or raging and i == 1 and d.own == -2 and d.hot:
					continue
				if Ult.mouth(b):
					b.ammo = minf(b.ammo + d.m, 40.0)
					events.append({k = "eat", b = b.id, m = d.m, pos = d.pos})
					gone = true
					break
				if Ult.rolling(b):
					if d.hot:
						d.vel = d.vel.bounce((d.pos - b.pos).normalized())
						d.curl = 0.0
						if d.gold and d.own != b.id:  # 玩家把金炮撞回去，直奔他，也算还给他；掌柜撞开的就不金了
							d.back = b.id == 0
							d.gold = d.back
							if d.back:
								# 得比滚着的自己快，不然马上又追上它
								d.vel = (blobs[1].pos - d.pos).normalized() * Ult.ROLL * 1.15
						d.own = b.id
						d.age = 0.0
					continue
				if d.hot and d.own == b.id and b.ch.shot == "bounce":  # 会玩弹墙的，自己的弹回来就吃回去
					b.m += d.m
					events.append({k = "eat", b = b.id, m = d.m, pos = d.pos})
				elif d.hot:
					_hit(b, d, d.vel)
				elif d.age > 0.3 and b.fresh <= 0:
					if b.vacuum and b.charge > 0.15 and b.ammo < 40:
						b.ammo += d.m
					else:
						b.m += d.m * b.nibble
					events.append({k = "eat", b = b.id, m = d.m, pos = d.pos})
				else:
					continue
				gone = true
				br[i] = b.r()
				break
			if gone:
				break
			if not d.hot:
				continue
			# 顶丸子：炮越重顶得越远。崩出来的芝麻粒太轻，顶不动
			if ball and d.m > 1.2 and d.pos.distance_to(ball.pos) < ball.r + dr * 0.7:
				var nn := (d.pos - ball.pos).normalized()
				if d.way == "splash":
					Shots.done(self, d, null, d.vel.normalized())
				ball.vel += d.vel * d.m / 17.0
				ball.by = d.own
				events.append({k = "knock", pos = d.pos, m = d.m})
				d.vel = d.vel.bounce(nn) * 0.3
				d.pos = ball.pos + nn * (ball.r + dr)
				d.hot = false
				d.magic = false
				d.age = 0.0
				break
			if mobs.size() and d.own >= 0 and (d.own == 0 or coop):
				for m in mobs:
					if m.dead or m.pos.distance_to(d.pos) >= m.r() + dr * 0.6:
						continue
					if Horde.hit(self, m, d):
						gone = true
					break
				if gone or not d.hot:
					break
		if gone:
			d.off = true
			lost = true
		elif d.hot and not d.magic and d.vel.length() < 330:
			if d.way == "splash":
				Shots.done(self, d, null, d.vel.normalized())
			d.hot = false
			d.age = 0.0
	if lost:
		doughs.assign(doughs.filter(func(d: Dough) -> bool: return not d.off))
	# 地上太多了就让最早的那块干掉，不然满地碎渣
	var cold := 0
	var old: Dough = null
	for d in doughs:
		if not d.hot and d.z <= 0:
			cold += 1
			if old == null or d.uid < old.uid:
				old = d
	if cold > 20:
		old.m -= dt * 12
		if old.m < 0.6:
			doughs.erase(old)
	doughs.append_array(_spawn)
	_spawn.clear()


# 抛过来的砸下来了。砸到人就没了，砸空了就是地上一块面团
func _drop(d: Dough) -> bool:
	var dir := d.vel.normalized()
	var v := dir * maxf(d.vel.length(), SHOT_V * 0.92)  # 抛得近的横着走得慢，顶人的劲一样大
	if d.hot:
		events.append({k = "thud", pos = d.pos, m = d.m, b = d.own})
		if ball and d.pos.distance_to(ball.pos) < ball.r + d.r():
			ball.vel += v * d.m / 11.0  # 从上头砸下来的更有劲，补上它飞得慢
			ball.by = d.own
			events.append({k = "knock", pos = d.pos, m = d.m})
		for b in blobs:
			if b.dead or b.air > 0 or b.id == d.own or coop or Ult.rolling(b):
				continue
			if b.pos.distance_to(d.pos) >= b.r() + d.r() * 0.5 + 10:
				continue
			if Ult.mouth(b):
				b.ammo = minf(b.ammo + d.m, 40.0)
				events.append({k = "eat", b = b.id, m = d.m, pos = d.pos})
			else:
				_hit(b, d, v)
			return true
		if d.own == 0 or coop:
			for q in mobs:
				if not q.dead and q.pos.distance_to(d.pos) < q.r() + d.r():
					if Horde.hit(self, q, d):
						return true
					if not d.hot:
						break
		if d.own >= 0:
			Shots.quake(self, d)
	d.hot = false
	d.age = 0.0
	d.vel = dir * 150
	return false


func _bounce(d: Dough, k: float) -> void:
	d.bounced += 1
	d.curl = 0.0
	if d.way == "seed" or d.way == "splash" and d.bounced > d.maxb:
		Shots.done(self, d, null, d.vel.normalized())
	events.append({k = "wall", pos = d.pos, m = d.m})
	if d.own >= 0 and d.look == 4 and d.bounced <= d.maxb and blobs[d.own].ch.shot == "bounce":
		events.append({k = "ding", pos = d.pos, n = d.bounced})
	if d.magic:  # 越弹越多
		if d.bounced > d.maxb or d.own < 0:
			d.magic = false
		else:
			var to := (foe(blobs[d.own]).pos - d.pos).normalized()
			for i in 2:
				var n := Dough.new()
				uid += 1
				n.uid = uid
				n.own = d.own
				n.m = 2.2
				n.g = 1.6
				n.pos = d.pos
				n.vel = to.rotated((i - 0.5) * 0.5) * 860
				_spawn.append(n)
			return
	if d.bounced > d.maxb:
		d.vel *= 0.3
		d.hot = false
		d.gold = false
		d.age = 0.0
	else:
		d.vel *= 1.0 if d.maxb > 1 else k


func _hit(b: Blob, d: Dough, v: Vector2) -> void:
	if b.gape > 0 and d.own != b.id and not (d.gold and d.back):  # 接住了：不长肉，含在嘴里，下一炮连本带利顶回去
		var tuck := b.tuck_t > 0
		b.gape = 0
		b.tuck_t = 0.0
		b.tucked = false
		b.tuck_on = true  # “收”还按着呢，别把刚接住的又收了
		b.cool = 0.0
		b.caught = true
		b.golden = d.gold and d.own != b.id
		b.ammo = minf(b.ammo + d.m, 60.0)
		b.charge = maxf(b.charge, 0.8)
		b.heat = minf(1, b.heat + 0.2 * heat_k)
		events.append({k = "catch", b = b.id, m = d.m, pos = d.pos, tuck = tuck, gold = d.gold})
		if rally.size():
			Rally.got(self, b, tuck)
		return
	if rally.size():
		Rally.miss(self, b, d.pos, "burn")
		return
	if b.shell and d.m > 3:
		b.shell = false
		events.append({k = "shell", b = b.id, pos = d.pos})
		return
	if d.way != "":
		Shots.done(self, d, b, v.normalized())
	var foul := d.own >= 0 and d.own != b.id
	if foul and (blobs[d.own].pepper or blobs[d.own].buff.has("pepper")):
		b.numb = 0.5
	b.vel += v * d.m / b.m * 2.2 * d.kick * (1.6 if lid > 0 else 1.0)
	if d.gold and d.back and raging and b.id == 1:  # 自己的金炮被还回来，打懵了
		Fury.daze(self)
	_gain(
		b,
		(
			d.m
			* (banked(blobs[d.own], d.bounced) if foul and d.bounced > 0 else 1.0)
			* (d.g + (0.0 if calm else t * 0.016))
			* b.gain
			* (thick if b.id == 1 and not d.back and d.volley > 0 and not Fury.dazed(self) else 1.0)
			* (GILT if d.gold and d.back else 1.0)
		),
		d.own,
		d.pos,
		v.normalized(),
		d.back,
		d.bounced,
		d.volley,
		d.look if not d.gold else -1
	)
	if b.thorns and d.m > 5 and not over and not b.dead:
		b.m -= 6 if b.ch.get("thorns", false) else 3
		for i in 6:
			var dir := Vector2.from_angle(TAU * i / 6 + t)
			var s := Shots.grain(self, b.id, dir)
			s.g = 1.0
			s.pos = b.pos + dir * (b.r() + 8)
			_spawn.append(s)


# 弹过 n 次墙，多撑人几倍。青团的弹一次多一截
static func banked(b: Blob, n: int) -> float:
	var k := 1.0 + BANK * mini(n, 3) if b.ch.shot == "bounce" else 1.0
	return k + (0.5 if b.bank else 0.0)


# 长肉。打中、撞上、绝活砸到，都从这儿走
func _gain(
	b: Blob,
	g: float,
	by: int,
	pos: Vector2,
	dir := Vector2.ZERO,
	back := false,
	bounced := 0,
	vol := 0,
	look := -1
) -> void:
	if b.mob():
		Horde.feed(self, b, g, dir)
		return
	if b.dead or over or b.fresh > 0:
		return
	b.m += g * soft
	b.flash = 1.0
	b.heat = minf(1, b.heat + g * 0.0016 * heat_k)
	if by >= 0 and by != b.id:
		var a := blobs[by]
		a.heat = minf(1, a.heat + g * 0.0040 * heat_k)
		if bomb.size():
			Games.hand(self, by)
	events.append(
		{
			k = "hit",
			b = b.id,
			by = by,
			back = back,
			m = g,
			pos = pos,
			dir = dir,
			bounced = bounced,
			vol = vol,
			look = look
		}
	)
	# 憋着的时候再挨一下，直接爆
	if b.over > 0:
		_burst(b)


func _ball(dt: float) -> void:
	# 老不进，碗就慢慢变大
	var o := ball
	mouth = minf(MOUTH + 110, mouth + 3.2 * dt) if dry > 14 else mouth
	dry += dt
	if rest > 0:
		o.vel *= exp(-4 * dt)
		for b in blobs:  # 进球以后各自走回位子
			if not b.dead:
				b.pos = b.pos.lerp(seat(b.id, 2), 1 - exp(-5 * dt))
	o.vel *= exp(-0.6 * dt)
	o.vel = o.vel.limit_length(1500)
	o.pos += o.vel * dt
	o.spin += o.vel.length() * dt / o.r * (1.0 if o.vel.x >= 0 else -1.0)
	for b in blobs:
		if b.dead or b.air > 0:
			continue
		var v := o.pos - b.pos
		var l := v.length()
		var rr := o.r + b.r()
		if l < rr and l > 0.01:
			var n := v / l
			o.pos = b.pos + n * rr
			var rel := (b.vel - o.vel).dot(n)
			if rel > 0:
				o.vel += n * rel * (1.9 if Ult.rolling(b) else 1.25)
				b.vel -= n * rel * 0.25
				o.by = b.id
				if rel > 160:
					events.append({k = "knock", pos = o.pos - n * o.r, m = rel * 0.02})
	var c := size * 0.5
	var x := o.pos.y if portrait else o.pos.x
	var y := o.pos.x if portrait else o.pos.y
	var mid := c.x if portrait else c.y
	var w := 1600.0
	var in_mouth := absf(y - mid) < mouth - 14
	if in_mouth and (x < o.r or x > w - o.r):
		if (x < 0 or x > w) and rest <= 0:  # 进碗了。自己的碗在左边（竖屏在下面）
			var side := 0 if (x > w) == portrait else 1
			score[1 - side] += 1
			rest = 1.3
			dry = 0.0
			mouth = MOUTH
			events.append({k = "goal", by = 1 - side, pos = o.pos, score = score.duplicate()})
			if score[1 - side] >= goals:
				over = true
				winner = 1 - side
				events.append({k = "clear"})
				return
			o.pos = c
			o.vel = Vector2.ZERO
			for b in blobs:
				if not b.dead:
					b.vel = Vector2.ZERO
					b.charge = -1.0
					b.ult_t = 0.0
					b.air = 0.0
					b.m = lerpf(b.m, START, 0.6)
					b.over = 0.0
			doughs.assign(doughs.filter(func(d): return not d.hot))
		var lo := mid - mouth + o.r * 0.3
		var hi := mid + mouth - o.r * 0.3
		y = clampf(y, lo, hi)
		if rest <= 0:
			o.pos = Vector2(y, x) if portrait else Vector2(x, y)
	else:
		var q := _wall(o.pos, o.r)
		if q != o.pos:
			events.append({k = "wall", pos = q, m = 6.0})
		if q.x != o.pos.x:
			o.vel.x *= -0.82
		if q.y != o.pos.y:
			o.vel.y *= -0.82
		o.pos = q


func _stink(dt: float) -> void:
	for z in zones:
		z.t -= dt
		if z.has("goo"):
			continue
		var b: Blob = blobs[z.own]
		for o in rivals(b):
			if (
				o.air <= 0
				and o.fresh <= 0
				and z.t < 4.7
				and o.pos.distance_to(z.pos) < z.r + o.r() * 0.3
			):
				o.numb = maxf(o.numb, 0.12)
				if o.mob() and o.kind == "ke":
					Horde.plate(self, o, 5.0 * dt)
				elif o.mob():
					o.m += 16 * dt
					if o.m >= o.limit and o.doom <= 0:
						o.doom = 0.05
				else:
					o.m += 5.0 * dt
					o.stunk = t
					o.flash = maxf(o.flash, 0.25)
	zones = zones.filter(func(z): return z.t > 0)


# 小碟：谁先踩到归谁
func _dish(dt: float) -> void:
	dish_t -= dt
	if dish_t <= 0:
		dish_t = rng.randf_range(12, 17)
		if dishes.size() < 2:
			dishes.append(
				{
					id = DISH[rng.randi() % DISH.size()],
					pos =
					(
						spot(rng.randf_range(560, 1040), rng.randf_range(160, 740))
						if lid <= 0
						else size * 0.5 + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 200
					),
					z = 520.0,
					t = 11.0
				}
			)
	if dishes.is_empty():
		return
	for d in dishes:
		if d.z > 0:
			d.z -= dt * 620
			if d.z <= 0:
				d.z = 0.0
				events.append({k = "dish", pos = d.pos})
			continue
		d.t -= dt
		for b in blobs:
			if b.dead or b.air > 0 or d.t <= 0 or b.pos.distance_to(d.pos) > b.r() + 30:
				continue
			d.t = 0.0
			events.append({k = "got", b = b.id, id = d.id, pos = d.pos})
			match d.id:
				"shell":
					b.shell = true
				"haw":
					b.m = maxf(MINM + 10, b.m - 28)
				_:
					b.buff[d.id] = 7.0
	dishes = dishes.filter(func(d): return d.t > 0)


func _arena(dt: float) -> void:
	for p in posts:
		p.hit = maxf(0, p.hit - dt * 3)
	# 打得越久，天上掉的越多，不会没完没了
	if not calm:
		sky -= dt
	if t > 30 and not lit and not calm and not fixed:
		lit = true
		events.append({k = "fire"})
	# 谁瘦得打不动了、身边又没得捡，天上就先给他掉一块
	var poor := _broke() if sky > 0.0 and not calm else null
	if poor:
		sky = minf(sky, 0.9)
		if sky <= dt:
			var at := poor.pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(110, 190)
			var mid := size * 0.5
			if lid > 0:
				at = mid + (at - mid).limit_length(lid * 0.75)
			add_dough(_wall(at, 60), 14.0, 620.0)
			sky = 2.0
	if sky <= 0:
		sky = (
			clampf(4.6 - t * 0.085, 0.7, 4.0)
			if not fixed
			else 3.4 / rain * (0.75 if serve.size() else 1.0)
		)
		if arena.id == "feast":
			sky *= 0.6
		add_dough(
			(
				Vector2(rng.randf_range(0.18, 0.82) * size.x, rng.randf_range(0.18, 0.82) * size.y)
				if lid <= 0
				else (
					size * 0.5
					+ Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * lid * 0.8
				)
			),
			11.0 + (minf(t, 80.0) * 0.2 if not fixed else 0.0),
			720.0
		)
	var c := size * 0.5
	match arena.id:
		"susan":
			for b in blobs:
				var v := b.pos - c
				if v.length() < 270:
					b.pos += Vector2(-v.y, v.x) * 0.55 * dt
			for d in doughs:
				var v := d.pos - c
				if not d.hot and d.z <= 0 and v.length() < 270:
					d.pos = c + v.rotated(0.55 * dt)
		"sushi":
			for o in blobs:
				if o.air <= 0:
					o.pos += _belt(o.pos) * dt
			for o in mobs:
				if o.kind != "ke":
					o.pos += _belt(o.pos) * dt
			for d in doughs:
				if not d.hot and d.z <= 0:
					d.pos += _belt(d.pos) * dt
		"stove":
			for v in vents:
				v.t -= dt
				v.on = maxf(0, v.on - dt)
				if v.t <= 0:
					v.t = 5.2
					v.on = 0.5
					events.append({k = "vent", pos = v.pos})
					for b in blobs:
						var q: Vector2 = b.pos - v.pos
						if q.length() < 130 + b.r() * 0.5:
							b.vel += q.normalized() * 1150.0 * pow(100.0 / b.m, 0.4)
					for d in doughs:
						var q: Vector2 = d.pos - v.pos
						if not d.hot and d.z <= 0 and q.length() < 140:
							d.vel = (q.normalized() if q.length() > 1 else Vector2.RIGHT) * 900.0
							d.kicked(-1, d.g, 1)


func _broke() -> Blob:
	for b in blobs:
		if b.dead or b.m >= 40 or b.charge >= 0:
			continue
		var near := func(d: Dough) -> bool:
			if d.hot or d.m < 4 or d.pos.distance_squared_to(b.pos) > 90000:
				return false
			# 滚锅时压在盖子边上的够不着，去捡就掉汤里，不算有得吃
			return lid <= 0 or d.pos.distance_to(size * 0.5) < lid * 0.85
		if not doughs.any(near):
			return b
	return null


func _belt(p: Vector2) -> Vector2:
	var k := (p.x if portrait else p.y) / 900.0
	var v := 0.0
	if k > 0.12 and k < 0.36:
		v = 150.0
	elif k > 0.64 and k < 0.88:
		v = -150.0
	return Vector2(0, v) if portrait else Vector2(v, 0)


# 手机中途转向：整个场面跟着转 90 度，接着打
func turn() -> void:
	portrait = not portrait
	var w := size.x
	var h := size.y
	size = Vector2(h, w)
	var f := func(p: Vector2) -> Vector2:
		return Vector2(p.y, w - p.x) if portrait else Vector2(h - p.y, p.x)
	var g := func(v: Vector2) -> Vector2:
		return Vector2(v.y, -v.x) if portrait else Vector2(-v.y, v.x)
	for b in blobs:
		b.pos = f.call(b.pos)
		b.land = f.call(b.land)
		b.vel = g.call(b.vel)
		b.aim = g.call(b.aim)
	for d in doughs:
		d.pos = f.call(d.pos)
		d.vel = g.call(d.vel)
	for p in posts:
		p.pos = f.call(p.pos)
	for v in vents:
		v.pos = f.call(v.pos)
	for z in zones:
		z.pos = f.call(z.pos)
	for q in props:  # 面条按横屏坐标记，不用转
		if q.k != "noodle":
			q.pos = f.call(q.pos)
		if q.k == "spike":
			q.from = f.call(q.from)
			q.vel = g.call(q.vel)
	tilt = g.call(tilt)
	if dash.size():
		dash.dir = g.call(dash.dir)
	for d in dishes:
		d.pos = f.call(d.pos)
	for q in mobs:
		q.pos = f.call(q.pos)
		q.vel = g.call(q.vel)
		q.aim = g.call(q.aim)
	if ball:
		ball.pos = f.call(ball.pos)
		ball.vel = g.call(ball.vel)
	ghost.pos = size * 0.5
