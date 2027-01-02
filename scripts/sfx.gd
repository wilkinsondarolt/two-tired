class_name Sfx
extends Node
## Every sound is synthesised at startup, so the project ships no audio files.

signal played(clip: String)

const RATE := 22050
const LULLABY: Array = [
	[64, 1], [64, 1], [67, 2], [64, 1], [64, 1], [67, 2],
	[64, 1], [67, 1], [72, 2], [71, 1], [69, 1], [69, 1], [67, 1],
	[62, 1], [64, 1], [65, 2], [62, 1], [62, 1], [64, 1], [65, 2],
	[62, 1], [65, 1], [71, 1], [69, 1], [67, 2], [71, 2], [72, 4],
]

var _clips := {}
var _voices: Array[AudioStreamPlayer] = []
var _cry: AudioStreamPlayer
var _growl: AudioStreamPlayer
var _music: AudioStreamPlayer


func _ready() -> void:
	_clips = {
		"pick": _notes([[660, 0.05], [880, 0.07]], 0.35),
		"place": _notes([[520, 0.05], [390, 0.07]], 0.35),
		"no": _notes([[190, 0.07], [150, 0.1]], 0.35),
		"new": _notes([[784, 0.09], [988, 0.14]], 0.3),
		"ding": _notes([[1319, 0.1], [1760, 0.3]], 0.35),
		"done": _notes([[523, 0.07], [659, 0.07], [784, 0.07], [1047, 0.2]], 0.35),
		"late": _notes([[330, 0.14], [262, 0.14], [196, 0.3]], 0.4),
		"hug": _notes([[523, 0.12], [784, 0.12], [1047, 0.35]], 0.3),
		"swap": _notes([[587, 0.05], [784, 0.08]], 0.25),
		"burnout": _notes([[392, 0.18], [370, 0.18], [349, 0.18], [262, 0.5]], 0.45),
		"bell": _notes([[1175, 0.28], [932, 0.5]], 0.4),
		"star": _notes([[1047, 0.08], [1319, 0.25]], 0.4),
		"dash": _noise(0.14, 0.14, 0.3),
		"meow": _clip(_meow_samples()),
		"burp": _clip(_burp_samples()),
		"hiss": _noise(0.7, 0.35, 0.9),
		"crash": _noise(0.5, 0.5, 0.45),
	}
	for i in 8:
		_voices.append(_player(null, 0.0))
	_cry = _player(_loop(_cry_samples()), -13.0)
	_growl = _player(_loop(_growl_samples()), -15.0)
	_music = _player(_loop(_lullaby_samples()), -19.0)
	_music.play()


func play(clip: String) -> void:
	played.emit(clip)
	for voice in _voices:
		if not voice.playing:
			voice.stream = _clips[clip]
			voice.play()
			return


## The lullaby is a little livelier by day.
func by_day(on: bool) -> void:
	_music.pitch_scale = 1.26 if on else 1.0


func crying(on: bool) -> void:
	if _cry.playing != on:
		_cry.playing = on


func fighting(on: bool) -> void:
	if _growl.playing != on:
		_growl.playing = on


func toggle_mute() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))


func _player(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	return player


func _clip(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav


func _loop(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := _clip(samples)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = samples.size()
	return wav


func _notes(notes: Array, volume: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	for note: Array in notes:
		var count := int(note[1] * RATE)
		for i in count:
			var t := float(i) / RATE
			var fade := minf(1.0, i / 60.0) * (1.0 - float(i) / count)
			out.append((sin(TAU * note[0] * t) + 0.3 * sin(TAU * 2.0 * note[0] * t)) * fade * volume)
	return _clip(out)


func _noise(length: float, volume: float, brightness: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	var count := int(length * RATE)
	var low := 0.0
	for i in count:
		low = lerpf(low, randf_range(-1.0, 1.0), brightness)
		out.append(low * volume * minf(1.0, i / 80.0) * pow(1.0 - float(i) / count, 1.5))
	return _clip(out)


func _cry_samples() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var phase := 0.0
	for wail: float in [0.85, 0.7, 1.0]:
		var count := int(wail * RATE)
		for i in count:
			var t := float(i) / count
			var pitch := 430.0 + 170.0 * sin(PI * minf(1.0, t * 1.4)) + 14.0 * sin(t * wail * TAU * 7.0)
			phase += TAU * pitch / RATE
			var tone := sin(phase) + 0.55 * sin(2.0 * phase) + 0.35 * sin(3.0 * phase) + 0.15 * sin(5.0 * phase)
			out.append(tone * 0.4 * pow(sin(PI * t), 0.6))
		for i in int(0.22 * RATE):
			out.append(0.0)
	return out


func _meow_samples() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var phase := 0.0
	var count := int(0.45 * RATE)
	for i in count:
		var t := float(i) / count
		phase += TAU * (520.0 + 330.0 * sin(PI * pow(t, 0.7))) / RATE
		out.append((sin(phase) + 0.5 * sin(2.0 * phase) + 0.25 * sin(3.0 * phase)) * 0.22 * pow(sin(PI * t), 0.7))
	return out


func _burp_samples() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var phase := 0.0
	var count := int(0.38 * RATE)
	for i in count:
		var t := float(i) / count
		phase += TAU * (150.0 - 55.0 * t + 22.0 * sin(TAU * t * 11.0)) / RATE
		var tone := sin(phase) + 0.7 * sin(2.0 * phase) + 0.5 * sin(3.0 * phase) + 0.35 * sin(5.0 * phase)
		out.append(tone * 0.24 * minf(1.0, t * 12.0) * pow(1.0 - t, 0.6))
	return out


func _growl_samples() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var phase := 0.0
	var count := int(1.6 * RATE)
	for i in count:
		var t := float(i) / count
		phase += TAU * (300.0 + 190.0 * sin(TAU * t) + 60.0 * sin(TAU * t * 5.0)) / RATE
		var tone := signf(sin(phase)) * 0.22 + sin(phase * 1.5) * 0.3
		out.append((tone + randf_range(-0.25, 0.25)) * (0.6 + 0.4 * sin(TAU * t * 9.0)))
	return out


func _lullaby_samples() -> PackedFloat32Array:
	var beat := int(0.46 * RATE)
	var beats := 0
	for note: Array in LULLABY:
		beats += note[1]
	var out := PackedFloat32Array()
	out.resize(beats * beat)
	var at := 0
	for note: Array in LULLABY:
		var pitch := 440.0 * pow(2.0, (note[0] - 69 + 12) / 12.0)
		for i in int(1.3 * RATE):
			var t := float(i) / RATE
			var tone := (sin(TAU * pitch * t) + 0.25 * sin(TAU * pitch * 3.0 * t)) * exp(-t * 3.2) * minf(1.0, i / 40.0)
			var slot := (at + i) % out.size()
			out[slot] += tone * 0.35
		at += note[1] * beat
	return out
