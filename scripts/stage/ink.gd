class_name Ink
# 省力的画笔。Godot 自带的 draw_circle、draw_arc 每画一下都要在显卡里新建一块几何，
# 每帧几百下，手机和网页就卡。这里全部改成贴同一张小白图，形状交给 shaders/ink.gdshader，几百个合成一次画完。
# 用法：先 Ink.use(节点)，再在它的 draw 里调这些函数。这种节点上不能写字，字要另放一个节点。
enum { DOT, ARC, BOX, SOFT, BEAD, DOUGH, GOO, TAIL, TRI }

const HATS := [
	"qingtuan",
	"shoutao",
	"liulian",
	"takoyaki",
	"tangyuan",
	"chef",
	"flower",
	"shades",
	"band",
	"scarf",
	"duck",
	"balloon",
	"lid",
	"ingot",
	"lantern",
	"cracker",
	"scallion",
	"tiger",
	"crown",
	"tanghulu",
	"mill",
	"horns",
	"halo",
	"wok",
]
const HR := 96.0  # 图上一个团子的半径
const HC := Vector2(264, 356)  # 一格多大，头心在 (132, 236)
const HO := Vector2(132, 236)

static var tex: ImageTexture
static var mat: ShaderMaterial
static var noise: ImageTexture  # 随机格子，别的着色器查它，不用自己一遍遍算
static var sheet: SubViewport  # 行头和头顶的叶子，开场画一次，之后只贴图
static var lay: CanvasItemMaterial  # 贴 SubViewport 里画好的图要用它，不然边上发黑


static func setup(host: Node) -> void:
	if tex == null:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		tex = ImageTexture.create_from_image(im)
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/ink.gdshader")
		lay = CanvasItemMaterial.new()
		lay.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		var g := RandomNumberGenerator.new()
		g.seed = 7
		var q := PackedInt32Array()
		q.resize(16384)
		for i in 16384:
			q[i] = g.randi()
		noise = ImageTexture.create_from_image(
			Image.create_from_data(256, 256, false, Image.FORMAT_R8, q.to_byte_array())
		)
	sheet = SubViewport.new()
	sheet.size = Vector2i(int(HC.x) * 7, int(HC.y) * 4)
	sheet.transparent_bg = true
	sheet.set("disable_3d", true)
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(sheet)
	for i in HATS.size():
		var n := Node2D.new()
		n.position = Vector2(i % 7, i / 7) * HC + HO
		sheet.add_child(n)
		var id: String = HATS[i]
		n.draw.connect(
			func():
				if i < 5:
					Art.head(n, id, HR)
				else:
					Art.hat(n, id, HR, 0.0)
		)


static func use(n: CanvasItem) -> void:
	n.material = mat


static func hat(n: CanvasItem, id: String, rad: float, rot := 0.0, at := Vector2.ZERO) -> void:
	var i := HATS.find(id)
	var s := rad / HR
	n.draw_set_transform(at, rot, Vector2(s, s))
	n.draw_texture_rect_region(
		sheet.get_texture(), Rect2(-HO, HC), Rect2(Vector2(i % 7, i / 7) * HC, HC)
	)
	n.draw_set_transform(Vector2.ZERO)


static func put(n: CanvasItem, r: Rect2, kind: int, c: Color, a := 0, b := 0) -> void:
	n.draw_texture_rect_region(
		tex, r, Rect2(kind + 16 * a + 0.25, b + 0.25, 0.5, 0.5), c, false, false
	)


static func dot(n: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	n.draw_texture_rect_region(
		tex, Rect2(p.x - r, p.y - r, r * 2, r * 2), Rect2(0.25, 0.25, 0.5, 0.5), c, false, false
	)


static func ell(n: CanvasItem, p: Vector2, r: Vector2, c: Color) -> void:
	n.draw_texture_rect_region(
		tex, Rect2(p - r, r * 2), Rect2(0.25, 0.25, 0.5, 0.5), c, false, false
	)


static func ring(n: CanvasItem, p: Vector2, r: float, w: float, c: Color) -> void:
	var o := r + w * 0.5
	put(n, Rect2(p.x - o, p.y - o, o * 2, o * 2), ARC, c, clampi(roundi(w / o * 250), 1, 250), 180)


# 会占用节点的变换，画完还原
static func arc(
	n: CanvasItem, p: Vector2, r: float, a0: float, a1: float, w: float, c: Color
) -> void:
	var o := r + w * 0.5
	n.draw_set_transform(p, (a0 + a1) * 0.5)
	put(
		n,
		Rect2(-o, -o, o * 2, o * 2),
		ARC,
		c,
		clampi(roundi(w / o * 250), 1, 250),
		clampi(roundi(rad_to_deg(absf(a1 - a0) * 0.5)), 0, 180)
	)
	n.draw_set_transform(Vector2.ZERO)


# 同上
static func line(n: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var v := b - a
	var l := v.length()
	n.draw_set_transform(a, v.angle())
	put(n, Rect2(0, -w * 0.5, l, w), BOX, c)
	n.draw_set_transform(Vector2.ZERO)


# 两头圆的条
static func pill(n: CanvasItem, r: Rect2, c: Color) -> void:
	var h := r.size.y
	var q := minf(h * 0.5, r.size.x * 0.5)
	n.draw_texture_rect_region(
		tex, Rect2(r.position, Vector2(q, h)), Rect2(0.25, 0.25, 0.25, 0.5), c, false, false
	)
	n.draw_texture_rect_region(
		tex, Rect2(r.end.x - q, r.position.y, q, h), Rect2(0.5, 0.25, 0.25, 0.5), c, false, false
	)
	if r.size.x > h:
		n.draw_texture_rect_region(
			tex,
			Rect2(r.position.x + q, r.position.y, r.size.x - q * 2, h),
			Rect2(0.499, 0.25, 0.002, 0.5),
			c,
			false,
			false
		)
