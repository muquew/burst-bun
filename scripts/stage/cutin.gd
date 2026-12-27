class_name Cutin
extends Control
# 放绝活时横插进来的一条特写：大脸、招名、速度线。舞台这时正好停住半秒。
const LIFE := 0.74
var t := 9.0
var side := 0
var tone := Color.RED
var word := ""
var v: BlobView
var strip := Control.new()
var txt := Control.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	clip_contents = false
	for n in [strip, txt]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(n)
	strip.draw.connect(_strip)
	txt.draw.connect(_word)


func show_ult(ch: Dictionary, hat: String, s: int) -> void:
	if v:
		v.queue_free()
	v = BlobView.new().init(ch)
	v.hat = hat
	v.rd = 120
	v.spit = 1.0
	v.joy = 1.0
	v.aim = Vector2(0.6 if s == 0 else -0.6, 0.1)
	add_child(v)
	move_child(v, 1)
	t = 0
	side = s
	tone = ch.skin.lerp(UI.RED if s == 0 else Color("3a2a6a"), 0.55).darkened(0.12)
	word = ch.ult
	visible = true
	txt.queue_redraw()
	_place()


# 字号固定，放不下就整个缩小：换字号要重描一遍字形，放招那一下会卡
func _word() -> void:
	var k := minf(
		1,
		(
			size.x
			* (0.56 if size.x > size.y else 0.68)
			/ UI.font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 170).x
		)
	)
	txt.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	UI.text(txt, Vector2(0, 58), word, 170, UI.YOLK, 0, 0.2)


func _strip() -> void:
	var w := size.x * 1.3
	var h := 300.0
	strip.draw_rect(Rect2(-w / 2, -h / 2 - 14, w, h + 28), UI.INK)
	strip.draw_rect(Rect2(-w / 2, -h / 2, w, h), UI.YOLK)
	strip.draw_rect(Rect2(-w / 2, -h / 2 + 12, w, h - 24), tone)
	for i in 16:
		var y := -h / 2 + 24 + fposmod(i * 97.0, h - 48)
		var x := fposmod(i * 271.0 + t * 2600 * (1 if side == 0 else -1), w) - w / 2
		strip.draw_rect(Rect2(x, y, 160 + 23 * (i % 7), 5 + i % 4 * 2), Color(1, 1, 1, 0.24))


func _place() -> void:
	var a := 1 - pow(1 - clampf(t / 0.13, 0, 1), 3)
	var z := clampf((t - LIFE + 0.16) / 0.16, 0, 1)
	var d := 1.0 if side == 0 else -1.0
	var c := Vector2(size.x / 2, size.y * 0.46)
	var port := size.y > size.x
	strip.position = c
	strip.rotation = -0.07
	strip.scale = Vector2(1, maxf(0.001, a * (1 - z)))
	strip.queue_redraw()
	var off := size.x * 0.34 if not port else size.x * 0.3
	v.position = (
		c
		+ Vector2(
			-d * (off + (1 - a) * size.x * 0.7 - z * size.x * 1.4 - t * 40), 20 + d * off * 0.07
		)
	)
	v.rotation = -0.07 * d
	v.animate(get_process_delta_time(), 165.0 if not port else 130.0)
	txt.position = (
		c
		+ Vector2(
			(
				d
				* (
					(size.x * 0.1 if not port else size.x * 0.115)
					+ (1 - a) * size.x * 0.9
					- z * size.x * 1.4
					+ t * 60
				)
			),
			0
		)
	)
	txt.rotation = -0.07
	txt.scale = Vector2.ONE * (1.0 if not port else 0.72)


func _process(dt: float) -> void:
	if not visible:
		return
	t += minf(dt, 0.05)
	if t >= LIFE:
		visible = false
		return
	_place()
