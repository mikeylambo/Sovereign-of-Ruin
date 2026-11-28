extends Node
## Synthesized placeholder SFX (GDD §24-27): thunk, crunch, boom, siren and friends.
## Generated once at boot, no audio files needed.

const RATE := 22050
var streams := {}
var players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1337
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	_build()


func play(sound: String, vol_db := 0.0, pitch := 1.0, pitch_var := 0.06) -> void:
	if not streams.has(sound):
		return
	var p := players[_next]
	_next = (_next + 1) % players.size()
	p.stream = streams[sound]
	p.volume_db = vol_db
	p.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-pitch_var, pitch_var)))
	p.play()


# --- synthesis ---------------------------------------------------------

func _buf(dur: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(dur * RATE))
	return a


func _tone(dur: float, f0: float, f1: float, decay: float, wave := 0) -> PackedFloat32Array:
	var a := _buf(dur)
	var n := a.size()
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := float(i) / n
		var f := f0 * pow(f1 / f0, k)
		ph += TAU * f / RATE
		var s := sin(ph)
		if wave == 1:  # soft square
			s = clampf(s * 3.0, -1.0, 1.0)
		elif wave == 2:  # saw
			s = fmod(ph / TAU, 1.0) * 2.0 - 1.0
		a[i] = s * exp(-t * decay) * minf(1.0, t * 400.0)
	return a


func _noise(dur: float, decay: float, lp: float, attack := 0.002) -> PackedFloat32Array:
	var a := _buf(dur)
	var y := 0.0
	for i in a.size():
		var t := float(i) / RATE
		y += (_rng.randf_range(-1.0, 1.0) - y) * lp
		a[i] = y * exp(-t * decay) * minf(1.0, t / attack)
	return a


func _sweep_noise(dur: float, lp0: float, lp1: float, rise: float) -> PackedFloat32Array:
	var a := _buf(dur)
	var n := a.size()
	var y := 0.0
	for i in n:
		var k := float(i) / n
		y += (_rng.randf_range(-1.0, 1.0) - y) * lerpf(lp0, lp1, k)
		var env := pow(k, rise) * (1.0 - pow(k, 6.0))
		a[i] = y * env
	return a


func _crackle(dur: float, density: float, decay: float) -> PackedFloat32Array:
	var a := _buf(dur)
	var env := 0.0
	for i in a.size():
		var t := float(i) / RATE
		if _rng.randf() < density / RATE:
			env = _rng.randf_range(0.5, 1.0)
		env *= 0.993
		a[i] = _rng.randf_range(-1.0, 1.0) * env * exp(-t * decay)
	return a


func _siren(dur: float, f_a: float, f_b: float, period: float) -> PackedFloat32Array:
	var a := _buf(dur)
	var n := a.size()
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := f_a if fmod(t, period * 2.0) < period else f_b
		ph += TAU * f / RATE
		var env := minf(1.0, t * 30.0) * minf(1.0, (dur - t) * 10.0)
		a[i] = clampf(sin(ph) * 2.2, -1.0, 1.0) * env
	return a


func _mix(layers: Array, gains: Array, peak := 0.9) -> PackedFloat32Array:
	var n := 0
	for l in layers:
		n = maxi(n, l.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for li in layers.size():
		var l: PackedFloat32Array = layers[li]
		var g: float = gains[li]
		for i in l.size():
			out[i] += l[i] * g
	var m := 0.0001
	for i in n:
		m = maxf(m, absf(out[i]))
	var s := peak / m
	for i in n:
		out[i] = out[i] * s
	return out


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _build() -> void:
	var s := {}
	s["thunk"] = _mix([_tone(0.28, 150, 42, 13), _noise(0.07, 50, 0.3), _tone(0.2, 620, 380, 30)], [1.0, 0.45, 0.12])
	s["snap"] = _mix([_tone(0.4, 120, 36, 9), _noise(0.09, 45, 0.45), _tone(0.5, 880, 870, 9), _tone(0.5, 1320, 1310, 12)], [1.0, 0.5, 0.08, 0.05])
	s["crunch"] = _mix([_noise(0.42, 9, 0.22), _tone(0.3, 110, 38, 10), _crackle(0.4, 220, 8)], [0.8, 0.9, 0.35])
	s["boom"] = _mix([_tone(1.1, 85, 26, 3.6), _noise(1.0, 4.5, 0.06), _noise(0.18, 24, 0.7)], [1.0, 0.8, 0.4])
	s["explode"] = _mix([_tone(0.8, 110, 30, 5), _noise(0.8, 5.5, 0.12), _crackle(0.8, 400, 4)], [0.9, 0.9, 0.4])
	s["tear"] = _mix([_sweep_noise(0.32, 0.05, 0.6, 1.2), _crackle(0.32, 500, 3), _tone(0.32, 70, 140, 2)], [0.9, 0.5, 0.4])
	s["hum"] = _mix([_tone(0.5, 90, 260, 0.8, 2), _tone(0.5, 180, 520, 0.8)], [0.4, 0.4], 0.6)
	s["whoosh"] = _mix([_sweep_noise(0.3, 0.04, 0.35, 0.8)], [1.0])
	s["swing"] = _mix([_sweep_noise(0.2, 0.06, 0.5, 0.6)], [1.0], 0.8)
	s["hit"] = _mix([_tone(0.14, 260, 70, 22), _noise(0.06, 60, 0.6)], [1.0, 0.6])
	s["click"] = _mix([_tone(0.05, 2200, 1800, 70, 1)], [1.0], 0.5)
	s["shot"] = _mix([_noise(0.16, 28, 0.8), _tone(0.1, 340, 110, 30)], [0.9, 0.6], 0.75)
	s["ping"] = _mix([_tone(0.4, 2600, 2560, 9), _tone(0.4, 3900, 3880, 13)], [1.0, 0.4], 0.55)
	s["siren"] = _mix([_siren(0.7, 720, 960, 0.12)], [1.0], 0.35)
	s["rev"] = _mix([_tone(0.6, 55, 150, 1.0, 2), _siren(0.6, 760, 1100, 0.08)], [0.7, 0.4], 0.7)
	s["core_hit"] = _mix([_tone(0.6, 520, 110, 6, 1), _tone(0.9, 70, 28, 4), _noise(0.2, 20, 0.5)], [0.5, 1.0, 0.5])
	s["spark"] = _mix([_crackle(0.18, 900, 14), _tone(0.08, 1800, 900, 40)], [0.8, 0.3], 0.55)
	s["shatter"] = _mix([_crackle(1.4, 900, 2.5), _tone(1.6, 300, 30, 2.2), _noise(1.4, 3, 0.1)], [0.7, 0.8, 0.8])
	s["step"] = _mix([_tone(0.16, 90, 40, 18), _noise(0.05, 60, 0.2)], [1.0, 0.4], 0.6)
	s["ui"] = _mix([_tone(0.12, 660, 990, 20), _tone(0.2, 1320, 1320, 16)], [0.6, 0.3], 0.5)
	s["win"] = _mix([_tone(2.0, 220, 220, 1.2), _tone(2.0, 330, 330, 1.4), _tone(2.0, 440, 440, 1.6), _tone(2.0, 110, 110, 1.0)], [0.5, 0.4, 0.3, 0.6])
	for k in s:
		streams[k] = _wav(s[k])
