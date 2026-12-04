extends Node
## Procedural audio — synthesizes all game sounds at startup so no audio files
## are needed. Bells auto-connect to GameClock.bell_rang.

const RATE := 22050

var _bell_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _shredder_player: AudioStreamPlayer

func _ready() -> void:
	_bell_player    = _player(_make_bell(),      -8.0)
	_ambient_player = _player(_make_ambient(),   -20.0)
	_shredder_player = _player(_make_shredder(), -15.0)

	GameClock.bell_rang.connect(_on_bell)
	_ambient_player.play()

# ---------------------------------------------------------------------------

func _on_bell(_event: String) -> void:
	_bell_player.stop()
	_bell_player.play()

func set_shredder(active: bool) -> void:
	if active and not _shredder_player.playing:
		_shredder_player.play()
	elif not active and _shredder_player.playing:
		_shredder_player.stop()

# ---------------------------------------------------------------------------

func _make_bell() -> AudioStreamWAV:
	# Factory bell: three decaying partials that imitate a cast-iron ring.
	var n := int(RATE * 2.5)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in n:
		var t := i / float(RATE)
		var s := sin(TAU * 880.0 * t) * exp(-3.5 * t)
		s += 0.55 * sin(TAU * 2420.0 * t) * exp(-8.0 * t)
		s += 0.35 * sin(TAU * 1320.0 * t) * exp(-5.0 * t)
		s += 0.15 * sin(TAU * 3960.0 * t) * exp(-12.0 * t)
		buf[i] = clampf(s * 0.75, -1.0, 1.0)
	return _wav(buf, false)

func _make_ambient() -> AudioStreamWAV:
	# Soft factory hum (55 Hz fundamental) + gentle rain noise, looped.
	var n := int(RATE * 4.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1312
	for i in n:
		var t := i / float(RATE)
		var s := 0.28 * sin(TAU * 55.0 * t)
		s += 0.12 * sin(TAU * 110.0 * t)
		s += 0.06 * sin(TAU * 165.0 * t)
		# Rain: low-pass-ish noise (average pairs to soften)
		var noise := rng.randf_range(-1.0, 1.0)
		s += 0.07 * noise
		buf[i] = clampf(s, -1.0, 1.0)
	return _wav(buf, true)

func _make_shredder() -> AudioStreamWAV:
	# Mechanical grinding: frequency-modulated tone + broadband noise.
	var n := int(RATE * 2.0)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7777
	for i in n:
		var t := i / float(RATE)
		var fm := sin(TAU * 9.0 * t) * 0.65
		var s := 0.38 * sin(TAU * 130.0 * t + fm)
		s += 0.22 * sin(TAU * 260.0 * t + fm * 0.5)
		s += 0.14 * sin(TAU * 390.0 * t)
		s += 0.10 * rng.randf_range(-1.0, 1.0)
		buf[i] = clampf(s, -1.0, 1.0)
	return _wav(buf, true)

# ---------------------------------------------------------------------------

func _wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	wav.mix_rate = RATE
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, clampi(int(buf[i] * 32767.0), -32768, 32767))
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = buf.size()
	return wav

func _player(stream: AudioStreamWAV, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p
