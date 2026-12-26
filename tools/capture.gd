extends SceneTree
# 截图用：xvfb-run godot --path . -s tools/capture.gd -- <场景> <输出目录> <宽x高>
var m: Node
func _initialize() -> void: go.call_deferred()
# 等待时不画，只在拍照前画 5 帧；要配 --fixed-fps 60。以后若加 GPU 粒子，得去掉这个开关
func snap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_cmdline_user_args()[1], n]); RenderingServer.render_loop_enabled = false
func wait(s: float) -> void: await create_timer(s, true, false, true).timeout
func go() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args(); var wh := a[2].split("x"); root.size = Vector2i(int(wh[0]), int(wh[1])); await process_frame
	root.get_node("/root/Save").set("d", { stars = [3, 2, 1, 0, 0, 0, 0, 0], music = true, sfx = true, who = 0, seen = {}, p1 = 6, p2 = 7, arena = 5 })
	m = load("res://main.tscn").instantiate(); root.add_child(m); await wait(.4)
	var tag := a[0] + "_" + a[2]
	match a[0]:
		"title": await wait(4); await snap(tag)
		"ladder": m.ladder(); await wait(.8); await snap(tag)
		"versus": m.versus(); await wait(.8); await snap(tag)
		"fight": # 电脑替两边打，几个时刻各拍一张
			var i := int(a[3]); m.mode = "solo"; m.pick = i; m._match([int(a[4]) if a.size() > 4 else 0, Data.LADDER[i].who], Data.LADDER[i].arena); await wait(1.2); await snap(tag + "_a%d_intro" % i)
			m.stage.brains[0] = Brain.new(0, .7); await wait(4); await snap(tag + "_a%d_1" % i)
			while m.stage.sim.blobs[0].over <= 0 and m.stage.sim.blobs[1].over <= 0 and m.stage.state == "fight": await process_frame
			await wait(.25); await snap(tag + "_a%d_2over" % i)
			while m.stage.state == "fight": await process_frame
			await wait(.35); await snap(tag + "_a%d_3ko" % i); await wait(1.3); await snap(tag + "_a%d_4win" % i)
		"result":
			m.mode = "solo"; m.pick = 3; m.chars = [0, 4]; m.wins = [2, 0]; m.log.saves = 1; m._result(0); await wait(1.8); await snap(tag)
			m._result(1); await wait(.8); await snap(tag + "_lose")
	quit()
