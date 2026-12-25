class_name Voices
extends Node3D
## What people are heard saying and doing. All of it is made with ElevenLabs and lies in audio/people/. One thing at a time, and never the same line twice in a row.
const DIR := "res://audio/people/"
var village: Village; var visitors: Visitors; var lion: Lion; var day: Daytime
var _cries: Array[AudioStreamPlayer3D] = []; var _whose: Array = []
var spoken := {}                        # line -> how often: for the tests
var _yard: AudioStreamPlayer3D; var _hum: AudioStreamPlayer3D; var _murmur: AudioStreamPlayer3D; var _line: AudioStreamPlayer3D; var _t := 0.0
var _rest := 6.0; var _whistle := 12.0; var _was := 0; var _left: Array = []; var _answer := ""; var _by: Node3D; var _seen: SafariCar; var _told := 0.0; var _last := ""
func _ready() -> void:
	_yard = _loop("village", -7.0, 11.0, 170.0); _hum = _loop("hum", -5.0, 10.0, 150.0); _murmur = _loop("murmur", -5.0, 9.0, 170.0); _line = _voice(null, 0.0, 7.0, 110.0)
	for i in 4: _cries.append(_voice(null, 0.0, 13.0, 260.0)); _whose.append(null)
	if village: village.cried.connect(cry)
	if visitors: visitors.cried.connect(cry)
## A scream out of fright. Never more than four at once.
func cry(who: Node3D, woman: bool, many: bool) -> void:
	for i in _cries.size():
		if _cries[i].playing: continue
		var f: String = "panic" if many else ["scream_f1", "scream_f2", "scream_f3"].pick_random() if woman else ["scream_m1", "scream_m2"].pick_random()
		var p := _cries[i]; p.stream = load(DIR + f + ".wav"); p.pitch_scale = randf_range(0.94, 1.07); p.volume_db = -5.0 if many else 0.0; _whose[i] = who; p.global_position = who.global_position + Vector3.UP * 1.5; p.play(); spoken[f] = spoken.get(f, 0) + 1; return
func _voice(s: AudioStream, db: float, near: float, far: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.stream = s; p.volume_db = db; p.unit_size = near; p.max_distance = far; p.attenuation_filter_cutoff_hz = 7000.0; p.bus = "Animals"; add_child(p); return p
func _loop(f: String, db: float, near: float, far: float) -> AudioStreamPlayer3D:
	var s: AudioStreamWAV = load(DIR + f + ".wav"); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate); var p := _voice(s, -60.0, near, far); p.set_meta("db", db); return p
## Turns a steady sound up or down; it only runs while it can be heard.
func _level(p: AudioStreamPlayer3D, on: bool, at: Vector3) -> void:
	if on: p.global_position = at
	var near := on and lion.position.distance_to(at) < p.max_distance; p.volume_db = move_toward(p.volume_db, p.get_meta("db") if near else -60.0, 5.0 if near else 9.0)
	if near and not p.playing: p.volume_db = -40.0; p.play(randf() * p.stream.get_length())
	elif not near and p.volume_db <= -59.0 and p.playing: p.stop()
func say(f: String, who: Node3D, db := 0.0, pitch := 1.0) -> void:
	_line.stream = load(DIR + f + ".wav"); _line.volume_db = db; _line.pitch_scale = pitch; _by = who; _line.global_position = who.global_position + Vector3.UP * 1.5; _line.play(); spoken[f] = spoken.get(f, 0) + 1
func _process(dt: float) -> void:
	if _line.playing and is_instance_valid(_by): _line.global_position = _by.global_position + Vector3.UP * 1.5
	for i in _cries.size(): if _cries[i].playing and is_instance_valid(_whose[i]): _cries[i].global_position = (_whose[i] as Node3D).global_position + Vector3.UP * 1.5
	_t += dt; if _t < 0.25 or lion == null: return
	var step := _t; _t = 0.0; _rest -= step; _whistle -= step
	if village and village.home: _home(village)
	if visitors: _guests()
func _home(v: Village) -> void:
	var h := day.hour; var o := Vector2(lion.position.x, lion.position.z); var near := o.distance_to(v.centre) < 260.0; var calm := v.state == Village.CALM
	var up := v.folk.filter(func(d: Dictionary) -> bool: return d.n.visible); var dance := up.filter(func(d: Dictionary) -> bool: return d.act_now in ["jump", "sway"] and d.there)
	_level(_yard, near and calm and h > 7.0 and h < 20.0 and up.size() > 4, v.home.v3(v.home.dance.lerp(v.centre, 0.4)) + Vector3.UP); _level(_hum, near and calm and dance.size() >= 3, v.home.v3(v.home.dance) + Vector3.UP * 1.4)
	var men := up.filter(func(d: Dictionary) -> bool: return Village.FOLK[d.i] in ["man", "moran", "elder"] and d.n.position.distance_to(lion.position) < 110.0)
	if v.state != _was:
		if _was == Village.CALM and not men.is_empty() and is_instance_valid(v.foe) and v.foe == lion: men.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.n.position.distance_to(lion.position) < b.n.position.distance_to(lion.position)); say("alarm", men[0].n, 7.0); _rest = 9.0; _answer = ""
		_was = v.state
	if not calm:
		if _rest <= 0.0 and not _line.playing and not men.is_empty() and v.foe == lion: say("alarm", men.pick_random().n, 6.0, randf_range(0.93, 1.06)); _rest = randf_range(8.0, 15.0)
		return
	if _line.playing: return
	if _answer != "": say(_answer, _by); _answer = ""; _rest = randf_range(40.0, 80.0); return
	if _whistle <= 0.0:
		var h2 := men.filter(func(d: Dictionary) -> bool: return d.herds); _whistle = randf_range(14.0, 30.0); if not h2.is_empty(): say("whistle", h2.pick_random().n, 1.0, randf_range(0.95, 1.05)); return
	if _rest > 0.0 or h < 6.5 or h > 11.0: return                    # "Good morning. Where are the cattle today?"
	var close := men.filter(func(d: Dictionary) -> bool: return d.n.position.distance_to(lion.position) < 60.0)
	if v._out() and close.size() > 1: close.shuffle(); say("talk1", close[0].n, 2.0); _by = close[1].n; _answer = "talk2"
## People at a car who can see him: they whisper, the guide keeps them quiet. Nothing is said far away.
func _guests() -> void:
	var best: SafariCar = null; var bd := 70.0; var out: Array = []; var all := visitors.cars.duplicate()
	for v in visitors.points: all.append(v.car)
	for c: SafariCar in all:
		if not c.real: continue
		var d := c.position.distance_to(lion.position); if d < bd: bd = d; best = c
	for v in visitors.points:
		var o := v.folk.filter(func(p: Dictionary) -> bool: return p.n != null and not p.in_); if o.size() > 1 and v.state == Viewpoint.OUTSIDE and v.car.position.distance_to(lion.position) < 170.0: out = o
	_level(_murmur, not out.is_empty(), (out[0].n.global_position if not out.is_empty() else Vector3.ZERO) + Vector3.UP * 1.5)
	_told -= 0.25
	if best == null: _seen = null; return
	if best.state == SafariCar.FLEE: _told = 12.0; return
	var crew := best.crew.filter(func(p: Dictionary) -> bool: return p.n != null and p.n.is_inside_tree()); var guide := crew.filter(func(p: Dictionary) -> bool: return p.i == 0); var guests := crew.filter(func(p: Dictionary) -> bool: return p.i > 0)
	if _line.playing or _told > 0.0 or guests.is_empty(): return
	if _seen != best: _seen = best; if not guide.is_empty(): say(["guide1", "guide2"].pick_random(), guide[0].n, -1.0); _told = randf_range(9.0, 14.0); return
	var l: Array = ["guest1", "guest3"]; if bd < 30.0: l.append("guest2")
	if _last in ["guest1", "guest2", "guest3"]: l.append("guest4")      # only once there was something to photograph
	l.erase(_last); _last = l.pick_random(); say(_last, guests.pick_random().n, -2.0); _told = randf_range(22.0, 50.0)
