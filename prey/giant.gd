class_name Giant
extends Prey
## One elephant or rhino. Grown ones face a lion down; the young run to their mothers.
var bluff := false                # a warning: stops short
var _blow := 0.0                  # seconds the trunk stays up
const LONG := {elephant = 2.7, rhino = 1.95}      # from the middle of the body to tusk or horn
func go(at: Lion, warn: bool) -> void:
	state = CHARGE; foe = at; bluff = warn; _timer = 7.0; rig.graze = 0.0; _voice.play(); _blow = 1.6
func think(dt: float, lions: Array[Lion]) -> void:
	if state >= HELD: rig.trunk_up = 0.0; super.think(dt, lions); return
	var g := herd as Giants; _timer -= dt; _blow -= dt; rig.alert = 0.0; rig.struggle = 0.0; rig.look_at_point = Vector3.INF; rig.trunk_up = 1.0 if _blow > 0.0 else 0.0
	var want := Vector2.ZERO; var goal := 0.0; aware = g.anger; var l := g.near
	if l != null and not is_instance_valid(l): l = null
	if state == CHARGE:
		if not is_instance_valid(foe) or foe.health <= 0.0: state = ALERT; _timer = 2.0
		else:
			var lp := Vector2(foe.position.x, foe.position.z); var v := lp - p2(); var d := v.length(); var s := scale.x; var tip := p2() + fwd() * float(LONG[kind]) * s
			want = (v + Vector2(foe.velocity.x, foe.velocity.z) * clampf(d / 16.0, 0.0, 0.6)).normalized(); goal = float(k.top) * lerpf(0.16, 1.0, smoothstep(0.35, 0.9, want.dot(fwd()))); rig.alert = 1.0; rig.look_at_point = foe.position + Vector3.UP * 0.5
			if bluff and d < 5.5 + float(LONG[kind]) * s: state = ALERT; _timer = 3.0; g.anger = maxf(g.anger, 0.5); say()
			elif (speed > 2.0 or d < float(LONG[kind]) * s + 0.6 and want.dot(fwd()) > 0.75) and tip.distance_to(lp) < 1.4 * s and foe.position.y - position.y < 2.0:
				foe.knocked(Vector3(fwd().x, 0, fwd().y) * (6.0 + speed * 0.55), 0.34 if kind == "elephant" else 0.27, "horn"); say(); rig.strike = 0.0 if kind == "elephant" else -1.0; state = ALERT; _timer = 4.0; g.anger = 0.45
			elif _timer <= 0.0 or d > 55.0 or d < 9.0 and speed > 3.5 and want.dot(fwd()) < -0.1: state = ALERT; _timer = 2.5; g.anger = minf(g.anger, 0.6)
	elif young and g.anger > 0.12 and l != null:                       # behind the nearest grown one, on the side away from him
		state = ALERT; rig.graze = 0.0; var m: Prey = null; var bd := INF
		for o in g.members: if o != self and o.alive() and not (o as Giant).young and o.p2().distance_to(p2()) < bd: bd = o.p2().distance_to(p2()); m = o
		if m: var to := m.p2() + (m.p2() - Vector2(l.position.x, l.position.z)).normalized() * 2.6 - p2(); if to.length() > 1.0: want = to.normalized(); goal = float(k.top) * (0.85 if to.length() > 5.0 else 0.35)
		rig.alert = 1.0
	elif g.anger > 0.12 and l != null and g.gap < 60.0:
		state = ALERT; rig.graze = 0.0; rig.alert = 1.0; rig.look_at_point = l.position + Vector3.UP * 0.7; var in2 := g.centre - p2()
		if g.members.size() > 2 and in2.length() > 7.0 and g.guard != self: want = in2.normalized(); goal = 1.8
		else: want = (Vector2(l.position.x, l.position.z) - p2()).normalized() * 0.01
	else:
		state = GRAZE; goal = _feed(dt); want = _way
		if randf() < dt * 0.012 and kind == "elephant" and not young: _rumble()
	if want.length() > 0.1:
		if _tick % 3 == 0: _steer = herd.steer(self, want)
		want = want.normalized() + _steer * (0.25 if state == CHARGE and foe != null and is_instance_valid(foe) and foe.position.distance_to(position) < 11.0 else 1.0)
	_move(dt, want, goal); _animate(dt)
var _low: AudioStreamPlayer3D
## Elephants keep in touch with a deep rumble.
func _rumble() -> void:
	if herd.cam_dist(position) > 70.0: return
	if _low == null: _low = AudioStreamPlayer3D.new(); _low.stream = load("res://audio/rumble.wav"); _low.unit_size = 9.0; _low.position.y = 1.5; add_child(_low)
	_low.pitch_scale = randf_range(0.9, 1.1); _low.play()
