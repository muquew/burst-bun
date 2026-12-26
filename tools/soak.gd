extends SceneTree
# 走完整套真实流程：godot --headless --fixed-fps 60 --path . -s tools/soak.gd -- <ladder|combo|abuse> [参数]
var m: Node
func _initialize() -> void: go.call_deferred()
func until(f: Callable, cap := 60 * 400) -> bool:
	for i in cap:
		if f.call(): return true
		await process_frame
	return false
func go() -> void:
	var a := OS.get_cmdline_user_args(); var S := root.get_node("/root/Save"); S.d = { stars = [0, 0, 0, 0, 0, 0, 0, 0], music = true, sfx = true, who = 0, seen = {}, p1 = 0, p2 = 1, arena = 0 }
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame
	match a[0]:
		"ladder": # 用不同水平的“玩家”从第一关打到底，看要重打几次
			var sk := float(a[1]); m.ladder(); m.pick = int(a[2]); m._go_solo(); var tries := 0; var line := ""; var t0 := 0.0
			while true:
				if not await until(func(): return m.stage.state == "fight" or m.screen == "result"): print("卡住：开局"); break
				if m.screen == "result":
					tries += 1; t0 += m.log.t
					if m.last_result.w == 0:
						line += "第%d关 %d次 %d星  " % [m.pick + 1, tries, m.last_result.stars]; tries = 0
						if m.pick == int(a[3]): break
						m.pick += 1
					elif tries >= 12: line += "第%d关 12 次没过" % (m.pick + 1); break
					m._go_solo(); await process_frame; continue
				if m.stage.brains[0] == null: m.stage.brains[0] = Brain.new(0, sk)
				await process_frame
			print("玩家水平 %.2f：%s 解锁 %d 个，净打 %.0f 秒" % [sk, line, range(8).filter(func(i): return S.has_char(i)).size(), t0])
		"combo": # 每个角色对每个角色，场地轮着来，双人模式
			var n := 0
			for i in [int(a[1])]:
				for j in 8:
					m.mode = "duo"; m._match([i, j], (i * 3 + j) % 8)
					while m.screen != "result":
						if m.stage.state == "fight" and m.stage.brains[0] == null: m.stage.brains = [Brain.new(0, .6), Brain.new(1, .6)]
						n += 1; await process_frame
						if n > 60 * 60 * 90: print("超时"); quit(1); return
			print("组合 %s 跑完，%.0f 分钟游戏时间" % [a[1], n / 3600.0])
		"abuse": # 各种不按套路：倒计时里转屏、退出、暂停、连点
			var ok := []
			m._go_solo(); await create_timer(.3).timeout; m._resize(); ok.append(["倒计时里转屏仍会开打", await until(func(): return m.stage.state == "fight", 300)])
			m._pause(); await create_timer(.5).timeout; m._resize(); m._resume(); ok.append(["暂停中转屏再继续", not paused and m.stage.state == "fight"])
			m._pause(); m._resume(); m.stage.state = "off"; m.ladder(); await create_timer(1.5).timeout; ok.append(["退出后回到菜单，不会偷偷开打", m.screen == "ladder" and not m.ctl.enabled])
			m._go_solo(); await create_timer(.2).timeout; m.ladder(); await create_timer(1.5).timeout; ok.append(["倒计时里退出", m.screen == "ladder" and not m.ctl.enabled])
			for i in 12: m._go_solo()
			await create_timer(1.6).timeout; ok.append(["连点开打只开一局", m.stage.state == "fight" and m.round_no == 1])
			m.stage.sim.blobs[0].m = 400.0; await until(func(): return m.stage.state == "ko", 300); m._resize(); ok.append(["爆的瞬间转屏", await until(func(): return m.round_no == 2 and m.stage.state == "fight", 900)])
			m.stage.sim.blobs[0].m = 22.0; m.stage.sim.doughs.clear(); m.stage.sim.blobs[1].m = 22.0; ok.append(["两边都没肉也能打完", await until(func(): return m.screen == "result" or m.round_no == 3, 60 * 260)])
			for x in ok: print("过  " if x[1] else "没过 ", x[0])
	quit()
