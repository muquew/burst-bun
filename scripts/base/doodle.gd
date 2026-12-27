class_name Doodle
extends StyleBox

# 手画的框：抖抖的墨边、马克笔的底、右下角排线、左上角一道亮。按钮和面板都是它。

static var _kept := {}  # 同样大小同样颜色的只算一次

var bg := Color.WHITE
var rad := 26.0
var drop := 9.0  # 底下那道厚边
var edge := 6.0
var ink := Color("3a1712")
var plain := false  # 大面板上不排线


func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 4 or r.size.y < 4:
		return
	var key := [r.size, bg, rad, drop, edge, ink, plain]
	if not _kept.has(key):
		if _kept.size() > 400:
			_kept.clear()
		_kept[key] = _make(r.size)
	_kept[key].draw(ci, r.position)


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO


func _make(sz: Vector2) -> Pen:
	var q := Pen.new(int(sz.x * 7 + sz.y * 13 + rad))
	var amp := clampf(minf(sz.x, sz.y) * 0.018, 0.7, 1.9)
	var rim := q.shake(Pen.rrect(Rect2(Vector2.ZERO, sz), rad), amp)
	var r := Rect2(edge, edge, sz.x - edge * 2, sz.y - edge * 2 - drop)
	var ir := maxf(3, rad - edge)
	var hole := r.grow(-minf(ir, minf(r.size.x, r.size.y) * 0.5) * 0.3 - 4)
	if bg.a < 0.99 or hole.size.x < 4 or hole.size.y < 4:
		q.fill(rim, ink)
	else:
		q.ring(rim, hole, ink)
	if r.size.x < 4 or r.size.y < 4:
		return q
	q.fill(q.shake(Pen.rrect(r, ir), amp * 0.8), bg)
	if bg.a < 0.99:
		return q
	var dk := bg.lerp(Color("5a1a14"), 0.42)
	var lt := bg.lerp(Color.WHITE, 0.62)
	# 马克笔的一道一道，斜着涂的
	var u := 0.0
	while u < r.size.x + r.size.y * 0.5 and not plain:
		u += q.g.randf_range(34, 78)
		var x := r.position.x + u
		var a := Vector2(x, r.position.y + 5)
		var b := Vector2(x - r.size.y * 0.5, r.end.y - 5)
		if b.x > r.position.x + ir * 0.6 and a.x < r.end.x - ir * 0.6:
			q.dash(a, b, q.g.randf_range(7, 15), Color(dk, 0.07), 0.6)
	# 底边和右下角的排线
	var h := minf(r.size.y * 0.24, 15.0)
	var x0 := r.position.x + ir + 6
	var gap := 8.5
	if not plain:
		q.dash(
			Vector2(r.position.x + ir, r.end.y - 3.5),
			Vector2(r.end.x - ir * 0.7, r.end.y - 3.5),
			4,
			Color(dk, 0.5)
		)
		var n := int(clampf(r.size.x * 0.3, 26, 110) / gap)
		for k in n:
			var x := r.end.x - ir * 0.75 - k * gap
			if x - h < x0:
				break
			var f := 1.0 - float(k) / n
			q.dash(
				Vector2(x, r.end.y - 5),
				Vector2(x + h * 0.7 * f, r.end.y - 5 - h * f),
				2.2,
				Color(dk, 0.6),
				0.4
			)
	if bg.get_luminance() < 0.2 or sz.y < 24:  # 深色的木牌不反光，细条上画了像脏点
		return q
	# 左上角一道亮，后头跟一个点
	var w := clampf(r.size.x * 0.22, 12, 64)
	var y := r.position.y + minf(7.5, r.size.y * 0.16)
	q.dash(
		Vector2(r.position.x + ir * 0.8, y),
		Vector2(r.position.x + ir * 0.8 + w, y),
		4.2,
		Color(lt, 0.95),
		0.5
	)
	q.dash(
		Vector2(r.position.x + ir * 0.8 + w + 7, y),
		Vector2(r.position.x + ir * 0.8 + w + 13, y),
		4,
		Color(lt, 0.95),
		0.2
	)
	return q
