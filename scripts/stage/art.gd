class_name Art
# 行头、小怪、配料、图标，都是手绘的图（tools/art/things.py），这里只管贴在哪、多大。

const HEADS := ["qingtuan", "shoutao", "liulian", "takoyaki"]  # 自己头上（寿桃在底下）长着东西的
const DIM := Color(0.45, 0.38, 0.42)


# 戴在头上：rad 是身体半径，图上是 96
static func hat(
	n: CanvasItem, id: String, rad: float, rot := 0.0, at := Vector2.ZERO, c := Color.WHITE
) -> void:
	if rot == 0:
		Bits.put(n, "things_hat_" + id, at, rad / 96, c)
	else:
		Bits.spin(n, "things_hat_" + id, at, rot, rad / 96, c)


# 柜子里还没到手的，画个影子摆在格子当中
static func ghost(n: CanvasItem, id: String, at: Vector2, side: float) -> void:
	var b: Array = BitsMap.AT["things_hat_" + id]
	var sz: Vector2 = b[1].size / b[3]
	var k := minf(1.0, side / maxf(sz.x, sz.y))
	Bits.put(n, "things_hat_" + id, at + (b[2] - sz * 0.5) * k, k, Color(0.5, 0.34, 0.28))


# 一颗光溜溜的团子，要什么色染什么色
static func bun(n: CanvasItem, at: Vector2, rad: float, skin: Color, face := true) -> void:
	Bits.put(n, "things_bun", at, rad / 60, skin)
	if face:
		Bits.put(n, "things_bunface", at, rad / 60)


# 配料。dish 为真时垫一只小碟，r 是碟子的半径
static func add(n: CanvasItem, id: String, c: Vector2, r: float, dish := true) -> void:
	if dish:
		Bits.put(n, "things_saucer", c, r / 62)
	Bits.put(n, "things_add_" + id, c, r / 62)


static func mob(n: CanvasItem, q: Sim.Mob, time: float) -> void:
	var r := q.r()
	var f := 0  # 0 平常 1 害怕 2 张嘴扑人
	if q.fat > 0.55 or q.doom > 0:
		f = 1
	elif q.charge >= 0 or q.fuse > 0:
		f = 2
	elif q.kind in ["xiao", "tang"] and q.came and q.vel.length() > 60:
		f = 2 if fposmod(q.t + q.uid * 0.3, 2.2) < 0.7 else 0
	var hop := absf(sin(q.t * 9 + q.uid)) * 7 * clampf(q.vel.length() / 150, 0, 1)
	var sq := 1 + 0.09 * sin(q.t * 18 + q.uid) * clampf(q.vel.length() / 150, 0, 1)
	var j := Vector2(sin(time * 61 + q.uid), cos(time * 53 + q.uid)) * 4 * q.fat
	if q.fuse > 0:
		sq = 1 + 0.16 * sin(time * 40)
	var m := Color(1, 1, 1).lerp(Color(1, 0.5, 0.42), q.fat * 0.8) * (1 + q.flash * 0.5)
	m.a = 1.0
	if q.fuse > 0 and fmod(time, 0.16) < 0.08:
		m = Color(1.7, 1.3, 1)
	n.draw_set_transform(
		q.pos + j - Vector2(0, hop), clampf(q.vel.x / 900, -0.25, 0.25), Vector2(sq, 2 - sq)
	)
	Bits.put(n, "things_mob_%s%d" % [q.kind, f], Vector2.ZERO, r / 60, m)
	n.draw_set_transform(Vector2.ZERO)
	if q.kind == "gai":  # 锅盖，正面朝着他防的那边
		Bits.spin(
			n,
			"things_lid",
			q.pos + q.aim * r * 0.92 - Vector2(0, hop),
			q.aim.angle(),
			r * 0.95 / 60
		)
