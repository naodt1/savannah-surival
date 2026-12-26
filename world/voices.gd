class_name Voices
extends Node3D
## What people are heard saying and doing. All of it is made with ElevenLabs and lies in audio/people/. One talk at a time, and nothing is said again before most other things were.
const DIR := "res://audio/people/"
## Who has which voice in the village, by place in Village.FOLK: everybody keeps his own.
const VOICE := {0: "a", 3: "a", 5: "a", 1: "b", 4: "b", 6: "b", 9: "b", 7: "e", 8: "e", 10: "f", 12: "f", 11: "g", 13: "o"}
## Talks: from hour, to hour, then line and voice in turn. "What are the beads for?" "They are for my daughter."
const TALKS := [
	[6.0, 11.0, "m1a", "a", "m1b", "b"], [6.5, 18.0, "m2a", "b", "m2b", "a"], [7.0, 18.0, "m3a", "a", "m3b", "b"], [6.0, 18.0, "m4a", "b", "m4b", "a"], [9.0, 18.5, "m5a", "a", "m5b", "b"], [6.5, 11.0, "talk1", "a", "talk2", "b"],
	[7.0, 15.0, "f1a", "f", "f1b", "g"], [8.0, 18.0, "f2a", "f", "f2b", "g"], [9.0, 18.0, "f3a", "g", "f3b", "f"], [8.0, 18.0, "f3a", "g", "f3b", "f", "f4", "f"], [8.0, 18.0, "old2", "o"], [16.8, 19.0, "old1", "o"], [10.0, 16.5, "e6", "e"], [8.0, 18.4, "e5", "e"],
	[18.6, 23.0, "e1a", "e", "e1b", "a", "e1c", "e"], [18.6, 23.0, "e4a", "e", "e4b", "b"], [19.0, 23.9, "e3a", "e", "e3b", "a"]]
const ALARM := {a = ["a_out", "a_away", "a_stand", "a_maa", "alarm"], b = ["b_grass", "b_away", "alarm"]}
## The talks at the camp: from hour, to hour, then the lines. The letter behind the c says who.
const CAMP := [[6.0, 10.0, "cn_filter"], [6.2, 10.0, "ch_tea"], [7.3, 11.0, "cl_zip1", "ck_zip2", "cl_zip3"], [7.0, 22.0, "ch_book1", "cg_book2"], [11.0, 20.0, "cj_steak", "cp_indoors"], [9.0, 19.0, "cl_forever"], [7.0, 13.0, "cp_shower", "cl_bucket"], [8.0, 20.0, "cn_wifi", "ck_point"], [10.0, 18.0, "ch_sleep", "cn_same"],
	[9.5, 23.0, "cj_faster", "ck_knee", "cj_know"], [6.0, 22.4, "cw_mouse", "cg_cook"], [18.8, 23.0, "cp_noise1", "cg_frog", "cp_noise3", "cg_notfrog"], [18.6, 22.4, "cg_fire"], [19.4, 22.6, "cj_shoe", "cp_stop"], [19.4, 22.6, "cl_hear", "ck_wind"], [21.8, 24.0, "cw_night"], [9.0, 21.0, "ck_small"], [10.0, 18.0, "cp_bush"], [13.0, 21.0, "cg_accountant"], [9.0, 12.0, "cj_forme"]]
## Lines that are answered by somebody else in the car.
const PAIR := {k_pet = "g_pet", p_charge = "g_charge", j_looks = "l_looks", j_spy = "p_spy"}
const KINDS := {giraffe = ["l_giraffe", "g_giraffe"], elephant = ["k_elephant", "g_elephant"], rhino = ["p_rhino"], cheetah = ["p_cheetah"], buffalo = ["j_buffalo"]}
signal said(line: String, secs: float, far: float)      # for the words under the picture
var village: Village; var camp: Camp; var visitors: Visitors; var lion: Lion; var day: Daytime; var life: Life; var realm: Realm
var ear: Node3D                         # from where all this is heard, when that is not the lion: the drone
var _cries: Array[AudioStreamPlayer3D] = []; var _whose: Array = []
var spoken := {}                        # line -> how often: for the tests
var _yard: AudioStreamPlayer3D; var _hum: AudioStreamPlayer3D; var _murmur: AudioStreamPlayer3D; var _line: AudioStreamPlayer3D; var _t := 0.0
var _rest := 6.0; var _whistle := 12.0; var _was := 0; var _by: Node3D; var _seen: SafariCar; var _told := 0.0
var _more: Array = []                   # what is still to be said in this talk: [line, who, pause]
var _side: AudioStreamPlayer3D; var _play := 20.0; var _used: Array[String] = []; var _roared := 99.0; var _fled: SafariCar; var _shouted := 0
func _ready() -> void:
	_yard = _loop("village", -7.0, 11.0, 170.0); _hum = _loop("hum", -5.0, 10.0, 150.0); _murmur = _loop("murmur", -5.0, 9.0, 170.0); _line = _voice(null, 0.0, 7.0, 110.0)
	_side = _voice(null, 0.0, 6.5, 90.0); add_to_group("voices")
	for i in 4: _cries.append(_voice(null, 0.0, 13.0, 260.0)); _whose.append(null)
	if village: village.cried.connect(cry); village.called.connect(_warrior)
	if visitors: visitors.cried.connect(cry)
	if camp: camp.talk.connect(_at_camp)
## One of the young men calls out over everything else.
func _warrior(f: String) -> void:
	for q: String in [f] + ({nf_cry = ["na_mine", "nb_catch"], na_mine = ["nb_catch"], nb_catch = ["na_mine"]}.get(f, []) as Array):
		var who := _of(_whose_line(q), _awake(170.0)); if who: _more.clear(); say(q, who, 2.0); _rest = randf_range(5.0, 9.0); return
## In the news the second letter says who speaks. The elder and the watchman share a voice.
static func _whose_line(f: String) -> String: return "e" if f.begins_with("cw_") else f[1] if f[2] == "_" and f[0] == "n" else "a"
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
static func _file(f: String) -> String: return DIR + ("lines/%s.mp3" if ResourceLoader.exists(DIR + "lines/%s.mp3" % f) else "%s.wav") % f
func say(f: String, who: Node3D, db := 0.0, pitch := 1.0) -> void:
	_line.stream = load(_file(f)); _line.volume_db = db; _line.pitch_scale = pitch; _by = who; _line.global_position = who.global_position + Vector3.UP * 1.5; _line.play(); spoken[f] = spoken.get(f, 0) + 1; _used.erase(f); _used.append(f); said.emit(f, _line.stream.get_length(), who.global_position.distance_to(_here()))
	if _used.size() > 60: _used.pop_front()
## Laughter, children, a lullaby: behind the talking, not instead of it.
func _beside(f: String, at: Vector3, db := 0.0) -> void:
	if _side.playing: return
	_side.stream = load(_file(f)); _side.volume_db = db; _side.pitch_scale = randf_range(0.97, 1.03); _side.global_position = at; _side.play(); spoken[f] = spoken.get(f, 0) + 1
## The one that was not heard for the longest time, with a little chance in it.
func _fresh(l: Array) -> String:
	var a := l.duplicate(); a.shuffle(); a.sort_custom(func(x: String, y: String) -> bool: return _used.find(x) < _used.find(y)); return a[0] if a.size() < 3 or randf() < 0.75 else a[1]
func _here() -> Vector3: return ear.global_position if is_instance_valid(ear) else lion.position
## A lion roars somewhere: by the fire they stop and listen, at the cars they catch their breath.
func roar(from: Vector3, who: Lion) -> void:
	if who == lion: _roared = 0.0
	if village == null or village.home == null or day.hour > 5.5 and day.hour < 18.7 or village.state != Village.CALM: return
	var d := Vector2(from.x, from.z).distance_to(village.centre); if d > 1100.0 or d < 70.0 or not _more.is_empty(): return
	var up := _awake(60.0); var e := _of("e", up); var b := _of("b", up); if e and b: _line.stop(); _more = [["e2a", e, 2.2], ["e2b", b, 0.9]]; _rest = randf_range(35.0, 60.0)
func _awake(reach: float) -> Array: return village.folk.filter(func(d: Dictionary) -> bool: return d.n.visible and d.n.position.distance_to(_here()) < reach)
func _of(v: String, from: Array) -> Node3D:
	var l := from.filter(func(d: Dictionary) -> bool: return VOICE.get(d.i, "") == v); return l.pick_random().n if not l.is_empty() else null
## Lips that go with the sound.
func _mouth(p: AudioStreamPlayer3D, who: Node3D) -> void:
	if who.has_method("mouth"): var m := Mouths.at(p.stream.resource_path.get_file().get_basename(), p.get_playback_position() + AudioServer.get_time_since_last_mix() * p.pitch_scale); who.call("mouth", m.x, m.y)
func _process(dt: float) -> void:
	if village: village.speaker = _by if _line.playing else null
	if _line.playing and is_instance_valid(_by): _line.global_position = _by.global_position + Vector3.UP * 1.5; _mouth(_line, _by)
	Mouths.busy = _line.playing
	for i in _cries.size(): if _cries[i].playing and is_instance_valid(_whose[i]): _cries[i].global_position = (_whose[i] as Node3D).global_position + Vector3.UP * 1.5; _mouth(_cries[i], _whose[i])
	_t += dt; if _t < 0.25 or lion == null: return
	var step := _t; _t = 0.0; _rest -= step; _whistle -= step; _play -= step; _roared += step
	if not _more.is_empty() and not _line.playing:
		_more[0][2] -= step
		if _more[0][2] <= 0.0: var q: Array = _more.pop_front(); if is_instance_valid(q[1]) and (q[1] as Node3D).visible: say(q[0], q[1], 1.0)
	if camp and camp._here and _here().distance_to(camp.site.v3(Camp.CENTRE)) < 110.0: _tents(step); return
	if village and village.home: _home(village)
	if visitors: _guests()
# ---------------------------------------------------------------- at the camp
## Something happens there: the freshest thing that somebody who is there can say about it.
func _at_camp(choices: Array, urgent: bool) -> void:
	if not urgent and (_line.playing or not _more.is_empty()) or _here().distance_to(camp.site.v3(Camp.CENTRE)) > 160.0: return
	var can := {}; for t: Array in choices: if t.all(func(f: String) -> bool: return camp.body(f[1]) != null): can[t[0]] = t
	if can.is_empty(): return
	_more.clear(); for f: String in can[_fresh(can.keys())]: _more.append([f, camp.body(f[1]), 0.25 if _more.is_empty() else 0.45])
	if urgent and _line.playing: _line.stop()
	_rest = randf_range(9.0, 16.0)
func _tents(step: float) -> void:
	var o := camp.folk.filter(func(f: Dictionary) -> bool: return f.n != null and f.inside < 0 and f.car == null); _level(_murmur, o.size() > 3 and camp.state <= Camp.UNEASY, camp.site.v3(Camp.CENTRE, 1.3)); _level(_yard, false, _yard.global_position); _level(_hum, false, _hum.global_position)
	if _line.playing or not _more.is_empty() or _rest > 0.0: return
	if camp.state == Camp.CALM:
		if _of_late(_camp_news(), func(t: Array) -> bool: return t.all(func(f: String) -> bool: return camp.body(f[1]) != null and (camp.outside(f[1]) or f[1] == "w") and camp.body(f[1]).position.distance_to(_here()) < 75.0), func(f: String) -> Node3D: return camp.body(f[1])): _rest = randf_range(10.0, 20.0); return
		var can := {}
		for t: Array in CAMP: if day.hour >= t[0] and day.hour <= t[1] and t.slice(2).all(func(f: String) -> bool: return camp.outside(f[1]) and camp.body(f[1]).position.distance_to(_here()) < 75.0): can[t[2]] = t.slice(2)
		if can.is_empty(): _rest = 3.0; return
		for f: String in can[_fresh(can.keys())]: _more.append([f, camp.body(f[1]), 0.0 if _more.is_empty() else randf_range(0.4, 0.9)])
		_rest = randf_range(11.0, 24.0)
	elif camp.state == Camp.SEEN: _at_camp([["cn_rec"], ["ck_kitty"], ["ch_real"], ["cg_norun"]], false); _rest = randf_range(3.0, 5.0)
	elif camp.state == Camp.PANIC:                                 # whispers out of the tents
		var l: Array = {l = ["cl_wake"], p = ["cp_outside"], j = ["cj_breath", "cj_dave"], h = ["ch_ante"], g = ["cg_quiet"], k = ["ck_wind"]}.keys().filter(func(k: String) -> bool: return camp._f(k).inside >= 0); _rest = randf_range(5.0, 9.0)
		var say := {l = "cl_wake", p = "cp_outside", j = "cj_breath", h = "ch_ante", g = "cg_quiet", k = "ck_wind"}; if not l.is_empty(): _at_camp(l.map(func(k: String) -> Array: return [say[k]]), false)
func _home(v: Village) -> void:
	var h := day.hour; var at := _here(); var o := Vector2(at.x, at.z); var near := o.distance_to(v.centre) < 260.0; var calm := v.state == Village.CALM
	var up := v.folk.filter(func(d: Dictionary) -> bool: return d.n.visible); var dance := up.filter(func(d: Dictionary) -> bool: return d.act_now in ["jump", "sway"] and d.there)
	_level(_yard, near and calm and h > 7.0 and h < 20.0 and up.size() > 4, v.home.v3(v.home.dance.lerp(v.centre, 0.4)) + Vector3.UP); _level(_hum, near and calm and dance.size() >= 3, v.home.v3(v.home.dance) + Vector3.UP * 1.4)
	var close := func(a: Dictionary, b: Dictionary) -> bool: return a.n.position.distance_to(lion.position) < b.n.position.distance_to(lion.position)
	var all := up.filter(func(d: Dictionary) -> bool: return VOICE.has(d.i) and d.n.position.distance_to(at) < 110.0); var men := all.filter(func(d: Dictionary) -> bool: return VOICE[d.i] in ["a", "b"])
	if v.state != _was:
		if _was == Village.CALM and v.foe == lion and not all.is_empty(): _more.clear(); _shouted = 0; _shout(v, all, men, close)
		elif calm and _shouted > 0 and not men.is_empty(): _more = [["ok1" if randf() < 0.5 else "ok2", null, 1.5]]; _more[0][1] = _of("a" if _more[0][0] == "ok1" else "b", men); _rest = randf_range(18.0, 30.0); _shouted = 0
		_was = v.state
	if v.meeting() and calm: _speeches(v, at); return
	if not calm:
		if _rest <= 0.0 and not _line.playing and not all.is_empty() and v.foe == lion: _shout(v, all, men, close)
		return
	if not near and men.is_empty(): return
	if _play <= 0.0: _around(v, h, up, at)
	if _line.playing or not _more.is_empty(): return
	if dance.size() >= 3 and _rest <= 0.0:                        # they cheer the jumpers on
		var a := _of("a", men); var b := _of("b", men); _rest = randf_range(9.0, 17.0); if a and (randf() < 0.5 or b == null): say("dance1", a, 1.0)
		elif b: say("dance2", b, 1.0)
		return
	if _whistle <= 0.0:                                            # to the cattle: a whistle, or a call
		var w := men.filter(func(d: Dictionary) -> bool: return d.herds); _whistle = randf_range(10.0, 22.0)
		if not w.is_empty(): var d: Dictionary = w.pick_random(); say(_fresh(["whistle", "herd1", "herd2"] if VOICE[d.i] == "a" else ["whistle", "herd3"]), d.n, 1.0, randf_range(0.98, 1.02)); return
	if _rest > 0.0: return
	if _of_late(_village_news(v), func(t: Array) -> bool: return _together(t, _awake(60.0)), func(f: String) -> Node3D: return _pair.get(_whose_line(f))): _rest = randf_range(12.0, 24.0); return
	var by := _awake(60.0); var can := {}                          # who is near enough to be understood
	for t: Array in TALKS:
		if h < t[0] or h > t[1]: continue
		var who := {}; for k in range(3, t.size(), 2): if not who.has(t[k]): who[t[k]] = _of(t[k], by)
		if who.values().all(func(n: Node3D) -> bool: return n != null) and (who.size() < 2 or (who.values()[0] as Node3D).position.distance_to((who.values()[1] as Node3D).position) < 26.0): can[t[2]] = [t, who]
	if h > 19.4 and _of("o", by): can["old3"] = [[0, 0, "old3", "o"], {o = _of("o", by)}]
	if can.is_empty(): _rest = 3.0; return
	var pick: Array = can[_fresh(can.keys())]
	for k in range(2, (pick[0] as Array).size(), 2): _more.append([pick[0][k], pick[1][pick[0][k + 1]], 0.0 if k == 2 else randf_range(0.5, 1.1)])
	_rest = randf_range(16.0, 32.0)
## What is shouted at him depends on who sees him, how close he is and what he is after.
func _shout(v: Village, all: Array, men: Array, close: Callable) -> void:
	all.sort_custom(close); var d: Dictionary = all[0] if _shouted == 0 or men.is_empty() else (men if randf() < 0.75 else all).pick_random(); var k: String = VOICE[d.i]; var l: Array = ALARM.get(k, []).duplicate(); var off := Vector2(lion.position.x, lion.position.z).distance_to(v.centre)
	match k:
		"f": l = ["fright_f1"]
		"g": l = ["fright_f2"]
		"a":
			if v.state == Village.SPEARS: l.append("a_spears")
			if v._out(): l.append("a_cattle")
			if v._has_cow(lion): l = ["na_mine", "a_spears"]
		"b":
			if off < 130.0: l.append_array(["b_gate", "b_kids"])
			if v._has_cow(lion): l = ["nb_catch", "b_away"]
	if l.is_empty(): return
	if _shouted == 0 and k in ["a", "b"]: l = [["alarm", "a_maa"], ["alarm", "b_grass"]][int(k == "b")]      # first of all: what it is
	say(_fresh(l), d.n, 6.0, randf_range(0.98, 1.03)); _shouted += 1; _rest = randf_range(3.5, 6.0) if _shouted < 4 else randf_range(7.0, 13.0)
## The homestead lives: children giggle, men laugh by the fire, somebody hums a child to sleep, the women trill at the dance.
func _around(v: Village, h: float, up: Array, at: Vector3) -> void:
	_play = randf_range(14.0, 30.0); var kids := up.filter(func(d: Dictionary) -> bool: return Village.FOLK[d.i] in ["boy", "girl"] and d.n.position.distance_to(at) < 75.0); var men := up.filter(func(d: Dictionary) -> bool: return VOICE.get(d.i, "") in ["a", "b", "e"] and (d.at as Vector2).distance_to(v.home.fire) < 9.0)
	var dance := up.filter(func(d: Dictionary) -> bool: return d.act_now in ["jump", "sway"] and d.there); var home := v.home.v3(v.home.houses[3 % v.home.houses.size()].at) + Vector3.UP
	if dance.size() >= 3 and at.distance_to(v.home.v3(v.home.dance)) < 90.0: _beside(["ululate1", "ululate2"].pick_random(), v.home.v3(v.home.dance) + Vector3.UP * 1.5, -1.0)
	elif h > 18.6 and men.size() >= 3 and randf() < 0.6: _beside(["laugh1", "laugh2"].pick_random(), v.home.v3(v.home.fire) + Vector3.UP, 0.0)
	elif (h > 19.6 or h < 1.0) and home.distance_to(at) < 90.0: _beside(["lullaby1", "lullaby2"].pick_random(), home, 1.0); _play = randf_range(30.0, 55.0)
	elif h > 6.5 and h < 19.5 and not kids.is_empty(): _beside(["kids1", "kids2"].pick_random(), kids.pick_random().n.position + Vector3.UP, 0.0)

# ---------------------------------------------------------------- at the cars
## People who can see him, or anything else worth the drive: they whisper, the guide explains, and when it gets close nobody whispers any more.
func _guests() -> void:
	var at := _here(); var best: SafariCar = null; var bd := 70.0; var out: Array = []; var all := visitors.cars.duplicate(); var spot: Viewpoint = null
	for v in visitors.points: all.append(v.car)
	for c: SafariCar in all:
		if not c.real: continue
		var d := c.position.distance_to(at); if d < bd: bd = d; best = c
	for v in visitors.points:
		var o := v.folk.filter(func(p: Dictionary) -> bool: return p.n != null and not p.in_); if not o.is_empty() and v.car.position.distance_to(at) < 170.0: spot = v; out = o
	_level(_murmur, out.size() > 1 and spot.state == Viewpoint.OUTSIDE, (out[0].n.global_position if not out.is_empty() else Vector3.ZERO) + Vector3.UP * 1.5)
	_told -= 0.25; if best == null: _seen = null; _fled = null; return
	if village and village.state != Village.CALM or not _more.is_empty() or _line.playing: return
	if best.state == SafariCar.FLEE:
		if _fled != best: _fled = best; _told = randf_range(1.6, 2.4)              # first they scream
		if _told <= 0.0: _tell(["l_drive", "k_chase", "g_hold", "d_chase"], best.crew, best, 4.0); _told = randf_range(2.6, 5.0)
		return
	if _fled == best and best.fear <= 0.0: _fled = null; _told = 0.0; _tell(["g_ok", "l_lost", "p_go"], best.crew, best); _told = randf_range(6.0, 9.0); return
	var here: bool = spot != null and spot.car == best and not out.is_empty(); var crew: Array = out if here else best.crew
	if here and spot.state == Viewpoint.GOING_IN:
		if _told <= 0.0 or _seen != null: _seen = null; _tell(["j_in"] if spot.scared else ["g_back", "p_still"], crew, best, 3.0); _told = randf_range(4.0, 7.0)
		return
	if _told > 0.0: return
	var d := best.position.distance_to(lion.position); var mine := d < 62.0 and best.subject != null and best.subject is Lion or d < 38.0; var l: Array = []; var he := life == null or life.male; var first := _seen != best; _seen = best
	if mine:
		if lion.hunt.state == Hunt.EAT: l = ["k_eat", "k_sawit"]
		elif lion.rig.stalk > 0.5: l = ["k_low", "p_still"]
		elif d < 17.0: l = ["l_closer", "p_still", "p_go", "g_arms"]
		elif _roared < 14.0: l = ["p_roar", "k_sawit"]
		elif first: l = ["guide1", "guide2", ("g_rules" if realm and realm.held() > 0 else "g_young") if he else "g_she"]
		else:
			l = ["l_mane", "k_big", "guest1", "guest3"] if he else ["l_she", "k_sawit"]; l.append(("g_rules" if realm and realm.held() > 0 else "g_young") if he else "g_she"); l.append("d_road" if d > 30.0 else "p_still"); l.append_array(["k_pet", "p_charge", "j_looks"])
			if lion.pose > 0: l.append("l_rest")
			if d < 30.0 and he: l.append("guest2")
			if life and life.cubs.any(func(c: Cub) -> bool: return c.age < 1.5 and c.me.position.distance_to(best.position) < 60.0): l = ["l_cubs"] if not "l_cubs" in _used.slice(-6) else l
	elif best.subject is Prey and is_instance_valid(best.subject): l = KINDS.get((best.subject as Prey).kind, []).duplicate(); l.append_array(["k_sawit"] if l.size() and l.all(func(f: String) -> bool: return f in _used.slice(-8)) else [])
	if l.is_empty() or l.all(func(f: String) -> bool: return f in _used.slice(-5)): l = ["j_plain", "j_best", "p_dream", "p_sun", "j_batt"] if here else ["k_legs", "p_sun", "j_best", "j_batt", "p_dream", "d_none", "g_arms", "j_spy"]
	var knows := _road_news(mine, he); if not knows.is_empty() and randf() < (0.75 if first else 0.4): l = knows
	_told = randf_range(9.0, 20.0) if mine else randf_range(16.0, 34.0); if not _tell(l, crew, best): _told = 3.0
## Finds a line one of these people can say: guides guide, and a man does not get a woman's voice. "d_" is the other guide, on the radio.
func _tell(l: Array, crew: Array, car: SafariCar, db := -1.0) -> bool:
	var there := crew.filter(func(p: Dictionary) -> bool: return p.n != null and p.n.is_inside_tree()); var ok := {}
	var one := func(f: String) -> Node3D:
		var c := f.left(2); var who := there.filter(func(p: Dictionary) -> bool: return p.i == 0 if c in ["g_"] or f.begins_with("guide") else p.i > 0 and (f.begins_with("guest") or bool(p.n.woman) == (c in ["l_", "p_"]))); return null if who.is_empty() else who[(who.size() - 1) * int(c in ["p_", "j_"])].n      # two women in one car: each has her own voice
	for f: String in l:
		if f.left(2) == "d_": ok[f] = car; continue
		var n: Node3D = one.call(f); if n and (not PAIR.has(f) or one.call(PAIR[f]) != null): ok[f] = n
	if ok.is_empty(): return false
	var f := _fresh(ok.keys()); say(f, ok[f], db - (4.0 if f.begins_with("d_") else 0.0)); if PAIR.has(f): _more = [[PAIR[f], one.call(PAIR[f]), 0.4]]
	return true

# ---------------------------------------------------------------- what happened, and what they make of it
var _pair := {}
## Is everybody for this talk here, and close enough to each other to talk?
func _together(t: Array, by: Array) -> bool:
	_pair.clear(); for f: String in t: var v := _whose_line(f); if not _pair.has(v): _pair[v] = _of(v, by)
	var n := _pair.values(); return n.all(func(q: Node3D) -> bool: return q != null) and (n.size() < 2 or n.all(func(q: Node3D) -> bool: return q.position.distance_to((n[0] as Node3D).position) < 26.0))
## Picks one of the talks about what happened: each is [weight, lines]. The fresher the news, the more often they speak of it, and nothing twice in a row.
func _of_late(all: Array, ok: Callable, who: Callable) -> bool:
	if all.is_empty(): return false
	var top: float = all.reduce(func(m: float, q: Array) -> float: return maxf(m, q[0]), 0.0); if randf() > clampf(top, 0.15, 0.9): return false
	var late := _used.slice(-26); var can := all.filter(func(q: Array) -> bool: return not (q[1] as Array).any(func(f: String) -> bool: return f in late)); for q: Array in can: q.append(q[0] * randf_range(0.5, 1.5))
	can.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	for q: Array in can:
		if not ok.call(q[1]): continue
		for f: String in q[1]:
			_more.append([f, who.call(f), 0.0 if _more.is_empty() else randf_range(0.5, 1.0)])
			if f == "ne_mwizi": village.names_him("Mwizi")
			if f == "ne_rafiki": village.names_him("Rafiki")
		return true
	return false
## How much people still talk about it: 1 on the same day, half of it three days later.
static func _hot(e: Dictionary, half := 3.0) -> float: return 0.0 if e.is_empty() else pow(0.5, News.age(e) / half)
func _village_news(v: Village) -> Array:
	var o := []; var h := day.hour; var lost := v.cows_lost(6.0); var cow := News.last("cow", "village", 8.0); if not cow.is_empty() and cow.by == "": cow = {}
	var add := func(w: float, l: Array) -> void: if w > 0.04: for t: Array in l: o.append([w, t])
	if not v._meet.is_empty(): add.call(1.0, [["nf_men", "ng_lion"]])
	if v.herd and v.herd.alive() == 0: add.call(maxf(_hot(cow), 0.5), [["na_all", "nb_poor"], ["na_all", "ne_empty"], ["ng_dead", "no_others"], ["nb_school", "ng_beads"], ["nb_poor", "ne_begin"], ["nb_buy", "ne_begin"], ["nf_milk", "no_others"], ["ne_empty", "nb_buy"]])
	elif lost >= 2: add.call(_hot(cow), [["na_many", "nb_again"], ["nb_again", "ne_enough"], ["na_many", "nb_school"], ["nb_call"], ["ng_dead", "no_others"], ["nf_milk", "ng_kids"], ["no_asleep", "na_guard"]])
	elif lost == 1: add.call(_hot(cow), [["nb_one", "na_one"], ["na_one", "ne_calm"], ["ng_dead", "no_others"], ["nf_milk"], ["nb_call"]])
	elif News.count("cow", "village", 25.0) > 0 and v.cows_lost(25.0) > 0: add.call(0.3, [["na_quiet", "ne_away"], ["ne_away"]])
	if lost > 0:
		if cow.get("by", "") == "she": add.call(_hot(cow), [["nb_one", "na_lioness"]])
		if cow.get("night", false): add.call(_hot(cow, 1.0), [["no_asleep", "na_night"]])
		if v.mood >= Village.WARY: add.call(_hot(cow) * 0.9, [["na_guard", "nb_yes"], ["nb_thorns"]])
		if v.mood >= Village.ANGRY: add.call(_hot(cow) * 0.9, [["na_night"]] if h > 18.0 else [["ng_kids"]])
		if v.herd is Cattle and (v.herd as Cattle).stay and v.herd.alive() > 0 and h < 15.0: add.call(1.0, [["nb_pen"], ["nb_pen", "nf_milk"]])
		if life and life.age >= 10.0: add.call(0.35, [["nb_old"]])
		if day.weather and day.weather.drought(day.days): add.call(0.5, [["nb_dry"]])
	if v.named() != "": add.call(1.0 if v._name != v.named() else 0.12, [["ne_mwizi"] if v.named() == "Mwizi" else ["ne_rafiki"]])
	var fr := News.last("scared", "village", 3.0); add.call(_hot(fr, 1.0) * 0.8, [["nf_chased", "ng_ran"], ["nf_water"]])
	var tr := News.last("tracks", "village", 3.0); add.call(_hot(tr, 1.2) * 0.9, [["nb_tracks", "na_inside"], ["nb_tracks", "nb_thorns"]] if tr.get("inside", false) else [["nb_tracks", "ng_kids"], ["nb_tracks", "nb_thorns"]])
	add.call(_hot(News.last("hit", "village", 4.0), 1.2) * 0.9, [["na_spear", "nb_yes"], ["na_spear"]])
	add.call(_hot(News.last("chased", "village", 4.0), 1.2) * 0.7, [["na_ran"]])
	if lost == 0: add.call(_hot(News.last("hunted", "village", 3.0), 1.2) * 0.7, [["na_hunted"], ["na_hunted", "ne_calm"]])
	add.call(_hot(News.last("newcows", "village", 5.0), 1.5), [["na_new"], ["na_new", "ne_begin"]])
	if lost == 0: add.call(_hot(News.last("spared", "village", 5.0), 2.0) * 0.6, [["nb_passed"], ["nb_passed", "ne_calm"]])
	var s := News.last("saved", "village", 14.0); if lost == 0: add.call(_hot(s, 4.0), [["nb_saved", "na_friend"], ["no_sent"], ["na_friend", "ne_pass"], ["nb_saved", "ne_pass"]])
	if v.mood == Village.FRIEND: add.call(0.5, [["ng_rafiki"], ["nf_dawn", "ng_rafiki"]]); if lion.position.distance_to(_here()) < 1.0 and _awake(28.0).size() > 0: add.call(0.9, [["cw_let"], ["ne_pass"]])
	add.call(_hot(News.last("campraid", "village", 5.0), 2.0) * 0.9, [["na_camp", "nb_laugh"]])
	if life and life.cubs.any(func(c: Cub) -> bool: return c.age < 1.5): add.call(0.16, [["ne_cubs"]])
	if realm and realm.held() > 1: add.call(0.16, [["ne_king"]])
	return o
func _camp_news() -> Array:
	var o := []; var h := day.hour; var add := func(w: float, l: Array) -> void: if w > 0.04: for t: Array in l: o.append([w, t])
	var r := News.last("campraid", "camp", 6.0); if not r.is_empty() and News.age(r) > 0.04: add.call(_hot(r, 1.6) * (0.4 if camp.trusts() else 1.0), [["cg_before"], ["cp_dinner"], ["cn_million"], ["ch_book2"], ["cp_chair"], ["cl_name", "ck_gerald"]] + ([["ck_twice"]] if camp.raids > 1 else []) + ([["cl_eight"]] if h > 14.0 and h < 20.0 else []))
	var s := News.last("stolen", "camp", 3.0); if camp.locked: add.call(0.9, [["cg_locked"], ["cg_locked", "cj_aside"]])
	add.call(_hot(s, 1.5) * 0.8, [["cj_proud"]]); add.call(_hot(News.last("prints", "camp", 3.0), 1.0), [["cg_prints", "cl_past"], ["ch_slept"], ["cw_prints"]])
	var c := News.last("cow", "camp", 6.0); if not c.is_empty() and c.by != "": add.call(_hot(c, 2.0), ([["cg_nocows", "ch_small"], ["cg_nocows", "cl_give"]] if village and village.herd.alive() == 0 else [["cp_cow"], ["cl_give"]]) + [["cw_cows"], ["cn_cow"]] + ([["cg_cattle", "cp_cow"]] if News.age(c) < 1.2 and h > 15.0 else []))
	if camp.nervous() and (h > 18.5 or h < 6.0): add.call(0.9, [["cw_awake"]])
	if camp.trusts(): add.call(_hot(News.last("campsaved", "camp", 6.0), 2.5), [["ck_paw"], ["cj_deserves"], ["cw_nani"], ["cl_name", "ck_gerald"]])
	return o
## What the guides know about him: they hear everything on the radio.
func _road_news(mine: bool, he: bool) -> Array:
	var o := []; var c := News.last("cow", "road", 5.0); var stole: bool = not c.is_empty() and c.by != ""; var r := not News.last("campraid", "road", 4.0).is_empty(); var late := _used.slice(-12)
	if not mine: o = (["d_angry"] if stole else []) + (["d_camp"] if r else [])
	else:
		if stole and he: o.append("g_thief")
		elif village and village.mood == Village.FRIEND and he: o.append("g_rafiki")
		if r: o.append("g_camp")
		if he and (not News.last("hit", "village", 1.0).is_empty() or not News.last("hit", "camp", 1.0).is_empty()): o.append("g_wound")
	return o.filter(func(f: String) -> bool: return not f in late)
## The talk under the tree: an elder opens it, then what happened, how they feel about it, and what they will do. They do it, too.
func _speeches(v: Village, at: Vector3) -> void:
	if v._meet.told or _line.playing or not _more.is_empty() or v.home.v3(v._meet.at).distance_to(at) > 120.0: return
	v._meet.told = true; var lost := v.cows_lost(6.0); var none := v.herd.alive() == 0; var cow := News.last("cow", "village", 3.0); var l: Array = ["ne_sit", "na_all" if none else "na_many" if lost > 1 else "nb_one"]
	if cow.get("by", "") == "she": l.append("na_lioness")
	if cow.get("night", false): l.append("no_asleep")
	l.append_array(["nb_poor", "ne_empty"] if none else ["nb_again", "nb_school"] if lost > 1 else ["na_one"]); if v.named() == "Mwizi": l.append("ne_mwizi")
	l.append_array(["ne_enough", "ne_spears", "nb_yes"] if v.mood == Village.AFTER else ["ne_enough", "nb_pen" if (v.herd as Cattle).stay and not none else "nb_thorns", "na_guard"] if v.mood == Village.ANGRY else ["ne_calm", "na_guard", "nb_yes"] if v.mood == Village.WARY else ["ne_calm", "nb_thorns"]); if none: l.append_array(["nb_buy", "ne_begin"])
	var by := v.folk.filter(func(d: Dictionary) -> bool: return d.n.visible and (d.at as Vector2).distance_to(v._meet.at) < 9.0)
	for f: String in l:
		var who := _of(_whose_line(f), by); if who == null: continue
		_more.append([f, who, 0.3 if _more.is_empty() else randf_range(0.6, 1.2)]); if f == "ne_mwizi": v.names_him("Mwizi")
	_rest = randf_range(12.0, 20.0)
