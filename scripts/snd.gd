extends Node
# 音效池和音乐。对局的曲子分两层，打得越险，热闹的那层越响。
const N := ["spit", "spit_big", "hit", "hit_big", "eat", "wall", "boing", "over", "saved", "burst", "cheer", "land", "stomp", "vent", "empty", "click", "tick", "go", "win", "lose", "catch", "back", "fire", "gift", "shell", "full"]
const SONGS := ["menu", "fight", "fight2", "boss"]
var lib := {}
var pool: Array[AudioStreamPlayer] = []
var at := 0
var last := {}
var mus := AudioStreamPlayer.new()
var hot := AudioStreamPlayer.new() # 热闹的那层
var cur := ""
var heat := 0.0                    # 要多热闹，0~1，由对局来定
var _heat := 0.0
var duck := 0.0                    # 炸开那一下音乐先让一让

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in N: lib[n] = load("res://assets/%s.wav" % n)
	for n in SONGS:
		for s in ["", "_hot"]: if ResourceLoader.exists("res://assets/%s%s.ogg" % [n, s]): lib[n + s] = load("res://assets/%s%s.ogg" % [n, s]); lib[n + s].loop = true
	for i in 16: var a := AudioStreamPlayer.new(); add_child(a); pool.append(a)
	add_child(mus); add_child(hot)

func _process(dt: float) -> void:
	_heat = move_toward(_heat, heat, dt * 1.4); duck = maxf(0, duck - dt * .8); var v: float = Save.d.mvol * (1.0 - .75 * duck)
	mus.volume_db = linear_to_db(maxf(.0001, v * .38)); hot.volume_db = linear_to_db(maxf(.0001, v * .38 * _heat))

func play(n: String, pitch := 1.0, vol := 0.0) -> void:
	if not Save.d.sfx or Save.d.svol <= 0: return
	var t := Time.get_ticks_msec()
	if t - last.get(n, -999) < 35: return
	last[n] = t; var a := pool[at]; at = (at + 1) % pool.size(); a.stream = lib[n]; a.pitch_scale = clampf(pitch, .3, 3); a.volume_db = vol + linear_to_db(Save.d.svol * 1.25); a.play()

func music(n: String) -> void:
	heat = 0.0
	if cur == n and mus.playing: return
	cur = n; mus.stream = lib[n]; hot.stream = lib.get(n + "_hot"); refresh(true)

func refresh(again := false) -> void:
	if not Save.d.music or Save.d.mvol <= 0: mus.stop(); hot.stop()
	elif again or not mus.playing: # 两层一起按下播放键，才对得上拍
		mus.play(); if hot.stream: hot.play()
