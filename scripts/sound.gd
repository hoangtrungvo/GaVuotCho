extends Node
# Mọi âm thanh đều tự tổng hợp bằng code, không dùng file ngoài.

const RATE := 22050

var sounds := {}
var voices: Array = []
var music: AudioStreamPlayer
var next_voice := 0
var last := ""      # tiếng vừa phát, cho bài test
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 7
	sounds = {
		"nhay": _wav(_cluck(520.0, 0.14)),
		"canh": _wav(_noise(0.22, 0.35, 0.25, 18.0)),
		"cui": _wav(_noise(0.2, 0.3, 0.08, 0.0)),
		"lan": _wav(_noise(0.09, 0.22, 0.15, 0.0)),
		"vap": _wav(_cluck(430.0, 0.1) + _cluck(470.0, 0.1) + _cluck(640.0, 0.22)),
		"do": _wav(_mix(_noise(0.5, 0.8, 0.5, 30.0), _tone(90.0, 45.0, 0.3, 0.6))),
		"thung": _wav(_tone(660.0, 660.0, 0.09, 0.4) + _tone(990.0, 990.0, 0.18, 0.4)),
		"cho": _wav(_bark() + _silence(0.07) + _bark()),
		"cung": _wav(_bell(523.0, 0.9)),
		"tom": _wav(_cluck(700.0, 0.16) + _cluck(560.0, 0.16) + _tone(420.0, 150.0, 0.6, 0.45)),
		# ò... ó... o
		"thoat": _wav(_crow(520.0, 560.0, 0.22) + _silence(0.06) + _crow(760.0, 800.0, 0.25) + _silence(0.04) + _crow(900.0, 560.0, 0.9)),
	}
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	music = AudioStreamPlayer.new()
	var loop := _wav(_tune())
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = loop.data.size() / 2
	music.stream = loop
	music.volume_db = -12.0
	add_child(music)
	music.play()

func play(sound: String) -> void:
	last = sound
	var p: AudioStreamPlayer = voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	p.stream = sounds[sound]
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play()

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w

func _silence(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out

# nốt trượt từ 'a' sang 'b'
func _tone(a: float, b: float, seconds: float, volume: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		phase += lerpf(a, b, t) / RATE
		out[i] = sin(TAU * phase) * volume * (1.0 - t) * minf(1.0, i / 80.0)
	return out

# 'soft' càng nhỏ càng trầm; 'rattle' > 0 thì lộp bộp
func _noise(seconds: float, volume: float, soft: float, rattle: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	var low := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		low = lerpf(low, rng.randf_range(-1.0, 1.0), soft)
		var shake := 1.0 if rattle == 0.0 else absf(sin(PI * rattle * i / RATE))
		out[i] = low * volume * shake * sin(PI * minf(1.0, t * 6.0) * 0.5) * (1.0 - t)
	return out

# tiếng cục tác: sóng răng cưa vọt cao rồi tụt
func _cluck(pitch: float, seconds: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		phase += pitch * (0.8 + sin(PI * t) * 0.6) / RATE
		out[i] = (fmod(phase, 1.0) * 2.0 - 1.0) * 0.32 * sin(PI * t)
	return out

func _crow(a: float, b: float, seconds: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		phase += lerpf(a, b, t * t) * (1.0 + 0.03 * sin(TAU * 11.0 * i / RATE)) / RATE
		var wave := (fmod(phase, 1.0) * 2.0 - 1.0) * 0.5 + sin(TAU * phase * 2.0) * 0.5
		out[i] = wave * 0.4 * minf(1.0, minf(t, 1.0 - t) * 10.0)
	return out

func _bark() -> PackedFloat32Array:
	return _mix(_tone(380.0, 170.0, 0.14, 0.7), _noise(0.14, 0.6, 0.3, 0.0))

func _bell(pitch: float, seconds: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	for i in out.size():
		var s := float(i) / RATE
		out[i] = (sin(TAU * pitch * s) + 0.5 * sin(TAU * pitch * 2.76 * s)) * 0.3 * exp(-4.0 * s)
	return out

func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := _silence(float(maxi(a.size(), b.size())) / RATE)
	for i in out.size():
		out[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return out

# Nhạc chợ Tết tự viết, âm giai ngũ cung, lặp lại.
func _tune() -> PackedFloat32Array:
	const NOTES := [0, 2, 4, 7, 9, 7, 4, 2, 4, 4, 7, 9, 12, 9, 7, -1, 9, 12, 14, 12, 9, 7, 9, -1, 7, 4, 2, 4, 7, 2, 0, -1]
	const BASS := [0, 0, 7, 7, 9, 9, 7, 7]
	var beat := int(0.2 * RATE)
	var out := _silence(float(beat * NOTES.size()) / RATE)
	for n in NOTES.size():
		var lead := 392.0 * pow(2.0, NOTES[n] / 12.0)
		var bass := 98.0 * pow(2.0, BASS[n / 4] / 12.0)
		for i in beat:
			var s := float(i) / RATE
			var v := 0.0
			if NOTES[n] >= 0:
				v += (sin(TAU * lead * s) + 0.35 * sin(TAU * lead * 3.0 * s)) * 0.3 * exp(-9.0 * s)
			if n % 2 == 0:
				v += sin(TAU * bass * s) * 0.4 * exp(-7.0 * s)
			if n % 4 == 2:
				v += rng.randf_range(-0.25, 0.25) * exp(-45.0 * s)  # phách gõ
			out[n * beat + i] = v * minf(1.0, i / 60.0)
	return out
