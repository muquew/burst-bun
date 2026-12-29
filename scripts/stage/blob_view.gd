class_name BlobView
extends Node2D
# 一个团子的样子：脚、身体（着色器）、脸。只读 Sim.Blob，不改规则。

const BODY := preload("res://shaders/blob.gdshader")
const PAT := {
	tuanzi = 0,
	tangyuan = 1,
	baozi = 2,
	takoyaki = 3,
	qingtuan = 4,
	maqiu = 5,
	liulian = 6,
	shoutao = 7,
}
# 平常那张脸：眼、眉、嘴。没写眉毛的平时不皱
const LOOK := {
	tuanzi = {eye = "dot", brow = "", mouth = "w"},  # 老实
	tangyuan = {eye = "lash", brow = "", mouth = "smirk"},  # 机灵
	baozi = {eye = "lid", brow = "thick", mouth = "flat"},  # 稳
	takoyaki = {eye = "dot", brow = "cocky", mouth = "fang"},  # 爱闹
	qingtuan = {eye = "calm", brow = "", mouth = "smile"},  # 不急
	maqiu = {eye = "big", brow = "", mouth = "wave"},  # 一碰就炸
	liulian = {eye = "glare", brow = "angry", mouth = "teeth"},  # 横
	shoutao = {eye = "dot", brow = "long", mouth = "beard"},  # 老寿星
}
var ch: Dictionary
var body := ColorRect.new()
var face := Node2D.new()
var feet := Node2D.new()
var cap := Node2D.new()
var mat := ShaderMaterial.new()
var amp := Vector4.ZERO
var ampv := Vector4.ZERO
var pha := Vector4(0, 1, 2, 3)
var rd := 62.0
var rv := 0.0
var fat := 0.0
var over := 0.0
var charge := -1.0
var aim := Vector2.RIGHT
var vel := Vector2.ZERO
var spit := 0.0
var ouch := 0.0
var gulp := 0.0
var joy := 0.0
var walk := 0.0
var time := 0.0
var blink := 2.0
var hop := 0.0
var hat := ""  # 戴着什么行头
var gape := 0.0  # 张大嘴等着接
var hot := false  # 火候到了
var full := false  # 嘴里含着刚接住的
var bare := false  # 壳没了，见 bald
var rest := false  # 这一帧不用重画，见 Stage.spare


func init(c: Dictionary) -> BlobView:
	ch = c
	mat.shader = BODY
	body.material = mat
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.set_shader_parameter("skin", c.skin)
	mat.set_shader_parameter("fillc", c.fillc)
	mat.set_shader_parameter("pat", PAT[c.id])
	mat.set_shader_parameter("noise", Ink.noise)
	Ink.use(feet)
	Ink.use(face)
	for n in [feet, body, cap, face]:
		add_child(n)
	feet.draw.connect(_feet)
	cap.draw.connect(_cap)
	face.draw.connect(_face)
	return self


# 接着另一个的样子往下动，看不出换过
func like(o: BlobView) -> void:
	for k in ["amp", "ampv", "pha", "rd", "rv", "time", "blink", "aim", "fat"]:
		set(k, o.get(k))


# 榴莲酥把壳甩了，光溜溜的
func bald() -> void:
	bare = true
	mat.set_shader_parameter("pat", 0)


# 没收服的、影子里的，整个压暗
func tint(c: Color) -> void:
	mat.set_shader_parameter("tint", c)
	for n in [feet, cap, face]:
		n.modulate = c


func kick(dir: Vector2, k: float) -> void:
	var a := dir.angle()
	pha = Vector4(PI / 2 - 2 * a, PI / 2 - 3 * a, PI / 2 - 4 * a, PI / 2 - 5 * a)
	ampv += Vector4(-3.4, 2.2, -1.5, 1.0) * k


func sync(b: Sim.Blob, dt: float, r: float) -> void:
	position = b.pos
	fat = b.fat
	over = clampf(b.over / b.hold_t, 0, 1)
	charge = b.charge
	aim = aim.slerp(b.aim, 1 - exp(-18 * dt)) if aim.dot(b.aim) > -0.99 else b.aim
	vel = b.vel
	gape = 1.0 if b.gape > 0 else maxf(0, gape - dt * 6)
	full = b.caught
	animate(dt, r)
	mat.set_shader_parameter("flash", b.flash)


func animate(dt: float, r: float) -> void:
	time += dt
	dt = minf(dt, 0.033)
	rv += ((r - rd) * 260.0 - rv * 15.0) * dt
	rd = maxf(8, rd + rv * dt)
	var w := Vector4(180, 260, 360, 480)
	ampv -= (amp * w + ampv * 6.5) * dt
	amp += ampv * dt
	amp = amp.clamp(Vector4(-0.17, -0.1, -0.07, -0.05), Vector4(0.17, 0.1, 0.07, 0.05))
	spit = maxf(0, spit - dt * 4)
	ouch = maxf(0, ouch - dt * 1.7)
	gulp = maxf(0, gulp - dt * 3)
	blink -= dt
	if blink < -0.12:
		blink = randf_range(1.6, 4.5)
	walk += vel.length() * dt * 0.03
	var sp := vel.length()
	var sq := vel.normalized() * clampf(sp / 2600.0, 0, 0.2)
	var breathe := sin(time * (2.4 + fat * 3)) * (0.012 + 0.012 * fat)
	if charge >= 0:
		sq = aim * -0.13 * charge
	if spit > 0:
		sq += aim * 0.2 * spit
	var rr := rd * (1.0 + breathe + (0.05 * charge if charge > 0 else 0.0))
	var o := Vector2(0, -absf(sin(walk)) * rd * 0.06 - hop)
	if over > 0:
		o += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2 + 6 * over)
	body.size = Vector2.ONE * rr * 3
	body.position = -body.size * 0.5 + o
	face.position = o
	cap.position = o
	var at := 3 if hat == "shades" else 2  # 墨镜压在脸上，别的在脸后头
	if cap.get_index() != at:
		move_child(cap, at)
	mat.set_shader_parameter("px", rr)
	mat.set_shader_parameter("time", time)
	mat.set_shader_parameter("fat", fat)
	mat.set_shader_parameter("over", over)
	mat.set_shader_parameter("sq", sq)
	mat.set_shader_parameter("wob", amp)
	mat.set_shader_parameter("wph", pha)
	if rest:  # 位置照样每帧跟着走，只是表情晚一帧换
		return
	face.queue_redraw()
	feet.queue_redraw()
	cap.queue_redraw()


func _feet() -> void:
	var c: Color = ch.skin.darkened(0.28)
	var s := sin(walk * 1.0)
	for k in [-1, 1]:
		var p := Vector2(k * rd * 0.4, rd * 0.86 + k * s * rd * 0.07)
		var r := Vector2(1, 0.72) * rd * 0.21
		Ink.ell(feet, p, r + Vector2(3, 3), Ink.EDGE)
		Ink.ell(feet, p, r - Vector2.ONE, c)


# 头上长的和戴的，都是现成的图
func _cap() -> void:
	var sw := sin(time * 2.4)
	# 章鱼烧戴上高帽子，木鱼花会从两边支出来，像兔耳朵，就先收着
	var tucked: bool = ch.id == "takoyaki" and not hat in ["", "shades", "scarf", "band"]
	if Art.HEADS.has(ch.id) and not bare and not tucked:
		Art.hat(cap, ch.id, rd, sw * 0.03 if ch.id == "takoyaki" else 0.0)
	if hat != "":
		Art.hat(
			cap,
			hat,
			rd,
			(
				0.0
				if hat in ["shades", "band", "scarf", "tiger"]
				else sw * (0.05 if hat in ["balloon", "tanghulu"] else 0.02)
			),
			Vector2(aim.x * 0.30, aim.y * 0.22 - 0.03) * rd if hat == "shades" else Vector2.ZERO
		)


func _face() -> void:
	var n := face
	var rad := rd * 1.17  # 五官画大一点，对局里人小也看得清
	var o := Vector2(aim.x * 0.28, aim.y * 0.21 - 0.02) * rd
	var turn := 1.0 - absf(aim.x) * 0.16
	var ink := (
		Color("1c0a0a")
		if fat > 0.55
		else Color("2b1412") if ch.skin.get_luminance() > 0.3 else Color("1c0d0c")
	)
	# 腮红；蓄力时腮帮子鼓起来
	var puff := maxf(charge, 0) if not full else 1.25
	var pc: Color = ch.skin.lerp(ch.cheek, 0.35).lightened(0.08)
	var cc := Color(ch.cheek, 0.75)
	for k in [-1, 1]:
		var cp := o + Vector2(k * 0.43 * turn, 0.13) * rad
		if puff > 0:
			Ink.ell(
				n,
				cp + Vector2(k * 0.03, 0.02) * rad,
				Vector2(0.17, 0.16) * rad * (0.7 + puff * 0.7),
				pc
			)
			Ink.ell(n, cp, Vector2(0.115, 0.075) * rad * (1 + puff * 0.7), cc)
		else:  # 三道斜杠
			for j in 3:
				var q := cp + Vector2((j - 1) * 0.075, 0) * rad
				var v := Vector2(0.022, -0.055) * rad
				Ink.line(n, q - v, q + v, maxf(2.0, 0.036 * rad), cc)
	var scared := maxf(over, clampf((fat - 0.55) * 2.2, 0, 1))
	var shut := blink < 0 and over <= 0
	for k: int in [-1, 1]:
		var e := o + Vector2(k * 0.235 * turn, -0.06) * rad
		if ouch > 0.45 or joy > 0:  # > <  或者 ^ ^
			var s := 0.1 * rad
			var wd := maxf(2.5, 0.05 * rad)
			if joy > 0:
				Ink.arc(n, e + Vector2(0, s * 0.5), s * 1.05, PI * 1.12, PI * 1.88, wd, ink)
			else:
				var q := e + Vector2(-k * s * 0.7, 0)
				Ink.line(n, q, e + Vector2(k * s, -s * 0.8), wd, ink)
				Ink.line(n, q, e + Vector2(k * s, s * 0.8), wd, ink)
		elif shut:
			Ink.line(
				n,
				e - Vector2(0.09 * rad, 0),
				e + Vector2(0.09 * rad, 0),
				maxf(2.5, 0.045 * rad),
				ink
			)
		elif scared > 0.25:  # 眼珠子瞪出来
			var er := rad * (0.135 + 0.055 * scared)
			Ink.dot(n, e, er + rad * 0.016, ink)
			Ink.dot(n, e, er, Color.WHITE)
			Ink.dot(n, e + aim * er * 0.35, er * lerpf(0.62, 0.3, scared), ink)
			Ink.dot(n, e + aim * er * 0.35 - Vector2(0.2, 0.25) * er * 0.5, er * 0.13, Color.WHITE)
		else:
			_eye(e, k, rad, ink)
		# 眉毛：蓄力时皱起来，胖了变八字
		if puff > 0.1 or scared > 0.3:
			var t: float = (0.35 if scared > 0.3 else -0.5) * k
			var bp := e + Vector2(0, -0.215 - scared * 0.03) * rad
			var bd := Vector2(cos(t), sin(t)) * 0.09 * rad
			Ink.line(n, bp - bd, bp + bd, maxf(2.5, 0.05 * rad), ink)
		elif ouch <= 0.45 and joy <= 0:
			_brow(e, k, rad, ink)
	if ch.id == "tuanzi":  # 脑门上点个红点
		Ink.dot(n, o + Vector2(0, -0.44) * rad, 0.085 * rad, Color("d8371f"))
		Ink.dot(n, o + Vector2(-0.02, -0.465) * rad, 0.026 * rad, Color(1, 1, 1, 0.55))
	var m := o + Vector2(0, 0.185) * rad
	if gape > 0.3 and spit <= 0:
		Ink.ell(n, m, Vector2(0.19, 0.2) * rad * gape, ink)
		Ink.ell(n, m + Vector2(0, 0.07) * rad, Vector2(0.13, 0.09) * rad * gape, Color("d2434a"))
	elif spit > 0:
		Ink.ell(n, m, Vector2(0.12, 0.13) * rad * (0.6 + spit), ink)
		Ink.ell(
			n, m + Vector2(0, 0.05) * rad, Vector2(0.07, 0.05) * rad * (0.6 + spit), Color("d2434a")
		)
	elif puff > 0:
		Ink.ell(n, m, Vector2(0.045, 0.04) * rad, ink)
	elif over > 0:  # 咬牙憋着
		var h := Vector2(0.19, 0.07) * rad
		var g := Vector2.ONE * rad * 0.018
		Ink.put(n, Rect2(m - h - g, (h + g) * 2), Ink.BOX, ink)
		Ink.put(n, Rect2(m - h, h * 2), Ink.BOX, Color.WHITE)
		var wd := maxf(1.5, 0.02 * rad)
		for i in 4:
			Ink.put(
				n,
				Rect2(m.x + lerpf(-h.x, h.x, (i + 1) / 5.0) - wd * 0.5, m.y - h.y, wd, h.y * 2),
				Ink.BOX,
				ink
			)
	elif ouch > 0:
		Ink.ell(n, m, Vector2(0.085, 0.1) * rad, ink)
	elif joy > 0 or gulp > 0:
		Ink.dot(n, m - Vector2(0, 0.02 * rad), 0.1 * rad, ink)
		Ink.ell(n, m + Vector2(0, 0.025) * rad, Vector2(0.06, 0.04) * rad, Color("e4555c"))
	elif scared > 0.3:
		var a := m + Vector2(-0.13 * rad, 0)
		var wd := maxf(2.5, 0.045 * rad)
		for i in 6:
			var b := (
				m
				+ Vector2(lerpf(-0.13, 0.13, (i + 1) / 6.0), sin(i * 2.6 + time * 9) * 0.022) * rad
			)
			Ink.line(n, a, b, wd, ink)
			a = b
	else:
		_mouth(m, rad, ink)
	if ch.id == "shoutao" and over <= 0:
		_beard(m, rad)
	if scared > 0.3:  # 汗
		for i in 3:
			var ph := fposmod(time * 1.4 + i * 0.37, 1.0)
			var a := -PI / 2 + (i - 1) * 0.85
			Ink.ell(
				n,
				Vector2.from_angle(a) * rd * (1.0 + ph * 0.45) + Vector2(0, ph * ph * rad * 0.35),
				Vector2(0.045, 0.065) * rad,
				Color(0.55, 0.85, 1, 1 - ph)
			)


# 平时的眼睛，一人一个样
func _eye(e: Vector2, k: int, rad: float, ink: Color) -> void:
	var n := face
	match LOOK[ch.id].eye:
		"lash":  # 眼尾一挑
			Ink.ell(n, e, Vector2(0.09, 0.125) * rad, ink)
			for j in 2:
				var q := e + Vector2(k * 0.07, -0.05 - j * 0.045) * rad
				Ink.line(n, q, q + Vector2(k * 0.085, -0.05) * rad, maxf(2.0, 0.036 * rad), ink)
			_glint(e, rad)
		"lid":  # 眼皮耷拉一半
			Ink.ell(n, e + Vector2(0, 0.015) * rad, Vector2(0.095, 0.1) * rad, ink)
			Ink.dot(n, e + Vector2(-0.03, 0.03) * rad, 0.026 * rad, Color.WHITE)
			var lid := Rect2(e + Vector2(-0.12, -0.13) * rad, Vector2(0.24, 0.11) * rad)
			Ink.put(n, lid, Ink.BOX, _skin_now())
			var h := Vector2(0.115 * rad, 0)
			var y := e + Vector2(0, -0.022) * rad
			Ink.line(n, y - h, y + h, maxf(2.2, 0.042 * rad), ink)
		"calm":  # 眯成一道弯
			Ink.arc(
				n,
				e + Vector2(0, -0.06) * rad,
				0.115 * rad,
				0.45,
				PI - 0.45,
				maxf(2.6, 0.052 * rad),
				ink
			)
		"big":  # 瞪得溜圆，眼珠子小
			Ink.dot(n, e, 0.142 * rad, ink)
			Ink.dot(n, e, 0.118 * rad, Color.WHITE)
			Ink.dot(n, e + aim * 0.035 * rad, 0.066 * rad, ink)
			Ink.dot(n, e + (aim * 0.035 - Vector2(0.02, 0.025)) * rad, 0.02 * rad, Color.WHITE)
		"glare":  # 眉毛压着眼
			Ink.ell(n, e, Vector2(0.095, 0.105) * rad, ink)
			_glint(e + Vector2(0, 0.03) * rad, rad)
		_:
			Ink.ell(n, e, Vector2(0.09, 0.122) * rad, ink)
			_glint(e, rad)


func _glint(e: Vector2, rad: float) -> void:
	Ink.dot(face, e + Vector2(-0.026, -0.045) * rad, 0.034 * rad, Color.WHITE)
	Ink.dot(face, e + Vector2(0.022, 0.04) * rad, 0.016 * rad, Color(1, 1, 1, 0.7))


# 眼皮的颜色：胖了以后脸上透出馅来，跟着变
func _skin_now() -> Color:
	return ch.skin.lerp(ch.fillc, smoothstep(0.2, 0.7, fat))


func _brow(e: Vector2, k: int, rad: float, ink: Color) -> void:
	var n := face
	var w := maxf(2.6, 0.055 * rad)
	match LOOK[ch.id].brow:
		"thick":
			var p := e + Vector2(k * 0.01, -0.2) * rad
			var h := Vector2(0.085, k * 0.012) * rad
			Ink.line(n, p - h, p + h, w * 1.7, ink)
		"cocky":  # 一边挑起来
			var p := e + Vector2(0, -0.2 - (0.07 if k > 0 else 0.0)) * rad
			var h := Vector2(0.085, -0.03 if k > 0 else 0.022) * rad
			Ink.line(n, p - h, p + h, w, ink)
		"angry":
			var h := Vector2(0.12, -k * 0.055) * rad
			var p := e + Vector2(k * 0.01, -0.12) * rad
			Ink.line(n, p - h, p + h, w * 1.7, ink)
		"long":  # 老寿星的白眉毛，垂到腮边
			var a := e + Vector2(-k * 0.08, -0.19) * rad
			var b := e + Vector2(k * 0.1, -0.21) * rad
			var c := e + Vector2(k * 0.24, -0.04) * rad
			for q in [[w * 2.0, Ink.EDGE], [w * 1.05, Color("fffaf0")]]:
				Ink.line(n, a, b, q[0], q[1])
				Ink.line(n, b, c, q[0], q[1])
				for z in [a, b, c]:
					Ink.dot(n, z, q[0] * 0.5, q[1])


func _mouth(m: Vector2, rad: float, ink: Color) -> void:
	var n := face
	var w := maxf(2.2, 0.04 * rad)
	match LOOK[ch.id].mouth:
		"smirk":  # 往一边翘
			Ink.arc(n, m + Vector2(0.015, -0.075) * rad, 0.105 * rad, 0.25, PI * 0.72, w, ink)
			Ink.line(n, m + Vector2(0.1, -0.055) * rad, m + Vector2(0.135, -0.1) * rad, w, ink)
		"flat":
			var h := Vector2(0.075 * rad, 0)
			Ink.line(n, m - h, m + h, w * 1.1, ink)
			Ink.arc(n, m + Vector2(0, 0.075) * rad, 0.05 * rad, PI * 1.2, PI * 1.8, w * 0.7, ink)
		"fang":  # 咧着嘴，露一颗牙
			Ink.arc(n, m + Vector2(0, -0.09) * rad, 0.135 * rad, 0.3, PI - 0.3, w * 1.1, ink)
			var t := m + Vector2(0.07, 0.022) * rad
			Ink.dot(n, t + Vector2(0, 0.022) * rad, 0.036 * rad, ink)
			Ink.dot(n, t + Vector2(0, 0.014) * rad, 0.024 * rad, Color.WHITE)
		"smile":
			Ink.arc(n, m + Vector2(0, -0.075) * rad, 0.085 * rad, 0.45, PI - 0.45, w, ink)
		"wave":  # 抿成一道波浪
			var a := m + Vector2(-0.1, 0) * rad
			for i in 4:
				var b := m + Vector2(-0.05 + i * 0.05, -0.028 if i % 2 == 0 else 0.018) * rad
				Ink.line(n, a, b, w, ink)
				a = b
		"teeth":  # 撇着嘴，露一排牙
			var h := Vector2(0.12, 0.045) * rad
			var g := Vector2.ONE * rad * 0.02
			Ink.put(n, Rect2(m - h - g, (h + g) * 2), Ink.BOX, ink)
			Ink.put(n, Rect2(m - h, h * 2), Ink.BOX, Color.WHITE)
			for i in 2:
				var x := m.x + (i - 0.5) * 0.08 * rad
				Ink.put(n, Rect2(x - w * 0.25, m.y - h.y, w * 0.5, h.y * 2), Ink.BOX, ink)
		_:
			for k in [-1, 1]:
				Ink.arc(
					n, m + Vector2(k * 0.05 * rad, -0.02 * rad), 0.052 * rad, 0.1, PI - 0.1, w, ink
				)


# 寿桃的两撇白胡子，从人中往两边撇
func _beard(m: Vector2, rad: float) -> void:
	for q in [[0.092, Ink.EDGE], [0.052, Color("fffaf0")]]:
		for k: int in [-1, 1]:
			var c := m + Vector2(k * 0.115, -0.125) * rad
			var a := 0.12 if k > 0 else 0.62
			Ink.arc(face, c, 0.105 * rad, a, a + 2.4, q[0] * rad, q[1])
			for z: float in [a, a + 2.4]:
				Ink.dot(face, c + Vector2.from_angle(z) * 0.105 * rad, q[0] * 0.5 * rad, q[1])
