extends SceneTree
# 截图用：xvfb-run godot --fixed-fps 60 --path . -s tools/capture.gd -- <场景> <输出目录> <宽x高> [参数]
# 前面加 BUN_LANG=en 就拍英文的
var m: Node
var save: Node


func _initialize() -> void:
	go.call_deferred()


# 等待时不画，只在拍照前画 5 帧；要配 --fixed-fps 60。以后若加 GPU 粒子，得去掉这个开关
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[1], n])
	RenderingServer.render_loop_enabled = false


func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func until(f: Callable, cap := 6000) -> void:
	for i in cap:
		if f.call():
			return
		await process_frame
	print("等不到")


func go() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	var wh := a[2].split("x")
	root.size = Vector2i(int(wh[0]), int(wh[1]))
	await process_frame
	save = root.get_node("/root/Save")
	save.disk = false
	save.d = save.fresh()
	save.d.merge(
		{
			seen =
			{
				learn = true,
				open = true,
				end = true,
				join0 = true,
				join1 = true,
				join2 = true,
				join3 = true,
				join4 = true,
				join5 = true,
				join6 = true,
				hot = true
			},
			p1 = 6,
			p2 = 7,
			arena = 5,
			coin = 260,
			hats = ["chef", "flower", "shades", "duck"],
			hat = "duck",
			h1 = "chef",
			h2 = "shades"
		},
		true
	)
	# 假装已经打到第 s 摊第 k 关
	var upto := func(s: int, k: int) -> void:
		save.d.map.clear()
		for i in s * 5 + k:
			save.d.map["%d-%d" % [i / 5, i % 5]] = [7, 3, 5, 7, 1][i % 5]
		save.d.at = "%d-%d" % [s, k]
	save.d.lang = OS.get_environment("BUN_LANG") if OS.get_environment("BUN_LANG") else "zh"
	upto.call(2, 1)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await wait(0.4)
	# 让电脑替真人打
	var tag := a[0] + "_" + a[2]
	var play := func(sk: float) -> void:
		m.skip = true
		await until(func(): return m.stage.state == "fight")
		for i in m.stage.sim.blobs.size():
			if m.stage.brains[i] == null:
				m.stage.brains[i] = Brain.new(i, sk)
	# 假装是用键盘、手指或手柄在玩
	var hold_way := func(k: String) -> void:
		m.ctl.by_hand = k == "hand"
		m.ctl.pad_used = k == "pad"
	match a[0]:
		"order":  # 每一页按 Tab 的顺序标上号，蓝圈是一进来停在哪。order 目录 尺寸
			Net.sham = true
			upto.call(3, 2)
			m.at = Vector2i(2, 1)
			save.d.run = {
				seed = 5,
				who = 0,
				n = 4,
				picks = 5,
				adds = ["chili", "fire", "yeast"],
				taken = {},
				day = "",
				pick = true,
				lost = 1,
				bet = false,
				more = 0,
			}
			var no := func(): pass
			var open := {
				result =
				func():
					m._go_solo()
					await play.call(0.5)
					m._round_over(0)
					await wait(2.0),
				title = m.title,
				market = m.market,
				feast = m.pages.feast,
				pick = m.pages.pick,
				book = m.pages.book,
				closet = m.pages.closet,
				wall = m.wall.open,
				nums = m.wall.stats,
				about = m.about.show,
				options = m.pages.options,
				move = m.pages.move,
				place = m.pages.place,
				doors = func(): m.room.enter(no),
				typing =
				func():
					m.room.enter(no)
					m.room.typing = true
					m.room.show(),
				room =
				func():
					m.net.wire = Wire.new()
					m.room._hello()
					m.net.open()
					m.net._hear("r", "K7Q3")
					m.net._hear("o", "0")
					m.net._told({me = {v = m.net.me.v, who = 5, wear = 0, hat = ""}, ready = false})
					m.room.show(),
				keys =
				func():
					m.net.leave()
					m.key_back = m.title.bind(true)
					m.show_keys(),
				pause =
				func():
					m.title()
					m._go_duo()
					m.skip = true
					await until(func(): return m.stage.state == "fight")
					m._pause(),
				pausekeys = func(): m.show_keys(),
			}
			for k in 4:
				open["versus%d" % k] = func():
					m.spar.tab = k
					m.versus()
			for id in open:
				await open[id].call()
				await wait(0.7)
				m.nav = true
				var a0: Control = m._hand()
				var l: Array = m._order(m._buttons())
				var row := []
				for b in l:
					var r := Rect2(b.global_position, b.size * b.scale)
					row.append([r.position.x, r.position.y, r.size.x, r.size.y])
				print(
					"ORDER ", JSON.stringify([id, m.screen, l.find(a0), row, [m.view.x, m.view.y]])
				)
				await snap(id)
		"menus":  # 所有菜单页各拍一张
			await wait(2.5)
			await snap("title_" + a[2])
			m.at = save.at()
			m.market()
			await wait(1.5)
			await snap("market_" + a[2])
			m.at = Vector2i(0, 4)
			m.market()
			await wait(1.5)
			await snap("market0_" + a[2])
			upto.call(8, 0)
			m.at = Vector2i(7, 3)
			m.market()
			await wait(1.5)
			await snap("market7_" + a[2])
			save.d.spicy = true
			save.d.hot = {"0-0": 7, "0-1": 1}
			m.at = Vector2i(0, 2)
			m.market()
			await wait(1.5)
			await snap("markethot_" + a[2])
			save.d.spicy = false
			upto.call(3, 2)
			for k in 4:
				m.spar.tab = k
				m.versus()
				await wait(0.8)
				await snap("versus%d_%s" % [k, a[2]])
			m.title()
			m.pages.book()
			await wait(0.8)
			await snap("book_" + a[2])
			m.pages.see = 6
			m.pages.book()
			await wait(0.5)
			await snap("book2_" + a[2])
			m.pages.closet()
			await wait(0.8)
			await snap("closet_" + a[2])
			m.pages.options()
			await wait(0.8)
			await snap("options_" + a[2])
			save.d.run = {
				seed = 5,
				who = 0,
				n = 4,
				picks = 5,
				adds = ["chili", "fire", "yeast", "yeast", "scallion"],
				taken = {},
				day = "",
				pick = true,
				lost = 1,
				bet = false,
				more = 0,
			}
			save.d.daily = {day = save.today(), best = 7, run = {}, trace = "ooxoooo", who = 3}
			m.pages.feast()
			await wait(0.8)
			await snap("feast_" + a[2])
			m.pages.pick()
			await wait(1)
			await snap("pick_" + a[2])
			save.d.run.bet = true
			m.pages.pick()
			await wait(1)
			await snap("bet_" + a[2])
		"wall":  # 成就、战绩、搬家
			save.d.n = {
				rounds = 212,
				won = 131,
				wins = 88,
				hits = 1804,
				shots = 3120,
				aimed = 1180,
				landed = 672,
				pops = 402,
				saves = 61,
				catch = 77,
				eat = 900,
				ult = 95,
				served = 44,
				goals = 18,
				earned = 2310,
				time = 10800,
				quick = 14,
				combo = 9,
				heavy = 188,
				catchs = 6,
				back = 1,
				clean = 1,
				duo = 7,
				sharp = 1,
				heavyx = 1,
				night = 1,
				poke = 1,
			}
			save.d.by = {
				0: [80, 50, 30],
				1: [30, 20, 9],
				2: [44, 21, 9],
				3: [20, 11, 9],
				4: [18, 11, 9],
				5: [12, 8, 9],
				6: [8, 1, 9],
			}
			save.d.best = 11
			save.d.coop = 6
			save.feats()
			for f in Feats.list:
				if save.d.feats.has(f.id) and f.g != 1:
					save.d.paid.append(f.id)
			m.title(true)
			await wait(0.6)
			await snap(tag + "_title")
			for g in 10:
				m.wall.group = g
				m.wall.show()
				await wait(0.7)
				await snap(tag + "_%d" % g)
			m.wall.nums = true
			m.wall.show()
			await wait(0.5)
			await snap(tag + "_nums")
			save.d.by = {}
			save.d.n = {}
			m.wall.show()
			await wait(0.5)
			await snap(tag + "_nums0")
			m.pages.move()
			await wait(0.5)
			await snap(tag + "_move")
			m.pages.code = save.pack()
			m.pages.move()
			await wait(0.5)
			await snap(tag + "_move2")
			save.d.fps = true
			m.pages.options()
			m.meter()
			await wait(1.2)
			await snap(tag + "_opt")
			save.d.versus = 2
			m.versus()
			await wait(0.5)
			await snap(tag + "_vs")
		"fps":  # 设置和暂停页，手机上的开关全露出来
			Input.emulate_touch_from_mouse = true
			save.d.fps = true
			save.d.cap = 60
			m.meter()
			m.pages.options()
			await wait(1.2)
			await snap(tag + "_opt")
			save.d.stick = 0
			m.ctl.stick_mode = 0
			m.pages.place()
			await wait(0.5)
			await snap(tag + "_place")
			save.d.cap = 0
			m.mode = "duo"
			m._go_duo()
			await play.call(0.4)
			await snap(tag + "_duo")
			m._pause()
			await wait(0.8)
			await snap(tag + "_pause")
		"boom":  # 七种爆法。boom 目录 尺寸 [只看哪种]
			for k in 7 if a.size() < 4 else [int(a[3])]:
				m.mode = "duo"
				save.d.duo = 0
				save.d.boom = k
				save.d.arena = 0
				m._go_duo()
				await play.call(0.4)
				await wait(0.6)
				m.stage.sim.blobs[1].pos = Vector2(1050, 420)
				m.stage.brains = [null, null]
				m.stage.sim.blobs[1].m = 200.0
				m.stage.sim._burst(m.stage.sim.blobs[1])
				await wait(0.35)
				await snap(tag + "_%d" % k)
				await wait(0.45)
				await snap(tag + "_%db" % k)
				await wait(0.45)
				await snap(tag + "_%dc" % k)
				await wait(0.5)
				await snap(tag + "_%dd" % k)
		"kill":  # 绝杀那一下，一格一格拍。kill 目录 尺寸 [谁爆 0|1] [ult|back|bank]
			m.mode = "duo"
			save.d.duo = 0
			save.d.versus = 2
			save.d.arena = 1
			m._go_duo()
			await play.call(0.4)
			await wait(0.6)
			var who := int(a[3]) if a.size() > 3 else 1
			m.stage.sim.blobs[1].pos = Vector2(1050, 420)
			m.stage.sim.blobs[0].pos = Vector2(620, 520)
			m.stage.sim.blobs[who].m = 176.0
			m.stage.stats.last = a[4] if a.size() > 4 else ""
			await wait(0.1)
			m.stage.sim._burst(m.stage.sim.blobs[who])
			for i in 12:
				await wait(0.01)
				await snap(tag + "_%d_%02d" % [who, i])
		"late":  # 网页版第二份还在下时：右上角的圈，场地小图照样看得到
			load("res://scripts/base/bits.gd").late = true
			m.title()
			await wait(0.5)
			await snap(tag + "_title")
			m.toast("", Lang.t("wait.tip"))
			await wait(0.8)
			await snap(tag + "_tip")
			m.spar.tab = 3
			m.versus()
			await wait(0.5)
			await snap(tag + "_table")
		"walk":  # 标题背后的街走起来：摊子出屏幕时不许突然没了。walk 目录 尺寸
			m.street.cam = 0.6
			m.street.pace = 0.08
			for i in 12:
				m.street.cam += 0.12
				await wait(0.05)
				await snap(tag + "_%02d" % i)
		"story":  # story 目录 尺寸 哪段
			m.story.play(a[3], m.market)
			await wait(1.4)
			await snap(tag + "_" + a[3] + "_0")
			var k := 1
			while m.screen == "story" and k < 12:
				m.story.tap()
				m.story.tap()
				await wait(1.6 if a[3] != "end" else 2.2)
				if m.screen == "story":
					await snap(tag + "_" + a[3] + "_%d" % k)
					k += 1
		"node":  # node 目录 尺寸 摊 关 [隔几秒拍一张]
			upto.call(int(a[3]), int(a[4]))
			m.at = Vector2i(int(a[3]), int(a[4]))
			save.d.who = mini(int(a[3]), 6)
			m._go_solo()
			await wait(1.0)
			tag += "_%s%s" % [a[3], a[4]]
			await snap(tag + "_intro")
			await play.call(0.5)
			for k in 4:
				await wait(float(a[5]) if a.size() > 5 else 5.0)
				await snap(tag + "_%d" % k)
				if m.screen == "result":
					break
			await until(func(): return m.screen == "result", 60 * 120)
			await wait(1.5)
			await snap(tag + "_end")
		"fury":  # fury 目录 尺寸 第几摊：掌柜发飙，隔一会儿拍一张
			var n := int(a[3])
			upto.call(n, 3)
			m.at = Vector2i(n, 3)
			save.d.who = mini(n, 6)
			m._go_solo()
			await play.call(0.45)
			await wait(1.2)
			var s: Sim = m.stage.sim
			s.fury_t = 0.0
			s.blobs[1].heat = 0.0
			await until(func(): return s.raged, 600)
			await wait(1.0)
			for k in 6:
				await wait(0.55)
				await snap(tag + "_%d_%d" % [n, k])
			s.blobs[1].lives = 1
			s.split = 0
			s.blobs[1].m = 9999.0
			await until(func(): return m.stage.state == "ko", 900)
			await wait(0.4)
			await snap(tag + "_%d_ko" % n)
		"gold":  # gold 目录 尺寸 第几摊：掌柜的看家炮，瞄、飞、被接住、被还回去各一张
			var n := int(a[3])
			upto.call(n, 3)
			m.at = Vector2i(n, 3)
			save.d.who = mini(n, 6)
			m._go_solo()
			await play.call(0.45)
			await wait(1.0)
			var s: Sim = m.stage.sim
			var me := s.blobs[0]
			s.fury_t = 99.0
			me.m = 90.0
			s.gold.t = 0.0
			await until(func(): return Fury.aiming(s), 900)
			await wait(0.6)
			await snap(tag + "_aim")
			await until(func(): return s.doughs.any(func(d): return d.gold), 300)
			await wait(0.25)
			await snap(tag + "_fly")
			m.stage.brains[0] = null
			await until(
				func():
					me.gape = 0.2
					me.pos = s.size * Vector2(0.3, 0.5)
					return me.golden,
				600
			)
			await wait(0.1)
			await snap(tag + "_got")
			Fury.daze(s)
			await wait(0.5)
			await snap(tag + "_daze")
		"ult":  # ult 目录 尺寸 谁 [hand 就当是手机，提示不写键盘]
			var w := int(a[3])
			hold_way.call(a[4] if a.size() > 4 else "")
			m.mode = "duo"
			save.d.p1 = w
			save.d.p2 = (w + 3) % 8
			save.d.duo = 0
			save.d.arena = w
			m._go_duo()
			await play.call(0.4)
			await wait(1.0)
			var s0: Sim = m.stage.sim
			s0.blobs[0].heat = 1.0
			await wait(0.3)
			await snap(tag + "_%d_a" % w)
			Ult.fire(s0, s0.blobs[0])
			await wait(0.22)
			await snap(tag + "_%d_b" % w)
			await wait(0.75)
			await snap(tag + "_%d_c" % w)
			await wait(0.5)
			await snap(tag + "_%d_d" % w)
		"cast":  # 八个角色的样子：平时、蓄力、胖了、快爆、挨打、高兴、对局里的大小。尺寸用 1600x1500
			var c := CanvasLayer.new()
			c.layer = 50
			root.add_child(c)
			var bg := ColorRect.new()
			bg.color = Color("d9a760")
			bg.size = Vector2(3000, 3000)
			c.add_child(bg)
			for i in 8:
				for j in 7:
					var v := BlobView.new().init(Data.chars[i])
					var r: float = [84, 62, 74, 84, 62, 62, 34][j]
					v.rd = r
					v.aim = Vector2(0.35 if j != 1 else 0.9, 0.15)
					v.fat = [0.0, 0.1, 0.5, 0.92, 0.2, 0.0, 0.0][j]
					v.charge = 0.8 if j == 1 else -1.0
					v.over = 0.5 if j == 3 else 0.0
					v.ouch = 1.0 if j == 4 else 0.0
					v.joy = 1.0 if j == 5 else 0.0
					c.add_child(v)
					v.position = Vector2(110 + i * 198, [130, 330, 520, 740, 940, 1110, 1240][j])
					v.animate(0.001, r)
			await wait(0.05)
			await snap(tag)
		"hats":  # 八个角色戴所有行头。尺寸用 1600x1500
			var c := CanvasLayer.new()
			c.layer = 50
			root.add_child(c)
			var bg := ColorRect.new()
			bg.color = Color("c9402a")
			bg.size = Vector2(3000, 3000)
			c.add_child(bg)
			var i := 0
			for f in Data.feats:
				for k in 8:
					var v := BlobView.new().init(Data.chars[k])
					v.rd = 31
					v.hat = f.hat
					v.aim = Vector2(0.2, 0.2)
					c.add_child(v)
					v.position = Vector2(48 + i * 69, 110 + k * 160)
					v.animate(0.01, 31)
				i += 1
			i = 0
			for k in Data.adds:
				var n := Node2D.new()
				c.add_child(n)
				n.position = Vector2(70 + i * 98, 1400)
				n.draw.connect(func(): Art.add(n, k.id, Vector2.ZERO, 42))
				i += 1
			await wait(0.1)
			await snap(tag)
		"learn":
			m.lesson()
			hold_way.call(a[3] if a.size() > 3 else "hand")
			await wait(0.6)
			await snap(tag + "_0in")  # 牌子正在中间亮相
			await wait(1.6)
			await snap(tag + "_0")
			var study = m.study
			for k in range(1, study.STEPS.size()):
				study._go(k)
				if k in [1, 7]:
					await wait(0.6)
					await snap(tag + "_%din" % k)
				await wait(2.4 if study.at() == "catch" else 1.9)
				await snap(tag + "_%d" % k)
		"keys":  # 操作一览：三种设备，设置里翻开的和暂停里翻开的
			for k in 4:
				m.keys.dev = m.keys.TABS[k]
				m.show_keys()
				await wait(0.4)
				await snap(tag + "_" + m.keys.dev)
			m.lesson()
			await wait(1.0)
			m._pause()
			await wait(0.3)
			await snap(tag + "_pause")
			m.show_keys()
			await wait(0.3)
			await snap(tag + "_over")
		"link":  # 联机测试页用的图：街景、标题字、八个点心的三种表情。见 tools/link_art.sh
			await wait(1.5)
			for n in m.root.get_children():
				n.visible = false
			await snap("back_%d" % root.size.x)
			var glass := SubViewport.new()
			glass.transparent_bg = true
			glass.size = Vector2i(1920, 1200)
			root.add_child(glass)
			for i in 8:
				for j in 3:
					var v := BlobView.new().init(Data.chars[i])
					v.rd = 74.0
					v.aim = Vector2(0, 0.3)
					v.joy = 1.0 if j == 1 else 0.0
					v.ouch = 1.0 if j == 2 else 0.0
					glass.add_child(v)
					v.position = Vector2(120 + i * 240, 130 + j * 240)
					v.animate(0.001, v.rd)
			var l: Control = load("res://scripts/pages/logo.gd").new()  # 直接写类名，这个脚本就编不过
			l.sz = 260.0
			glass.add_child(l)
			l.position = Vector2(480, 960)
			glass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await snap("spare")
			var dir := OS.get_cmdline_user_args()[1]
			glass.get_texture().get_image().save_png("%s/glass_%s.png" % [dir, Lang.code()])
		"net":  # 联机对局：我是进房的那位，两边都让电脑替手。net 目录 尺寸 第几种玩法（main.gd 的 DUO）
			Net.sham = true
			var n: Net = m.net
			n.wire = Wire.new()
			m.room._hello()
			n.join("K7Q3")
			n._hear("o", "1")
			n._told({me = {v = n.me.v, who = 1, wear = 0, hat = ""}})
			n.rtt = 0.034
			m.room.show()
			var pick := int(a[3])
			n._told({go = {game = 1, seed = 77, duo = pick, arena = [5, 2, 0, 3, 6, 1, 4][pick]}})
			var br := [Brain.new(0, 0.5, 3), Brain.new(1, 0.75, 9)]
			var drive := func() -> void:  # 替两边把接下来几拍的操作填好
				n.heard = 0.0
				var pair: Pair = m.stage.pair
				if pair == null or m.stage.state != "fight" or m.stage.sim.over:
					return
				while pair._mine.size() / Pair.EACH < pair.beat + 6:
					var me: Dictionary = br[1].act(m.stage.sim, Pair.BEAT)
					pair._mine.append_array(Pair.press(me))
				while pair._theirs.size() / Pair.EACH < pair.beat + 6:
					var he: Dictionary = br[0].act(m.stage.sim, Pair.BEAT)
					pair._theirs.append_array(Pair.press(he))
			process_frame.connect(drive)
			await until(func(): return m.stage.state == "fight", 900)
			for k in 3:
				await wait([1.2, 5.0, 9.0][k])
				await snap("%s_%d_%d" % [tag, pick, k])
				if m.screen == "result":
					break
			await until(func(): return m.screen == "result", 60 * 75)
			await wait(1.8)
			await snap("%s_%d_end" % [tag, pick])
		"said":  # 联机时会冒出来的每一句，连同延迟和帧率，看挤不挤。said 目录 尺寸
			Net.sham = true
			save.d.fps = true
			var n: Net = m.net
			n.wire = Wire.new()
			m.room.enter(m.title.bind(true))
			for w in ["server", "gone", "taken", "path", "left", "version", "torn"]:
				m.room.why = w
				m.room.last = "K7Q3" if w in ["server", "path", "taken"] else ""
				m.room.show()
				await wait(0.1)
				await snap("%s_a_%s" % [tag, w])
			m.room.why = ""
			m.room.last = ""
			m.room._hello()
			n.open()
			n._hear("r", "K7Q3")
			n._hear("b", "path")
			await wait(0.1)
			await snap(tag + "_b_miss")
			n.join("K7Q3")
			m.room.show()
			await wait(5.6)
			await snap(tag + "_b_dial")
			n._hear("o", "1")
			n._told({me = {v = n.me.v, who = 1, wear = 0, hat = ""}})
			n.rtt = 1.234
			for w in ["slow", "away", "they", "host"]:
				n.rtt = 1.234 if w == "slow" else 0.034
				n.away = w == "away"
				n.ready = [w == "they", false]
				m.room.show()
				await wait(0.1)
				await snap("%s_b_%s" % [tag, w])
			for pick in [0, 2]:
				n.rtt = 1.234
				m.stage.process_mode = Node.PROCESS_MODE_INHERIT
				n._told({go = {game = 1 + pick, seed = 77, duo = pick, arena = 5}})
				await until(func(): return m.stage.state == "fight", 900)
				m.stage.process_mode = Node.PROCESS_MODE_DISABLED  # 停在这儿，别让“等朋友”盖上来
				for w in ["net.quiet", "net.away", "net.part", "net.wait", "tip.ime", "tip.net"]:
					n.heard = 0.0
					m.stage.pair.wait = 0.0
					m.hud.up = pick == 2
					var line := Lang.t(w)
					m._say(line % 88 if "%d" in line else line, 9.0)
					await wait(0.7)
					await snap("%s_c%d_%s" % [tag, pick, w.replace(".", "_")])
			m.stage.process_mode = Node.PROCESS_MODE_INHERIT
			m.stage.state = "off"
			n.leave()
			m.title()
			await wait(0.5)
			m._deaf()
			await wait(0.8)
			await snap(tag + "_d_toast")
		"about":  # 作者页，自己网站上的和游戏平台上的。about 目录 尺寸
			for h in ["", "itch"]:
				m.host = h
				m.about.show()
				await wait(0.8)
				await snap(tag + "_" + h)
		"nofull":  # 浏览器不让全屏时的说明
			for w in ["ios", "app"]:
				m._no_full(w)
				await wait(0.4)
				await snap(tag + "_" + w)
		"room":  # 联机的每一页，对面是假的。room 目录 尺寸
			Net.sham = true
			var n: Net = m.net
			n.wire = Wire.new()
			save.d.versus = 0
			m.spar.tab = 1
			m.versus()
			await wait(0.6)
			await snap(tag + "_rival")
			m.title()
			await wait(1.4)
			await snap(tag + "_title")
			m.room.enter(m.title.bind(true))
			await wait(0.6)
			await snap(tag + "_doors")
			m.room.why = "server"
			m.room.show()
			await wait(0.5)
			await snap(tag + "_fail")
			m.room.why = ""
			m.room.typing = true
			m.room.word = "K7"
			m.room.show()
			await wait(0.5)
			await snap(tag + "_type")
			m.room._hello()
			n.open()
			m.room.show()
			await wait(0.5)
			await snap(tag + "_dial")
			n._hear("r", "K7Q3")
			await wait(0.5)
			await snap(tag + "_wait")
			n._hear("o", "0")
			var pal := {v = n.me.v, who = 5, wear = 0, hat = "bow"}
			n._told({me = pal})
			n.rtt = 0.032
			await wait(0.8)
			await snap(tag + "_in")
			n.rtt = 0.4
			n._told({ready = true})
			m.room.show()
			await wait(0.5)
			await snap(tag + "_in2")
			n.agree(true)
			await wait(2.4)
			await snap(tag + "_fight")
			n.pair(1).wait = 1.0
			await wait(3.0)
			await snap(tag + "_stuck")
			m._pause()
			await wait(0.4)
			await snap(tag + "_pause")
			m._resume()
			m._result(0)
			await wait(1.6)
			await snap(tag + "_won")
			n._told({ready = true})
			m._result(1)
			await wait(1.6)
			await snap(tag + "_lost")
			n._lost("left")
			await wait(1.0)
			await snap(tag + "_left")
		"cut":  # 换场的圈和菜单变暗，一格一格拍。cut 目录 尺寸
			await wait(1.0)
			for go in [
				["options", m.pages.options],
				["title", m.title.bind(true)],
				["market", m.market],
				["fight", m._go_solo],
				["home", m._home],
				["story", m.story.play.bind("join1", m.market)],
			]:
				go[1].call()
				for k in 9:
					await snap("%s_%s%d" % [tag, go[0], k])
				await wait(1.2)
				await snap("%s_%s9" % [tag, go[0]])
		"cook":  # 秘技按到一半、后厨、开着后厨的标题
			m.title()
			for k in "ududlrlrb":
				m.secret.feed(k)
			await wait(0.6)
			await snap(tag + "_code")
			for k in "aba":
				m.secret.feed(k)
			m.secret._flip(true, "open")
			m.secret._flip(true, "iron")
			await wait(0.6)
			await snap(tag)
			m.title(true)
			await wait(0.6)
			await snap(tag + "_door")
		"vs":
			m.mode = "run"
			save.d.run = {
				seed = 5,
				who = 0,
				n = 4,
				picks = 5,
				adds = ["chili", "fire", "yeast", "yeast", "scallion"],
				taken = {},
				day = "",
				pick = false,
				lost = 1,
				bet = false,
				more = 0,
			}
			m.pages.fight()
			await wait(1.0)
			await snap(tag)
			await wait(3.4)
			m.stage.brains[0] = Brain.new(0, 0.8)
			await wait(4)
			await snap(tag + "_run")
			m._pause()
			await wait(0.4)
			await snap(tag + "_pause")
			m._resume()
		"pages":  # 点心谱里每个角色各一张。pages 目录 尺寸
			for i in 8:
				for q in Data.street.size():
					save.d.map["%d-3" % q] = 7
				save.d.who = i
				m.pages.see = i
				m.pages.book()
				await wait(0.4)
				await snap("%s_%d" % [tag, i])
		"shots":  # 八种炮：蓄着、飞着、打中。shots 目录 尺寸 谁 对手 [场地]
			save.d.duo = 0
			save.d.p1 = int(a[3])
			save.d.p2 = int(a[4])
			save.d.arena = int(a[5]) if a.size() > 5 else 0
			save.d.h1 = ""
			save.d.h2 = ""
			m._go_duo()
			await wait(0.5)
			m.skip = true
			await until(func(): return m.stage.state == "fight")
			var st: Node = m.stage
			var sm: Sim = st.sim
			for i in 2:
				st.brains[i] = Brain.new(i, 0.0)
				st.brains[i].habit = "hide"  # 站着别动，让这儿来摆
				sm.blobs[i].speed = 0.0
			await wait(1.1)
			m.hud.hide()
			sm.doughs.clear()
			var x := sm.size * 0.5
			sm.blobs[0].pos = x + Vector2(-380, 60)
			sm.blobs[1].pos = x + Vector2(300, 60)
			for i in 4:
				sm.add_dough(x + Vector2(-200 + i * 110, 70 + 26 * (i % 2)), 6.0)
			var b := sm.blobs[0]
			b.aim = Vector2.RIGHT
			b.vel = Vector2(0, -400) if b.ch.shot == "curl" else Vector2.ZERO
			if b.ch.shot == "bounce":
				b.aim = Vector2(0.75, 1).normalized()
			b.charge = 0.8
			paused = true  # 停在这儿拍一张瞄准线
			var brain: Brain = st.brains[0]
			st.brains[0] = null
			st.low.queue_redraw()
			await snap("%s_%s_aim" % [tag, a[3]])
			st.brains[0] = brain
			paused = false
			sm.shoot(b, 0.8)
			for i in 6:
				await wait(0.09)
				await snap("%s_%s_%d" % [tag, a[3], i])
		"duo":  # duo 目录 尺寸 玩法
			save.d.duo = int(a[3])
			m._go_duo()
			await wait(1)
			await snap(tag + a[3] + "_pick")
			await play.call(0.7)
			await wait(6)
			await snap(tag + a[3])
			await wait(6)
			await snap(tag + a[3] + "_2")
		"first":  # 双人头一回的说明，和没拿全星的结果页
			save.d.duo = 0
			m._go_duo()
			m.skip = true
			await until(func(): return m.stage.state == "fight")
			await wait(1)
			await snap(tag + "_duo")
			m.stage.state = "off"
			save.d.n.duo = 5
			upto.call(1, 2)
			m.at = Vector2i(1, 2)
			m._go_solo()
			await play.call(0.4)
			await wait(8)
			await snap(tag + "_clock")
			for q in 60:
				m.stage.sim.t += 1.0
			m.stage.sim.top = 3
			m.stage.sim.mobs.clear()
			m.stage.sim.queue.clear()
			m.stage.sim.waves.clear()
			m.log.combo = 0
			await until(func(): return m.screen == "result", 60 * 60)
			await wait(2)
			await snap(tag + "_star")
			m.at = Vector2i(2, 1)
			m.market()
			await wait(1.2)
			await snap(tag + "_pal")
			m._go_solo()
			await wait(1)
			await snap(tag + "_palvs")
			m.stage.state = "off"
			save.d.daily = {
				day = save.today(),
				best = 0,
				run =
				{
					seed = 5,
					who = 3,
					n = 2,
					picks = 3,
					adds = [],
					taken = {},
					day = save.today(),
					pick = false,
					lost = 1,
					bet = false,
					more = 0,
					trace = "oo",
				},
			}
			m.pages._sit(true)
			m.skip = true
			await until(func(): return m.stage.state == "fight")
			m._result(1)
			await wait(2)
			await snap(tag + "_out")
		"facing":  # 两个人面对面：结果页和进球
			save.d.duo = int(a[3])
			m._go_duo()
			await wait(1)
			await snap(tag + "_vs")
			await play.call(0.5)
			m.stage.brains = [null, null]
			m._say(Lang.t("tip.ball"), 6)
			m.stage.sim.events.append({k = "goal", by = 1, pos = Vector2(450, 100)})
			await wait(0.4)
			await snap(tag + "_goal")
			m.tally = [2, 1]
			m.wins = [2, 1]
			m._result(1)
			await wait(1.2)
			await snap(tag + "_end")
		"spar":  # 切磋的四页，和电脑、和朋友各一遍。末尾带 1 就当是手机
			m.ctl.by_hand = a.size() > 3 and a[3] == "1"
			for lv in [0, 4]:
				save.d.versus = lv
				save.d.duo = 0 if lv else 3
				save.d.arena = 3 if lv else -1
				save.d.coop = 7
				for k in 4:
					m.spar.tab = k
					m.versus()
					await wait(0.5)
					await snap("%s_%d%d" % [tag, lv, k])
			m._go_solo()
			m._pause()
			await wait(0.3)
			await snap(tag + "_pause")
		"game":  # 新玩法：game 尺寸 第几摊 第几关 打多久
			tag += "_%s_%s" % [a[3], a[4]]
			upto.call(int(a[3]), int(a[4]))
			m.at = Vector2i(int(a[3]), int(a[4]))
			m._go_solo()
			await wait(1.4)
			await snap(tag + "_vs")
			m.skip = true
			await until(func(): return m.stage.state == "fight")
			if OS.get_environment("HAND"):  # 当成手机：摇杆和两个拇指都在
				m.ctl.by_hand = true
				m.ctl.touch_used = true
			await play.call(float(a[5]) if a.size() > 5 else 6.0)
			await snap(tag + "_a")
			for k in ["b", "c"]:
				await wait(2.5)
				await snap(tag + "_" + k)
		"tops":  # 每张台面空着拍一张，切磋页选场地用，拍完交给 tools/art/arenas.py。尺寸用 1600x900
			for k in 9:
				m.mode = "duo"
				m._match(
					[0, 1], k % 8, {ai = [-1.0, -1.0], o = {mode = "ring" if k == 8 else "duel"}}
				)
				m.skip = true
				m.stage.crowd.visible = false
				for n in [m.stage.actors, m.stage.low, m.stage.high, m.stage.gang, m.hud, m.root]:
					n.visible = false
				await wait(0.6)
				await snap("top%d" % k)
			var b: Rect2 = (
				m.stage.world.get_global_transform() * Rect2(Vector2.ZERO, m.stage.sim.size)
			)
			print("台面 ", [b.position.x, b.position.y, b.end.x, b.end.y])
		"eyes":  # 眼睛盯着的地方看不看得清：自己头上的箭头、体重圈、接炮的光圈、快没时间的表。eyes 目录 尺寸
			upto.call(3, 0)
			m.at = Vector2i(0, 4)
			save.d.who = 0
			m._go_solo()
			await wait(0.3)
			m.skip = true
			await until(func(): return m.stage.state == "fight")
			var sm: Sim = m.stage.sim
			m.stage.brains[1] = Brain.new(1, 0.0)
			m.stage.brains[1].habit = "hide"
			await wait(3.0)
			m.hud.clock = ceili(m.stage.stats.t) + 6
			var me := sm.blobs[0]
			for k in 3:
				me.m = [70.0, 120.0, 160.0][k]
				me.pos = (
					sm.size * Vector2(0.36, 0.55)
					if not sm.portrait
					else sm.size * Vector2(0.5, 0.66)
				)
				sm.blobs[1].pos = sm.size * Vector2(0.75, 0.4)
				sm.doughs.clear()
				var to := (me.pos - sm.blobs[1].pos).normalized()
				sm.add_dough(me.pos - to * [400.0, 250.0, 175.0][k], 20.0)
				var d: Sim.Dough = sm.doughs[-1]
				d.hot = true
				d.own = 1
				d.vel = to * 900
				await process_frame
				await process_frame
				await snap(tag + "_%d" % k)
		"heat":  # 技能条：半满、刚满、满了蓄着。heat 目录 尺寸 [duo]
			m.ctl.by_hand = root.size.y > root.size.x or a.size() > 3
			save.d.duo = 0
			save.d.versus = 0 if a.size() > 3 else 2
			save.d.p1 = 3
			save.d.p2 = 6
			m._go_duo()
			await play.call(0.5)
			var bs: Array = m.stage.sim.blobs
			for i in 2:
				m.stage.brains[i].habit = "hide"
			for k in 3:
				bs[0].heat = [0.62, 0.97, 1.0][k]
				bs[1].heat = [0.35, 0.8, 1.0][k]
				await wait(0.3)
				if k == 1:
					bs[0].heat = 1.0
					await wait(0.35)
				await snap(tag + "_%d" % k)
		"modes":  # 仓库首页那四张玩法图：夜市、流水席、滚锅、联机。modes 目录 尺寸
			m.at = save.at()
			m.market()
			await wait(1.5)
			await snap("market")
			save.d.run = {
				seed = 5,
				who = 3,
				n = 4,
				picks = 5,
				adds = ["chili", "fire", "yeast", "yeast", "scallion"],
				taken = {},
				day = "",
				pick = true,
				lost = 1,
				bet = false,
				more = 0,
			}
			m.pages.pick()
			await wait(1)
			await snap("feast")
			Net.sham = true
			var n: Net = m.net
			n.wire = Wire.new()
			save.d.p1 = 1
			m.room.enter(m.title.bind(true))
			m.room._hello()
			n.open()
			n._hear("r", "K7Q3")
			n._hear("o", "0")
			n._told({me = {v = n.me.v, who = 6, wear = 0, hat = "chef"}})
			n.rtt = 0.027
			n._told({ready = true})
			await wait(1.2)
			await snap("online")
			n.leave()
			save.d.versus = 4
			save.d.duo = 5
			save.d.p1 = 4
			save.d.p2 = 7
			m._go_duo()
			await play.call(7.0)
			for i in 6:
				await wait(0.8)
				await snap("versus%d" % i)
		"cover":  # 标题和地图，上架截图用
			await wait(2.5)
			await snap(a[0] + "_title")
			m.at = save.at()
			m.market()
			await wait(1.5)
			await snap(a[0] + "_market")
		"chain":  # 群殴时一串全炸
			upto.call(3, 0)
			m.at = Vector2i(
				3, range(4).filter(func(k): return Data.street[3].nodes[k].t == "wave")[0]
			)
			save.d.who = 3
			m._go_solo()
			await play.call(0.6)
			await until(func(): return m.stage.sim.combo >= 4 or m.screen == "result", 60 * 60)
			await wait(0.12)
			await snap(tag)
		"result":
			upto.call(3, 3)
			m.at = Vector2i(3, 2)
			m._go_solo()
			await play.call(0.5)
			m.stage.stats.combo = 8
			m._round_over(0)
			await wait(1.8)
			await snap(tag)
			m._go_solo()
			await play.call(0.5)
			m._round_over(1)
			await wait(0.8)
			await snap(tag + "_lose")
			m.at = Vector2i(3, 3)
			m._go_solo()
			await play.call(0.5)
			m._round_over(0)
			await wait(1.8)
			await snap(tag + "_boss")
			save.d.run = {
				seed = 5,
				who = 0,
				n = 4,
				picks = 5,
				adds = ["chili"],
				taken = {},
				day = "",
				pick = false,
				lost = 1,
				bet = false,
				more = 0,
			}
			m.pages.day = ""
			m.pages.fight()
			await play.call(0.5)
			m._round_over(1)
			await wait(0.8)
			await snap(tag + "_runlose")
	quit()


# 假的线：发出去的都不管，也收不到什么
class Wire:
	func host(_back := false) -> void:
		pass

	func join(_room: String) -> void:
		pass

	func say(_s: String) -> void:
		pass

	func put(_s: String) -> void:
		pass

	func leave() -> void:
		pass

	func take() -> String:
		return ""
