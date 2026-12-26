extends SceneTree
# 截图用：xvfb-run godot --fixed-fps 60 --path . -s tools/capture.gd -- <场景> <输出目录> <宽x高> [参数]
# 前面加 BUN_LANG=en 就拍英文的
var m: Node
var S: Node
func _initialize() -> void: go.call_deferred()
# 等待时不画，只在拍照前画 5 帧；要配 --fixed-fps 60。以后若加 GPU 粒子，得去掉这个开关
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[1], n]); RenderingServer.render_loop_enabled = false
func wait(s: float) -> void: await create_timer(s, true, false, true).timeout
func until(f: Callable, cap := 6000) -> void:
	for i in cap:
		if f.call(): return
		await process_frame
	print("等不到")
func go() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); var wh := a[2].split("x"); root.size = Vector2i(int(wh[0]), int(wh[1])); await process_frame
	S = root.get_node("/root/Save"); S.disk = false; S.d = S.fresh(); S.d.merge({ seen = { learn = true, open = true, end = true, join0 = true, join1 = true, join2 = true, join3 = true, join4 = true, join5 = true, join6 = true, hot = true }, p1 = 6, p2 = 7, arena = 5, coin = 260, hats = ["chef", "flower", "shades", "duck"], hat = "duck", h1 = "chef", h2 = "shades" }, true)
	var upto := func(s: int, k: int) -> void: # 假装已经打到第 s 摊第 k 关
		S.d.map.clear()
		for i in s * 4 + k: S.d.map["%d-%d" % [i / 4, i % 4]] = [7, 3, 5, 7, 1][i % 5]
		S.d.at = "%d-%d" % [s, k]
	S.d.lang = OS.get_environment("BUN_LANG") if OS.get_environment("BUN_LANG") else "zh"; upto.call(2, 1); m = load("res://main.tscn").instantiate(); root.add_child(m); await wait(.4)
	var tag := a[0] + "_" + a[2]; var play := func(sk: float) -> void: # 让电脑替真人打
		m.skip = true; await until(func(): return m.stage.state == "fight")
		for i in m.stage.sim.blobs.size(): if m.stage.brains[i] == null: m.stage.brains[i] = Brain.new(i, sk)
	match a[0]:
		"menus": # 所有菜单页各拍一张
			await wait(2.5); await snap("title_" + a[2]); m.at = S.at(); m.market(); await wait(1.5); await snap("market_" + a[2])
			m.at = Vector2i(0, 1); m.market(); await wait(1.5); await snap("market0_" + a[2]); upto.call(8, 0); m.at = Vector2i(7, 3); m.market(); await wait(1.5); await snap("market7_" + a[2]); S.d.spicy = true; S.d.hot = { "0-0": 7, "0-1": 1 }; m.at = Vector2i(0, 2); m.market(); await wait(1.5); await snap("markethot_" + a[2]); S.d.spicy = false; upto.call(3, 2)
			m.versus(); await wait(.8); await snap("versus_" + a[2]); m.title(); m.pages.book(); await wait(.8); await snap("book_" + a[2]); m.pages.see = 6; m.pages.book(); await wait(.5); await snap("book2_" + a[2])
			m.pages.closet(); await wait(.8); await snap("closet_" + a[2]); m.pages.options(); await wait(.8); await snap("options_" + a[2])
			S.d.run = { seed = 5, who = 0, n = 4, picks = 5, adds = ["chili", "fire", "yeast", "yeast", "scallion"], taken = {}, day = "", pick = true, lost = 1 }
			S.d.daily = { day = S.today(), best = 7, run = {}, trace = "ooxoooo", who = 3 }; m.pages.feast(); await wait(.8); await snap("feast_" + a[2]); m.pages.pick(); await wait(1); await snap("pick_" + a[2])
		"wall": # 成就、战绩、搬家
			S.d.n = { rounds = 212, won = 131, wins = 88, hits = 1804, shots = 3120, aimed = 1180, landed = 672, pops = 402, saves = 61, catch = 77, eat = 900, ult = 95, served = 44, goals = 18, earned = 2310, time = 10800, quick = 14, combo = 9, heavy = 188, catchs = 6, back = 1, clean = 1, duo = 7, sharp = 1, heavyx = 1, night = 1, poke = 1 }
			S.d.by = { 0: [80, 50, 30], 1: [30, 20, 9], 2: [44, 21, 9], 3: [20, 11, 9], 4: [18, 11, 9], 5: [12, 8, 9], 6: [8, 1, 9] }; S.d.best = 11; S.d.coop = 6; S.feats(); for f in Feats.LIST: if S.d.feats.has(f.id) and f.g != 1: S.d.paid.append(f.id)
			m.title(true); await wait(.6); await snap(tag + "_title")
			for g in 8: m.wall.group = g; m.wall.show(); await wait(.7); await snap(tag + "_%d" % g)
			m.wall.nums = true; m.wall.show(); await wait(.5); await snap(tag + "_nums"); S.d.by = {}; S.d.n = {}; m.wall.show(); await wait(.5); await snap(tag + "_nums0")
			m.pages.move(); await wait(.5); await snap(tag + "_move"); m.pages.code = S.pack(); m.pages.move(); await wait(.5); await snap(tag + "_move2"); S.d.fps = true; m.pages.options(); m.meter(); await wait(1.2); await snap(tag + "_opt"); S.d.versus = 2; m.versus(); await wait(.5); await snap(tag + "_vs")
		"fps": # 设置和暂停页，手机上的开关全露出来
			Input.emulate_touch_from_mouse = true; S.d.fps = true; S.d.cap = 60; m.meter(); m.pages.options(); await wait(1.2); await snap(tag + "_opt")
			S.d.cap = 0; m.mode = "duo"; m._go_duo(); await play.call(.4); m._pause(); await wait(.8); await snap(tag + "_pause")
		"boom": # 七种爆法。boom 目录 尺寸 [只看哪种]
			for k in 7 if a.size() < 4 else [int(a[3])]:
				m.mode = "duo"; S.d.duo = 0; S.d.boom = k; S.d.arena = 0; m._go_duo(); await play.call(.4); await wait(.6); m.stage.sim.blobs[1].pos = Vector2(1050, 420); m.stage.brains = [null, null]; m.stage.sim.blobs[1].m = 200.0; m.stage.sim._burst(m.stage.sim.blobs[1]); await wait(.35); await snap(tag + "_%d" % k); await wait(.45); await snap(tag + "_%db" % k); await wait(.45); await snap(tag + "_%dc" % k); await wait(.5); await snap(tag + "_%dd" % k)
		"story": # story 目录 尺寸 哪段
			m.story.play(a[3], m.market); await wait(1.4); await snap(tag + "_" + a[3] + "_0"); var k := 1
			while m.screen == "story" and k < 12: m.story.tap(); m.story.tap(); await wait(1.6 if a[3] != "end" else 2.2); if m.screen == "story": await snap(tag + "_" + a[3] + "_%d" % k); k += 1
		"node": # node 目录 尺寸 摊 关 [隔几秒拍一张]
			upto.call(int(a[3]), int(a[4])); m.at = Vector2i(int(a[3]), int(a[4])); S.d.who = mini(int(a[3]), 6); m._go_solo(); await wait(1.0); tag += "_%s%s" % [a[3], a[4]]; await snap(tag + "_intro"); await play.call(.5)
			for k in 4: await wait(float(a[5]) if a.size() > 5 else 5.0); await snap(tag + "_%d" % k); if m.screen == "result": break
			await until(func(): return m.screen == "result", 60 * 120); await wait(1.5); await snap(tag + "_end")
		"ult": # ult 目录 尺寸 谁
			var w := int(a[3]); m.mode = "duo"; S.d.p1 = w; S.d.p2 = (w + 3) % 8; S.d.duo = 0; S.d.arena = w; m._go_duo(); await play.call(.4); await wait(1.0); var s0: Sim = m.stage.sim; s0.blobs[0].heat = 1.0; await wait(.3); await snap(tag + "_%d_a" % w); Ult.fire(s0, s0.blobs[0]); await wait(.22); await snap(tag + "_%d_b" % w); await wait(.75); await snap(tag + "_%d_c" % w); await wait(.5); await snap(tag + "_%d_d" % w)
		"hats": # 八个角色戴所有行头。尺寸用 1600x1500
			var c := CanvasLayer.new(); c.layer = 50; root.add_child(c); var bg := ColorRect.new(); bg.color = Color("c9402a"); bg.size = Vector2(3000, 3000); c.add_child(bg); var i := 0
			for f in Data.FEATS: var v := BlobView.new().init(Data.CHARS[i % 8]); v.rd = 80; v.hat = f.hat; v.aim = Vector2(.2, .2); c.add_child(v); v.position = Vector2(130 + (i % 7) * 222, 260 + (i / 7) * 340); v.animate(.01, 80); i += 1
			i = 0
			for k in Data.ADDS: var n := Node2D.new(); c.add_child(n); n.position = Vector2(70 + i * 98, 1400); n.draw.connect(func(): Art.add(n, k.id, Vector2.ZERO, 42)); i += 1
			await wait(.1); await snap(tag)
		"learn":
			m.lesson(); await wait(1.0); await snap(tag + "_0"); var L = m.study
			for k in range(1, 7): L._go(k); await wait(1.9 if k == 3 else .8); await snap(tag + "_%d" % k)
		"vs":
			m.mode = "run"; S.d.run = { seed = 5, who = 0, n = 4, picks = 5, adds = ["chili", "fire", "yeast", "yeast", "scallion"], taken = {}, day = "", pick = false, lost = 1 }
			m.pages.fight(); await wait(1.0); await snap(tag); await wait(3.4); m.stage.brains[0] = Brain.new(0, .8); await wait(4); await snap(tag + "_run"); m._pause(); await wait(.4); await snap(tag + "_pause"); m._resume()
		"duo": # duo 目录 尺寸 玩法
			S.d.duo = int(a[3]); m._go_duo(); await wait(1); await snap(tag + a[3] + "_pick"); await play.call(.7); await wait(6); await snap(tag + a[3]); await wait(6); await snap(tag + a[3] + "_2")
		"first": # 双人头一回的说明，和没拿全星的结果页
			S.d.duo = 0; m._go_duo(); m.skip = true; await until(func(): return m.stage.state == "fight"); await wait(1); await snap(tag + "_duo"); m.stage.state = "off"
			S.d.n.duo = 5; upto.call(1, 2); m.at = Vector2i(1, 2); m._go_solo(); await play.call(.4); await wait(8); await snap(tag + "_clock"); for q in 60: m.stage.sim.t += 1.0
			m.stage.sim.top = 3; m.stage.sim.mobs.clear(); m.stage.sim.queue.clear(); m.stage.sim.waves.clear(); m.log.combo = 0; await until(func(): return m.screen == "result", 60 * 60); await wait(2); await snap(tag + "_star")
			m.at = Vector2i(2, 1); m.market(); await wait(1.2); await snap(tag + "_pal"); m._go_solo(); await wait(1); await snap(tag + "_palvs"); m.stage.state = "off"
			S.d.daily = { day = S.today(), best = 0, run = { seed = 5, who = 3, n = 2, picks = 3, adds = [], taken = {}, day = S.today(), pick = false, lost = 1, trace = "oo" } }; m.pages._sit(true); m.skip = true; await until(func(): return m.stage.state == "fight"); m._result(1); await wait(2); await snap(tag + "_out")
		"facing": # 两个人面对面：结果页和进球
			S.d.duo = int(a[3]); m._go_duo(); await wait(1); await snap(tag + "_vs"); await play.call(.5); m.stage.brains = [null, null]; m._say(Lang.t("tip.ball"), 6); m.stage.sim.events.append({ k = "goal", by = 1, pos = Vector2(450, 100) }); await wait(.4); await snap(tag + "_goal"); m.tally = [2, 1]; m.wins = [2, 1]; m._result(1); await wait(1.2); await snap(tag + "_end")
		"cover": # 标题和地图，文档配图用
			await wait(2.5); await snap(a[0] + "_title"); m.at = S.at(); m.market(); await wait(1.5); await snap(a[0] + "_market")
		"chain": # 群殴时一串全炸，文档配图用
			upto.call(3, 0); m.at = Vector2i(3, range(4).filter(func(k): return Data.STREET[3].nodes[k].t == "wave")[0]); S.d.who = 3; m._go_solo(); await play.call(.6)
			await until(func(): return m.stage.sim.combo >= 4 or m.screen == "result", 60 * 60); await wait(.12); await snap(tag)
		"result":
			upto.call(3, 3); m.at = Vector2i(3, 2); m._go_solo(); await play.call(.5); m.stage.stats.combo = 8; m._round_over(0); await wait(1.8); await snap(tag); m._go_solo(); await play.call(.5); m._round_over(1); await wait(.8); await snap(tag + "_lose")
			m.at = Vector2i(3, 3); m._go_solo(); await play.call(.5); m._round_over(0); await wait(1.8); await snap(tag + "_boss")
			S.d.run = { seed = 5, who = 0, n = 4, picks = 5, adds = ["chili"], taken = {}, day = "", pick = false, lost = 1 }; m.pages.day = ""; m.pages.fight(); await play.call(.5); m._round_over(1); await wait(.8); await snap(tag + "_runlose")
	quit()
