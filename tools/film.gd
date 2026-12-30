extends SceneTree
# 录上架短片用的镜头：排好的戏，跟着人走的镜头。一次录一个，剪辑和配音在 tools/trailer.py
# xvfb-run godot --fixed-fps 60 --path . -s tools/film.gd -- <输出目录> <宽x高> <镜头名>
# 出两个文件：没有声音的画面，和一张单子（第几帧响了什么、出了什么事、放慢到多少）

var m: Node
var st: Node2D  # 不写成 Stage：这个脚本比 Snd 先编译，写了会报错
var s: Sim
var eye: Eye
var a: Sim.Blob  # 主角
var b: Sim.Blob  # 对手，打小怪时没有
var up: Vector2  # 从主角指向对手：横屏往右，竖屏往上
var fr := 0
var ko := -1  # 第几帧爆的
var to := Vector2.ZERO  # 不直接瞄着他的时候，往哪打
var out: Array = []


# 木偶：照排好的戏走位开炮
class Doll:
	extends RefCounted
	var f: Callable

	func _init(g: Callable) -> void:
		f = g

	func act(_s: Sim, _dt: float) -> Dictionary:
		return f.call()


# 镜头。舞台每帧先摆好全景，再由它推近、倾斜、跟人
class Eye:
	extends Node
	var st: Node2D
	var look := func() -> Vector2: return Vector2.ZERO
	var at := Vector2.ZERO
	var z := 1.0
	var to_z := 1.0
	var tilt := 0.0
	var to_tilt := 0.0
	var quick := 7.0  # 跟得多紧
	var push := 4.0  # 推近推远多快
	var kick := 0.0  # 挨一下往里一冲再弹回来
	var kick_v := 0.0
	var sway := 0.0
	var thin := 1.0  # 竖屏窄，少推近一点，字才放得下

	func _init(g: Node2D) -> void:
		st = g
		process_priority = 1000

	func cut_to(v: Vector2, zoom: float, angle := 0.0) -> void:
		at = v
		z = zoom
		to_z = zoom
		tilt = angle
		to_tilt = angle

	func hit(v: float) -> void:
		kick_v += v
		sway = v * 0.012 * (1 if randf() < 0.5 else -1)

	func _process(_dt: float) -> void:
		var r := 1.0 / 60  # 放慢的时候，镜头照常速走
		at = at.lerp(look.call(), 1 - exp(-quick * r))
		z = lerpf(z, to_z, 1 - exp(-push * r))
		tilt = lerpf(tilt, to_tilt, 1 - exp(-push * r))
		kick_v += (-kick * 260 - kick_v * 13) * r
		kick += kick_v * r
		sway *= exp(-9 * r)
		var g: Transform2D = st.world.transform
		var vp: Vector2 = st.get_viewport_rect().size
		var k := maxf(1.0, z * thin * (1 + kick * (1.0 if thin == 1.0 else 0.4)))
		st.world.transform = (
			Transform2D(tilt + sway, Vector2.ONE * k, 0, vp * 0.5) * Transform2D(0, -(g * at)) * g
		)
		st._cover(vp)
		# 一堆字叠着没法看：有话的时候只留最新一句，加了多少克也先不报
		var said: Array = st.fx.texts.filter(func(q): return not q[1].begins_with("+"))
		for q in st.fx.texts:
			if said and q != said[-1]:
				q[4] = 0.0
				q[8].visible = false
		for q in st.fx.texts:  # 长的话别伸出画面：n.w 是这句原样多宽
			var n: Node2D = q[8]
			var most: float = vp.x * 0.9 / (n.w * st.world.transform.get_scale().x)
			if n.scale.x > most and not q[1].begins_with("BURST"):
				n.scale = Vector2.ONE * most
			# 也别顶出上边：n.z 是字号
			var big: float = st.world.transform.get_scale().y
			var top: float = n.global_position.y - n.z * n.scale.y * big
			n.position.y += maxf(0, vp.y * 0.03 - top) / big


func _initialize() -> void:
	go.call_deferred()


func until(f: Callable, cap := 6000) -> void:
	for i in cap:
		if f.call():
			return
		await process_frame
	print("等不到")


func saw(k: String) -> bool:
	return out.any(func(e): return e.get("k", "") == k)


func still() -> Dictionary:
	return {move = Vector2.ZERO, aim = up, hold = false}


# 开一局：谁对谁、哪张台面。boss 写第几摊，就是那摊的掌柜
func table(who: Array, arena: int, boss := -1) -> void:
	if boss >= 0:
		m.at = Vector2i(boss, 3)
		root.get_node("/root/Save").d.who = who[0]
		m._go_solo()
	else:
		m.mode = "spar"
		m._match(who, arena, {ai = 1.0, hats = ["duck", "shades"], o = {mode = "duel"}})
	m.skip = true
	await until(func(): return st.state == "fight")
	s = st.sim
	a = s.blobs[0]
	b = s.blobs[1]
	up = Vector2.UP if s.portrait else Vector2.RIGHT
	eye.thin = 0.84 if s.portrait else 1.0
	var rest := Doll.new(still)
	st.brains = [rest, Doll.new(func(): return {move = Vector2.ZERO, aim = -up, hold = false})]
	for i in 70:
		await process_frame
	s.sky = 99.0
	s.doughs.clear()
	st.fx.clear_all()
	m.hud.visible = false
	m.root.visible = false


# 摆好位置：离场子中心多远，正数靠对手那头。side 是往旁边偏多少
func put(q: Sim.Blob, along: float, side := 0.0) -> void:
	q.pos = s.size * 0.5 + up * along + up.orthogonal() * side
	q.vel = Vector2.ZERO


func shots(own: int) -> Array:
	return s.doughs.filter(func(d): return d.hot and d.own == own)


# 盯着某人的脸，稍微往他要打的那头让一点。lift 是往上抬多少，给头顶冒出来的字留地方
func on(q: Sim.Blob, lead := 0.0, lift := 0.0) -> Callable:
	return func() -> Vector2: return q.pos + up * lead + Vector2.UP * lift


# 爆的那一下：猛地拉开，再慢慢往里推
func _boom(z: float) -> void:
	if st.state != "ko":
		return
	if ko < 0:
		ko = fr
		var vp: Vector2 = st.get_viewport_rect().size  # 溅到镜头上的馅别挡着两个大字
		var word := Rect2(vp * Vector2(0.06, 0.1), vp * Vector2(0.88, 0.46))
		st.lens = st.lens.filter(func(l): return not word.grow(l[0]).has_point(l[1]))
		eye.look = on(b, 0, 70)
		if s.portrait:  # 竖屏窄，照着字的正中间
			eye.look = func(): return Vector2(s.size.x * 0.5, b.pos.y - 70)
			z -= 0.1
		eye.z = z + 0.5
		eye.push = 5.0
		eye.to_z = z
		eye.to_tilt = -0.02
	eye.to_z += 0.004


# 盯着飞出去的那一炮，没有了就看 q
func chase(own: int, q: Sim.Blob) -> Callable:
	return func() -> Vector2:
		var d := shots(own)
		return d[-1].pos if d.size() else q.pos


func go() -> void:
	RenderingServer.render_loop_enabled = false
	seed(7)
	var arg := OS.get_cmdline_user_args()
	var wh := arg[1].split("x")
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	await process_frame
	var tongue := OS.get_environment("BUN_LANG")
	tongue = tongue if tongue else "en"
	var save := root.get_node("/root/Save")
	save.disk = false
	save.d = save.fresh()
	for k in ["learn", "open", "end", "hot"]:
		save.d.seen[k] = true
	for i in 7:
		save.d.seen["join%d" % i] = true
	for i in 40:
		save.d.map["%d-%d" % [i / 5, i % 5]] = 7
	save.d.merge({hats = ["duck", "chef"], hat = "duck", pic = 2, lang = tongue}, true)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	st = m.stage
	if st == null:  # 哪里编译不过，别空转
		quit(1)
		return
	await create_timer(0.4, true, false, true).timeout
	eye = Eye.new(st)
	var n: String = arg[2]
	var tick: Callable = await call("_" + n)
	root.add_child(eye)
	st.event.connect(_note)
	var size := FileAccess.open(arg[0] + "/size.json", FileAccess.WRITE)
	size.store_string(JSON.stringify([root.size.x, root.size.y]))
	size.close()
	await film("%s/%s" % [arg[0], n], tick)
	quit()


func _note(e: Dictionary) -> void:
	out.append({f = fr, k = e.k, b = e.get("b", -1), m = e.get("m", 0)})
	match e.k:
		"hit":
			if e.m >= 8:
				eye.hit(1.4 + e.m * 0.045)
		"burst":
			eye.hit(5.0)
		"slam", "revive", "crash":
			eye.hit(4.0)
		"leg":
			eye.hit(2.0)
		"catch":
			eye.hit(3.0)


# tick 每帧叫一次，返回 false 就收工
func film(to: String, tick: Callable) -> void:
	var how := "-y -loglevel error -f rawvideo -pix_fmt rgb24 -s %dx%d -r 60 -i -"
	how = how % [root.size.x, root.size.y] + " -c:v libx264 -preset veryfast -crf 11"
	var pipe := OS.execute_with_pipe("ffmpeg", Array(how.split(" ")) + [to + ".mkv"])
	RenderingServer.render_loop_enabled = true
	# 推近了地板也要清楚
	for i in 2:
		await process_frame
	st.floor_v.size *= 2
	st.floor_c.size *= 2
	st.floor_v.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	var snd := root.get_node("/root/Snd")
	var heard: int = snd.at
	while tick.call():
		m.hud.hint_t = 0
		await RenderingServer.frame_post_draw
		while heard != snd.at:
			var p: AudioStreamPlayer = snd.pool[heard]
			var id := p.stream.resource_path.get_file().get_basename()
			out.append({f = fr, snd = id, pitch = p.pitch_scale, vol = p.volume_db})
			heard = (heard + 1) % snd.pool.size()
		out.append({f = fr, slow = Engine.time_scale * (st.ts if st.stop <= 0 else 0.0)})
		var g := root.get_texture().get_image()
		g.convert(Image.FORMAT_RGB8)
		pipe.stdio.store_buffer(g.get_data())
		fr += 1
	pipe.stdio.close()
	FileAccess.open(to + ".json", FileAccess.WRITE).store_string(JSON.stringify(out))
	for e in out:
		if e.has("k") and e.k in ["shoot", "hit", "over", "burst", "catch", "ult", "slam", "fury"]:
			print(e)
	while OS.is_process_running(pipe.pid):
		OS.delay_msec(100)


# ---------------- 镜头 ----------------


# 开场：跑过来，憋一口大的，镜头追着这一炮打到对手脸上
func _fire() -> Callable:
	await table([0, 1], 1)
	put(a, -470, 60)
	put(b, 300)
	b.m = 92
	eye.look = on(a, 90)
	eye.cut_to(a.pos + up * 90, 2.6, 0.05)
	var gone := [-1]
	st.brains[0] = Doll.new(
		func():
			var run := up if fr < 34 else Vector2.ZERO
			return {move = run, aim = (b.pos - a.pos).normalized(), hold = fr >= 34 and fr < 96}
	)
	return func() -> bool:
		if fr == 34:
			eye.look = on(a, 36)
			eye.to_z = 4.2
			eye.to_tilt = -0.07
			eye.push = 2.6
		if gone[0] < 0 and shots(0).size():
			gone[0] = fr
			Engine.time_scale = 0.75
			eye.look = chase(0, b)
			eye.quick = 16.0
			eye.push = 6.0
			eye.to_z = 2.9
			eye.to_tilt = 0.06
		if gone[0] > 0 and saw("hit"):
			Engine.time_scale = 1.0
			eye.look = on(b, 0, 46)
			eye.to_z = 3.3
			eye.push = 3.0
		return fr < 215


# 他已经快撑不住了，再来一炮：憋着发抖，然后爆
func _burst() -> Callable:
	await table([0, 3], 2)
	put(a, -330)
	put(b, 210)
	b.m = b.limit - 30
	b.hold_t = 0.62
	eye.look = on(b, 0, 40)
	eye.cut_to(b.pos, 2.4, -0.05)
	st.brains[0] = Doll.new(
		func(): return {move = Vector2.ZERO, aim = (b.pos - a.pos).normalized(), hold = fr < 54}
	)
	return func() -> bool:
		if s.portrait:  # 转盘会把它带到边上，竖屏就放不下那两个大字了
			st._back()
			b.pos.x = s.size.x * 0.5
		if b.over > 0 and st.state != "ko":
			eye.look = on(b, 0, 52)
			eye.to_z = 3.5
			eye.to_tilt = 0.09
			eye.push = 3.0
		_boom(1.9)
		return fr < 230


# ---- 八种炮挨个亮相：短片里用五种，仓库首页的动图八种都用 ----
# 摆两个人，中间爱放什么放什么；按住 c 帧就松手。aim 不写就瞄着他
func _show(who: int, foe: int, arena: int, la: Vector2, lb: Vector2, c: int, run := 0.0) -> void:
	await table([who, foe], arena)
	s.posts.clear()
	put(a, la.x, la.y)
	put(b, lb.x, lb.y)
	b.m = 96
	st.brains[0] = Doll.new(
		func():
			var side := up.orthogonal() * run if fr < c + 2 else Vector2.ZERO
			return {move = side, aim = to if to != Vector2.ZERO else b.pos - a.pos, hold = fr < c}
	)


# 桩子立在正中间
func _peg() -> void:
	s.posts.append({pos = s.size * 0.5, r = 58.0, k = 0.75, hit = 0.0})
	st.pegs.queue_redraw()


# 炮在飞就跟着炮，打中了怼脸。mid 是跟得多紧：0 只看场子中间，1 只看炮
func _track(mid: float, far: float, close: float) -> Callable:
	eye.quick = 10.0
	eye.look = func() -> Vector2:
		var d := shots(0)
		if d.is_empty() or saw("hit"):
			return a.pos.lerp(b.pos, 0.35) if not saw("hit") else b.pos + Vector2.UP * 34
		return (s.size * 0.5).lerp(d[0].pos - Vector2(0, d[0].z * 0.5), mid)
	eye.cut_to(a.pos.lerp(b.pos, 0.35), far, 0.04)
	return func() -> bool:
		if saw("shoot"):
			Engine.time_scale = 0.8
			eye.to_tilt = -0.03
		if saw("hit"):
			Engine.time_scale = 0.9
			eye.push = 7.0
			eye.to_z = close
			eye.to_tilt = 0.05
		return fr < 190


func _plain() -> Callable:
	await _show(0, 3, 0, Vector2(-330, 30), Vector2(300, 0), 46)
	return _track(0.8, 2.3, 2.9)


func _triple() -> Callable:
	await _show(3, 1, 3, Vector2(-190, 0), Vector2(170, 0), 46)
	return _track(0.6, 2.7, 3.0)


func _seed() -> Callable:
	await _show(5, 4, 1, Vector2(-300, 0), Vector2(270, 0), 46)
	return _track(0.8, 2.4, 2.9)


func _curl() -> Callable:
	await _show(1, 0, 1, Vector2(-330, -190), Vector2(300, 0), 42, 1.0)
	_peg()
	return _track(0.5, 2.1, 2.9)


func _soup() -> Callable:
	await _show(2, 6, 0, Vector2(-270, 0), Vector2(230, 0), 50)
	for i in 5:
		s.add_dough(b.pos - up * 135 + up.orthogonal() * (i - 2) * 48, 5.0)
	return _track(0.8, 2.5, 3.0)


func _ding() -> Callable:
	await _show(4, 5, 3, Vector2(-280, 200), Vector2(290, 200), 46)
	to = up * 570 + up.orthogonal() * 446
	return _track(0.75, 2.1, 2.9)


func _snow() -> Callable:
	await _show(6, 7, 7, Vector2(-350, 0), Vector2(320, 0), 36)
	for i in 5:
		s.add_dough(
			s.size * 0.5 + up * (-170 + i * 82) + up.orthogonal() * (18 - 36 * (i % 2)), 5.0
		)
	return _track(0.85, 2.6, 2.9)


func _lob() -> Callable:
	await _show(7, 3, 1, Vector2(-330, 0), Vector2(300, 0), 46)
	_peg()
	return _track(0.55, 2.0, 3.0)


# 飞过来的一炮，慢下来，一口接住，再打回去
func _catch() -> Callable:
	await table([4, 1], 7)
	put(a, -300)
	put(b, 330)
	b.m = 120
	eye.look = on(b, -40)
	eye.cut_to(b.pos, 3.0, 0.05)
	var got := [-1]
	st.brains[1] = Doll.new(
		func(): return {move = Vector2.ZERO, aim = (a.pos - b.pos).normalized(), hold = fr < 52}
	)
	st.brains[0] = Doll.new(
		func():
			var d := shots(1)
			var near: float = d[-1].pos.distance_to(a.pos) - a.r() if d.size() else 999.0
			var bite: bool = near < 74 or got[0] > 0 and fr < got[0] + 24
			return {move = Vector2.ZERO, aim = (b.pos - a.pos).normalized(), hold = bite}
	)
	return func() -> bool:
		var d := shots(1)
		if d.size() and got[0] < 0:
			eye.look = chase(1, a)
			eye.quick = 14.0
			eye.to_z = 2.8
			eye.push = 5.0
			if d[-1].pos.distance_to(a.pos) < 300:
				Engine.time_scale = 0.4
				eye.look = on(a, 50, 40)
				eye.to_z = 3.4
				eye.to_tilt = -0.08
		if got[0] < 0 and saw("catch"):
			got[0] = fr
			Engine.time_scale = 1.0
		if got[0] > 0 and shots(0).size():
			eye.look = chase(0, b)
			eye.quick = 18.0
			eye.to_z = 2.6
			eye.to_tilt = 0.05
		if saw("hit"):
			eye.look = on(b, 0, 60)
			eye.to_z = 2.8
		return fr < 240


# 绝活。banner 是要不要出名字那一条
func _special(who: int, foe: int, arena: int, apart: float, banner: bool, wide: float) -> Callable:
	await table([who, foe], arena)
	put(a, -apart * 0.5)
	put(b, apart * 0.5)
	b.m = 128
	eye.look = on(a, 30)
	eye.cut_to(a.pos + up * 30, 3.4, -0.06)
	var gone := [false]
	return func() -> bool:
		if fr == 24:
			st.cfg.demo = not banner
			a.aim = (b.pos - a.pos).normalized()
			Ult.fire(s, a)
		if fr > 26 and st.stop <= 0 and not gone[0]:
			gone[0] = true
			eye.look = func(): return (a.pos + b.pos * 1.6) / 2.6 + Vector2.UP * 24
			eye.quick = 9.0
			eye.push = 6.0
			eye.to_z = wide
			eye.to_tilt = 0.05
		if gone[0]:  # 一直慢慢往里推，画面不死
			eye.to_z += 0.006
		return fr < 170


func _ult1() -> Callable:
	return await _special(1, 2, 1, 520, false, 2.5)


func _ult2() -> Callable:
	return await _special(2, 1, 7, 460, true, 2.5)


func _ult5() -> Callable:
	return await _special(5, 1, 5, 380, false, 2.4)


# 掌柜发飙：先怼脸，再拉开看他出招
# 出招以后跟着谁：me 跟主角，不然跟掌柜
func _rage(stall: int, who: int, wide: float, me := false) -> Callable:
	await table([who], 0, stall)
	put(a, -300)
	put(b, 260)
	b.aim = -up
	eye.look = on(b, 0, 56)
	eye.cut_to(b.pos, 2.2, 0.04)
	s.fury_t = 0.12
	var brain := Brain.new(0, 1.0)
	st.brains[0] = brain
	var out_at := [-1]
	return func() -> bool:
		if fr == 4:
			eye.to_z = 3.1
			eye.push = 6.0
			eye.to_tilt = -0.07
		if out_at[0] < 0 and saw("fury"):
			out_at[0] = fr
			eye.look = on(a, 50, 30) if me else on(b, -40, 40 if s.portrait else 95)
			eye.quick = 11.0
			eye.push = 5.0
			eye.to_z = wide
			eye.to_tilt = 0.03
		if out_at[0] > 0:
			eye.to_z += 0.004
		return fr < 240


func _rage2() -> Callable:
	return await _rage(2, 0, 2.3, true)


func _rage4() -> Callable:
	return await _rage(4, 3, 2.3)


func _rage5() -> Callable:
	return await _rage(5, 4, 2.4)


# 一屋子小怪，一个爆了带着一串全爆
func _chain() -> Callable:
	await table([3, 0], 0)
	b.pos = Vector2(-900, -900)  # 借对打的场子，把对手挪到外头去
	st.views[1].visible = false
	put(a, -470)
	var kinds := ["xiao", "dou", "xiao", "gai", "pao", "xiao", "dou", "gao"]
	var last := [s.size * 0.5]
	for i in 19:
		var t := i / 18.0
		var q := Horde.spawn(
			s,
			kinds[i % kinds.size()],
			s.size * 0.5 + up * lerpf(-190, 520, t) + up.orthogonal() * sin(t * TAU * 1.15) * 250
		)
		q.came = true
		q.m = q.limit - 9
		q.cool = 9.0
		q.speed = 26.0
	eye.look = on(a, 90)
	eye.cut_to(a.pos + up * 90, 2.7, -0.05)
	st.brains[0] = Doll.new(
		func():
			var first: Array = s.mobs.filter(func(q): return not q.dead)
			var aim := up
			if first.size():
				aim = (first[0].pos - a.pos).normalized()
			return {move = Vector2.ZERO, aim = aim, hold = fr < 40}
	)
	st.event.connect(
		func(e):
			if e.k == "pop":
				last[0] = e.pos
				eye.hit(0.7)
	)
	return func() -> bool:
		if saw("shoot") and eye.quick < 8:
			eye.look = func(): return last[0] * 0.3 + s.size * 0.35
			eye.quick = 8.5
			eye.push = 3.4
			eye.to_z = 1.18
			eye.to_tilt = 0.05
		if saw("pop"):
			Engine.time_scale = 0.55
			eye.to_z += 0.0025
		return fr < 240


# 压轴：寿桃掌柜，最后一炮，憋住，爆满整个屏幕
func _last() -> Callable:
	await table([0], 7, 7)
	put(a, -260)
	put(b, 210)
	b.lives = 1
	s.split = 0
	s.raged = true
	s.fury_t = 99
	b.m = b.limit - 20
	b.hold_t = 0.56
	eye.look = on(a, 40)
	eye.cut_to(a.pos + up * 40, 3.2, 0.06)
	st.brains[0] = Doll.new(
		func(): return {move = Vector2.ZERO, aim = (b.pos - a.pos).normalized(), hold = fr < 56}
	)
	return func() -> bool:
		if fr == 6:
			eye.to_z = 4.4
			eye.push = 2.2
		if shots(0).size() and eye.quick < 15:
			Engine.time_scale = 0.85
			eye.look = chase(0, b)
			eye.quick = 16.0
			eye.push = 6.0
			eye.to_z = 3.0
			eye.to_tilt = -0.05
		if b.over > 0 and st.state != "ko":
			Engine.time_scale = 1.0
			eye.look = on(b, 0, 52)
			eye.push = 3.0
			eye.to_z = 3.5
			eye.to_tilt = 0.1
		_boom(1.8)
		if ko > 0 and fr > ko + 28:  # 馅糊满镜头，正好盖住整个画面收尾
			var vp: Vector2 = st.get_viewport_rect().size
			for i in 4:
				var at := Vector2(randf(), randf()) * vp
				var big := randf_range(110, 210)
				st.lens.append([big, at, b.ch.fillc, randf() * TAU, 3.0, 4.0, 3.0, randi() % 250])
		return fr < 280
