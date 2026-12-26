class_name Logo
extends Control
# 标题两个字：“爆”字自己一直在憋，憋到顶就炸一下再长回来。
var t := 0.0
var bits: Array = []
var k := 1.0
var sz := 260.0
var crumbs := Node2D.new()

func _ready() -> void: Ink.use(crumbs); add_child(crumbs); crumbs.draw.connect(func(): for b in bits: Ink.dot(crumbs, b[0], b[2] * minf(1, b[3] * 3) + 3, UI.INK); Ink.dot(crumbs, b[0], b[2] * minf(1, b[3] * 3), Color("ff7a2e")))

func _process(dt: float) -> void:
	var was := fmod(t, 4.2); t += dt; var now := fmod(t, 4.2)
	if now < was:
		for i in 26: var a := randf() * TAU; bits.append([Vector2(sz * .55, 0), Vector2.from_angle(a) * randf_range(200, 760), randf_range(5, 16), randf_range(.4, .9)])
		k = .3
	var goal := 1.0 + .34 * pow(clampf((now - 1.2) / 3.0, 0, 1), 2)
	k = lerpf(k, goal, 1 - exp(-9 * dt))
	for b in bits: b[1] += Vector2(0, 1300) * dt; b[0] += b[1] * dt; b[3] -= dt
	bits = bits.filter(func(b): return b[3] > 0); queue_redraw(); crumbs.queue_redraw()

func _glyph(s: String, at: Vector2, sc: Vector2, rot: float, c: Color) -> void:
	var f := UI.font; var z := int(sz); var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x; var p := Vector2(-w * .5, sz * .36)
	draw_set_transform(at + Vector2(0, sz * .05), rot, sc); draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(sz * .2), UI.INK)
	draw_set_transform(at, rot, sc); draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(sz * .2), UI.INK); draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(sz * .055), Color.WHITE); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c); draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var hot := clampf((k - 1) / .3, 0, 1); var j := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * hot * hot * 7
	_glyph("撑", Vector2(-sz * .54, 0), Vector2(1 + sin(t * 2) * .025, 1 - sin(t * 2) * .025), -.05, UI.PAPER)
	_glyph("爆", Vector2(sz * .54, 0) + j, Vector2(k, k), .05 + j.x * .004, UI.YOLK.lerp(Color("ff3f22"), hot))
