extends SceneTree
# godot --headless --path . -s tools/balance.gd -- <模式> <局数>
var hab := ""
func play(a: int, c: Array, sk: Array, sd: int, port := false, adds := [{}, {}]) -> Dictionary:
	var s := Sim.new(); s.setup(a, c, port, sd, adds)
	var br := [Brain.new(0, sk[0], sd * 7 + 1), Brain.new(1, sk[1], sd * 13 + 5)]
	br[0].habit = hab
	var lead := 0; var flips := 0; var hits := 0; var saves := 0; var shots := 0; var nan := false; var catches := 0
	while not s.over and s.t < 240:
		s.step(1.0 / 60, [br[0].act(s, 1.0 / 60), br[1].act(s, 1.0 / 60)])
		for e in s.events:
			if e.k == "hit": hits += 1
			elif e.k == "saved": saves += 1
			elif e.k == "shoot": shots += 1
			elif e.k == "catch": catches += 1
		s.events.clear()
		var d := s.blobs[0].fat - s.blobs[1].fat
		if absf(d) > .25 and signi(int(signf(d))) != lead:
			if lead != 0: flips += 1
			lead = int(signf(d))
		if not s.blobs[0].pos.is_finite() or s.blobs[0].m < 0: nan = true
	return { w = s.winner, t = s.t, flips = flips, hits = hits, saves = saves, shots = shots, nan = nan, catches = catches, n = s.doughs.size() }

func _init() -> void:
	var a := OS.get_cmdline_user_args(); var mode: String = a[0] if a.size() else "len"; var N := int(a[1]) if a.size() > 1 else 60
	match mode:
		"len":
			for sk in ([float(a[2])] if a.size() > 2 else [.2, .5, .9]):
				var ts := []; var f := 0; var sv := 0; var h := 0; var sh := 0; var to := 0; var bad := 0; var w := 0; var ca := 0
				for i in N:
					var r := play(0, [0, 0], [sk, sk], i + 1); ts.append(r.t); f += r.flips; sv += r.saves; h += r.hits; sh += r.shots; to += int(r.w < 0); bad += int(r.nan); w += int(r.w == 0); ca += r.catches
				ts.sort(); print("skill %.1f  时长 p10/50/90 %.0f/%.0f/%.0f  翻盘/局 %.1f  憋回/局 %.1f  命中率 %.0f%%  接住/局 %.1f  超时 %d  先手胜 %.0f%%  异常 %d" % [sk, ts[N / 10], ts[N / 2], ts[N * 9 / 10], float(f) / N, float(sv) / N, 100.0 * h / sh, float(ca) / N, to, 100.0 * w / N, bad])
		"skill":
			for p in [[[.3, .1], [.5, .3], [.7, .5], [.9, .7]][int(a[2])]]:
				var w := 0
				for i in N: w += int(play(0, [0, 0], p, i + 1).w == 0)
				print("水平 %.1f 对 %.1f  胜率 %.0f%%" % [p[0], p[1], 100.0 * w / N])
		"chars":
			var tot := []; tot.resize(8); tot.fill(0.0)
			# 一次只测一名角色（第三个参数 0~7），好几个进程并行
			for i in [int(a[2])]:
				var w := 0; var n := 0; var row := ""
				for j in 8:
					if i == j: row += "   -"; continue
					var x := 0
					for k in N:
						var side := k % 2; var r := play(k % 8, [i, j] if side == 0 else [j, i], [.7, .7], k * 31 + j + 1)
						x += int(r.w == side)
					w += x; n += N; row += "%4.0f" % (100.0 * x / N)
				print("%s\t%s   总 %.0f%%" % [Data.CHARS[i].name, row, 100.0 * w / n])
		"cheese": # 死板打法对上正常电脑
			var w := 0; var ts := 0.0
			for i in N:
				hab = a[2]; var r := play(i % 8, [0, 0], [.6, .6], i + 1); w += int(r.w == 0); ts += r.t
			print("%s  胜率 %.0f%%  平均 %.0f 秒" % [a[2], 100.0 * w / N, ts / N])
		"adds": # 只有一边带这样配料时的胜率，第三个参数是第几样
			for q in a.slice(2):
				var id: String = Data.ADDS[int(q)].id; var w := 0
				for i in N:
					var side := i % 2; var ad := [{}, {}]; ad[side] = { id: 1 }; w += int(play(i % 8, [i % 5, i % 5], [.6, .6], i + 1, false, ad).w == side)
				print("%s 胜率 %.0f%%" % [Data.ADDS[int(q)].name, 100.0 * w / N])
		"arenas":
			for ar in range(int(a[2]) * 2, int(a[2]) * 2 + 2):
				var ts := []; var to := 0; var w := 0; var bad := 0
				for i in N:
					var r := play(ar, [0, 0], [.6, .6], i + 1, i % 2 == 1); ts.append(r.t); to += int(r.w < 0); w += int(r.w == 0); bad += int(r.nan)
				ts.sort(); print("%s\t中位 %.0f 秒  p90 %.0f  超时 %d  0号胜 %.0f%%  异常 %d" % [Data.ARENAS[ar].name, ts[N / 2], ts[N * 9 / 10], to, 100.0 * w / N, bad])
	quit()
