extends Node
# 音效池和音乐。对局的曲子分两层，打得越险，热闹的那层越响。
const N := [
	"spit",
	"spit_big",
	"hit",
	"hit_big",
	"eat",
	"wall",
	"boing",
	"over",
	"saved",
	"burst",
	"kill",
	"cheer",
	"land",
	"stomp",
	"vent",
	"empty",
	"click",
	"tick",
	"go",
	"win",
	"lose",
	"catch",
	"tuck",
	"back",
	"fire",
	"gift",
	"shell",
	"full",
	"ult",
	"ready",
	"pop",
	"bite",
	"fuse",
	"clang",
	"serve",
	"angry",
	"knock",
	"goal",
	"coin",
	"talk",
	"rocket",
	"bang",
	"drum",
	"splash",
	"meow",
	"soup",
	"seeds",
	"roll",
	"thud",
	"ding",
	"toss",
]

var lib := {}
var pool: Array[AudioStreamPlayer] = []
var js: JavaScriptObject  # 网页上音效直接交给浏览器，见 tools/shell.html
var at := 0
var last := {}
var mus := AudioStreamPlayer.new()
var hot := AudioStreamPlayer.new()  # 热闹的那层
var cur := ""
var heat := 0.0  # 要多热闹，0~1，由对局来定
var duck := 0.0  # 炸开那一下音乐先让一让

var hush := false  # 游戏平台的网页上点了静音，比游戏里的开关管用
var _heat := 0.0
var _mv := -1.0  # 上次真正设下去的音量
var _hv := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in N:
		lib[n] = load("res://assets/sounds/%s.wav" % n)
	if (
		OS.has_feature("web")
		and JavaScriptBridge.eval("!!(window.burstSnd&&window.burstCtx&&window.AudioBuffer)")
	):
		js = JavaScriptBridge.get_interface("burstSnd")
		for n in N:
			var w: AudioStreamWAV = lib[n]
			# 撑爆那一声全是噪音，压了会糊，单独不压
			var raw := w.format == AudioStreamWAV.FORMAT_16_BITS
			if not raw and w.format != AudioStreamWAV.FORMAT_QOA:
				push_error("音效导入时要选 Quite OK Audio 或不压缩：" + n)
				js = null
				break
			js.add(n, Marshalls.raw_to_base64(w.data), w.mix_rate if raw else 0)
	for i in 16:
		var a := AudioStreamPlayer.new()
		add_child(a)
		pool.append(a)
	add_child(mus)
	add_child(hot)


func _process(dt: float) -> void:
	_heat = move_toward(_heat, heat, dt * 1.4)
	duck = maxf(0, duck - dt * 0.8)
	var v: float = 0.0 if hush else Save.d.mvol * (1.0 - 0.75 * duck)
	var h := v * _heat
	# 变了才设，每设一次都要惊动浏览器
	if absf(v - _mv) > 0.004:
		_mv = v
		mus.volume_db = linear_to_db(maxf(0.0001, v * 0.38))
	if absf(h - _hv) > 0.01 or h <= 0 and _hv > 0:
		_hv = h
		hot.volume_db = linear_to_db(maxf(0.0001, h * 0.38))


func play(n: String, pitch := 1.0, vol := 0.0) -> void:
	if hush or not Save.d.sfx or Save.d.svol <= 0:
		return
	var t := Time.get_ticks_msec()
	if t - last.get(n, -999) < 35:
		return
	last[n] = t
	if js:
		js.play(n, clampf(pitch, 0.3, 3), db_to_linear(vol) * Save.d.svol * 1.25)
		return
	var a := pool[at]
	at = (at + 1) % pool.size()
	a.stream = lib[n]
	a.pitch_scale = clampf(pitch, 0.3, 3)
	a.volume_db = vol + linear_to_db(Save.d.svol * 1.25)
	a.play()


func music(n: String) -> void:
	heat = 0.0
	if cur == n and mus.playing:
		return
	cur = n
	var s := _song(n)
	if s == null:  # 还没下到，原来那首先放着
		return
	mus.stream = s
	hot.stream = _song(n + "_hot")
	refresh(true)


# 用到才读。没有热闹那层的，或者网页上还没下到的，是空的
func _song(n: String) -> AudioStream:
	if not lib.has(n):
		var p := "res://assets/music/%s.ogg" % n
		if not ResourceLoader.exists(p):
			return null
		lib[n] = load(p)
		lib[n].loop = true
	return lib[n]


# 网页的第二份到了：该放的那首要是刚才没有，现在换上
func more() -> void:
	if cur == "":
		return
	if mus.stream != _song(cur) or hot.stream != _song(cur + "_hot"):
		var n := cur
		cur = ""
		music(n)


func refresh(again := false) -> void:
	if not Save.d.music or Save.d.mvol <= 0:
		mus.stop()
		hot.stop()
	elif again or not mus.playing:  # 两层一起按下播放键，才对得上拍
		mus.play()
		if hot.stream:
			hot.play()
