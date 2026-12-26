class_name Ambience
extends Node
## The savanna recording by day, the night recording after dark, one fading into the other.
const DAY_DB := -5.0
const NIGHT_DB := -19.0           # the night recording is much louder, so it is turned down to match
const OVERLAP := 6.0              # seconds the end of the night recording runs over its start
var dark := -1.0
var _day := AudioStreamPlayer.new()
var _night: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _on := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var wav: AudioStreamWAV = load("res://audio/ambient.wav"); wav.loop_mode = AudioStreamWAV.LOOP_FORWARD; wav.loop_end = int(wav.get_length() * wav.mix_rate); _day.stream = wav; add_child(_day)
	for p in _night: p.stream = load("res://audio/night.mp3"); add_child(p)
func _process(dt: float) -> void:
	var to := 1.0 - Savanna.daylight; dark = to if dark < 0.0 else move_toward(dark, to, dt * 0.35)
	var hush := 1.0 - 0.85 * maxf(Weather.rain, 0.6 * Weather.storm); _level(_day, DAY_DB, sqrt(1.0 - dark) * hush); var a := _night[_on]; var b := _night[1 - _on]
	if dark <= 0.001: a.stop(); b.stop(); return
	if not a.playing: a.play()
	var left := a.stream.get_length() - a.get_playback_position(); var over := clampf(1.0 - left / OVERLAP, 0.0, 1.0)
	if over > 0.0 and not b.playing: b.play()
	_level(a, NIGHT_DB, sqrt(dark * (1.0 - over)) * hush); _level(b, NIGHT_DB, sqrt(dark * over) * hush)
	if over >= 0.99: a.stop(); _on = 1 - _on
func _level(p: AudioStreamPlayer, db: float, v: float) -> void:
	p.volume_db = db + linear_to_db(maxf(v, 0.0001))
	if p == _day: 
		if v > 0.01 and not p.playing: p.play()
		elif v <= 0.01 and p.playing: p.stop()
