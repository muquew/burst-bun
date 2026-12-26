extends Node
# 音效池和两首循环曲
const N := ["spit", "spit_big", "hit", "hit_big", "eat", "wall", "boing", "over", "saved", "burst", "cheer", "land", "stomp", "vent", "empty", "click", "tick", "go", "win", "lose"]
var lib := {}
var pool: Array[AudioStreamPlayer] = []
var at := 0
var last := {}
var mus := AudioStreamPlayer.new()
var cur := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in N: lib[n] = load("res://assets/%s.wav" % n)
	for n in ["menu", "fight"]: lib[n] = load("res://assets/%s.ogg" % n); lib[n].loop = true
	for i in 14: var a := AudioStreamPlayer.new(); add_child(a); pool.append(a)
	add_child(mus); mus.volume_db = -9

func play(n: String, pitch := 1.0, vol := 0.0) -> void:
	if not Save.d.sfx: return
	var t := Time.get_ticks_msec()
	if t - last.get(n, -999) < 35: return
	last[n] = t; var a := pool[at]; at = (at + 1) % pool.size(); a.stream = lib[n]; a.pitch_scale = clampf(pitch, .3, 3); a.volume_db = vol; a.play()

func music(n: String) -> void:
	if cur == n and mus.playing: return
	cur = n; mus.stream = lib[n]
	if Save.d.music: mus.play()
	else: mus.stop()

func refresh() -> void:
	if not Save.d.music: mus.stop()
	elif not mus.playing: mus.play()
