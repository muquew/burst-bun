class_name BlobView
extends Node2D
# 一个团子的样子：脚、身体（着色器）、脸。只读 Sim.Blob，不改规则。

const BODY := preload("res://shaders/blob.gdshader")
const PAT := { tuanzi = 0, tangyuan = 1, baozi = 2, takoyaki = 3, qingtuan = 4, maqiu = 5, liulian = 6, shoutao = 7 }
var ch: Dictionary
var body := ColorRect.new()
var face := Node2D.new()
var feet := Node2D.new()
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
var hat := ""                 # 戴着什么行头
var gape := 0.0               # 张大嘴等着接
var full := false             # 嘴里含着刚接住的

func init(c: Dictionary) -> BlobView:
	ch = c; mat.shader = BODY; body.material = mat; body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.set_shader_parameter("skin", c.skin); mat.set_shader_parameter("fillc", c.fillc); mat.set_shader_parameter("pat", PAT[c.id])
	add_child(feet); add_child(body); add_child(face); feet.draw.connect(_feet); face.draw.connect(_face); return self

func kick(dir: Vector2, k: float) -> void:
	var a := dir.angle()
	pha = Vector4(PI / 2 - 2 * a, PI / 2 - 3 * a, PI / 2 - 4 * a, PI / 2 - 5 * a); ampv += Vector4(-3.4, 2.2, -1.5, 1.0) * k

func sync(b: Sim.Blob, dt: float, r: float) -> void:
	position = b.pos; fat = b.fat; over = clampf(b.over / b.hold_t, 0, 1); charge = b.charge; aim = aim.slerp(b.aim, 1 - exp(-18 * dt)) if aim.dot(b.aim) > -.99 else b.aim; vel = b.vel; gape = 1.0 if b.gape > 0 else maxf(0, gape - dt * 6); full = b.caught
	animate(dt, r)
	mat.set_shader_parameter("flash", b.flash)

func animate(dt: float, r: float) -> void:
	time += dt; dt = minf(dt, .033)
	rv += ((r - rd) * 260.0 - rv * 15.0) * dt; rd = maxf(8, rd + rv * dt)
	var w := Vector4(180, 260, 360, 480)
	ampv -= (amp * w + ampv * 6.5) * dt; amp += ampv * dt; amp = amp.clamp(Vector4(-.17, -.1, -.07, -.05), Vector4(.17, .1, .07, .05))
	spit = maxf(0, spit - dt * 4); ouch = maxf(0, ouch - dt * 1.7); gulp = maxf(0, gulp - dt * 3)
	blink -= dt
	if blink < -.12: blink = randf_range(1.6, 4.5)
	walk += vel.length() * dt * .03
	var sp := vel.length()
	var sq := vel.normalized() * clampf(sp / 2600.0, 0, .2)
	var breathe := sin(time * (2.4 + fat * 3)) * (.012 + .012 * fat)
	if charge >= 0: sq = aim * -.13 * charge
	if spit > 0: sq += aim * .2 * spit
	var rr := rd * (1.0 + breathe + (.05 * charge if charge > 0 else 0.0)); var o := Vector2(0, -absf(sin(walk)) * rd * .06 - hop)
	if over > 0: o += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (2 + 6 * over)
	body.size = Vector2.ONE * rr * 3; body.position = -body.size * .5 + o; face.position = o
	mat.set_shader_parameter("px", rr); mat.set_shader_parameter("time", time); mat.set_shader_parameter("fat", fat); mat.set_shader_parameter("over", over)
	mat.set_shader_parameter("sq", sq); mat.set_shader_parameter("wob", amp); mat.set_shader_parameter("wph", pha)
	face.queue_redraw(); feet.queue_redraw()

func _feet() -> void:
	var c: Color = ch.skin.darkened(.28); var s := sin(walk * 1.0)
	for k in [-1, 1]:
		var p := Vector2(k * rd * .4, rd * .86 + k * s * rd * .07); feet.draw_set_transform(p, k * .2, Vector2(1, .72)); feet.draw_circle(Vector2.ZERO, rd * .21 + 2, ch.skin.darkened(.68)); feet.draw_circle(Vector2.ZERO, rd * .21 - 1, c)
	feet.draw_set_transform(Vector2.ZERO)

func _ell(p: Vector2, r: Vector2, c: Color, rot := 0.0) -> void:
	face.draw_set_transform(p, rot, Vector2(1, r.y / r.x)); face.draw_circle(Vector2.ZERO, r.x, c, true, -1, true); face.draw_set_transform(Vector2.ZERO)

func _face() -> void:
	var R := rd; var o := Vector2(aim.x * .30, aim.y * .22 - .03) * R; var turn := 1.0 - absf(aim.x) * .16
	var ink := Color("2b1412") if ch.skin.get_luminance() > .3 else Color("1c0d0c")
	if fat > .55: ink = Color("1c0a0a")
	_hat(R)
	if hat != "" and hat != "shades": Art.hat(face, hat, R, time)
	# 腮红；蓄力时腮帮子鼓起来
	var puff := maxf(charge, 0) if not full else 1.25
	for k in [-1, 1]:
		var cp := o + Vector2(k * .43 * turn, .13) * R
		if puff > 0: _ell(cp + Vector2(k * .03, .02) * R, Vector2(.17, .16) * R * (.7 + puff * .7), ch.skin.lerp(ch.cheek, .35).lightened(.08))
		_ell(cp, Vector2(.115, .075) * R * (1 + puff * .7), Color(ch.cheek, .75))
	var scared := maxf(over, clampf((fat - .55) * 2.2, 0, 1))
	var shut := blink < 0 and over <= 0
	for k in [-1, 1]:
		var e := o + Vector2(k * .235 * turn, -.06) * R
		if ouch > .45 or joy > 0: # > <  或者 ^ ^
			var s := .1 * R; var wd := maxf(2.5, .05 * R)
			if joy > 0: face.draw_arc(e + Vector2(0, s * .5), s * 1.05, PI * 1.12, PI * 1.88, 12, ink, wd, true)
			else: face.draw_polyline(PackedVector2Array([e + Vector2(-k * -s, -s * .8), e + Vector2(k * -s * .7, 0), e + Vector2(-k * -s, s * .8)]), ink, wd, true)
		elif shut: face.draw_line(e - Vector2(.09 * R, 0), e + Vector2(.09 * R, 0), ink, maxf(2.5, .045 * R), true)
		elif scared > .25: # 眼珠子瞪出来
			var er := R * (.135 + .055 * scared); _ell(e, Vector2(er, er) * 1.0 + Vector2.ONE * R * .016, ink); _ell(e, Vector2(er, er), Color.WHITE); _ell(e + aim * er * .35, Vector2.ONE * er * lerpf(.62, .3, scared), ink); _ell(e + aim * er * .35 - Vector2(.2, .25) * er * .5, Vector2.ONE * er * .13, Color.WHITE)
		else:
			_ell(e, Vector2(.085, .115) * R, ink); _ell(e + Vector2(-.026, -.045) * R, Vector2.ONE * .032 * R, Color.WHITE); _ell(e + Vector2(.022, .04) * R, Vector2.ONE * .016 * R, Color(1, 1, 1, .7))
		# 眉毛：蓄力时皱起来，胖了变八字
		if puff > .1 or scared > .3:
			var t: float = (.35 if scared > .3 else -.5) * k; var bp := e + Vector2(0, -.215 - scared * .03) * R; var bd := Vector2(cos(t), sin(t)) * .09 * R; face.draw_line(bp - bd, bp + bd, ink, maxf(2.5, .05 * R), true)
	var m := o + Vector2(0, .185) * R
	if gape > .3 and spit <= 0: _ell(m, Vector2(.19, .2) * R * gape, ink); _ell(m + Vector2(0, .07) * R, Vector2(.13, .09) * R * gape, Color("d2434a"))
	elif spit > 0: _ell(m, Vector2(.12, .13) * R * (.6 + spit), ink); _ell(m + Vector2(0, .05) * R, Vector2(.07, .05) * R * (.6 + spit), Color("d2434a"))
	elif puff > 0: _ell(m, Vector2(.045, .04) * R, ink)
	elif over > 0: # 咬牙憋着
		var hw := .19 * R; var hh := .07 * R; face.draw_rect(Rect2(m - Vector2(hw, hh) - Vector2.ONE * R * .018, Vector2(hw, hh) * 2 + Vector2.ONE * R * .036), ink); face.draw_rect(Rect2(m - Vector2(hw, hh), Vector2(hw, hh) * 2), Color.WHITE)
		for i in 4: var x: float = lerpf(-hw, hw, (i + 1) / 5.0); face.draw_line(m + Vector2(x, -hh), m + Vector2(x, hh), ink, maxf(1.5, .02 * R))
	elif ouch > 0: _ell(m, Vector2(.085, .1) * R, ink)
	elif joy > 0 or gulp > 0: face.draw_circle(m - Vector2(0, .02 * R), .1 * R, ink); face.draw_rect(Rect2(m - Vector2(.13, .15) * R, Vector2(.26, .13) * R), Color(ch.skin, 0)); _ell(m + Vector2(0, .025) * R, Vector2(.06, .04) * R, Color("e4555c"))
	elif scared > .3:
		var pts := PackedVector2Array(); for i in 13: pts.append(m + Vector2(lerpf(-.13, .13, i / 12.0), sin(i * 1.3 + time * 9) * .022) * R)
		face.draw_polyline(pts, ink, maxf(2.5, .045 * R), true)
	else:
		for k in [-1, 1]: face.draw_arc(m + Vector2(k * .05 * R, -.02 * R), .052 * R, .1, PI - .1, 9, ink, maxf(2.2, .038 * R), true)
	if hat == "shades": Art.hat(face, hat, R, time, o)
	if scared > .3: # 汗
		for i in 3:
			var ph := fposmod(time * 1.4 + i * .37, 1.0); var a := -PI / 2 + (i - 1) * .85; var p := Vector2.from_angle(a) * R * (1.0 + ph * .45) + Vector2(0, ph * ph * R * .35); _ell(p, Vector2(.045, .065) * R, Color(.55, .85, 1, 1 - ph))

func _hat(R: float) -> void:
	match ch.id:
		"qingtuan", "shoutao":
			var g := Color("3f8a3a") if ch.id == "shoutao" else Color("2f6b2e"); var y := .93 if ch.id == "shoutao" else -.93
			for k in [-1, 1]:
				var b := Vector2(0, y * R); var pts := PackedVector2Array()
				for i in 13:
					var t := i / 12.0; pts.append(b + (Vector2(t * .62, sin(t * PI) * .17 - t * .1 * signf(-y))).rotated(0) * R * Vector2(k, 1))
				for i in 13:
					var t := 1 - i / 12.0; pts.append(b + (Vector2(t * .62, -sin(t * PI) * .13 - t * .1 * signf(-y))) * R * Vector2(k, 1))
				face.draw_colored_polygon(pts, g); face.draw_line(b, b + Vector2(k * .58, -.09 * signf(-y)) * R, g.darkened(.3), maxf(1.5, .025 * R), true)
		"liulian":
			for i in 7:
				var a := -PI * .5 + (i - 3) * .36; var b := Vector2.from_angle(a) * R * .93; var n := Vector2.from_angle(a); var s := n.orthogonal() * .11 * R; face.draw_colored_polygon(PackedVector2Array([b - s, b + n * .2 * R, b + s]), Color("8a9a35")); face.draw_colored_polygon(PackedVector2Array([b - s, b + n * .2 * R, b]), Color("a9b94c"))
		"takoyaki":
			var pts := PackedVector2Array(); for i in 16:
				var t := i / 15.0; pts.append(Vector2(.02 + sin(t * 4.2 + sin(time * 3) * .3) * .15 * t, -.88 - t * .36) * R)
			for i in 15: var w := lerpf(.1, .035, i / 15.0) * R; face.draw_circle(pts[i], w, Color("7c2347"), true, -1, true)
			for i in 15: var w := lerpf(.1, .035, i / 15.0) * R; face.draw_circle(pts[i], w * .74, Color("c44a72"), true, -1, true)
		"tangyuan":
			face.draw_arc(Vector2(-.36, -.52) * R, .13 * R, PI * .95, PI * 1.5, 10, Color(1, 1, 1, .85), .06 * R, true)
