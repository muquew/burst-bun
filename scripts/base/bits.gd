class_name Bits

# 手绘的图。原图在 assets/art，是 tools/art 里的脚本画的，要改图去改那边。
# 每样东西在哪张图的哪儿，记在 bits_map.gd；同一张图连着贴，几十个也只算画一次。

# 网页版分两份下，这是第二份还没到的时候（见 tools/split_pack.py）
static var late := false
static var _blank: ImageTexture
static var _kept := {}


# 平时都在，不用查；sure 是一定要去翻一下
static func has(name: String, sure := false) -> bool:
	if not late and not sure or _kept.has(name):
		return true
	return FileAccess.file_exists("res://assets/art/%s.webp" % name)


# 用到才读，读过就留着。还没下到的先给一张空的，不留着
static func tex(name: String) -> ImageTexture:
	if not _kept.has(name):
		if not has(name):
			if _blank == null:  # 要留着，没人拿着就没了，画出来是一块白
				_blank = ImageTexture.create_from_image(
					Image.create(1, 1, false, Image.FORMAT_RGBA8)
				)
			return _blank
		_kept[name] = read(name)
	return _kept[name]


static func read(name: String) -> ImageTexture:
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/%s.webp" % name))
	im.generate_mipmaps()  # 缩小了贴也不闪、不毛
	return ImageTexture.create_from_image(im)


static func use(n: CanvasItem) -> void:
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


# 贴一个小零件，at 是它的原点
static func put(
	n: CanvasItem, name: String, at: Vector2, s := 1.0, c := Color.WHITE, sq := Vector2.ONE
) -> void:
	var b: Array = BitsMap.AT[name]
	var r: Rect2 = b[1]
	var k := sq * s
	n.draw_texture_rect_region(
		tex(b[0]), Rect2(at - b[2] * k, r.size / b[3] * k), r, c, false, false
	)


# 转着贴。会占用节点的变换，画完还原
static func spin(
	n: CanvasItem, name: String, at: Vector2, a: float, s := 1.0, c := Color.WHITE
) -> void:
	n.draw_set_transform(at, a)
	put(n, name, Vector2.ZERO, s, c)
	n.draw_set_transform(Vector2.ZERO)


# 一根条：两头原样，中间裁到要的长度，不拉伸，笔触才不会走样
static func strip(n: CanvasItem, name: String, r: Rect2, c := Color.WHITE) -> void:
	var b: Array = BitsMap.AT[name]
	var q: Rect2 = b[1]
	var k: float = q.size.y / r.size.y
	var cap := minf(r.size.y * 0.7, r.size.x * 0.5)
	var t := tex(b[0])
	n.draw_texture_rect_region(
		t,
		Rect2(r.position, Vector2(cap, r.size.y)),
		Rect2(q.position, Vector2(cap * k, q.size.y)),
		c,
		false,
		false
	)
	n.draw_texture_rect_region(
		t,
		Rect2(r.end.x - cap, r.position.y, cap, r.size.y),
		Rect2(q.end.x - cap * k, q.position.y, cap * k, q.size.y),
		c,
		false,
		false
	)
	var w := r.size.x - cap * 2
	if w > 0:
		var most := q.size.x - cap * k * 2
		n.draw_texture_rect_region(
			t,
			Rect2(r.position.x + cap, r.position.y, w, r.size.y),
			Rect2(q.position.x + cap * k, q.position.y, minf(w * k, most), q.size.y),
			c,
			false,
			false
		)
