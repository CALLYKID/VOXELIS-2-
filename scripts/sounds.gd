extends Node

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _chime: AudioStreamWAV
var _sweep: AudioStreamWAV
var _thud: AudioStreamWAV


func _ready() -> void:
	_chime = _tone(660.0, 660.0, 0.35, 0.35)
	_sweep = _tone(220.0, 880.0, 0.7, 0.3)
	_thud = _tone(180.0, 60.0, 0.14, 0.6)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)


func chime(step: int) -> void:
	var scale := [0, 2, 4, 7, 9]
	var semis: int = scale[step % 5] + 12 * mini(step / 5, 2)
	_play(_chime, pow(2.0, semis / 12.0))


func sweep() -> void:
	_play(_sweep, 1.0)


func thud() -> void:
	_play(_thud, randf_range(0.85, 1.15))


func _play(stream: AudioStream, pitch: float) -> void:
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.play()


func _tone(from_hz: float, to_hz: float, length: float, gain: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * length)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += TAU * lerpf(from_hz, to_hz, t) / rate
		var fade := (1.0 - t) * (1.0 - t) * minf(1.0, i / 80.0)
		var v := (sin(phase) + 0.25 * sin(phase * 2.0)) * fade * gain
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav
