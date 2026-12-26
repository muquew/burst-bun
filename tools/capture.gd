extends SceneTree
# 截图用：xvfb-run godot --fixed-fps 60 --path . -s tools/capture.gd -- <场景> <输出目录> <宽x高> [参数]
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
	S = root.get_node("/root/Save"); S.disk = false; S.d = S.fresh(); S.d.merge({ stars = [3, 2, 1, 0, 0, 0, 0, 0], seen = { learn = true }, p1 = 6, p2 = 7, arena = 5, hats = ["chef", "flower", "shades", "duck"], hat = "duck", h1 = "chef", h2 = "crown", n = { learn = 1, ladder = 3, catch = 9, hits = 88, wins = 14, rounds = 23, eat = 71 }, best = 6 }, true)
	m = load("res://main.tscn").instantiate(); root.add_child(m); await wait(.4)
	var tag := a[0] + "_" + a[2]
	match a[0]:
		"lite":
			S.d.lite = true; m.apply_lite(); m.pick = 0; m._go_solo(); m.skip = true; await until(func(): return m.stage.state == "fight"); await wait(1); await snap(tag)
		"menus": # 所有菜单页各拍一张
			await wait(3); await snap("title_" + a[2])
			m.ladder(); await wait(.8); await snap("ladder_" + a[2])
			S.d.stars = [3, 3, 3, 2, 3, 3, 3, 3]; S.d.hot = [2, 1, 0, 0, 0, 0, 0, 0]; S.d.spicy = true; m.ladder(); await wait(.8); await snap("ladderhot_" + a[2]); S.d.spicy = false
			m.versus(); await wait(.8); await snap("versus_" + a[2])
			m.pages.closet(); await wait(.8); await snap("closet_" + a[2]); m.pages.look = "tiger"; m.pages.closet(); await wait(.5); await snap("closet2_" + a[2])
			m.pages.options(); await wait(.8); await snap("options_" + a[2])
			S.d.run = { seed = 5, who = 0, n = 4, picks = 5, adds = ["chili", "fire", "yeast", "yeast", "scallion"], taken = {}, day = "", pick = true, lost = 1 }
			m.pages.feast(); await wait(.8); await snap("feast_" + a[2]); m.pages.pick(); await wait(1); await snap("pick_" + a[2])
		"hats": # 八个角色戴十四样行头
			var c := CanvasLayer.new(); c.layer = 50; root.add_child(c); var bg := ColorRect.new(); bg.color = Color("c9402a"); bg.size = Vector2(3000, 3000); c.add_child(bg); var i := 0
			for f in Data.FEATS: var v := BlobView.new().init(Data.CHARS[i % 8]); v.rd = 80; v.hat = f.hat; v.aim = Vector2(.2, .2); c.add_child(v); v.position = Vector2(130 + (i % 7) * 222, 260 + (i / 7) * 400); v.animate(.01, 80); i += 1
			i = 0
			for k in Data.ADDS: var n := Node2D.new(); c.add_child(n); n.position = Vector2(70 + i * 98, 840); n.draw.connect(func(): Art.add(n, k.id, Vector2.ZERO, 42)); i += 1
			await wait(.1); await snap(tag)
		"learn":
			m.lesson(); await wait(1.0); await snap(tag + "_0"); var L = m.study
			for k in range(1, 6): L._go(k); await wait(1.9 if k == 3 else .8); await snap(tag + "_%d" % k)
		"vs":
			m.mode = "run"; S.d.run = { seed = 5, who = 0, n = 4, picks = 5, adds = ["chili", "fire", "yeast", "yeast", "scallion"], taken = {}, day = "", pick = false, lost = 1 }
			m.pages.fight(); await wait(1.0); await snap(tag); await wait(3.4); m.stage.brains[0] = Brain.new(0, .8); await wait(4); await snap(tag + "_run"); m._pause(); await wait(.4); await snap(tag + "_pause"); m._resume()
		"catch": # 等电脑接住一次
			m.pick = 1; m._go_solo(); await until(func(): return m.stage.state == "fight"); 
			var hit := [false]; m.stage.event.connect(func(e): if e.k == "catch": hit[0] = true); await until(func():
				if m.stage.state == "fight": m.stage.sim.blobs[0].m = 100; m.stage.sim.blobs[1].m = 100; if not m.stage.brains[0]: m.stage.brains = [Brain.new(0, .8), Brain.new(1, .3)]
				return hit[0], 20000); await wait(.12); await snap(tag); await wait(.5); await snap(tag + "_2")
		"boss":
			m.pick = 7; m._go_solo(); await until(func(): return m.stage.state == "fight"); m.stage.sim.blobs[1].m = 160.0; await wait(.35); await snap(tag); await wait(1.2); m.toast("tiger", "得到虎头帽！"); await wait(.6); await snap(tag + "_2")
		"fight": # 电脑替两边打，几个时刻各拍一张
			var i := int(a[3]); m.mode = "solo"; m.pick = i; m._match([int(a[4]) if a.size() > 4 else 0, Data.LADDER[i].who], Data.LADDER[i].arena); m.skip = true; await wait(1.2); await snap(tag + "_a%d_intro" % i)
			await until(func(): return m.stage.state == "fight"); m.stage.brains[0] = Brain.new(0, .7); await wait(4); await snap(tag + "_a%d_1" % i)
			while m.stage.sim.blobs[0].over <= 0 and m.stage.sim.blobs[1].over <= 0 and m.stage.state == "fight": await process_frame
			await wait(.25); await snap(tag + "_a%d_2over" % i)
			while m.stage.state == "fight": await process_frame
			await wait(.35); await snap(tag + "_a%d_3ko" % i); await wait(1.3); await snap(tag + "_a%d_4win" % i)
		"duo": # 双人：选人页和开打
			m.versus(); await wait(1); await snap(tag + "_pick"); m._go_duo(); m.skip = true; await until(func(): return m.stage.state == "fight"); m.stage.brains = [Brain.new(0, .7), Brain.new(1, .7)]; await wait(5); await snap(tag)
		"result":
			m.mode = "solo"; m.pick = 3; m.chars = [0, 4]; m.wins = [2, 0]; m.log = { lost = 0, hits = 9, shots = 40, saves = 1, catch = 0, max = 150.0, t = 60.0 }; m._result(0); await wait(1.8); await snap(tag)
			m._result(1); await wait(.8); await snap(tag + "_lose")
			S.d.run = { seed = 5, who = 0, n = 4, picks = 5, adds = ["chili"], taken = {}, day = "", pick = false, lost = 1 }; m.mode = "run"; m._result(1); await wait(.8); await snap(tag + "_runlose"); m._result(1); await wait(.8); await snap(tag + "_runover")
	quit()
