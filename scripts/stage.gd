class_name Stage
extends Node2D
# 一局的舞台：推进规则、摆镜头、放特效。规则都在 Sim。

signal round_over(winner: int)
signal hint(k: String)
signal ko
signal event(e: Dictionary)
const FLOOR := preload("res://shaders/floor.gdshader")
const SPOT := preload("res://shaders/spot.gdshader")
var sim: Sim
var cfg := {}
var views: Array[BlobView] = []
var brains: Array = [null, null]
var ctl: Controls
var world := Node2D.new()
var floor_n := TextureRect.new()
var floor_c := ColorRect.new()
var floor_v := SubViewport.new()
var floor_key := ""
var piece := SubViewport.new() # 转盘或履带的一块图
var piece_c := ColorRect.new()
var pmat := ShaderMaterial.new()
var disc := Sprite2D.new()
var spots: Array = []          # 会动的地面：水纹或两条履带
var decal := TextureRect.new() # 溅上去的馅，画一次就留在图上
var decal_v := SubViewport.new()
var decal_n := Node2D.new()
var low := Node2D.new()        # 影子、尾巴、地上的面团
var actors := Node2D.new()
var pegs := Node2D.new()       # 木桩不动，只画一次
var high := Node2D.new()       # 体重圈、天上掉的面团、粒子
var fx := Fx.new()
var crowd := Crowd.new()
var marks: Array = []         # 教学里要走过去的圈
var lite := false             # 流畅优先
var over_fx := Control.new()
var alarm := TextureRect.new()
var nap := false              # 菜单盖住时不用动
var wake := 3                 # 打盹时还得再画这么几帧，好把画面摆正
var fmat := ShaderMaterial.new()
var state := "off"
var st := 0.0
var ts := 1.0
var stop := 0.0
var shake := 0.0
var zoom := 0.0
var focus := Vector2.ZERO
var acc := 0.0
var tick := 0
var inp: Array = [{}, {}]
var time := 0.0
var red: GradientTexture2D
var lens: Array = []
var margins := Vector4(40, 120, 40, 40) # 左上右下
var stats := {}
var quiet := false
var font: Font

func _ready() -> void:
	for n in [low, high, over_fx, decal_n, pegs, crowd.under]: Ink.use(n)
	fmat.shader = FLOOR; pmat.shader = FLOOR; for q in [fmat, pmat]: q.set_shader_parameter("noise", Ink.noise)
	add_child(world); floor_c.material = fmat; floor_n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_v); floor_v.add_child(floor_c); floor_v.disable_3d = true; floor_n.texture = floor_v.get_texture(); floor_n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(piece); piece.add_child(piece_c); piece_c.material = pmat; piece.disable_3d = true; piece.transparent_bg = true; piece.render_target_update_mode = SubViewport.UPDATE_DISABLED; disc.texture = piece.get_texture(); disc.material = Ink.lay
	for i in 2: var c := ColorRect.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.material = ShaderMaterial.new(); c.material.shader = SPOT; c.material.set_shader_parameter("noise", Ink.noise); c.material.set_shader_parameter("tile", piece.get_texture()); spots.append(c)
	add_child(decal_v); decal_v.add_child(decal_n); decal_v.disable_3d = true; decal_v.transparent_bg = true; decal_v.render_target_update_mode = SubViewport.UPDATE_DISABLED; decal.texture = decal_v.get_texture(); decal.material = Ink.lay; decal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; decal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE; over_fx.draw.connect(_lens)
	red = GradientTexture2D.new(); red.fill = GradientTexture2D.FILL_RADIAL; red.fill_from = Vector2(.5, .5); red.fill_to = Vector2(1.05, .5); red.width = 256; red.height = 256
	var rg := Gradient.new(); rg.colors = PackedColorArray([Color(1, .1, .05, 0), Color(1, .1, .05, 0), Color(1, .1, .05, .8)]); rg.offsets = PackedFloat32Array([0, .55, 1]); red.gradient = rg
	alarm.texture = red; alarm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; alarm.mouse_filter = Control.MOUSE_FILTER_IGNORE; alarm.visible = false; over_fx.add_child(alarm)
	fx.font = font; fx.canvas = high
	for n in [floor_n, disc, spots[0], spots[1], decal, crowd, low, actors, pegs, high, fx]: world.add_child(n)
	decal_n.draw.connect(func(): fx.draw_splats(decal_n, decal_v.size.x / sim.size.x if sim else 1.0)); low.draw.connect(_low); pegs.draw.connect(_pegs); high.draw.connect(_high)

func start(c: Dictionary) -> void:
	cfg = c; sim = Sim.new(); sim.boss = c.get("boss", false); sim.calm = c.get("calm", false); sim.setup(c.arena, c.chars, c.portrait, 0, c.get("adds", [{}, {}])); marks.clear()
	if sim.boss: sim.blobs[1].limit += 24.0; sim.blobs[1].m = 108.0
	if not c.get("keep", false) or crowd.size != sim.size: crowd.seat(sim.size, sim.arena.kind, randi())
	for i in 2: brains[i] = Brain.new(i, c.ai[i]) if c.ai[i] >= 0 else null
	for v in views: v.queue_free()
	views.clear()
	if c.chars[0] == c.chars[1]: # 撞脸了，给右边那个换个色
		var tw: Dictionary = sim.blobs[1].ch.duplicate(); tw.skin = tw.skin.lerp(Color("6db7e8"), .5); tw.cheek = tw.cheek.lerp(Color("5a7fd6"), .5); sim.blobs[1].ch = tw
	for b in sim.blobs: var v := BlobView.new().init(b.ch); v.rd = 4; v.hat = c.get("hats", ["", ""])[b.id]; actors.add_child(v); views.append(v); v.position = b.pos
	fx.size = sim.size
	if not c.get("keep", false): fx.clear_all()
	else: fx.parts.clear(); fx.eyes.clear(); fx.rings.clear()
	lens.clear()
	floor_key = ""; pegs.queue_redraw(); _scene()
	nap = false; wake = 3; fx.warm = 2; state = "intro"; st = 0; ts = 1; stop = 0; acc = 0; tick = 0; stats = { hits = [0, 0], shots = [0, 0], saves = [0, 0], catch = [0, 0], eat = [0, 0], max = [100.0, 100.0], t = 0.0 }

func go() -> void: state = "fight"; st = 0

func fit(vp: Vector2) -> Transform2D:
	if sim == null: return Transform2D()
	var a := Vector2(vp.x - margins.x - margins.z, vp.y - margins.y - margins.w); var s := minf(a.x / (sim.size.x + 84), a.y / (sim.size.y + 84))
	var c := Vector2(margins.x, margins.y) + a * .5; return Transform2D(0, Vector2(s, s), 0, c - sim.size * .5 * s)

func _process(dt: float) -> void:
	if sim == null or state == "off" or nap and wake <= 0: return
	wake -= 1
	var real := minf(dt, .05); time += real; st += real
	if stop > 0: stop -= real; dt = 0
	else: dt = real * ts
	if state == "ko": ts = lerpf(.12, 1.0, smoothstep(.45, 1.1, st))
	elif ts < 1: ts = minf(1, ts + real * 1.7)
	if state == "fight":
		acc += dt
		while acc >= 1.0 / 120 and state == "fight":
			acc -= 1.0 / 120; tick += 1
			for i in 2:
				if not brains[i]: inp[i] = ctl.read(i, sim, world.transform)
				elif tick % 2: inp[i] = brains[i].act(sim, 1.0 / 60) # 电脑隔步想一次，省一半力气
			sim.step(1.0 / 120, inp); _events()
		stats.t = sim.t
		if not quiet: Snd.heat = clampf(maxf(sim.blobs[0].fat, sim.blobs[1].fat) * 1.5 - .55, 0, .75) + (.35 if sim.lit else 0.0)
	for i in 2:
		var b := sim.blobs[i]; stats.max[i] = maxf(stats.max[i], b.m)
		if not b.dead: views[i].sync(b, dt, b.r())
	if state == "ko":
		var w := views[sim.winner]; w.joy = 1; w.hop = absf(sin(st * 7)) * 34 * clampf(st - .5, 0, 1); w.ouch = 0
		if st > 2.5: state = "done"; round_over.emit(sim.winner)
	fx.tick(dt); crowd.tick(real, (views[0].position + views[1].position) * .5)
	for l in lens: l[4] -= real; l[1].y += l[5] * real * (1.4 - l[4] / l[6]); 
	lens = lens.filter(func(l): return l[4] > 0)
	if not Save.d.shake: shake = 0; zoom = minf(zoom, .05)
	shake = maxf(0, shake - real * shake * 6 - real * 2); zoom = lerpf(zoom, 0, 1 - exp(-3.2 * real))
	var vp := get_viewport_rect().size; var tr := fit(vp); var z := 1 + zoom; var sc := tr.get_scale().x
	var f := tr * focus; var o := (vp * .5 - f) * zoom * .8
	world.transform = Transform2D(0, Vector2.ONE * sc * z, 0, f + (tr.origin - f) * z + o + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake)
	_floor(vp, tr)
	if disc.visible: disc.rotation = sim.spin
	for c in spots: if c.visible: c.material.set_shader_parameter("time", time)
	if fx.fresh: _splats()
	low.queue_redraw(); high.queue_redraw()
	if lens.size() or wet: wet = lens.size() > 0; over_fx.queue_redraw()
	alarm.visible = false
	for i in 2: if not brains[i] and not sim.blobs[i].dead and sim.blobs[i].over > 0 and state == "fight": alarm.visible = true; alarm.size = vp; alarm.modulate.a = .6 + .4 * sin(time * 24) # 自己快炸了，屏幕边上发红

var wet := false

# 换场地或转屏时摆一次：转盘、履带、水纹、溅馅的那层
func _scene() -> void:
	var k: int = sim.arena.kind; var p := sim.portrait; disc.visible = k == 2; disc.position = sim.size * .5
	for i in 2:
		var c: ColorRect = spots[i]; c.visible = k == 4 or k == 3 and i == 0 and not lite; c.material.set_shader_parameter("kind", k); c.material.set_shader_parameter("dir", 1.0 if i == 0 else -1.0)
		c.size = sim.size if k == 3 else Vector2(1600, 216); c.material.set_shader_parameter("size", c.size); c.rotation = PI / 2 if k == 4 and p else 0.0; c.position = Vector2.ZERO if k != 4 else Vector2(0, 108 + 468 * i) if not p else Vector2(324 + 468 * i, 0)
	if k == 2 or k == 4: piece.size = Vector2i(560, 560) if k == 2 else Vector2i(480, 216); piece_c.size = piece.size; pmat.set_shader_parameter("part", 1 if k == 2 else 2); piece.render_target_update_mode = SubViewport.UPDATE_ONCE
	var s := .6 if lite else .75 if DisplayServer.is_touchscreen_available() else 1.0; decal_v.size = Vector2i(sim.size * s); decal.size = sim.size; _splats(true)

func _splats(all := false) -> void: # 只把新溅上去的补画到图上，旧的已经在图里
	fx.drawn = 0 if all else fx.shown; fx.shown = fx.splats.size(); fx.fresh = false; decal.visible = fx.shown > 0; decal_v.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE if all else SubViewport.CLEAR_MODE_NEVER
	decal_n.queue_redraw(); decal_v.render_target_update_mode = SubViewport.UPDATE_ONCE

# 贴图只盖住镜头看得到的那块，外加一圈给晃动和拉近用的余量
func _floor(vp: Vector2, tr: Transform2D) -> void:
	var sc := tr.get_scale().x; var key := "%s %s %d %s" % [vp, tr, sim.arena.kind, sim.portrait]
	if key == floor_key: return
	floor_key = key
	var ext := vp / sc * 1.1; var org := tr.affine_inverse() * (vp * .5) - ext * .5
	var win := Vector2(get_window().size); var px := ext * sc * (win.x / vp.x); var top := 1024.0 if lite else 1536.0 if DisplayServer.is_touchscreen_available() else 2048.0
	px *= minf(1, top / maxf(px.x, px.y))
	floor_v.size = Vector2i(px.ceil()); floor_c.size = px.ceil(); floor_n.position = org; floor_n.size = ext
	fmat.set_shader_parameter("size", sim.size); fmat.set_shader_parameter("kind", sim.arena.kind); fmat.set_shader_parameter("portrait", sim.portrait); fmat.set_shader_parameter("view", Vector4(org.x, org.y, ext.x, ext.y))
	floor_v.render_target_update_mode = SubViewport.UPDATE_ONCE

func turn() -> void:
	var p := sim.portrait; var w := sim.size.x; var h := sim.size.y; sim.turn(); fx.size = sim.size; crowd.turn(p, w, h)
	for i in marks.size(): marks[i] = Vector2(h - marks[i].y, marks[i].x) if p else Vector2(marks[i].y, w - marks[i].x)
	for s in fx.splats: s[0] = Vector2(h - s[0].y, s[0].x) if p else Vector2(s[0].y, w - s[0].x)
	fx.parts.clear(); fx.eyes.clear(); pegs.queue_redraw(); _scene()

func _lens() -> void:
	for l in lens: # 馅糊到镜头上，慢慢往下淌
		var a := clampf(l[4] / l[6] * 2.2, 0, 1); var age: float = l[6] - l[4]; var r: float = l[0] * minf(1, age * 14) * 1.47; var drip: float = age * l[5] * 1.4; var c := Color(l[2], a * .95); var p: Vector2 = l[1]
		Ink.put(over_fx, Rect2(p.x - r, p.y - r, r * 2, r * 2 + drip * 1.6), Ink.GOO, c, l[7], 1)

func _buzz(ms: int, amp: float) -> void: # 只有真人在玩才震
	if quiet or not Save.d.buzz: return
	Input.vibrate_handheld(ms, amp)
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, amp * .5, amp, ms / 1000.0)

func _snd(n: String, pitch := 1.0, vol := 0.0) -> void:
	if not quiet: Snd.play(n, pitch, vol)

func _events() -> void:
	for e in sim.events:
		event.emit(e)
		match e.k:
			"charge": pass
			"shoot":
				var v := views[e.b]; v.spit = 1; v.kick(-e.dir, .5 + e.c); stats.shots[e.b] += 1
				fx.burst_dots(e.pos, e.dir, 4 + int(e.c * 9), 420, sim.blobs[e.b].ch.skin, .5, 5 + e.c * 5, .3); fx.ring(e.pos, 8, 34 + 46 * e.c, Color(1, 1, 1, .7), .22, 7)
				_snd("back" if e.back else "spit_big" if e.c > .55 else "spit", 1.12 - e.c * .25 + randf_range(-.05, .05)); shake = maxf(shake, e.c * 7)
				if e.c > .8: stop = maxf(stop, .02)
				if not brains[e.b]: hint.emit("shot")
			"empty": _snd("empty"); fx.say(sim.blobs[e.b].pos + Vector2(0, -70), "没肉了", Color("fff3dc"), 34); if not brains[e.b]: hint.emit("empty")
			"hit":
				var b := sim.blobs[e.b]; var v := views[e.b]; var big := clampf(e.m / 40.0, 0, 1); v.ouch = 1; v.kick(e.dir, 1.2 + big * 3); v.rv += 300 * big
				if e.by >= 0 and e.by != e.b: stats.hits[e.by] += 1
				if e.back and e.by != e.b: fx.say(b.pos - Vector2(0, b.r() + 60), "还给你！", Color("8fe3ff"), 58, 1.0); crowd.cheer(.7)
				crowd.cheer(big * .7)
				fx.burst_dots(e.pos, -e.dir, 7 + int(big * 14), 500, b.ch.skin.lerp(b.ch.fillc, b.fat), .8, 6 + big * 7, .5); fx.ring(e.pos, 10, 60 + 90 * big, Color(1, .95, .8, .95), .28, 12)
				if e.m >= 3: fx.say(b.pos + Vector2(randf_range(-.7, .7) * b.r(), -b.r() * randf_range(1.0, 1.35)), "+%d" % roundi(e.m), Color("ffd84d") if big < .6 else Color("ff6a3d"), int(34 + 42 * big))
				_snd("hit_big" if big > .45 else "hit", 1.15 - big * .3 + randf_range(-.06, .06)); shake = maxf(shake, 4 + big * 18); stop = maxf(stop, .025 + big * .06)
				if e.by >= 0 and not brains[e.by]: hint.emit("hit")
				if not brains[e.b]:
					_buzz(18 + int(big * 40), .3 + big * .6)
					if b.m / b.limit > .8: hint.emit("fat")
			"catch":
				var v := views[e.b]; v.gulp = 1; v.kick(Vector2.DOWN, 2.2); v.rv += 160; stats.catch[e.b] += 1; ts = minf(ts, .35); zoom = maxf(zoom, .05); focus = e.pos; stop = maxf(stop, .05); _snd("catch"); crowd.cheer(.8)
				fx.say(sim.blobs[e.b].pos - Vector2(0, sim.blobs[e.b].r() + 40), "接住！", Color("8fe3ff"), 62, .9); fx.ring(e.pos, 20, 150, Color("8fe3ff"), .4, 18); fx.burst_dots(e.pos, Vector2.UP, 12, 460, Color("d8f6ff"), 3, 6, .4)
				if not brains[e.b]: _buzz(30, .5); hint.emit("catch")
			"shell": fx.say(e.pos, "糖壳挡了", Color("ffc6e0"), 40); _snd("shell"); fx.burst_dots(e.pos, Vector2.UP, 16, 420, Color("ffc6e0"), 3, 7, .6)
			"fire": if not cfg.get("demo", false): fx.say(sim.size * Vector2(.5, .42), "加火！越打越撑", Color("ff8a3d"), 92, 1.6); _snd("fire"); crowd.cheer(1)
			"rage": shake = 26; zoom = .1; focus = e.pos; ts = .4; fx.say(e.pos - Vector2(0, 130), "发飙了！", Color("ff5a3d"), 96, 1.4); fx.ring(e.pos, 60, 700, Color("ff9db0"), .7, 36); _snd("stomp"); _snd("over", .7); views[1].kick(Vector2.DOWN, 6); crowd.cheer(1)
			"eat":
				stats.eat[e.b] += 1; views[e.b].gulp = 1; views[e.b].kick(Vector2.UP, .5); _snd("eat", randf_range(.92, 1.1)); fx.say(e.pos + Vector2(0, -40), "+%d" % maxi(1, roundi(e.m)), Color("fff3dc"), 28, .6)
			"over":
				var b := sim.blobs[e.b]; fx.say(b.pos + Vector2(0, -b.r() - 20), "憋住！快吐！" if not brains[e.b] else "撑不住了！", Color("ff5a3d"), 60, 1.0); ts = .3; zoom = .06; focus = b.pos; _snd("over"); hint.emit("over")
			"saved": crowd.cheer(.6); stats.saves[e.b] += 1; fx.say(e.pos + Vector2(0, -90), "憋回去了", Color("9be37a"), 50, 1.1); _snd("saved"); fx.ring(e.pos, 40, 180, Color("9be37a"), .5, 14)
			"wall": fx.burst_dots(e.pos, Vector2.from_angle(randf() * TAU), 3, 200, Color("fff3dc"), 2, 4, .25); if e.m > 1.5: _snd("wall", randf_range(.9, 1.2), -7)
			"boing": fx.ring(e.pos, 14, 90, Color(1, .75, .8), .3, 10); _snd("boing", randf_range(.9, 1.15))
			"bump": shake = maxf(shake, 5); _snd("wall", .6); views[0].kick(Vector2.RIGHT, 1); views[1].kick(Vector2.RIGHT, 1)
			"land": fx.splat(e.pos, 9, Color("f3e2c0")); fx.burst_dots(e.pos, Vector2.UP, 6, 240, Color("fff3dc"), 1.4, 5, .3); _snd("land", randf_range(.9, 1.1), -4)
			"stomp": shake = 20; fx.ring(e.pos, 60, 620 if sim.boss else 300, Color("ffd0c4"), .6, 30); _snd("stomp"); views[e.b].kick(Vector2.DOWN, 5)
			"vent": fx.ring(e.pos, 20, 170, Color(1, .8, .5), .45, 26); _snd("vent"); for i in 14: fx.p(e.pos + Vector2.from_angle(randf() * TAU) * 30, Vector2.from_angle(randf() * TAU) * randf_range(120, 420), randf_range(18, 34), Color(1, 1, 1, .5), .6, 2, -200)
			"burst":
				Snd.duck = 1.0 if not quiet else Snd.duck; crowd.cheer(1.6); var b := sim.blobs[e.b]; fx.pop(b); views[e.b].visible = false; ko.emit(); shake = 46; zoom = .32; focus = b.pos; stop = .11; state = "ko"; st = 0; acc = 0; _snd("burst"); _snd("cheer", 1, -3); _buzz(260, 1.0)
				fx.say(b.pos + Vector2(0, -60), "撑爆！", Color("ffd84d"), 150, 1.7)
				var vp := get_viewport_rect().size
				for i in 7: lens.append([randf_range(46, 120), Vector2(randf_range(.04, .96) * vp.x, randf_range(.05, .8) * vp.y), b.ch.fillc, randf() * TAU, 2.6, randf_range(10, 34), 2.6, randi() % 250])
	sim.events.clear()

const SHADOW := Color(.12, .03, .02, .55)

func _low() -> void:
	var n := low
	if sim.arena.kind == 6: for p in sim.vents: Ink.put(n, Rect2(p.pos - Vector2.ONE * 34, Vector2.ONE * 68), Ink.SOFT, Color(1, .52, .14, .55 + .45 * sin(time * 7))) # 火眼一明一暗
	for i in 2: if not sim.blobs[i].dead: var v := views[i]; var r := v.rd; var s := 1 - v.hop / 260; Ink.put(n, Rect2(v.position + Vector2(r * .12, r * .52) - Vector2(1.32, .92) * r * s, Vector2(2.64, 1.84) * r * s), Ink.SOFT, SHADOW)
	for d in sim.doughs:
		var q := d.r(); var r := q * (1.35 if d.z <= 0 else lerpf(2.6, 1.3, 1 - d.z / 720)); var a := 1.0 if d.z <= 0 else .5 + .5 * (1 - d.z / 720); Ink.put(n, Rect2(d.pos + Vector2(3, r * .35) - Vector2(r, r * .8), Vector2(r * 2, r * 1.6)), Ink.SOFT, Color(SHADOW, SHADOW.a * a))
		if d.z > 0: Ink.ring(n, d.pos, q + 8, 4, Color(1, .3, .2, a))
	for p in sim.posts: Ink.put(n, Rect2(p.pos + Vector2(8, 22) - Vector2.ONE * p.r * 1.3, Vector2.ONE * p.r * 2.6), Ink.SOFT, SHADOW)
	for p in marks:
		var u := fposmod(time * .9, 1.0); Ink.dot(n, p, 66, Color(1, .84, .3, .35)); Ink.ring(n, p, 66, 13, Color("3a1712")); Ink.ring(n, p, 66, 7, Color("ffd84d")); Ink.ring(n, p, 66 + u * 46, 5, Color(1, .9, .5, 1 - u))
	for d in sim.doughs:
		if d.hot:
			var sp := d.vel.length(); if sp < 60: continue
			var w := d.r() * 1.44; var l := minf(sp * .13, 170) * (1.5 if d.back else 1.0) # 尾巴看阵营：红的是冲我来的
			n.draw_set_transform(d.pos, d.vel.angle()); Ink.put(n, Rect2(-l, -w * .5, l, w), Ink.TAIL, Color(_dc(d).lerp(_team(d), .7), .75)); n.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var b := sim.blobs[i]
		if b.dead or state == "ko": continue
		if b.vacuum and b.charge > .15:
			for k in 5: var t := fposmod(time * 1.6 + k * .2, 1.0); Ink.arc(n, b.pos, lerpf(400, b.r(), t), k, k + 4.6, 7, Color(1, .9, .45, t * .5))
		if not brains[i] and state == "fight": # 瞄准线
			var c := maxf(b.charge, 0); var g := b.aim; var l := 150 + c * 430
			for k in 14: var t := (k + fposmod(time * 3, 1)) / 14.0; Ink.dot(n, b.pos + g * (b.r() + 18 + l * t), lerpf(8, 3, t) * (1 + c * .5), Color(1, 1, 1, (1 - t) * (.45 + c * .5)))
	for p in sim.posts:
		if p.k > 1: var r: float = p.r * (1.12 + .22 * p.hit * absf(sin(p.hit * 12))); Ink.put(n, Rect2(p.pos - Vector2.ONE * r, Vector2.ONE * r * 2), Ink.DOUGH, Color("ff5f86") if int(p.pos.x + p.pos.y) % 200 < 100 else Color("ffa62b"))
	for d in sim.doughs: if d.z <= 0: _dough(n, d, d.pos)

func _team(d: Sim.Dough) -> Color:
	if d.back: return Color("8fe3ff")
	if d.own < 0: return Color("fff3dc")
	return Color("ff3f22") if d.own == 1 else Color("ffd84d") if brains[1] == null else Color.WHITE

func _dc(d: Sim.Dough) -> Color: return sim.blobs[d.own].ch.skin if d.own >= 0 else Color("fbeccb")

func _dough(n: Node2D, d: Sim.Dough, p: Vector2) -> void:
	var r := d.r() * 1.13; var c := _dc(d); var sp := d.vel.length() if d.hot else 0.0
	if sp > 60: var s := clampf(sp / 3200, 0, .35); n.draw_set_transform(p, d.vel.angle(), Vector2(1 + s, 1 - s * .5)); Ink.put(n, Rect2(-r, -r, r * 2, r * 2), Ink.DOUGH, c); n.draw_set_transform(Vector2.ZERO)
	else: Ink.put(n, Rect2(p.x - r, p.y - r, r * 2, r * 2), Ink.DOUGH, c)

func _pegs() -> void:
	if sim == null: return
	for p in sim.posts:
		if p.k <= 1: # 木桩
			var c := Color("a5673a"); var o: Vector2 = p.pos - Vector2(0, 6); Ink.dot(pegs, p.pos + Vector2(0, 8), p.r + 3, Color("4d2814")); Ink.dot(pegs, p.pos + Vector2(0, 6), p.r, c.darkened(.25)); Ink.dot(pegs, o, p.r, Color("e2b07a"))
			for k in 4: Ink.ring(pegs, o, p.r * (.2 + .2 * k), 3, Color("b97a45"))
			Ink.ring(pegs, o, p.r, 4, Color("4d2814"))

func _high() -> void:
	var n := high
	for i in 2: # 开头指一下哪个是你
		var b := sim.blobs[i]
		if not brains[i] and (state == "intro" or state == "fight" and sim.t < 2.5) and not cfg.get("demo", false):
			var q := b.pos - Vector2(0, b.r() + 62 + absf(sin(time * 5)) * 16)
			n.draw_set_transform(q, -PI / 2); Ink.put(n, Rect2(-32, -38, 60, 76), Ink.TRI, Color("3a1712")); Ink.put(n, Rect2(-20, -26, 40, 52), Ink.TRI, Color("ffb52e") if i == 0 else Color("ff6a3d")); n.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var b := sim.blobs[i]; if b.dead or state != "fight": continue
		var v := views[i]; var r := v.rd + 17; var f := clampf(b.m / b.limit, 0, 1)
		if not brains[i] and b.charge < 0 and b.idle >= Sim.REST: # 炮快到眼前了：圈一收拢就是该接的时候
			var d := Brain._incoming(sim, b, .42)
			if d and d.m > 3: var e := Brain._eta(b, d); Ink.ring(n, b.pos, v.rd + 24 + e * 330, 9 if e > b.window else 14, Color(Color("8fe3ff") if e > b.window else Color.WHITE, 1 - e * 1.7))
		if b.shell: Ink.ring(n, b.pos, v.rd + 5, 7, Color(1, .78, .9, .75)); Ink.arc(n, b.pos, v.rd + 5, -2.6, -1.9, 6, Color.WHITE)
		if b.numb > 0: for k in 3: var z := b.pos + Vector2.from_angle(time * 5 + k * TAU / 3) * Vector2(1, .4) * v.rd - Vector2(0, v.rd * .7); Ink.dot(n, z, 9, Color("9c3527")); Ink.dot(n, z, 5, Color("ffd9a0"))
		if b.over > 0: var q := 1 - b.over / b.hold_t; Ink.arc(n, b.pos, r + 6, -PI / 2, -PI / 2 + TAU * q, 15, Color(1, .2, .12))
		else:
			Ink.arc(n, b.pos, r, PI * .8, PI * 2.2, 9, Color(0, 0, 0, .28)); Ink.arc(n, b.pos, r, PI * .8, PI * .8 + PI * 1.4 * f, 9, Color("ffe9b8").lerp(Color("ff3a22"), smoothstep(.5, .95, f)))
		if b.charge > 0: Ink.arc(n, b.pos, r + 15, b.aim.angle() - PI * b.charge * .5, b.aim.angle() + PI * b.charge * .5, 7, Color.WHITE if b.charge < 1 else (Color("ffd84d") if fmod(time, .16) < .08 else Color.WHITE))
	for d in sim.doughs: if d.z > 0: _dough(n, d, d.pos - Vector2(0, d.z))
	fx.draw_bits(n)
