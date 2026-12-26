extends Node
## All sound is synthesised at startup into AudioStreamWAVs. Autoloaded as `Sfx`.

const RATE := 22050
var bank := {}
var pool: Array[AudioStreamPlayer] = []
var music_on := true
var storm := 0.0
var _next_note := 2.0
var _next_bird := 4.0
var _wind: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()
var _throat: AudioStreamPlayer
var _throat_task := -1
var throat_on := false
const SCALE := [220.0, 246.94, 293.66, 329.63, 392.0, 440.0, 493.88, 587.33, 659.26]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_buses()
	var t := Time.get_ticks_msec()
	_bake()
	print("synth baked in %d ms" % (Time.get_ticks_msec() - t))
	for i in 24:
		var p := AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); pool.append(p)
	_wind = AudioStreamPlayer.new(); _wind.stream = bank.wind; _wind.bus = "Amb"; _wind.volume_db = -14.0; add_child(_wind)
	_rain = AudioStreamPlayer.new(); _rain.stream = bank.rain; _rain.bus = "Amb"; _rain.volume_db = -80.0; add_child(_rain)

## Options toggle: a throat-singing drone joins the music. Baked on a worker thread the first time it is switched on.
func set_throat(on: bool) -> void:
	throat_on = on
	if on and not bank.has("throat") and _throat_task < 0:
		_throat_task = WorkerThreadPool.add_task(_bake_throat, false, "throat singing")
	if not on and _throat and _throat.playing: _throat.stop()

func _bake_throat() -> void:
	var w := _wav(_throat_song(), true)
	bank.throat = w

## Khoomei-like voice: a buzzing glottal drone on a low G, a broad vowel formant, and a very narrow resonance that
## picks out one overtone (harmonics 6-12) and glides between them as a melody. Breathed in phrases.
func _throat_song() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var f0 := 98.0
	var phrases := [[8, 9, 10, 9, 8, 6], [8, 10, 12, 10, 9, 8], [6, 8, 9, 8, 9, 10], [10, 9, 8, 9, 8, 6]]
	var phrase_len := 6.4; var gap := 0.7
	var total := int((phrase_len + gap) * phrases.size() * RATE)
	var out := PackedFloat32Array(); out.resize(total)
	var ph := 0.0
	var lp1 := 0.0; var bp1 := 0.0; var lp2 := 0.0; var bp2 := 0.0
	var harm := 8.0
	for i in total:
		var tt := float(i) / RATE
		var cyc := phrase_len + gap
		var pi := int(tt / cyc) % phrases.size()
		var local := fmod(tt, cyc)
		var env := clampf(local / 0.35, 0.0, 1.0) * clampf((phrase_len - local) / 0.5, 0.0, 1.0)
		var notes: Array = phrases[pi]
		var target: float = notes[mini(notes.size() - 1, int(local / (phrase_len / notes.size())))]
		harm += (target - harm) * 0.0009   # slow glide between overtones
		var vib := 1.0 + 0.004 * sin(TAU * 5.2 * tt)
		ph += f0 * vib / RATE
		ph -= floorf(ph)
		var src := (1.0 - ph * 2.0) * (0.6 + 0.4 * float(ph < 0.35)) + (rng.randf() - 0.5) * 0.05   # buzzy saw-pulse + breath
		# broad vowel formant around 520 Hz
		var k1 := 2.0 * sin(PI * 520.0 / RATE)
		lp1 += k1 * bp1; var hp1 := src - lp1 - bp1 * 1.4; bp1 += k1 * hp1
		# the whistle: a sharp resonance on the chosen harmonic
		var k2 := 2.0 * sin(PI * minf(f0 * harm, 4000.0) / RATE)
		lp2 += k2 * bp2; var hp2 := src - lp2 - bp2 * 0.035; bp2 += k2 * hp2
		out[i] = (lp1 * 0.35 + bp1 * 0.25 + bp2 * 0.05) * env * 0.55
	return out

func start_ambience() -> void:
	if not _wind.playing: _wind.play()
	if not _rain.playing: _rain.play()

func _buses() -> void:
	for n in ["SFX", "Music", "Amb"]:
		if AudioServer.get_bus_index(n) >= 0: continue
		AudioServer.add_bus(); var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, "Master")
		var r := AudioEffectReverb.new()
		match n:
			"Music": r.room_size = 0.75; r.wet = 0.38; r.dry = 0.8; r.damping = 0.4
			"SFX": r.room_size = 0.35; r.wet = 0.12; r.dry = 1.0
			"Amb": r.room_size = 0.5; r.wet = 0.1; r.dry = 1.0
		AudioServer.add_bus_effect(i, r)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -6.0)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)

func set_master(on: bool) -> void:
	AudioServer.set_bus_mute(0, not on)

# ───────────── playback ─────────────
func play(name: String, vol := 0.0, pitch := 1.0, vary := 0.06) -> void:
	if not bank.has(name): return
	var p: AudioStreamPlayer = null
	for q in pool:
		if not q.playing: p = q; break
	if p == null: p = pool[_rng.randi() % pool.size()]
	p.stream = bank[name]; p.volume_db = vol; p.pitch_scale = pitch * (1.0 + _rng.randf_range(-vary, vary)); p.bus = "SFX"
	p.play()

func orb() -> void:
	play("orb%d" % (_rng.randi() % 4), -9.0, 1.0, 0.0)

func _process(dt: float) -> void:
	if not _wind.playing: return
	_wind.volume_db = lerpf(_wind.volume_db, lerpf(-14.0, -4.0, storm), dt * 2.0)
	_rain.volume_db = lerpf(_rain.volume_db, lerpf(-60.0, -8.0, storm), dt * 1.5)
	if throat_on and bank.has("throat"):
		if _throat == null:
			_throat = AudioStreamPlayer.new(); _throat.bus = "Music"; add_child(_throat)
		if not _throat.playing: _throat.stream = bank.throat; _throat.volume_db = -9.0; _throat.play()
		_throat.volume_db = lerpf(_throat.volume_db, lerpf(-9.0, -20.0, storm), dt)
	if get_tree().paused: return
	_next_note -= dt; _next_bird -= dt
	if music_on and _next_note <= 0.0:
		var i := _rng.randi() % SCALE.size()
		_note(i, lerpf(-10.0, -22.0, storm))
		if _rng.randf() < 0.3: _note(mini(SCALE.size() - 1, i + 2), -16.0, 0.17)
		_next_note = [0.45, 0.9, 0.9, 1.35, 2.2, 3.0].pick_random()
	if _next_bird <= 0.0:
		if storm < 0.2: play("bird%d" % (_rng.randi() % 3), -20.0, 1.0, 0.12)
		_next_bird = _rng.randf_range(3.0, 9.0)

func _note(i: int, vol: float, delay := 0.0) -> void:
	if delay > 0.0: await get_tree().create_timer(delay).timeout
	var p: AudioStreamPlayer = null
	for q in pool:
		if not q.playing: p = q; break
	if p == null: return
	p.stream = bank["qin%d" % i]; p.volume_db = vol; p.pitch_scale = 1.0; p.bus = "Music"; p.play()

# ───────────── synthesis ─────────────
func _wav(data: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var end := data.size()
	if loop: data.append(data[0])   # the mixer reads the sample at loop_end itself: without one there Android (which guards the end of memory) crashes
	var b := PackedByteArray(); b.resize(data.size() * 2)
	for i in data.size(): b.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = RATE; w.stereo = false; w.data = b
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = end
	return w

## Noise through a state-variable bandpass whose centre sweeps f0 → f1, with exponential decay.
func _hiss(len: float, f0: float, f1: float, gain: float, q := 1.0, out: PackedFloat32Array = PackedFloat32Array()) -> PackedFloat32Array:
	var n := int(len * RATE)
	if out.size() < n: out.resize(n)
	var lp := 0.0; var bp := 0.0
	for i in n:
		var t := float(i) / n
		var f := f0 * pow(f1 / f0, t)
		var k := 2.0 * sin(PI * minf(f, RATE * 0.24) / RATE)
		var x := _rng.randf() * 2.0 - 1.0
		lp += k * bp; var hp := x - lp - bp / q; bp += k * hp
		var env := minf(1.0, i / (RATE * 0.004)) * exp(-5.0 * t)
		out[i] += bp * gain * env
	return out

func _tone(len: float, f0: float, f1: float, gain: float, wave := 0, out: PackedFloat32Array = PackedFloat32Array(), decay := 5.0, delay := 0.0) -> PackedFloat32Array:
	var n := int(len * RATE); var d := int(delay * RATE)
	if out.size() < n + d: out.resize(n + d)
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		ph += (f0 * pow(f1 / f0, t)) / RATE
		var s: float
		match wave:
			0: s = sin(TAU * ph)
			1: s = 1.0 - 4.0 * absf(fposmod(ph, 1.0) - 0.5)
			_: s = 2.0 * fposmod(ph, 1.0) - 1.0
		out[i + d] += s * gain * minf(1.0, i / (RATE * 0.006)) * exp(-decay * t)
	return out

func _bake() -> void:
	_rng.seed = 11
	bank.swing = _wav(_hiss(0.2, 700, 3200, 1.1, 1.2))
	var h := _tone(0.22, 210, 45, 0.9); _hiss(0.1, 1700, 400, 1.4, 0.8, h); bank.hit = _wav(h)
	h = _tone(0.36, 150, 38, 1.0); _hiss(0.14, 900, 300, 1.6, 0.7, h); _hiss(0.3, 3000, 900, 0.5, 2.0, h); bank.hit_heavy = _wav(h)
	h = PackedFloat32Array()
	for p in [[1480, 0.25], [2217, 0.18], [3110, 0.12], [4207, 0.08]]: _tone(0.9, p[0], p[0] * 0.995, p[1], 1, h, 6.0)
	_hiss(0.06, 6000, 4000, 1.0, 2.0, h); bank.parry = _wav(h)
	h = PackedFloat32Array()
	for p in [[620, 0.3], [1310, 0.2], [2050, 0.12]]: _tone(0.35, p[0], p[0] * 0.98, p[1], 1, h, 9.0)
	_hiss(0.08, 3000, 1500, 0.9, 1.5, h); bank.clank = _wav(h)
	bank.dash = _wav(_hiss(0.28, 400, 2400, 1.2, 0.9))
	h = _tone(0.45, 220, 660, 0.35, 1); _hiss(0.4, 700, 3000, 0.8, 1.0, h); bank.cast = _wav(h)
	h = _tone(0.6, 160, 1200, 0.25, 1, PackedFloat32Array(), 4.0); _hiss(0.6, 300, 5000, 0.6, 3.0, h); bank.swords = _wav(h)
	h = _tone(0.32, 130, 60, 0.5, 1); _hiss(0.15, 500, 300, 1.2, 0.8, h); bank.hurt = _wav(h)
	for i in 4:
		var f: float = [1174.66, 1318.5, 1567.98, 1760.0][i]
		var o := _tone(0.5, f, f, 0.3, 0, PackedFloat32Array(), 7.0); _tone(0.5, f * 2.01, f * 2.01, 0.08, 0, o, 9.0); bank["orb%d" % i] = _wav(o)
	h = PackedFloat32Array()
	for p in [[98, 0.42], [147, 0.24], [233, 0.17], [311, 0.11], [466, 0.07], [622, 0.04]]: _tone(4.0, p[0], p[0] * 0.985, p[1], 0, h, 2.2)
	_hiss(0.5, 1800, 600, 0.3, 1.0, h); bank.gong = _wav(h)
	h = _hiss(2.6, 1600, 60, 2.2, 0.5)
	var crack := _hiss(0.3, 1800, 300, 1.2, 0.6)   # deep crack, no shrill first tone
	for i in crack.size(): h[i] += crack[i]
	_tone(1.4, 70, 26, 0.6, 2, h, 3.0); bank.thunder = _wav(h)
	bank.boom = _wav(_tone(0.5, 90, 30, 0.9, 0, _hiss(0.5, 1200, 100, 1.5, 0.6), 4.0))
	bank.click = _wav(_tone(0.06, 1800, 1500, 0.2, 1))
	bank.page = _wav(_hiss(0.2, 700, 1400, 0.35, 0.6))   # soft paper rustle (was a shrill 2.5-5 kHz hiss)
	bank.coin = _wav(_tone(0.3, 2637, 2637, 0.2, 1, _tone(0.3, 1975, 1975, 0.2, 1, PackedFloat32Array(), 10.0), 7.0, 0.06))
	bank.step = _wav(_hiss(0.07, 900, 300, 0.4, 0.6))
	for i in 3:
		var bd := PackedFloat32Array()
		var base: float = [3200.0, 3800.0, 2700.0][i]
		for c in [0.0, 0.11, 0.2, 0.34].slice(0, 2 + i):
			_tone(0.09, base, base * 1.35, 0.25, 0, bd, 3.0, c); _tone(0.06, base * 1.3, base * 0.9, 0.15, 0, bd, 3.0, c + 0.07)
		bank["bird%d" % i] = _wav(bd)
	for i in SCALE.size(): bank["qin%d" % i] = _wav(_qin(SCALE[i]))
	bank.wind = _wav(_loop_noise(6.0, 180.0, 900.0, 0.9), true)
	bank.rain = _wav(_loop_noise(3.0, 2500.0, 6000.0, 0.6), true)

## Karplus-Strong plucked string with the slight downward glide of a guqin.
func _qin(f: float) -> PackedFloat32Array:
	var n := int(2.6 * RATE); var out := PackedFloat32Array(); out.resize(n)
	var period := RATE / f; var buf := PackedFloat32Array(); buf.resize(int(period) + 2)
	for i in buf.size(): buf[i] = _rng.randf() * 2.0 - 1.0
	var idx := 0; var prev := 0.0
	for i in n:
		var L := buf.size()
		var v := buf[idx]; var nxt := buf[(idx + 1) % L]
		var s := 0.4985 * (v + nxt)
		buf[idx] = s
		idx = (idx + 1) % L
		prev = prev * 0.3 + v * 0.7
		out[i] = prev * 0.55 * minf(1.0, i / 40.0)
	return out

func _loop_noise(len: float, f0: float, f1: float, gain: float) -> PackedFloat32Array:
	var n := int(len * RATE); var out := PackedFloat32Array(); out.resize(n)
	var lp := 0.0; var bp := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(f0, f1, 0.5 + 0.5 * sin(TAU * t * 2.0) * sin(TAU * t * 3.0))
		var k := 2.0 * sin(PI * f / RATE)
		var x := _rng.randf() * 2.0 - 1.0
		lp += k * bp; var hp := x - lp - bp * 1.2; bp += k * hp
		out[i] = (lp * 0.6 + bp * 0.4) * gain * (0.7 + 0.3 * sin(TAU * t * 2.0 + 1.0))
	var fade := int(0.4 * RATE)  # crossfade the tail into the head so the loop is seamless
	for i in fade:
		var a := float(i) / fade
		out[i] = out[i] * a + out[n - fade + i] * (1.0 - a)
	return out.slice(0, n - fade)
