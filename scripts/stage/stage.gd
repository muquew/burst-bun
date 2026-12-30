class_name Stage
extends Node2D

# 一局的舞台：推进规则、摆镜头、放特效。规则都在 Sim。

signal round_over(winner: int)
signal hint(k: String)
signal ko
signal event(e: Dictionary)
signal ult(b: int)  # 有人放绝活，请外面插一段特写

const FLOOR := preload("res://shaders/floor.gdshader")
const SPOT := preload("res://shaders/spot.gdshader")
const GUT := {
	xiao = Color("d8691c"),
	dou = Color("8a5a24"),
	pao = Color("ff5a2e"),
	gao = Color("e8486a"),
	gai = Color("6f9f45"),
	tang = Color("2b2430"),
}  # 小怪爆出来的馅
# 桌布一块多大，见 tools/art/tables.py
const SIDE := [340.0, 480.0, 400.0, 330.0, 440.0, 360.0, 400.0, 360.0, 320.0]
const SHADOW := Color(0.12, 0.03, 0.02, 0.55)
const BUFF := {chili = Color("e8291c"), fire = Color("ff9a1f"), pepper = Color("9c3527")}

var sim: Sim
var cfg := {}
var views: Array[BlobView] = []
var brains: Array = [null, null]
var pair: Pair  # 联机时两边怎么走成一样，见 pair.gd。平时没有
var me := 0  # 联机时我是哪个
var vol := [0, 0]  # 上一次算过命中的是哪一炮
var ctl: Controls
var world := Node2D.new()
var floor_n := TextureRect.new()
var floor_c := ColorRect.new()
var floor_v := SubViewport.new()
var floor_vp := Vector2.ZERO  # 地板照什么样子画的，变了才重画
var floor_tr := Transform2D()
var floor_kind := -1
var floor_up := false
var table := -1  # 现在读进来的是哪张台面
var disc := Sprite2D.new()
var raft := Sprite2D.new()  # 滚锅的锅盖，越缩越小
var spots: Array = []  # 会动的地面：水纹或两条履带
var decal := TextureRect.new()  # 溅上去的馅，画一次就留在图上
var decal_v := SubViewport.new()
var decal_n := Node2D.new()
var halo := Node2D.new()  # 绝活满了脚下那圈火
var low := Node2D.new()  # 影子、尾巴、还在动的面团
var flies := Node2D.new()  # 飞着的炮，见 shots_art.gd
var aloft := Node2D.new()  # 抛在半空的
# 躺稳了的面团：影子在 low 底下，身子在 low 上头。哪块都没动就不重画
var bed_low := Node2D.new()
var bed_high := Node2D.new()
var beds: Array[Sim.Dough] = []
var bed_key := -1
var loose: Array[Sim.Dough] = []  # 还在动的
var gang := Node2D.new()  # 小怪、盘子、丸子、小碟
var guests := Node2D.new()  # 等着上菜的客人
var actors := Node2D.new()
var cam := 0.0  # 两人贴近时镜头跟上去
var mid := Vector2.ZERO
var pegs := Node2D.new()  # 木桩不动，只画一次
# 掌柜发飙带出来的，见 fury_art.gd：贴着桌面的、人脚边的、比人高的
var rug := Node2D.new()
var trap := Node2D.new()
var tall := Node2D.new()
var bomb_at := Vector2.ZERO  # 炮仗这会儿画在哪，传的时候是飞过去的
var sink := {}  # 掉进汤里的：谁 -> 掉了多久
var fakes := {}  # 影子掌柜的分身：小怪的 uid -> BlobView
var lean := Vector2.ZERO  # 桌子歪了多少
var pops := Node2D.new()  # 漫画里“砰”的尖角
var high := Node2D.new()  # 体重圈、天上掉的面团、粒子
var fx := Fx.new()
var crowd := Crowd.new()
var marks: Array = []  # 教学里要走过去的圈
var cried: Array = []  # 这一局谁喊过“绝活好了”
var pins: Array = []  # 教学里要指给他看的地方，上头悬一个箭头
var pic := 1  # 画质：0 流畅、1 标准、2 高清
var over_fx := Control.new()
var alarm := TextureRect.new()
var nap := false  # 菜单盖住时不用动
var wake := 3  # 打盹时还得再画这么几帧，好把画面摆正
var fmat := ShaderMaterial.new()
var state := "off"
var st := 0.0
var ts := 1.0
var stop := 0.0
var shake := 0.0
var zoom := 0.0
var jolt := Vector2.ZERO  # 挨了一下重的，整张桌子往那边一顿
var roll := 0.0  # 绝杀时镜头歪一点
var kill := 0.0  # 绝杀定住多久
var last := {}  # 绝杀的是谁
var shade := 0.0  # 底下压黑还剩多久
var shade_c := Color.BLACK
var rays: Array = []  # 漫画里的集中线：[冲着哪, 颜色, 还剩多久, 一共多久, 白光多亮]
var comic := Node2D.new()
var popped := Vector2.ZERO  # 群殴里最后一只爆在哪
var focus := Vector2.ZERO
var acc := 0.0
var tick := 0
var inp: Array = [{}, {}]
var time := 0.0
var red: GradientTexture2D
var lens: Array = []
var margins := Vector4(40, 120, 40, 40)  # 左上右下
var stats := {}
var quiet := false
var font: Font
var mode := "duel"
# 规则一秒走 120 步，和屏幕刷新对不齐：有的帧走两步，有的走一步甚至不走，高刷屏上看着一顿一顿的。
# 所以画之前把每样东西按速度往前挪一点点（不到一步），画完下一帧再挪回来，规则一点不受影响。
var real_at: Array[Sim.Blob] = []
var lumps: Array[Sim.Dough] = []
var ball_at: Sim.Ball
var wet := false
var busy := false
var popping := false
var spare := -1  # 这一帧轮到哪拨歇着：0、1，-1 就是都画，见 _split

var _beat := 1.0 / 60


func _ready() -> void:
	for n in [bed_low, low, bed_high, high, over_fx, decal_n, crowd.under]:
		Ink.use(n)
	fmat.shader = FLOOR
	gang.draw.connect(_gang)
	add_child(world)
	floor_c.material = fmat
	floor_n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor_v)
	floor_v.add_child(floor_c)
	floor_v.set("disable_3d", true)
	floor_n.texture = floor_v.get_texture()
	floor_n.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for n in [disc, raft, halo, guests, pegs, rug, trap, tall, crowd, crowd.props, flies, aloft]:
		Bits.use(n)
	disc.scale = Vector2.ONE / 1.1
	halo.draw.connect(_halo)
	flies.draw.connect(func(): ShotsArt.draw(flies, sim, loose, time, false))
	aloft.draw.connect(func(): ShotsArt.draw(aloft, sim, loose, time, true))
	guests.draw.connect(_guests)
	for i in 2:
		var c := ColorRect.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.material = ShaderMaterial.new()
		c.material.shader = SPOT
		c.material.set_shader_parameter("noise", Ink.noise)
		spots.append(c)
	add_child(decal_v)
	decal_v.add_child(decal_n)
	decal_v.set("disable_3d", true)
	decal_v.transparent_bg = true
	decal_v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	decal.texture = decal_v.get_texture()
	decal.material = Ink.lay
	decal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	decal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_fx.draw.connect(_lens)
	red = GradientTexture2D.new()
	red.fill = GradientTexture2D.FILL_RADIAL
	red.fill_from = Vector2(0.5, 0.5)
	red.fill_to = Vector2(1.05, 0.5)
	red.width = 256
	red.height = 256
	var rg := Gradient.new()
	rg.colors = PackedColorArray(
		[Color(1, 0.1, 0.05, 0), Color(1, 0.1, 0.05, 0), Color(1, 0.1, 0.05, 0.8)]
	)
	rg.offsets = PackedFloat32Array([0, 0.55, 1])
	red.gradient = rg
	alarm.texture = red
	alarm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	alarm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alarm.visible = false
	over_fx.add_child(alarm)
	fx.font = font
	fx.canvas = high
	for n in [floor_n, disc, spots[0], spots[1], decal, raft, crowd]:
		world.add_child(n)
	for n in [
		rug,
		halo,
		bed_low,
		low,
		bed_high,
		flies,
		trap,
		gang,
		guests,
		comic,
		actors,
		pegs,
		tall,
		pops,
		aloft,
		high,
		fx
	]:
		world.add_child(n)
	rug.draw.connect(
		func():
			if sim.raging:
				FuryArt.rug(rug, sim, time)
			elif sim.scale.size():
				GamesArt.scale(rug, sim, facing())
			elif sim.rally.size():
				GamesArt.net(rug, sim)
	)
	trap.draw.connect(func(): FuryArt.trap(trap, sim))
	tall.draw.connect(
		func():
			if sim.bomb.size() and sim.rest <= 0 and state != "ko":
				GamesArt.bomb(tall, sim, bomb_at, time)
			if not sim.raging:
				return
			FuryArt.tall(tall, sim, time)
			if views.size() > 1:
				FuryArt.mood(tall, sim, views[1], time)
				if Fury.dazed(sim) and not sim.blobs[1].dead:
					FuryArt.daze(tall, sim, views[1].position, views[1].rd, time)
	)
	decal_n.draw.connect(
		func(): fx.draw_splats(decal_n, decal_v.size.x / sim.size.x if sim else 1.0)
	)
	low.draw.connect(_low)
	bed_low.draw.connect(
		func():
			for d in beds:
				_shade(bed_low, d)
	)
	bed_high.draw.connect(
		func():
			for d in beds:
				_dough(bed_high, d, d.pos)
	)
	pegs.draw.connect(_pegs)
	pops.draw.connect(func(): fx.draw_pops(pops))
	comic.draw.connect(_comic)
	high.draw.connect(_high)


func start(c: Dictionary) -> void:
	real_at.clear()
	lumps.clear()
	ball_at = null
	# 上一局的面团别留到这一局的头一帧
	loose.clear()
	beds = []
	bed_key = -1
	bed_low.queue_redraw()
	bed_high.queue_redraw()
	cfg = c
	sim = Sim.new()
	sim.calm = c.get("calm", false)
	pair = c.get("pair")
	me = c.get("me", 0)
	sim.setup(
		c.arena, c.chars, c.portrait, c.get("seed", 0), c.get("adds", [{}, {}]), c.get("o", {})
	)
	marks.clear()
	pins.clear()
	cried.clear()
	mode = c.get("o", {}).get("mode", "duel")
	cam = 0
	mid = sim.size * 0.5
	if not c.get("keep", false) or crowd.size != sim.size:
		crowd.seat(sim.size, sim.arena.kind, randi(), facing())
	brains = [null, null]
	vol = [0, 0]
	inp = [{}, {}]
	for i in sim.blobs.size():
		brains[i] = Brain.new(i, c.ai[i]) if c.ai[i] >= 0 else null
	for v in views:
		v.queue_free()
	views.clear()
	for v in fakes.values():  # 影子掌柜的分身也得下台，不然会一直站到刷新网页
		v.queue_free()
	fakes.clear()
	lean = Vector2.ZERO
	for n in [rug, trap, tall]:
		n.visible = (
			sim.raging
			or n == tall and sim.bomb.size() > 0
			or n == rug and sim.scale.size() + sim.rally.size() > 0
		)
		n.queue_redraw()
	if sim.bomb.size():
		bomb_at = sim.blobs[sim.bomb.on].pos
	sink.clear()
	var looks: Array = c.get("looks", [])
	for i in mini(looks.size(), sim.blobs.size()):
		if looks[i]:
			sim.blobs[i].ch = looks[i]
	if sim.blobs.size() > 1 and c.chars[0] == c.chars[1]:
		sim.blobs[1].ch = (
			Data.twin(sim.blobs[1].ch)
			if not c.get("shadow", false)
			else Data.twin(sim.blobs[1].ch, Color("2a1a3a"), 0.72)
		)
	for b in sim.blobs:
		var v := BlobView.new().init(b.ch)
		v.rd = 4
		v.hat = c.get("hats", ["", ""])[b.id]
		actors.add_child(v)
		views.append(v)
		v.position = b.pos
	fx.size = sim.size
	if not c.get("keep", false):
		fx.clear_all()
	else:
		fx.parts.clear()
		fx.eyes.clear()
		fx.rings.clear()
	lens.clear()
	floor_vp = Vector2.ZERO
	pegs.queue_redraw()
	_scene()
	gang.queue_redraw()
	guests.queue_redraw()  # 不然上一张台面的果冻墩子会留在桌上
	nap = false
	wake = 3
	fx.warm = 2
	fx.names = "".join(c.chars.map(func(w): return Data.chars[w].ult))
	state = "intro"
	st = 0
	ts = 1
	stop = 0
	kill = 0
	roll = 0
	shade = 0
	jolt = Vector2.ZERO
	rays.clear()
	comic.queue_redraw()
	acc = 0
	tick = 0
	stats = {
		ult = [0, 0],
		miss = 0,
		against = 0,
		passed = 0,
		combo = 0,
		wave = 0,
		hits = [0, 0],
		shots = [0, 0],
		saves = [0, 0],
		catch = [0, 0],
		eat = [0, 0],
		max = [100.0, 100.0],
		t = 0.0,
		last = "",
		hurt = -9.0,
		ate_t = -9.0,
		ult_t = -9.0,
		own = 0,
		taken = 0,
		tucks = 0,  # 按过几回收炮
		tucked = 0,  # 收炮接住几炮
		golds = 0,
		dazes = 0,
		backs = 0,  # 还中几炮
	}


func go() -> void:
	state = "fight"
	st = 0


# 离撑爆多近，给音乐用
func far() -> float:
	return maxf(sim.blobs[0].fat, sim.blobs[1].fat if sim.blobs.size() > 1 else 0.0)


# 这一个是坐在这台设备前面的人在打
func hand(i: int) -> bool:
	return brains[i] == null and (pair == null or i == me)


# 联机：读一下手上的操作，再看这一拍对面的到了没有。没到就停在这儿等
func _together(dt: float) -> bool:
	while pair.hungry():
		pair.feed(ctl.read(me, sim, world.transform))
	if not pair.step():
		pair.wait += dt
		return false
	inp = pair.now
	return true


# 同一块屏幕前坐着两个人
func _shared() -> bool:
	return brains[1] == null and pair == null


# 爆的、输的是自己人，就别拿庆祝的样子对着他
func _sad(b: int) -> bool:
	return sim.coop or b == me and (sim.blobs.size() < 2 or not _shared())


func fit(vp: Vector2) -> Transform2D:
	if sim == null:
		return Transform2D()
	var a := Vector2(vp.x - margins.x - margins.z, vp.y - margins.y - margins.w)
	# 抢丸子时两头多留一截，碗不能被体重条和屏幕边切掉
	var rim := Vector2(84, 84)
	if sim.ball:
		rim[1 if sim.portrait else 0] = 264
	var s := minf(a.x / (sim.size.x + rim.x), a.y / (sim.size.y + rim.y))
	var c := Vector2(margins.x, margins.y) + a * 0.5
	return Transform2D(0, Vector2(s, s), 0, c - sim.size * 0.5 * s)


func _process(dt: float) -> void:
	if sim == null or state == "off" or nap and wake <= 0:
		spare = -1
		return
	wake -= 1
	_back()
	var real := minf(dt, 0.05)
	time += real
	st += real
	if stop > 0:
		stop -= real
		dt = 0
	else:
		dt = real * ts
	if state == "kill":
		dt = 0
		if st >= kill:
			_pop(last)
	if state == "ko":
		ts = lerpf(0.12, 1.0, smoothstep(0.45, 1.1, st))
	elif ts < 1:
		ts = minf(1, ts + real * 1.7)
	if state == "fight":
		acc += dt if pair == null else dt * pair.pace
		while acc >= 1.0 / 120 and state == "fight":
			if pair and tick % 2 == 0 and not _together(real):
				acc = 1.0 / 120
				break
			acc -= 1.0 / 120
			tick += 1
			for i in sim.blobs.size() if pair == null else 0:
				if hand(i):
					inp[i] = ctl.read(i, sim, world.transform)
				elif tick % 2:  # 电脑隔步想一次，省一半力气
					inp[i] = brains[i].act(sim, 1.0 / 60)
			sim.step(1.0 / 120, inp)
			if pair:
				pair.over = sim.over
				if tick % 2 == 0:
					pair.check(sim)
			_events()
		stats.t = sim.t
		stats.combo = sim.top
		stats.wave = sim.wave
		if not quiet:
			Snd.heat = (
				clampf(
					maxf(
						far() * 1.5 - 0.55, sim.mobs.size() * 0.07 - 0.2 if mode == "wave" else 0.0
					),
					0,
					0.75
				)
				+ (0.35 if sim.lit or sim.raged else 0.0)
			)
	_ahead()
	_split(real)
	for i in sim.blobs.size():
		var b := sim.blobs[i]
		stats.max[i] = maxf(stats.max[i], b.m)
		var v := views[i]
		if b.dead:
			if sink.has(i):  # 掉进汤里：转着圈往下沉
				sink[i] += dt
				var u := clampf(sink[i] / 0.7, 0, 1)
				v.scale = Vector2.ONE * (1 - 0.75 * u)
				v.rotation = u * 3
				v.modulate = Color(1, 1 - 0.4 * u, 1 - 0.6 * u, 1 - u * u)
				v.animate(dt, b.r())
			continue
		v.hop = b.air * 250
		v.rest = spare == i % 2
		v.sync(b, dt, b.r() * (1 + b.air * 0.35))
		if b.heat >= 1 and not v.hot and state == "fight" and hand(i):
			_snd("ready")
			fx.ring(b.pos, 40, 220, Color("ffb52e"), 0.5, 16)
			if not i in cried:  # 眼睛都盯着自己，就在自己头上喊一声。一局一回，脚下的火一直在
				cried.append(i)
				fx.say(
					b.pos + Vector2(0, (b.r() + 74) * (1 if facing() and i == 1 else -1)),
					Lang.t("say.ready"),
					Color("ffb52e"),
					50,
					1.1,
					facing() and i == 1
				)
			hint.emit("heat")
		v.hot = b.heat >= 1
		if Ult.rolling(b):
			v.rotation += dt * 17
		elif v.rotation != 0:
			v.rotation = 0
		if Ult.mouth(b):
			v.gape = 1.7
			v.charge = -1
	if state == "kill":  # 快炸的那个越鼓越大，抖得厉害
		var v := views[last.b]
		var u := clampf(st / kill, 0, 1)
		v.scale = Vector2.ONE * (1 + 0.3 * u * u)
		if Save.d.shake:
			v.position += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (3 + 11 * u)
	if state == "ko":
		var w: BlobView = views[sim.winner] if sim.winner < views.size() else null
		if w:
			w.joy = 1
			w.hop = absf(sin(st * 7)) * 34 * clampf(st - 0.5, 0, 1)
			w.ouch = 0
		if st > 2.5:
			state = "done"
			round_over.emit(sim.winner)
	var at := (
		views[0].position if views.size() < 2 else (views[0].position + views[1].position) * 0.5
	)
	crowd.rest = spare == 1
	fx.tick(dt, real)
	crowd.tick(real, at)
	for l in lens:
		l[4] -= real
		l[1].y += l[5] * real * (1.4 - l[4] / l[6])
	lens = lens.filter(func(l): return l[4] > 0)
	if not Save.d.shake:
		shake = 0
		zoom = minf(zoom, 0.05)
		jolt = Vector2.ZERO
		roll = 0
	shake = maxf(0, shake - real * shake * 6 - real * 2)
	if state == "kill":
		zoom = lerpf(zoom, _near(), 1 - exp(-16 * real))
	else:
		zoom = lerpf(zoom, 0, 1 - exp(-3.2 * real))
		roll = lerpf(roll, 0, 1 - exp(-3 * real))
	jolt *= exp(-13 * real)
	var vp := get_viewport_rect().size
	var tr := fit(vp)
	var z := 1 + zoom
	var sc := tr.get_scale().x
	var f := tr * focus
	var o := (vp * 0.5 - f) * zoom * 0.8
	world.transform = Transform2D(
		0,
		Vector2.ONE * sc * z,
		0,
		f + (tr.origin - f) * z + o + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake + jolt
	)
	if (
		sim.blobs.size() > 1
		and mode == "duel"
		and state in ["fight", "intro"]
		and not cfg.get("demo", false)
	):  # 贴身肉搏时推近一点
		var gap := sim.blobs[0].pos.distance_to(sim.blobs[1].pos)
		cam = lerpf(cam, clampf((820 - gap) / 520, 0, 1) * 0.13, 1 - exp(-2.2 * real))
	else:
		cam = lerpf(cam, 0, 1 - exp(-2.2 * real))
	mid = mid.lerp(at, 1 - exp(-4 * real))
	if cam > 0.001:
		var q := tr * mid
		world.transform = (
			Transform2D(
				0, Vector2.ONE * (1 + cam), 0, q - q * (1 + cam) + (vp * 0.5 - q) * cam * 0.7
			)
			* world.transform
		)
	if sim.raging or sim.scale.size():  # 肉包一发飙，整张桌子都歪过去；压秤时往重的那头歪
		var want := sim.tilt if sim.raging else Vector2(-sim.scale.at, 0)
		lean = lean.lerp(want * (1.0 if Save.d.shake else 0.3), 1 - exp(-7 * real))
		if lean.length_squared() > 0.0001:
			var h := vp * 0.5
			var g := Transform2D(lean.x * 0.036, h) * Transform2D(0, -h)
			world.transform = Transform2D(0, lean * Vector2(10, 26)) * g * world.transform
	if absf(roll) > 0.001:
		var h := vp * 0.5
		var u := minf(1, zoom / 0.2)
		world.transform = Transform2D(roll * u, h) * Transform2D(0, -h) * world.transform
	_floor(vp, tr)
	_cover(vp)
	if rays.size() or shade > 0:
		shade -= real
		for q in rays:
			q[2] -= real
		rays = rays.filter(func(q): return q[2] > 0)
		pegs.modulate = Color(0.34, 0.27, 0.38) if shade > 0 else Color.WHITE  # 木桩在人上面，单独压黑
		comic.queue_redraw()
	if disc.visible:
		disc.rotation = sim.spin
	if sim.lid > 0:
		raft.scale = Vector2.ONE * sim.lid / 432
		raft.rotation = 0.03 * sin(time * 0.8)
		raft.position = sim.size * 0.5 + Vector2(sin(time * 0.9), cos(time * 1.3)) * 3
	if sim.bomb.size():
		var v := views[sim.bomb.on]
		var head := v.position - Vector2(0, v.rd + 40 + v.hop)
		bomb_at = bomb_at.lerp(head, 1 - exp(-13 * real))
		tall.queue_redraw()
	if sim.scale.size():
		rug.queue_redraw()
	for c in spots:
		if c.visible:
			c.material.set_shader_parameter("time", time)
	if fx.fresh:
		_splats()
	_settle()
	ShotsArt.track(sim)
	low.queue_redraw()
	flies.queue_redraw()
	aloft.queue_redraw()
	halo.queue_redraw()
	if sim.raging:
		_fury(dt)
	if popping or fx.pops.size():
		popping = fx.pops.size() > 0
		pops.queue_redraw()
	high.queue_redraw()
	if busy or sim.mobs.size() or sim.ball or sim.dishes.size():
		busy = sim.mobs.size() > 0 or sim.ball != null or sim.dishes.size() > 0
		gang.queue_redraw()
		guests.queue_redraw()
	elif sim.arena.kind == 5:
		guests.queue_redraw()
	if lens.size() or wet:
		wet = lens.size() > 0
		over_fx.queue_redraw()
	alarm.visible = false
	# 自己快炸了，屏幕边上发红
	for i in sim.blobs.size():
		if hand(i) and not sim.blobs[i].dead and sim.blobs[i].over > 0 and state == "fight":
			alarm.visible = true
			alarm.size = vp
			alarm.modulate.a = 0.6 + 0.4 * sin(time * 24)


# 每秒画到八十帧以上时，每一帧能用的时间只有一半。表情、体重条、围观的人这些小动静一秒换六十次就够，
# 分成两拨轮着画；走位、炮弹、影子还是每帧都动
func _split(real: float) -> void:
	_beat = lerpf(_beat, real, 0.05)
	spare = -1 if _beat > 1.0 / 80 else 1 if spare != 1 else 0


func _ahead() -> void:
	if state != "fight" or acc <= 0:
		return
	for b in sim.blobs:
		if not b.dead and b.air <= 0:
			real_at.append(b)
			b.was = b.pos
			b.pos += b.vel * acc
	for d in sim.doughs:
		lumps.append(d)
		d.was = d.pos
		d.was_z = d.z
		if d.z > 0 and d.fly <= 0:
			d.z = maxf(0.01, d.z - 620.0 * acc)
		else:
			d.pos += d.vel * acc
	for q in sim.mobs:
		if not q.dead and q.kind != "ke":
			real_at.append(q)
			q.was = q.pos
			q.pos += q.vel * acc
	if sim.ball:
		var o := sim.ball
		ball_at = o
		o.was = o.pos
		o.pos += o.vel * acc


func _back() -> void:
	for b in real_at:
		b.pos = b.was
	real_at.clear()
	for d in lumps:
		d.pos = d.was
		d.z = d.was_z
	lumps.clear()
	if ball_at:
		ball_at.pos = ball_at.was
		ball_at = null


# 换场地或转屏时摆一次：转盘、履带、水纹、溅馅的那层
func _scene() -> void:
	var k: int = sim.arena.kind
	var p := sim.portrait
	disc.visible = k == 2
	disc.position = sim.size * 0.5
	raft.visible = k == 8
	for i in 2:
		var c: ColorRect = spots[i]
		c.visible = k == 4 or k == 3 and i == 0 and pic > 0
		c.material.set_shader_parameter("kind", k)
		c.material.set_shader_parameter("dir", 1.0 if i == 0 else -1.0)
		c.size = sim.size if k == 3 else Vector2(1600, 216)
		c.material.set_shader_parameter("size", c.size)
		c.rotation = PI / 2 if k == 4 and p else 0.0
		c.position = (
			Vector2.ZERO
			if k != 4
			else Vector2(0, 108 + 468 * i) if not p else Vector2(324 + 468 * i, 0)
		)
	if k == 2:
		disc.texture = Bits.tex("disc")
	elif k == 8:
		raft.texture = Bits.tex("raft")
	elif k == 4:
		for c in spots:
			c.material.set_shader_parameter("tile", Bits.tex("belt"))
	var s: float = [0.6, 0.75 if DisplayServer.is_touchscreen_available() else 1.0, 1.25][pic]
	decal_v.size = Vector2i(sim.size * s)
	decal.size = sim.size
	_splats(true)


# 只把新溅上去的补画到图上，旧的已经在图里
func _splats(all := false) -> void:
	fx.drawn = 0 if all else fx.shown
	fx.shown = fx.splats.size()
	fx.fresh = false
	decal.visible = fx.shown > 0
	decal_v.render_target_clear_mode = (
		SubViewport.CLEAR_MODE_ONCE if all else SubViewport.CLEAR_MODE_NEVER
	)
	decal_n.queue_redraw()
	decal_v.render_target_update_mode = SubViewport.UPDATE_ONCE


# 贴图只盖住镜头看得到的那块，外加一圈给晃动和拉近用的余量
func _floor(vp: Vector2, tr: Transform2D) -> void:
	var sc := tr.get_scale().x
	if (
		vp == floor_vp
		and tr == floor_tr
		and sim.arena.kind == floor_kind
		and sim.portrait == floor_up
	):
		return
	floor_vp = vp
	floor_tr = tr
	floor_kind = sim.arena.kind
	floor_up = sim.portrait
	var ext := vp / sc * 1.1
	var org := tr.affine_inverse() * (vp * 0.5) - ext * 0.5
	var win := Vector2(get_window().size)
	var px := ext * sc * (win.x / vp.x)
	var top: float = [
		1024.0, 1536.0 if DisplayServer.is_touchscreen_available() else 2048.0, 4096.0
	][pic]
	px *= minf(1, top / maxf(px.x, px.y))
	floor_v.size = Vector2i(px.ceil())
	floor_c.size = px.ceil()
	floor_n.position = org
	floor_n.size = ext
	fmat.set_shader_parameter("size", sim.size)
	if floor_kind != table:  # 台面图大，只留眼前这一张
		table = floor_kind
		fmat.set_shader_parameter("table", Bits.read("top%d" % table))
		fmat.set_shader_parameter("cloth", Bits.read("cloth%d" % table))
		fmat.set_shader_parameter("side", SIDE[table])
	fmat.set_shader_parameter("portrait", sim.portrait)
	fmat.set_shader_parameter("view", Vector4(org.x, org.y, ext.x, ext.y))
	floor_v.render_target_update_mode = SubViewport.UPDATE_ONCE


# 晃、推近、歪桌子都不能把地板的边露出来：露了多少就挪回来多少
func _cover(vp: Vector2) -> void:
	var g := world.transform
	var a := g.get_rotation()
	var half := floor_n.size * 0.5 * g.get_scale()
	var off := (vp * 0.5 - g * (floor_n.position + floor_n.size * 0.5)).rotated(-a)
	var c := absf(cos(a))
	var s := absf(sin(a))
	var room := half - Vector2(vp.x * c + vp.y * s, vp.x * s + vp.y * c) * 0.5
	room = room.max(Vector2.ZERO)
	var want := off.clamp(-room, room)
	if want != off:
		world.transform = Transform2D(0, (off - want).rotated(a)) * g


func turn() -> void:
	_back()
	bed_key = -1
	var p := sim.portrait
	var w := sim.size.x
	var h := sim.size.y
	sim.turn()
	fx.size = sim.size
	crowd.seat(sim.size, sim.arena.kind, randi(), facing())
	for i in marks.size():
		marks[i] = Vector2(h - marks[i].y, marks[i].x) if p else Vector2(marks[i].y, w - marks[i].x)
	for s in fx.splats:
		s[0] = Vector2(h - s[0].y, s[0].x) if p else Vector2(s[0].y, w - s[0].x)
	fx.parts.clear()
	fx.eyes.clear()
	pegs.queue_redraw()
	rug.queue_redraw()
	rays.clear()
	comic.queue_redraw()
	if state == "kill":
		focus = sim.blobs[last.b].pos
	_scene()


func _lens() -> void:
	for l in lens:  # 馅糊到镜头上，慢慢往下淌
		var a := clampf(l[4] / l[6] * 2.2, 0, 1)
		var age: float = l[6] - l[4]
		var r: float = l[0] * minf(1, age * 14) * 1.47
		var drip: float = age * l[5] * 1.4
		var c := Color(l[2], a * 0.95)
		var p: Vector2 = l[1]
		Ink.put(over_fx, Rect2(p.x - r, p.y - r, r * 2, r * 2 + drip * 1.6), Ink.GOO, c, l[7], 1)


# 只有真人在玩才震
func _buzz(ms: int, amp: float) -> void:
	if quiet or not Save.d.buzz:
		return
	Input.vibrate_handheld(ms, amp)
	for d in Input.get_connected_joypads():
		Input.start_joy_vibration(d, amp * 0.5, amp, ms / 1000.0)


func facing() -> bool:
	return sim.portrait and _shared() and brains[0] == null and sim.blobs.size() > 1


# 正中间的大字。面对面坐时对面那句倒过来写
func _call_out(a: String, b: String, sz: int, life: float) -> void:
	var col := func(k: String) -> Color:
		return Color("ffd84d") if k != "say.conceded" else Color("ff8a6a")
	if not facing():
		fx.say(sim.size * 0.5 - Vector2(0, 40), Lang.t(a), col.call(a), sz, life)
		return
	fx.say(sim.size * 0.5 + Vector2(0, 170), Lang.t(a), col.call(a), sz, life)
	fx.say(sim.size * 0.5 - Vector2(0, 170), Lang.t(b), col.call(b), sz, life, true)


func _snd(n: String, pitch := 1.0, vol := 0.0) -> void:
	if not quiet:
		Snd.play(n, pitch, vol)


func _events() -> void:
	for e in sim.events:
		event.emit(e)
		match e.k:
			"charge":
				pass
			"tuck":
				var v := views[e.b]
				v.kick(Vector2.UP, 1.4)
				fx.ring(e.pos, 40 + 60 * e.c, 12, Color("8fe3ff"), 0.2, 9)
				_snd("tuck")
				if hand(e.b):
					stats.tucks += 1
					_buzz(15, 0.3)
			"shoot":
				var v := views[e.b]
				v.spit = 1
				v.kick(-e.dir, 0.5 + e.c)
				stats.shots[e.b] += int(not e.has("ult"))
				fx.burst_dots(
					e.pos,
					e.dir,
					4 + int(e.c * 9),
					420,
					sim.blobs[e.b].ch.skin,
					0.5,
					5 + e.c * 5,
					0.3
				)
				fx.ring(e.pos, 8, 34 + 46 * e.c, Color(1, 1, 1, 0.7), 0.22, 7)
				_snd(
					"back" if e.back else "spit_big" if e.c > 0.55 else "spit",
					(
						(1.12 - e.c * 0.25 + randf_range(-0.05, 0.05))
						* (ShotsArt.PITCH[Shots.LOOK[sim.blobs[e.b].ch.id]] if not e.back else 1.0)
					)
				)
				if sim.blobs[e.b].ch.shot == "lob" and sim.rally.is_empty() and not e.has("ult"):
					_snd("toss", 1.15 - e.c * 0.3, -3)
				shake = maxf(shake, e.c * 7)
				if e.c > 0.8:
					stop = maxf(stop, 0.02)
				if hand(e.b):
					hint.emit("shot")
				elif sim.blobs[e.b].ch.shot == "lob" and sim.rally.is_empty() and not e.has("ult"):
					hint.emit("lob")
			"empty":
				_snd("empty")
				fx.say(
					sim.blobs[e.b].pos + Vector2(0, -70), Lang.t("say.empty"), Color("fff3dc"), 34
				)
				if hand(e.b):
					hint.emit("empty")
			"hit":
				var b := sim.blobs[e.b]
				var v := views[e.b]
				var big := clampf(e.m / 40.0, 0, 1)
				v.ouch = 1
				v.kick(e.dir, 1.2 + big * 3)
				v.rv += 300 * big
				if e.by >= 0 and e.by != e.b and e.vol != 0 and e.vol != vol[e.by]:
					stats.hits[e.by] += 1
					vol[e.by] = e.vol
					stats.backs += int(e.by == me and e.back and not sim.coop)
				if e.b == me and e.by != me and e.m > 1:
					stats.hurt = sim.t
					stats.taken += int(e.by == 1 - me)
				if e.b == 1 - me:
					stats.last = (
						(
							"ult"
							if e.vol == 0 and sim.t - stats.ult_t < 5.0
							else "back" if e.back else "bank" if e.bounced > 0 else "shot"
						)
						if e.by == me
						else ""
					)
				if Ult.rolling(b):
					v.ouch = 0
				if e.back and e.by != e.b:
					fx.say(
						b.pos - Vector2(0, b.r() + 60), Lang.t("say.back"), Color("8fe3ff"), 58, 1.0
					)
					crowd.cheer(0.7)
				crowd.cheer(big * 0.7)
				fx.burst_dots(
					e.pos,
					-e.dir,
					7 + int(big * 14),
					500,
					b.ch.skin.lerp(b.ch.fillc, b.fat),
					0.8,
					6 + big * 7,
					0.5
				)
				fx.ring(e.pos, 10, 60 + 90 * big, Color(1, 0.95, 0.8, 0.95), 0.28, 12)
				if e.m >= 3 and e.look in range(8):
					ShotsArt.hit(self, e, big)
				elif e.m >= 3:
					fx.pow_at(e.pos, 24 + 46 * big, false)
				if e.m >= 3:
					fx.say(
						(
							b.pos
							+ Vector2(
								randf_range(-0.7, 0.7) * b.r(), -b.r() * randf_range(1.0, 1.35)
							)
						),
						"+%d" % roundi(e.m),
						Color("ffd84d") if big < 0.6 else Color("ff6a3d"),
						int(34 + 42 * big)
					)
				_snd(
					"hit_big" if big > 0.45 else "hit", 1.15 - big * 0.3 + randf_range(-0.06, 0.06)
				)
				shake = maxf(shake, 4 + big * 14)
				stop = maxf(stop, 0.025 + big * 0.085)
				jolt = e.dir * (6 + 30 * big)
				if big > 0.5:
					_rays(e.pos, Color(1, 0.97, 0.88, 0.6 * big), 0.2, 0.0)
				if e.by >= 0 and hand(e.by) and mode == "duel":
					hint.emit("hit")
				if hand(e.b):
					_buzz(18 + int(big * 40), 0.3 + big * 0.6)
					if b.m / b.limit > 0.8:
						hint.emit("fat")
					elif e.m > 6 and sim.can_tuck(b) and stats.tucks == 0:
						hint.emit("tuck")
				if e.by >= 0 and hand(e.by) and sim.blobs[e.by].heat >= 1:
					hint.emit("heat")
			"catch":
				var v := views[e.b]
				v.gulp = 1
				v.kick(Vector2.DOWN, 2.2)
				v.rv += 160
				var n: int = sim.rally.get("n", 0)
				if n == 0:  # 打来回时接一下是家常便饭，不算接炮，也不用慢下来看
					stats.catch[e.b] += 1
					if e.b == me:
						stats.tucked += int(e.tuck)
						stats.golds += int(e.gold)
					ts = minf(ts, 0.35)
					zoom = maxf(zoom, 0.08)
					focus = e.pos
					_rays(e.pos, Color("ffd84d") if e.gold else Color("8fe3ff"), 0.32, 0.0)
				stop = maxf(stop, 0.09 if n == 0 else 0.02)
				_snd("catch", 1.0 if n == 0 else minf(1.7, 0.95 + n * 0.05))
				crowd.cheer(0.8 if n == 0 else minf(1, n * 0.1))
				fx.say(
					sim.blobs[e.b].pos - Vector2(0, sim.blobs[e.b].r() + 40),
					Lang.t("say.catch") if n == 0 else Lang.t("say.rally", n),
					Color("ffd84d") if e.gold or n > 7 else Color("8fe3ff"),
					62 + mini(n, 16) * 2,
					0.9
				)
				fx.ring(e.pos, 20, 150, Color("8fe3ff"), 0.4, 18)
				fx.burst_dots(e.pos, Vector2.UP, 12, 460, Color("d8f6ff"), 3, 6, 0.4)
				if hand(e.b):
					_buzz(30, 0.5)
					hint.emit("catch")
			"shell":
				fx.say(e.pos, Lang.t("say.shell"), Color("ffc6e0"), 40)
				_snd("shell")
				fx.burst_dots(e.pos, Vector2.UP, 16, 420, Color("ffc6e0"), 3, 7, 0.6)
			"fire":
				if not cfg.get("demo", false):
					fx.say(
						sim.size * Vector2(0.5, 0.42), Lang.t("say.fire"), Color("ff8a3d"), 92, 1.6
					)
					_snd("fire")
					crowd.cheer(1)
			"primed":
				if hand(e.b):
					fx.say(
						sim.blobs[e.b].pos - Vector2(0, sim.blobs[e.b].r() + 70),
						Lang.t("say.primed"),
						Color("ffd84d"),
						54,
						0.7
					)
					_snd("ready", 1.3)
					_buzz(25, 0.4)
			"ult":
				stats.ult[e.b] += 1
				if e.b == me:
					stats.ult_t = sim.t
				var v := views[e.b]
				v.kick(Vector2.DOWN, 5)
				shake = 14
				crowd.cheer(1)
				_snd("ult")
				fx.ring(e.pos, 30, 420, Color("ffd84d"), 0.6, 26)
				fx.burst_dots(e.pos, Vector2.UP, 22, 620, Color("ffb52e"), 3, 9, 0.7)
				if not cfg.get("demo", false) and not quiet:
					stop = 0.52
					ult.emit(e.b)
			"slam":
				shake = 34
				zoom = maxf(zoom, 0.07)
				focus = e.pos
				stop = maxf(stop, 0.06)
				_snd("stomp", 0.85)
				_snd("hit_big", 0.7)
				fx.ring(e.pos, 40, Ult.SLAM + 60, Color("ffe0a8"), 0.45, 40)
				fx.ring(e.pos, 20, 430, Color(1, 1, 1, 0.5), 0.6, 14)
				views[e.b].kick(Vector2.DOWN, 7)
				_buzz(90, 0.8)
				for i in 16:
					fx.p(
						e.pos + Vector2.from_angle(TAU * i / 16) * 60,
						Vector2.from_angle(TAU * i / 16) * randf_range(260, 520),
						randf_range(16, 30),
						Color(1, 0.96, 0.86, 0.7),
						0.6,
						2
					)
			"spray":
				_snd("spit", randf_range(1.1, 1.4), -5)
				fx.burst_dots(
					e.pos,
					Vector2.from_angle(randf() * TAU),
					4,
					300,
					sim.blobs[e.b].ch.skin,
					3,
					5,
					0.3
				)
			"crack":
				_snd("shell", 0.8)
				_snd("spit_big", 1.3)
				shake = maxf(shake, 9)
				views[e.b].kick(Vector2.UP, 3)
				fx.ring(e.pos, 30, 260, Color("ffe9bd"), 0.35, 16)
			"pop":
				var c: Color = GUT.get(e.kind, Color("d8691c"))
				var big: float = e.r / 34.0
				popped = e.pos
				_snd("pop", minf(2.0, 0.85 + e.n * 0.085))
				shake = maxf(shake, 5 + big * 5)
				stop = maxf(stop, 0.012 if e.n < 4 else 0.025)
				crowd.cheer(0.18 + e.n * 0.06)
				for i in 4:
					var way := Vector2.from_angle(randf() * TAU)
					var at: Vector2 = e.pos + way * e.r * randf_range(0.3, 1.9)
					at = at.clamp(Vector2.ONE * 8, sim.size - Vector2.ONE * 8)
					fx.splat(at, e.r * randf_range(0.25, 0.7), c)
				fx.ring(
					e.pos,
					e.r * 0.5,
					250.0 if e.kind == "pao" else 150.0,
					Color(1, 0.95, 0.8, 0.9),
					0.3,
					14
				)
				fx.pow_at(e.pos, e.r * (2.6 if e.kind == "pao" else 2.1), false)
				fx.burst_dots(e.pos, Vector2.UP, 12, 560 * big, c, 3, 9, 0.55)
				for i in 6:
					fx.p(
						e.pos,
						Vector2.from_angle(randf() * TAU) * randf_range(260, 620),
						randf_range(9, 18),
						Color("fbeedb"),
						0.8,
						1,
						500,
						1.7
					)
				if e.n >= 2:
					fx.say(
						e.pos - Vector2(0, e.r + 24),
						Lang.t("say.combo", e.n),
						(
							Color("ffd84d")
							if e.n < 5
							else Color("ff8a3d") if e.n < 9 else Color("ff5a8a")
						),
						mini(110, 38 + e.n * 7),
						0.9
					)
				if e.kind == "pao":
					_snd("vent", 1.3)
					shake = maxf(shake, 16)
				_buzz(16, 0.4)
			"feed":
				_snd("hit", randf_range(1.2, 1.4), -5)
				fx.burst_dots(e.pos, Vector2.UP, 4, 260, Color("fff3dc"), 3, 5, 0.3)
			"bite":
				fx.say(e.pos, Lang.t("say.bite"), Color("ff8a6a"), 44)
				_snd("bite")
				shake = maxf(shake, 8)
			"pea":
				_snd("spit", 1.5, -6)
			"fuse":
				_snd("fuse")
				fx.say(e.pos - Vector2(0, 50), Lang.t("say.fuse"), Color("ffb52e"), 34, 0.8)
			"boom":
				shake = 24
				_snd("burst", 1.5, -4)
				if e.has("big"):  # 炮仗在人头上炸了
					_snd("bang")
					stop = 0.08
					zoom = 0.12
					focus = e.pos
					sink[e.b] = 0.3
					fx.say(e.pos - Vector2(0, 90), Lang.t("say.bang"), Color("ffd84d"), 130, 1.1)
				fx.ring(e.pos, 30, e.r + 40, Color("ff8a3d"), 0.4, 34)
				fx.pow_at(e.pos, e.r * 0.95, true)
				fx.burst_dots(e.pos, Vector2.UP, 24, 760, Color("ff6a3d"), 3, 11, 0.6)
			"clang":
				fx.say(e.pos, Lang.t("say.clang"), Color("dfe8f0"), 40, 0.5)
				_snd("clang", randf_range(0.92, 1.1))
				fx.burst_dots(e.pos, Vector2.UP, 6, 420, Color("ffe9a0"), 3, 4, 0.25)
			"wave":
				fx.say(
					sim.size * 0.5 - Vector2(0, 170),
					Lang.t("say.wave", e.n) if e.n != e.all else Lang.t("say.last"),
					Color("ffd84d"),
					110,
					1.3
				)
				_snd("go", 0.9)
				if mode == "wave":
					hint.emit("wave")
			"help":
				if mode == "duel":
					fx.say(e.pos - Vector2(0, 110), Lang.t("say.help"), Color("ff8a6a"), 60, 0.9)
					_snd("tick", 0.7)
			"sit":
				hint.emit(e.taste if e.taste != "" else "serve")
				_snd("tick", 1.5, -8)
				fx.ring(e.pos, 20, 100, Color("ffd84d"), 0.4, 8)
			"plate":
				_snd("land", 1.3)
				fx.burst_dots(e.pos, Vector2.UP, 5, 260, Color("fff3dc"), 2, 6, 0.35)
			"served":
				_snd("serve", minf(1.6, 1 + e.n * 0.035))
				fx.say(
					e.pos,
					Lang.t("say.yum") if e.run < 2 else Lang.t("say.run", e.run),
					Color("9be37a") if e.run < 3 else Color("ffd84d"),
					mini(92, 54 + e.run * 6),
					0.9
				)
				crowd.cheer(0.35)
				for i in 10:
					fx.p(
						e.pos,
						Vector2.from_angle(randf() * TAU) * randf_range(200, 480),
						randf_range(8, 15),
						[Color("ffd84d"), Color("ff6a8a"), Color("9be37a")][i % 3],
						0.8,
						1,
						400
					)
			"angry":
				_snd("angry")
				shake = 14
				fx.say(e.pos, Lang.t("say.leave"), Color("ff5a3d"), 56, 1.0)
				stats.miss += 1
			"knock":
				if e.m > 0.4:
					_snd("knock", randf_range(0.9, 1.1) - minf(0.25, e.m * 0.01), -4)
					fx.ring(e.pos, 10, 50 + e.m * 3, Color(1, 0.95, 0.85, 0.8), 0.22, 8)
			"goal":
				_snd("cheer")
				_snd("goal")
				shake = 26
				zoom = 0.1
				focus = e.pos
				stop = 0.08
				crowd.cheer(1.5)
				_call_out(
					"say.goal" if e.by == me or not facing() and _shared() else "say.conceded",
					"say.goal" if e.by == 1 else "say.conceded",
					150,
					1.3
				)
				fx.ring(e.pos, 40, 400, Color("ffd84d"), 0.6, 30)
				for i in 40:
					fx.p(
						e.pos,
						Vector2.from_angle(randf() * TAU) * randf_range(200, 1100),
						randf_range(9, 18),
						[Color("ffd84d"), Color("ff6a3d"), Color("8fe3ff"), Color("9be37a")][i % 4],
						1.2,
						1,
						300
					)
				if e.by == 1 - me:
					stats.against += 1
					if sim.ball.by == me:
						stats.own += 1
			"dish":
				hint.emit("dish")
				_snd("land", 1.5)
				fx.ring(e.pos, 20, 110, Color("fff3dc"), 0.35, 10)
			"got":
				_snd("gift", 1.2)
				fx.say(
					e.pos - Vector2(0, 40),
					Lang.t(
						(
							"say."
							+ {
								chili = "chili",
								fire = "quick",
								shell = "guard",
								haw = "haw",
								pepper = "pepper"
							}[e.id]
						)
					),
					Color("ffd84d"),
					48,
					1.1
				)
				fx.ring(e.pos, 20, 170, Color("ffd84d"), 0.4, 14)
			"bust", "split":
				if e.k == "split":
					hint.emit("split")
				var b := sim.blobs[e.b]
				fx.pop(b)
				fx.pow_at(b.pos, maxf(190, b.r() * 2.3), true)
				views[e.b].visible = false
				shake = 34
				stop = 0.08
				_snd("burst")
				crowd.cheer(1)
				fx.say(
					b.pos - Vector2(0, 60),
					Lang.t("say.burst" if e.k == "bust" else "say.split"),
					Color("ffd84d"),
					110,
					1.2
				)
				if e.k == "bust" and hand(e.b):
					_buzz(200, 1)
			"back":
				sink.erase(e.b)
				views[e.b].scale = Vector2.ONE
				views[e.b].rotation = 0
				views[e.b].modulate = Color.WHITE
				views[e.b].visible = true
				views[e.b].rd = 8
				views[e.b].position = e.pos
				fx.ring(e.pos, 20, 200, Color("9be37a"), 0.5, 16)
				_snd("saved")
				fx.say(e.pos - Vector2(0, 80), Lang.t("say.anew"), Color("9be37a"), 48)
			"revive":
				hint.emit("revive")
				views[e.b].rd = 20
				shake = 40
				ts = 0.25
				zoom = 0.14
				focus = e.pos
				stop = 0.1
				_snd("burst", 0.8)
				_snd("over", 0.6)
				_rays(e.pos, Color("ff9db0"), 0.7, 0.0)
				fx.ring(e.pos, 60, 800, Color("ff9db0"), 0.8, 40)
				fx.say(e.pos - Vector2(0, 140), Lang.t("say.revive"), Color("ff5a3d"), 120, 1.5)
				crowd.cheer(1.6)
				var b := sim.blobs[e.b]
				for i in 14:
					fx.splat(
						(b.pos + Vector2.from_angle(randf() * TAU) * randf_range(40, 260)).clamp(
							Vector2.ONE * 8, sim.size - Vector2.ONE * 8
						),
						randf_range(14, 44),
						b.ch.fillc
					)
			"clear", "fail":
				var mine: bool = sim.winner == (me if not sim.coop else 0)
				if e.k == "clear" and (mine or _shared()):
					_snd("cheer")
					_snd("go")
					crowd.cheer(1.6)
				ko.emit()
				state = "ko"
				st = 0.5
				acc = 0
				if e.k == "clear" and mode == "wave" and mine:  # 最后一只：也定一下
					st = 0.2
					stop = 0.26
					zoom = 0.24
					focus = popped
					_rays(popped, Color("ffe9a8"), 0.42, 0.5 if Save.d.shake else 0.0)
				stats.combo = sim.top
				var good := mine or _shared() and sim.blobs.size() > 1 and not sim.coop
				var won := {wave = "clear", serve = "served", scale = "tipped"}
				var bad := {serve = "gone", scale = "outweighed"}
				var word: String = won.get(mode, "win") if good else bad.get(mode, "lose")
				var tone := Color("ffd84d") if good else Color("ff8a6a")
				fx.say(sim.size * Vector2(0.5, 0.42), Lang.t("say." + word), tone, 150, 1.7)
				if good:
					for i in 60:
						fx.p(
							Vector2(randf() * sim.size.x, -20),
							Vector2(randf_range(-80, 80), randf_range(100, 420)),
							randf_range(9, 18),
							[Color("ffd84d"), Color("ff6a3d"), Color("8fe3ff"), Color("9be37a")][
								i % 4
							],
							2.4,
							1,
							160,
							0.6
						)
			"rage":
				shake = 26
				zoom = 0.16
				focus = e.pos
				ts = 0.4
				stop = maxf(stop, 0.12)
				_rays(e.pos, Color("ff6a5a"), 0.6, 0.0)
				fx.say(e.pos - Vector2(0, 130), Lang.t("say.rage"), Color("ff5a3d"), 96, 1.1)
				fx.ring(e.pos, 60, 700, Color("ff9db0"), 0.7, 36)
				_snd("stomp")
				_snd("over", 0.7)
				views[1].kick(Vector2.DOWN, 6)
				crowd.cheer(1)
				if e.id == "shed":
					views[1].bald()
			"fury":
				_cast(e)
			"mark", "leg", "splat", "dash", "crash", "chomp", "stick", "prick", "poof":
				_fury_fx(e)
			"drum", "pass", "point", "fall", "plop", "cat", "purr", "refuse", "heart", "lastcall":
				GamesArt.play(self, e)
			"deal", "burn", "hiss":
				GamesArt.play(self, e)
			"gild", "golden", "daze":
				stats.dazes += int(e.k == "daze")
				_gold_fx(e)
			"eat":
				stats.eat[e.b] += 1
				if e.b == me and e.m > 1:
					stats.ate_t = sim.t
				views[e.b].gulp = 1
				views[e.b].kick(Vector2.UP, 0.5)
				_snd("eat", randf_range(0.92, 1.1))
				fx.say(
					e.pos + Vector2(0, -40), "+%d" % maxi(1, roundi(e.m)), Color("fff3dc"), 28, 0.6
				)
			"over":
				var b := sim.blobs[e.b]
				fx.say(
					b.pos + Vector2(0, -b.r() - 20),
					Lang.t("say.hold" if hand(e.b) else "say.bulge"),
					Color("ff5a3d"),
					60,
					1.0
				)
				ts = 0.3
				zoom = 0.1
				focus = b.pos
				stop = maxf(stop, 0.07)
				_rays(b.pos, Color(1, 0.35, 0.25, 0.75), 0.4, 0.0)
				_snd("over")
				hint.emit("over")
			"saved":
				crowd.cheer(0.6)
				stats.saves[e.b] += 1
				fx.unsay(Lang.t("say.hold" if hand(e.b) else "say.bulge"))
				fx.say(e.pos + Vector2(0, -90), Lang.t("say.saved"), Color("9be37a"), 50, 1.1)
				_snd("saved")
				fx.ring(e.pos, 40, 180, Color("9be37a"), 0.5, 14)
			"wall":
				fx.burst_dots(
					e.pos, Vector2.from_angle(randf() * TAU), 3, 200, Color("fff3dc"), 2, 4, 0.25
				)
				if e.m > 1.5:
					_snd("wall", randf_range(0.9, 1.2), -7)
			"smack", "soup", "seeds", "roll", "thud", "ding":
				ShotsArt.event(self, e)
			"boing":
				fx.ring(e.pos, 14, 90, Color(1, 0.75, 0.8), 0.3, 10)
				_snd("boing", randf_range(0.9, 1.15))
			"bump":
				shake = maxf(shake, 5)
				_snd("wall", 0.6)
				for v in views:
					v.kick(Vector2.RIGHT, 1)
			"land":
				fx.splat(e.pos, 9, Color("f3e2c0"))
				fx.burst_dots(e.pos, Vector2.UP, 6, 240, Color("fff3dc"), 1.4, 5, 0.3)
				_snd("land", randf_range(0.9, 1.1), -4)
			"stomp":
				shake = 20
				fx.ring(e.pos, 60, 620 if sim.boss else 300, Color("ffd0c4"), 0.6, 30)
				_snd("stomp")
				views[e.b].kick(Vector2.DOWN, 5)
			"vent":
				fx.ring(e.pos, 20, 170, Color(1, 0.8, 0.5), 0.45, 26)
				_snd("vent")
				for i in 14:
					fx.p(
						e.pos + Vector2.from_angle(randf() * TAU) * 30,
						Vector2.from_angle(randf() * TAU) * randf_range(120, 420),
						randf_range(18, 34),
						Color(1, 1, 1, 0.5),
						0.6,
						2,
						-200
					)
			"burst":
				_kill(e)
	sim.events.clear()


func _rays(at: Vector2, c: Color, t: float, glare: float) -> void:
	rays = [[at, c, t, t, glare]]


# 集中线、压黑、白光。人在这一层上面，所以只剩人还亮着
func _comic() -> void:
	if sim == null:
		return
	var all := Rect2(-1400, -1400, sim.size.x + 2800, sim.size.y + 2800)
	if shade > 0:
		comic.draw_rect(all, Color(shade_c, 0.78 * minf(1, (kill - shade) * 14)))
	for q in rays:
		var u: float = q[2] / q[3]
		if q[4] > 0:
			comic.draw_rect(all, Color(q[1], q[4] * u * u))
		var g := RandomNumberGenerator.new()
		g.seed = int(time * 22)  # 一秒换二十来回，像一张张画出来的
		var pts := PackedVector2Array()
		var tone := PackedColorArray()
		var idx := PackedInt32Array()
		var n := 44
		for i in n:
			var a := TAU * (i + g.randf() * 0.8) / n
			var w := g.randf_range(0.008, 0.034)
			var near := g.randf_range(250, 420) + 160 * (1 - u)
			idx.append_array([i * 3, i * 3 + 1, i * 3 + 2])
			pts.append(q[0] + Vector2.from_angle(a) * near)
			pts.append(q[0] + Vector2.from_angle(a - w) * 1900)
			pts.append(q[0] + Vector2.from_angle(a + w) * 1900)
			tone.append(Color(q[1], 0))
			var c := Color(q[1], q[1].a * minf(1, u * 2.4) * 0.85)
			tone.append(c)
			tone.append(c)
		RenderingServer.canvas_item_add_triangle_array(comic.get_canvas_item(), idx, pts, tone)


# 绝杀：先定住。底下压黑，四周的线往他身上冲，他越鼓越大、直打颤，憋满了才炸开
func _kill(e: Dictionary) -> void:
	var b := sim.blobs[e.b]
	var sad := _sad(e.b)
	Snd.duck = 1.0 if not quiet else Snd.duck
	if e.b == 1 - me and (sim.t - stats.ult_t < 2.5 or sim.t - b.stunk < 1.4):
		stats.last = "ult"
	ko.emit()
	acc = 0
	focus = b.pos
	last = e
	if cfg.get("demo", false):
		_pop(e)
		return
	state = "kill"
	st = 0
	kill = 0.3 if sad else 0.62 if sim.raging else 0.46
	roll = (-1.0 if b.pos.x > sim.size.x * 0.5 else 1.0) * 0.045
	shade = kill
	shade_c = Color("2a0610") if sad else Color("12071c")
	_rays(b.pos, Color("ff7a5a") if sad else Color("ffe9a8"), kill * 1.8, 0.0)
	_snd("kill", 0.85 if sad else 1.0)
	_buzz(60, 1.0)
	views[e.b].ouch = 1.4
	fx.mum()
	_by(b.pos - Vector2(0, b.r() + 90), 92)


# 怎么赢的，喊一声
func _by(p: Vector2, sz: int) -> void:
	var how := "say.by." + str(stats.last)
	if last.b != 1 - me or sim.coop or not Lang.has(how):
		return
	# 镜头推近以后只看得见中间一截，字别伸到外头去
	var vp := get_viewport_rect().size
	var tr := fit(vp)
	var c := (tr * focus).lerp(vp * 0.5, (1 - 0.8 * _near()) / (1 + _near()))
	c = tr.affine_inverse() * c
	var most := vp.x / tr.get_scale().x / (1 + _near()) - 60
	var w := font.get_string_size(Lang.t(how), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if w > most:
		sz = int(sz * most / w)
		w = most
	p.x = clampf(p.x, c.x - (most - w) * 0.5, c.x + (most - w) * 0.5)
	fx.say(p, Lang.t(how), Color("8fe3ff"), sz, 1.6)


# 绝杀时推多近。竖着的屏窄，推太近就看不见对面那个了
func _near() -> float:
	return 0.55 if not sim.portrait else 0.32


func _pop(e: Dictionary) -> void:
	var sad := _sad(e.b)
	crowd.cheer(1.6 if not sad else 0.5)
	var b := sim.blobs[e.b]
	fx.pop(b, Save.d.boom if not sad else 0)
	fx.pow_at(b.pos, maxf(210, b.r() * 2.5), true)
	views[e.b].visible = false
	fx.mum()
	shake = 46
	zoom = maxf(zoom, 0.32)
	focus = b.pos
	stop = 0.05
	state = "ko"
	st = 0
	acc = 0
	_snd("burst")
	_rays(b.pos, Color(1, 0.97, 0.86), 0.3, 1.0 if Save.d.shake else 0.0)
	_buzz(260, 1.0)
	if not sad:
		_snd("cheer", 1, -3)
	fx.say(
		b.pos + Vector2(0, -60),
		Lang.t("say.burst" if not sad else "say.burst_you"),
		Color("ffd84d") if not sad else Color("ff7a5a"),
		150,
		1.7
	)
	_by(b.pos + Vector2(0, 46), 62)
	var vp := get_viewport_rect().size
	var hub := world.transform * (b.pos + Vector2(0, -110))
	for i in 7 if sad or Save.d.boom == 0 else 3:
		# 别糊住“撑爆”两个大字
		var at := Vector2(randf_range(0.04, 0.96) * vp.x, randf_range(0.05, 0.8) * vp.y)
		var off := at - hub
		if off.length() < 330:
			at = hub + off.normalized() * 330
		lens.append(
			[
				randf_range(46, 120),
				at,
				fx.gut(b, Save.d.boom if not sad else 0),
				randf() * TAU,
				2.6,
				randf_range(10, 34),
				2.6,
				randi() % 250
			]
		)


# 掌柜出招：喊一声招名，头一回再告诉你怎么躲
func _cast(e: Dictionary) -> void:
	var b := sim.blobs[1]
	fx.say(e.pos - Vector2(0, b.r() + 90), Lang.t("fury." + e.id), Color("ff8a6a"), 74, 1.3)
	hint.emit("fury_" + e.id)
	_snd("angry", 0.8)
	views[1].kick(Vector2.UP, 4)
	shake = maxf(shake, 9)
	match e.id:
		"shed":
			_snd("shell", 0.7)
			fx.burst_dots(e.pos, Vector2.UP, 18, 620, Color("c3d163"), 3, 9, 0.5)
		"tilt":
			_snd("stomp", 0.8)
		"noodle":
			_snd("vent", 0.7)


# 掌柜的看家炮：亮起来、打出去、被还回来
func _gold_fx(e: Dictionary) -> void:
	var b := sim.blobs[1]
	match e.k:
		"gild":
			_snd("ready", 0.8)
			_snd("fuse", 0.9)
			views[1].kick(Vector2.UP, 3)
			fx.say(e.pos - Vector2(0, b.r() + 90), Lang.t("say.gold"), Color("ffd84d"), 66, 1.0)
			hint.emit("gold")
		"golden":
			_snd("rocket", 0.75)
			_snd("bang", 1.3, -4)
			views[1].kick(-e.dir, 4)
			shake = maxf(shake, 12)
			fx.ring(e.pos, 20, 160, Color("ffd84d"), 0.35, 16)
			fx.burst_dots(e.pos, e.dir, 16, 620, Color("ffcf3a"), 0.8, 8, 0.4)
		"daze":
			_snd("stomp", 1.2)
			_snd("knock", 0.7)
			views[1].kick(Vector2.DOWN, 7)
			views[1].ouch = 1.6
			shake = 24
			zoom = maxf(zoom, 0.16)
			focus = e.pos
			ts = minf(ts, 0.35)
			stop = maxf(stop, 0.14)
			_rays(e.pos, Color("ffd84d"), 0.5, 0.35 if Save.d.shake else 0.0)
			fx.pow_at(e.pos, 140, true)
			fx.ring(e.pos, 40, 380, Color("ffd84d"), 0.55, 26)
			fx.say(e.pos - Vector2(0, b.r() + 80), Lang.t("say.daze"), Color("ffd84d"), 76, 1.3)
			crowd.cheer(1.4)


func _fury_fx(e: Dictionary) -> void:
	match e.k:
		"mark":
			_snd("tick", 0.7, -4)
		"leg":
			_snd("boing", 0.62)
			_snd("wall", 0.6)
			shake = maxf(shake, 9)
			fx.burst_dots(e.pos, Vector2.UP, 12, 520, Color("c98a4a"), 3, 8, 0.45)
			fx.ring(e.pos, 20, 130, Color(1, 0.9, 0.75, 0.9), 0.3, 12)
		"splat":
			_snd("land", 0.7)
			fx.burst_dots(e.pos, Vector2.UP, 12, 420, Color("a6d070"), 3, 9, 0.45)
		"dash":
			_snd("rocket", 1.2)
			views[1].kick(e.dir, 6)
			shake = maxf(shake, 8)
		"crash":
			_snd("stomp", 1.1)
			_snd("knock", 0.7)
			shake = 26
			views[1].kick(sim.dash.get("dir", Vector2.RIGHT), 8)
			fx.pow_at(e.pos, 130, true)
			fx.burst_dots(
				e.pos, -sim.dash.get("dir", Vector2.RIGHT), 16, 560, Color("ffe0a8"), 1, 9
			)
			fx.say(e.pos, Lang.t("say.dizzy"), Color("9be37a"), 54, 1.0)
			crowd.cheer(0.8)
		"chomp":
			_snd("bite", 0.8)
			views[1].gulp = 1
			fx.say(e.pos, Lang.t("say.bite"), Color("ff8a6a"), 54)
			shake = maxf(shake, 14)
		"stick":
			_snd("wall", 1.3, -6)
			fx.burst_dots(e.pos, Vector2.UP, 5, 240, Color("c3d163"), 2, 5, 0.3)
		"prick":
			_snd("shell", 1.2)
			fx.pow_at(e.pos, 60, false)
			if e.b == 1:
				crowd.cheer(0.7)
				fx.say(e.pos - Vector2(0, 90), Lang.t("say.prick"), Color("9be37a"), 50, 0.9)
		"poof":
			_snd("vent", 1.5, -4)
			if e.has("fake"):
				fx.say(e.pos - Vector2(0, 60), Lang.t("say.fake"), Color("c9a8ff"), 50, 0.9)
			for i in 12:
				var way := Vector2.from_angle(TAU * i / 12 + randf())
				var c := Color(0.42, 0.28, 0.58, 0.75)
				fx.p(e.pos + way * 26, way * randf_range(80, 300), randf_range(24, 44), c, 0.6, 2)


# 发飙的几层，还有影子掌柜的分身
func _fury(dt: float) -> void:
	for n in [rug, trap, tall]:
		n.queue_redraw()
	if Fury.rushing(sim, sim.blobs[1]):
		var b := sim.blobs[1]
		var at := b.pos - sim.dash.dir * b.r() * 0.8 as Vector2
		var side: Vector2 = sim.dash.dir.orthogonal() * randf_range(-1, 1)
		fx.p(
			at + side * b.r() * 0.6,
			side * 120,
			randf_range(14, 26),
			Color(1, 0.95, 0.85, 0.6),
			0.4,
			2
		)
	if fakes.is_empty() and sim.fury != "twins":
		return
	var b := sim.blobs[1]
	var live := {}
	for q in sim.mobs:
		if q.kind != "ying" or q.dead:
			continue
		live[q.uid] = true
		if not fakes.has(q.uid):
			var w := BlobView.new().init(b.ch)
			w.rd = 20
			w.hat = views[1].hat
			actors.add_child(w)
			fakes[q.uid] = w
		var v: BlobView = fakes[q.uid]
		v.position = q.pos
		v.aim = v.aim.slerp(q.aim, 1 - exp(-12 * dt)) if v.aim.dot(q.aim) > -0.99 else q.aim
		v.vel = q.vel
		v.fat = b.fat
		v.charge = q.charge
		v.hot = views[1].hot
		v.animate(dt, b.r())
	for id in fakes.keys():
		if not live.has(id):
			fakes[id].queue_free()
			fakes.erase(id)


# 小怪这一层：全是贴图，一次画完
func _gang() -> void:
	if sim == null:
		return
	var n := gang
	for q in sim.mobs:
		if q.kind != "ke":
			continue
		var big := 1.22 if q.taste == "big" else 1.0
		Bits.put(n, "things_plate", q.pos, big * q.r() * (1 + q.flash * 0.12) / 60)
	for d in sim.dishes:
		if d.t > 3 or fmod(time, 0.24) < 0.14:
			Art.add(
				n,
				d.id,
				d.pos - Vector2(0, d.z - absf(sin(time * 4)) * 8),
				(38 + 3 * sin(time * 6)) * 1.03
			)
	for q in sim.mobs:
		if q.kind == "mao":
			GamesArt.cat(n, q, time)
		elif q.kind != "ke" and q.kind != "ying":
			Art.mob(n, q, time)
	if sim.ball:
		var b := sim.ball
		Bits.spin(n, "things_ball", b.pos, b.spin, b.r / 134)


# 把面团分成还在动的和躺稳了的。转盘和履带上的一直在挪，都算在动
func _settle() -> void:
	var rides: bool = sim.arena.kind in [2, 4]
	var key := 0
	var flat: Array[Sim.Dough] = []
	loose.clear()
	for d in sim.doughs:
		if rides or d.hot or d.z > 0 or d.vel.length_squared() > 1.0:
			loose.append(d)
		else:
			flat.append(d)
			# 位置也要算：没有速度的也会被桩子、墙挤开
			key = key * 33 + (d.uid * 16 + d.own) * 256 + int(d.m * 8)
			key = key * 33 + int(d.pos.x * 16) * 7919 + int(d.pos.y * 16)
	if key != bed_key:
		bed_key = key
		beds = flat
		bed_low.queue_redraw()
		bed_high.queue_redraw()


func _shade(n: Node2D, d: Sim.Dough) -> void:
	var q := d.r()
	var r := q * (1.35 if d.z <= 0 else lerpf(2.6, 1.3, 1 - d.z / 720))
	var a := 1.0 if d.z <= 0 else 0.5 + 0.5 * (1 - d.z / 720)
	Ink.put(
		n,
		Rect2(d.pos + Vector2(3, r * 0.35) - Vector2(r, r * 0.8), Vector2(r * 2, r * 1.6)),
		Ink.SOFT,
		Color(SHADOW, SHADOW.a * a)
	)
	if d.z > 0:
		Ink.ring(n, d.pos, q + 8, 4, Color(1, 0.3, 0.2, a))


# 火候到了：脚下一圈火，三张图轮着换，放出来才灭
func _halo() -> void:
	for b in sim.blobs:
		if b.dead or b.heat < 1 or state == "ko" or b.air > 0:
			continue
		var k := views[b.id].rd * (1.12 + 0.05 * sin(time * 8)) / 99
		Bits.spin(halo, "aura%d" % (int(time * 9) % 3), b.pos, time * 0.7, k)
		if b.id == 1:  # 分身也得有，不然一眼就看穿了
			for v in fakes.values():
				Bits.spin(halo, "aura%d" % (int(time * 9) % 3), v.position, time * 0.7, k)


# 果冻墩子，还有坐在桌边外面等的客人，急了就抖
func _guests() -> void:
	for p in sim.posts:
		if p.k > 1:
			var w: float = p.hit * sin(p.hit * 14) * 0.24  # 挨了撞就晃
			Bits.put(
				guests,
				"jelly%d" % (0 if int(p.pos.x + p.pos.y) % 200 < 100 else 1),
				p.pos,
				p.r * 1.1 / 60,
				Color.WHITE,
				Vector2(1 + w, 1 - w)
			)
	var c := sim.size * 0.5
	for q in sim.mobs:
		if q.kind != "ke":
			continue
		var out := (
			Vector2(signf(q.pos.x - c.x), 0)
			if absf(q.pos.x - c.x) / sim.size.x > absf(q.pos.y - c.y) / sim.size.y
			else Vector2(0, signf(q.pos.y - c.y))
		)
		var hurry := q.wait < 4.0
		Bits.put(
			guests,
			"folk%d%d" % [q.look, Crowd.MID if not hurry else Crowd.CHEER],
			(
				q.pos
				+ out * 118
				+ (Vector2(sin(time * 34), 0) * 4 if hurry else Vector2.ZERO)
				- Vector2(0, absf(sin(time * 3 + q.uid)) * 6)
			),
			1.12,
			Color(1, 0.55, 0.5) if hurry and fmod(time, 0.3) < 0.15 else Color.WHITE
		)
		if q.taste != "":
			GamesArt.taste(guests, q, q.pos + out * 118, time)


func _low() -> void:
	var n := low
	# 火眼一明一暗
	if sim.arena.kind == 6:
		for p in sim.vents:
			Ink.put(
				n,
				Rect2(p.pos - Vector2.ONE * 34, Vector2.ONE * 68),
				Ink.SOFT,
				Color(1, 0.52, 0.14, 0.55 + 0.45 * sin(time * 7))
			)
	if sim.raging:
		FuryArt.mark(n, sim, time)
		if Fury.aiming(sim) and not sim.blobs[1].dead:
			FuryArt.gild(n, sim, time)
	elif sim.lid > 0:
		GamesArt.soup(n, sim, time)
	elif sim.bomb.size() and state != "ko":
		GamesArt.danger(n, sim, time)
	for z in sim.zones:  # 臭气
		if z.has("goo"):
			continue
		var a := clampf(z.t * 1.5, 0, 1) * clampf((5.0 - z.t) * 3, 0, 1)
		Ink.dot(n, z.pos, z.r, Color(0.62, 0.72, 0.15, 0.22 * a))
		Ink.ring(n, z.pos, z.r, 7, Color(0.45, 0.55, 0.08, 0.55 * a))
		for k in 11:
			var w := time * (0.3 + 0.05 * k) + k * 2.4
			var q: Vector2 = (
				z.pos + Vector2.from_angle(w) * z.r * (0.25 + 0.6 * fposmod(k * 0.37, 1.0))
			)
			var rr := 46.0 + 16 * sin(time * 2 + k)
			Ink.put(
				n,
				Rect2(q - Vector2(rr, rr), Vector2(rr, rr) * 2),
				Ink.SOFT,
				Color(0.74, 0.8, 0.2, 0.4 * a)
			)
	for q in sim.mobs:
		if q.kind != "ke":
			var r := q.r()
			Ink.put(
				n,
				Rect2(q.pos + Vector2(4 - r * 1.25, r * 0.2), Vector2(r * 2.5, r * 1.2)),
				Ink.SOFT,
				SHADOW
			)
	if sim.ball:
		var b := sim.ball
		Ink.put(
			n,
			Rect2(
				b.pos + Vector2(8 - b.r * 1.3, b.r * -0.3), Vector2(b.r, b.r) * Vector2(2.6, 2.0)
			),
			Ink.SOFT,
			SHADOW
		)
	for d in sim.dishes:
		Ink.put(n, Rect2(d.pos + Vector2(-46, -10), Vector2(92, 60)), Ink.SOFT, SHADOW)
		if d.z > 0:
			Ink.ring(n, d.pos, 46, 5, Color(1, 0.85, 0.3))
	for b in sim.blobs:
		if b.dead:
			continue
		# 要砸这儿
		if b.air > 0:
			Ink.dot(n, b.land, Ult.SLAM, Color(1, 0.3, 0.15, 0.16))
			Ink.ring(n, b.land, Ult.SLAM, 9, Color(1, 0.35, 0.2, 0.8))
			Ink.ring(
				n, b.land, Ult.SLAM * (1 - fposmod(time * 1.8, 1.0)), 6, Color(1, 0.6, 0.3, 0.6)
			)
		if Ult.mouth(b):
			for k in 7:
				var t := fposmod(time * 2.2 + k / 7.0, 1.0)
				Ink.arc(
					n,
					b.pos,
					lerpf(b.r(), 600, t),
					k * 0.9 + time * 2,
					k * 0.9 + time * 2 + 1.9,
					9,
					Color(0.75, 0.95, 1, 0.6 * (1 - t))
				)
	for i in sim.blobs.size():
		if not sim.blobs[i].dead:
			var v := views[i]
			var r := v.rd
			var s := 1 - minf(0.8, v.hop / 460)
			Ink.put(
				n,
				Rect2(
					v.position + Vector2(r * 0.12, r * 0.52) - Vector2(1.32, 0.92) * r * s,
					Vector2(2.64, 1.84) * r * s
				),
				Ink.SOFT,
				SHADOW
			)
	for d in loose:
		_shade(n, d)
	for p in sim.posts:
		Ink.put(
			n,
			Rect2(p.pos + Vector2(8, 22) - Vector2.ONE * p.r * 1.3, Vector2.ONE * p.r * 2.6),
			Ink.SOFT,
			SHADOW
		)
	for p in marks:
		var u := fposmod(time * 0.9, 1.0)
		Ink.dot(n, p, 66, Color(1, 0.84, 0.3, 0.35))
		Ink.ring(n, p, 66, 13, Color("3a1712"))
		Ink.ring(n, p, 66, 7, Color("ffd84d"))
		Ink.ring(n, p, 66 + u * 46, 5, Color(1, 0.9, 0.5, 1 - u))
	ShotsArt.under(n, sim, loose, _team)
	for d in loose:
		if d.hot and d.z <= 0:
			var sp := d.vel.length()
			if sp < 60:
				continue
			# 尾巴看阵营：红的是冲我来的
			var w := d.r() * 1.44
			var l := minf(sp * 0.13, 170) * (1.5 if d.back else 1.0)
			n.draw_set_transform(d.pos, d.vel.angle())
			Ink.put(
				n,
				Rect2(-l, -w * 0.5, l, w),
				Ink.TAIL,
				(
					Color(_dc(d).lerp(_team(d), 0.7), 0.75)
					if not d.magic
					else Color(1, 0.75, 0.2, 0.95)
				)
			)
			n.draw_set_transform(Vector2.ZERO)
	for i in sim.blobs.size():
		var b := sim.blobs[i]
		if b.dead or state == "ko" or b.ult_t > 0:
			continue
		if b.vacuum and b.charge > 0.15:
			for k in 5:
				var t := fposmod(time * 1.6 + k * 0.2, 1.0)
				Ink.arc(n, b.pos, lerpf(400, b.r(), t), k, k + 4.6, 7, Color(1, 0.9, 0.45, t * 0.5))
		if hand(i) and state == "fight":  # 瞄准线
			ShotsArt.aim(n, sim, b, time)
	for d in loose:
		if d.z <= 0 and not ShotsArt.fancy(d):
			_dough(n, d, d.pos)


func _team(d: Sim.Dough) -> Color:
	if d.gold or sim.rally.size():
		return Color("ffb01f") if d.gold or sim.rally.fast <= 1 else Color("8fe3ff")
	if d.back:
		return Color("8fe3ff")
	if d.own == -2:
		return Color("ff3f22")
	if d.own < 0:
		return Color("fff3dc")
	return (
		Color("ff3f22")
		if d.own == 1 - me and not sim.coop
		else Color("ffd84d") if _shared() else Color.WHITE
	)


func _dc(d: Sim.Dough) -> Color:
	if d.gold:
		return Color("ffc928").lerp(Color("fff2a8"), 0.5 + 0.5 * sin(time * 16))
	if sim.rally.size():  # 越打越烫
		return Color("ffe2a0").lerp(Color("ff6a2a"), clampf((sim.rally.v - Rally.V0) / 600, 0, 1))
	return (
		Color("ff9fb0")
		if d.peach
		else (
			sim.blobs[d.own].ch.skin
			if d.own >= 0
			else Color("e0a860") if d.own == -2 else Color("fbeccb")
		)
	)


func _dough(n: Node2D, d: Sim.Dough, p: Vector2) -> void:
	var r := d.r() * (1.13 if not d.magic else 1.5 + 0.12 * sin(time * 20))
	var c := _dc(d)
	if d.gold and d.hot:
		r *= 1.3
		var q := r * (2.3 + 0.2 * sin(time * 18))
		Ink.put(n, Rect2(p.x - q, p.y - q, q * 2, q * 2), Ink.SOFT, Color(1, 0.78, 0.15, 0.7))
		Ink.ring(n, p, r + 7, 6, Color(1, 0.88, 0.4, 0.9))
	var sp := d.vel.length() if d.hot else 0.0
	if sp > 60:
		var s := clampf(sp / 3200, 0, 0.35)
		n.draw_set_transform(p, d.vel.angle(), Vector2(1 + s, 1 - s * 0.5))
		Ink.put(n, Rect2(-r, -r, r * 2, r * 2), Ink.DOUGH, c)
		n.draw_set_transform(Vector2.ZERO)
	else:
		Ink.put(n, Rect2(p.x - r, p.y - r, r * 2, r * 2), Ink.DOUGH, c)


func _pegs() -> void:
	if sim == null:
		return
	if sim.ball:  # 两边的碗，黄的是我的
		for i in 2:
			Bits.put(
				pegs, "goal%d" % (i if me == 0 else 1 - i), sim.gate(-34 if i == 0 else 1634, 450)
			)
	for p in sim.posts:
		if p.k <= 1 and not p.has("leg"):  # 木桩
			Bits.put(pegs, "post", p.pos, p.r / 60)


# 身边那道弧：离撑爆还有多远。描了墨边，浅的桌布上也看得清
func _belly(n: CanvasItem, p: Vector2, r: float, f: float) -> void:
	Ink.arc(n, p, r, PI * 0.8, PI * 2.2, 13, Color("3a1712", 0.6))
	var c := Color("ffe9b8").lerp(Color("ffb52e"), smoothstep(0.35, 0.62, f))
	c = c.lerp(Color("ff3a22"), smoothstep(0.66, 0.92, f))
	Ink.arc(n, p, r, PI * 0.8, PI * 0.8 + PI * 1.4 * f, 8, c)


# 一个一跳一跳、往下指着 p 的箭头
func _arrow(n: CanvasItem, p: Vector2, k: float, c: Color, hop := true) -> void:
	var up := 16 + absf(sin(time * 5)) * 16 if hop else 18.0  # 一直跟着的那个不跳，免得晃眼
	n.draw_set_transform(p - Vector2(0, up * k), -PI / 2, Vector2(k, k))
	Ink.put(n, Rect2(-32, -38, 60, 76), Ink.TRI, Color("3a1712"))
	Ink.put(n, Rect2(-20, -26, 40, 52), Ink.TRI, c)
	n.draw_set_transform(Vector2.ZERO)


func _high() -> void:
	var n := high
	for q in sim.mobs:
		if q.kind == "ke":  # 盘子：里头盛了多少、还肯等多久
			var f := clampf(q.m / q.limit, 0, 1)
			var w: float = q.wait / q.wait0
			var big := 1.22 if q.taste == "big" else 1.0
			if f > 0:
				var k := (12 + 32 * f) * big
				Ink.put(
					n, Rect2(q.pos - Vector2(k, k), Vector2(k, k) * 2), Ink.DOUGH, Color("fff1d6")
				)
			Ink.ring(n, q.pos, 47 * big, 4, Color(1, 0.7, 0.2, 0.55 + 0.3 * sin(time * 6)))
			Ink.arc(
				n,
				q.pos,
				66 * big,
				-PI / 2,
				-PI / 2 + TAU * w,
				10,
				(
					Color("6fc04a").lerp(Color("ff3a22"), smoothstep(0.6, 0.15, w))
					if w > 0.3 or fmod(time, 0.3) < 0.2
					else Color.WHITE
				)
			)
		elif q.fat > 0:
			Ink.arc(
				n,
				q.pos,
				q.r() + 9,
				-PI / 2,
				-PI / 2 + TAU * q.fat,
				6,
				Color("ffd84d").lerp(Color("ff3a22"), q.fat)
			)
	if sim.bomb.size() and sim.rest <= 0 and state != "ko":
		GamesArt.spark(n, sim, bomb_at, time)
	for i in sim.blobs.size():  # 开头指一下哪个是你
		var b := sim.blobs[i]
		if (
			hand(i)
			and not b.dead
			and state in ["intro", "fight"]
			and not cfg.get("demo", false)
			and b.air <= 0
		):
			var c := Color("ffb52e") if i == me else Color("ff6a3d")
			# 开头大一点，后来缩小了一直跟着：打乱了也找得到自己
			var k := lerpf(1.0, 0.46, smoothstep(2.0, 2.6, sim.t if state == "fight" else 0.0))
			var hat := 34.0 if views[i].hat else 12.0
			_arrow(n, b.pos - Vector2(0, b.r() + hat + 12 * k), k, c, k > 0.5)
	for p in pins:
		_arrow(n, p, 0.8, Color("ff6a3d"))
	for i in sim.blobs.size():
		var b := sim.blobs[i]
		if b.dead or state != "fight" or b.air > 0:
			continue
		var bk := 0
		for id in b.buff:
			var o := (
				b.pos
				+ (
					Vector2.from_angle(-PI * 0.5 + (bk - (b.buff.size() - 1) * 0.5) * 0.55)
					* (views[i].rd + 58)
				)
			)
			bk += 1
			Ink.dot(n, o, 21, Color("3a1712"))
			Ink.dot(n, o, 17, BUFF[id])
			Ink.arc(n, o, 24, -PI / 2, -PI / 2 + TAU * b.buff[id] / 7.0, 5, Color.WHITE)
		var v := views[i]
		var r := v.rd + 17
		var f := clampf(b.m / b.limit, 0, 1)
		# 炮快到眼前了：圈一收拢就是该接的时候。蓄着力的话，是该收炮的时候
		var tuck := sim.can_tuck(b) and not (ctl.duo and ctl.touch_used)  # 两人一个手机时没有“收”
		if hand(i) and (b.charge < 0 and b.idle >= Sim.REST or tuck):
			var d := Brain._incoming(sim, b, 0.6 if sim.rally.size() else 0.42)
			if d and d.m > 3:
				var e := Brain._eta(b, d)
				# 先是蓝的（金炮是金的），到了该按的那一下变成亮黄。底下垫一道墨边，什么桌布上都看得清
				var now: bool = e <= b.window
				var a := 1.0 if now else 1 - e * (1.7 if sim.rally.is_empty() else 1.3)
				var c := Color("ffe833") if now else Color("ffb52e") if d.gold else Color("4fd0ff")
				var far := v.rd + 24 + e * 330
				Ink.ring(n, b.pos, far, 19 if now else 13, Color("3a1712", 0.75 * a))
				Ink.ring(n, b.pos, far, 12 if now else 7, Color(c, a))
		if b.shell:
			Ink.ring(n, b.pos, v.rd + 5, 7, Color(1, 0.78, 0.9, 0.75))
			Ink.arc(n, b.pos, v.rd + 5, -2.6, -1.9, 6, Color.WHITE)
		if b.fresh > 0 and (b.fresh > 0.8 or fmod(b.fresh * 6, 1.0) > 0.4):  # 刚揉回来，撑不着他，快没了就闪
			Ink.ring(n, b.pos, v.rd + 16, 9, Color(0.61, 0.89, 0.48, 0.85))
		if b.numb > 0:
			for k in 3:
				var z := (
					b.pos
					+ Vector2.from_angle(time * 5 + k * TAU / 3) * Vector2(1, 0.4) * v.rd
					- Vector2(0, v.rd * 0.7)
				)
				Ink.dot(n, z, 9, Color("9c3527"))
				Ink.dot(n, z, 5, Color("ffd9a0"))
		if sim.rally.size() and sim.rally.on == i:
			GamesArt.mouthful(n, sim, b.pos, r, time)
		if b.over > 0:
			var q := 1 - b.over / b.hold_t
			Ink.arc(n, b.pos, r + 6, -PI / 2, -PI / 2 + TAU * q, 15, Color(1, 0.2, 0.12))
		else:
			_belly(n, b.pos, r, f)
			if i == 1:
				for w in fakes.values():
					_belly(n, w.position, r, f)
		if b.charge > 0:
			Ink.arc(
				n,
				b.pos,
				r + 15,
				b.aim.angle() - PI * b.charge * 0.5,
				b.aim.angle() + PI * b.charge * 0.5,
				7,
				(
					Color.WHITE
					if b.charge < 1
					else (Color("ffd84d") if fmod(time, 0.16) < 0.08 else Color.WHITE)
				)
			)
	for d in loose:
		if d.z > 0 and not ShotsArt.fancy(d):
			_dough(n, d, d.pos - Vector2(0, d.z))
	fx.draw_bits(n)
