class_name Music
extends Node
## Music over the sounds of the plain: slow pieces with rests between them while he walks, drums from the moment he is
## about to attack or is attacked himself. Any audio/music_calm*.mp3 and audio/music_hunt*.mp3 are found by themselves.
const CALM_DB := 0.0              # just above the sounds of the plain, well under a roar
const HUNT_DB := 0.0
const LINGER := 5.0               # seconds the drums go on after the danger has passed
const OVERLAP := 2.5              # seconds one round of drums runs into the next
static var calm: Array[AudioStream] = []
static var hunt: Array[AudioStream] = []
var M: Node3D
var tense := false
var under := 1.0                  # quieter while somebody speaks
var _low := 1.0
var _was := -1
var _left := 0.0                  # of the drums, once it is quiet again
var _rest := 1.0                  # silence before the next slow piece
var _look := 0.0
var _slow := AudioStreamPlayer.new()
var _drums: Array[AudioStreamPlayer] = [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var _on := 0
var _vs := 1.0                    # how loud each is now, 0..1
var _vd := 0.0
var _next := 0
var _at := -1.0                    # where the slow piece was broken off

static func find() -> void:
	if calm.size() or hunt.size(): return
	for i in range(1, 7):
		for k: String in ["calm", "hunt"]:
			var f := "res://audio/music_%s%d.mp3" % [k, i]
			if ResourceLoader.exists(f): (calm if k == "calm" else hunt).append(load(f))
static func any() -> bool: return calm.size() > 0 or hunt.size() > 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; find(); _next = randi() % maxi(calm.size(), 1)
	add_child(_slow); for p in _drums: add_child(p)
	for p: AudioStreamPlayer in [_slow, _drums[0], _drums[1]]: p.bus = "Music"
func _process(dt: float) -> void:
	if M and M.screens.quiet: return          # the opening has its own sound
	_look -= dt
	if _look <= 0.0: _look = 0.2; _left = LINGER if danger() else _left - 0.2; tense = _left > 0.0 and hunt.size() > 0
	_vd = move_toward(_vd, 1.0 if tense else 0.0, dt / (0.4 if tense else 3.5)); _vs = move_toward(_vs, 0.0 if tense else 1.0, dt / (0.9 if tense else 4.0))
	_play_slow(dt); _play_drums()
func _play_slow(dt: float) -> void:
	if calm.is_empty(): return
	if _slow.playing:
		if _vs <= 0.001: _at = _slow.get_playback_position(); _slow.stop()      # it waits, and goes on where it was
	elif _at >= 0.0:
		if not tense: _slow.play(_at); _at = -1.0
	elif not tense:
		_rest -= dt
		if _rest <= 0.0: _slow.stream = calm[_next % calm.size()]; _next += 1; _slow.play(); _rest = randf_range(12.0, 30.0)
	_low = move_toward(_low, under, dt * 0.6); _slow.volume_db = CALM_DB + linear_to_db(maxf(_vs * _vs * _low, 0.0001))
func _play_drums() -> void:
	if hunt.is_empty(): return
	var a := _drums[_on]; var b := _drums[1 - _on]
	if _vd <= 0.001: a.stop(); b.stop(); return
	if not a.playing: a.stream = _pick(); a.play()
	var left := a.stream.get_length() - a.get_playback_position(); var over := clampf(1.0 - left / OVERLAP, 0.0, 1.0)
	if over > 0.0 and not b.playing: b.stream = _pick(); b.play()
	a.volume_db = HUNT_DB + linear_to_db(maxf(_vd * sqrt(1.0 - over), 0.0001)); b.volume_db = HUNT_DB + linear_to_db(maxf(_vd * sqrt(over), 0.0001))
	if over >= 0.99: a.stop(); _on = 1 - _on
func _pick() -> AudioStream:
	var i := randi() % hunt.size()
	if i == _was: i = (i + 1) % hunt.size()
	_was = i; return hunt[i]

## Is he about to attack, in a fight, or about to be attacked?
func danger() -> bool:
	if M == null or M.life == null or M.life.over or M.screens.page in ["title", "loading", "create", "reel", "turn", "chapter", "skip", "end"]: return false
	var L: Lion = M.lion; var at := L.global_position
	if L.hunt.state in [Hunt.HOLD, Hunt.FINISH]: return true
	if M.prides and M.prides.is_inside_tree() and M.prides.hostile(): return true
	if is_instance_valid(L.lock) and L.lock.state < Prey.DYING and L.lock.global_position.distance_to(at) < (90.0 if L.lock.state == Prey.FLEE and L.speed > 6.0 else 55.0): return true
	for c: Cub in M.life.cubs: if c.threat > 0.0 and c.me.global_position.distance_to(at) < 120.0: return true
	var low := L.rig.stalk > 0.5
	for h: Herd in M.herds:
		if h.centre.distance_to(Vector2(at.x, at.z)) > 90.0: continue
		if h is Clan and h.quarry == L or h is Clan and h.mob == L or h.raid != null and h.raid.stage == Raid.ATTACK: return true
		for p in h.members:
			if p.state >= Prey.DYING or p.state == Prey.HELD: continue
			var d := p.global_position.distance_to(at)
			if low and d < 40.0 or p.state == Prey.CHARGE and d < 30.0: return true
	return false
