class_name Pen

# 现画的涂鸦线：线有粗细、会抖，颜色像马克笔涂的。按钮、面板这些大小不定的东西用它。
# 攒成一堆三角形，一次画完；边上带一圈渐隐，就不会有锯齿。和 tools/art/doodle.py 是同一种笔。

var p := PackedVector2Array()
var c := PackedColorArray()
var i := PackedInt32Array()
var g := RandomNumberGenerator.new()


func _init(sd := 1) -> void:
	g.seed = sd


func draw(ci: RID, at := Vector2.ZERO) -> void:
	if p.is_empty():
		return
	var q := p
	if at != Vector2.ZERO:
		q = Transform2D(0, at) * p
	RenderingServer.canvas_item_add_triangle_array(ci, i, q, c)


# 沿着线慢慢变的随机数，-1 到 1
func _noise(n: int, wave: float) -> PackedFloat32Array:
	var m := int(n / wave) + 3
	var v := PackedFloat32Array()
	for k in m:
		v.append(g.randf_range(-1, 1))
	var out := PackedFloat32Array()
	for k in n:
		var x := k / wave
		var j := int(x)
		out.append(lerpf(v[j], v[j + 1], smoothstep(0.0, 1.0, x - j)))
	return out


# 圆角方块的一圈点，每 step 一个
static func rrect(r: Rect2, rad: float, step := 9.0) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var out := PackedVector2Array()
	var q := [
		[Vector2(r.position.x + rad, r.position.y + rad), PI],
		[Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5],
		[Vector2(r.end.x - rad, r.end.y - rad), 0.0],
		[Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5],
	]
	for k in 4:
		var n := maxi(2, int(rad * PI / 2 / step) + 1)
		for j in n + 1:
			out.append(q[k][0] + Vector2.from_angle(q[k][1] + PI / 2 * j / n) * rad)
		var a := out[-1]
		var b: Vector2 = q[(k + 1) % 4][0] + Vector2.from_angle(q[(k + 1) % 4][1]) * rad
		var m := int(a.distance_to(b) / step)
		for j in range(1, m):
			out.append(a.lerp(b, float(j) / m))
	return out


# 把一圈点弄得像手画的
func shake(a: PackedVector2Array, amp: float, wave := 6.0) -> PackedVector2Array:
	var n := a.size()
	var u := _noise(n, wave)
	var v := _noise(n, wave)
	var out := PackedVector2Array()
	for k in n:
		var f := minf(1, minf(k, n - k) / 3.0)  # 头尾要接得上
		out.append(a[k] + Vector2(u[k], v[k]) * amp * f)
	return out


# 差不多直的那几段并成一段，差不到四分之一个点就看不出来。h 是每个点上的粗细，没有就不管。
# 没有显卡的机器，三角形少一半，菜单就快一倍
static func thin(a: PackedVector2Array, h := PackedFloat32Array()) -> PackedInt32Array:
	var n := a.size()
	var out := PackedInt32Array([0])
	var s := 0
	while s < n - 1:
		var e := s + 1
		while e + 1 < n and e - s < 12 and _flat(a, h, s, e + 1):
			e += 1
		out.append(e)
		s = e
	return out


static func _flat(a: PackedVector2Array, h: PackedFloat32Array, s: int, e: int) -> bool:
	for k in range(s + 1, e):
		var f := float(k - s) / (e - s)
		if a[k].distance_squared_to(a[s].lerp(a[e], f)) > 0.0625:
			return false
		if h.size() and absf(h[k] - lerpf(h[s], h[e], f)) > 0.25:
			return false
	return true


# 涂一块。形状得是鼓的，从中间看得到每一条边
func fill(a: PackedVector2Array, q: Color) -> void:
	var o := p.size()
	var n := a.size()
	var m := Vector2.ZERO
	for v in a:
		m += v
	m /= n
	p.append(m)
	c.append(q)
	var e := Color(q, 0)
	var keep := thin(a)
	for k in keep:
		var t := (a[(k + 1) % n] - a[k - 1]).normalized()
		var d := Vector2(t.y, -t.x) * 0.6
		p.append(a[k] - d)
		p.append(a[k] + d)
		c.append(q)
		c.append(e)
	n = keep.size()
	for k in n:
		var x := o + 1 + k * 2
		var y := o + 1 + (k + 1) % n * 2
		i.append_array([o, x, y, x, x + 1, y, y, x + 1, y + 1])


# 只涂外圈到 r 之间那一圈。里头反正要盖上别的颜色，涂两遍白费工夫
func ring(a: PackedVector2Array, r: Rect2, q: Color) -> void:
	var o := p.size()
	var n := a.size()
	var e := Color(q, 0)
	var keep := thin(a)
	for k in keep:
		var t := (a[(k + 1) % n] - a[k - 1]).normalized()
		var d := Vector2(t.y, -t.x) * 0.6
		p.append(a[k].clamp(r.position, r.end))
		p.append(a[k] - d)
		p.append(a[k] + d)
		c.append_array([q, q, e])
	n = keep.size()
	for k in n:
		var x := o + k * 3
		var y := o + (k + 1) % n * 3
		for z in 2:
			i.append_array([x + z, x + z + 1, y + z, y + z, x + z + 1, y + z + 1])


# 一笔，粗细会变。w 是中间多粗，taper 是两头收尖占多长
func line(a: PackedVector2Array, w: float, q: Color, taper := 0.0) -> void:
	var o := p.size()
	var n := a.size()
	var u := _noise(n, 5.0)
	var e := Color(q, 0)
	var hs := PackedFloat32Array()
	for k in n:
		var h := w * 0.5 * (1 + 0.28 * u[k])
		if taper > 0:
			var f := float(k) / (n - 1)
			h *= maxf(0.12, sqrt(clampf(minf(f, 1 - f) / taper, 0, 1)))
		hs.append(h)
	var keep := thin(a, hs)
	for k in keep:
		var t := (a[mini(k + 1, n - 1)] - a[maxi(k - 1, 0)]).normalized()
		var d := Vector2(t.y, -t.x)
		var h := hs[k]
		var s := maxf(0, h - 0.5)
		for z in [h + 0.6, s, -s, -h - 0.6]:
			p.append(a[k] + d * z)
		c.append_array([e, q, q, e])
	for k in keep.size() - 1:
		var x := o + k * 4
		for z in 3:
			i.append_array([x + z, x + z + 1, x + z + 4, x + z + 1, x + z + 5, x + z + 4])


# 两点之间拉一道，中间多几个点好抖
func dash(a: Vector2, b: Vector2, w: float, q: Color, bend := 1.2) -> void:
	var n := maxi(4, int(a.distance_to(b) / 9))
	var v := PackedVector2Array()
	for k in n + 1:
		v.append(a.lerp(b, float(k) / n))
	line(shake(v, bend), w, q, 0.25)
