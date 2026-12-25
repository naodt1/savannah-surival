class_name Rings
extends Control
## The loading page: a lion walks out the land. His prints go ahead along the bold contours and every ring draws itself
## in ink, from the middle outwards, as fast as the world is really being built.
const N := 9
const STEPS := 300                # points round one ring
const LONG := 2.7                 # how many rings are being drawn at the same time
const STRIDE := 40.0
var part := 0.0                   # how much of the world stands
var still := false                # motion switched off: all of it at once
var shown := 0.0
var t := 0.0
var big := 760.0
var _last := 0
var _gaps: Array[int] = []
var _rings: Array[PackedVector2Array] = []
var _long: PackedFloat32Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in N:
		var q := PackedVector2Array(); var r := big * (0.27 + 0.105 * k); var from := 2.2 + k * 2.4; var way := 1.0 if k % 2 == 0 else -1.0; var far := 0.0
		for i in STEPS + 1:
			var g := from + way * i * TAU / STEPS; q.append(Vector2.from_angle(g) * r * (1.0 + 0.10 * sin(g * 3.0 + k * 0.3) + 0.05 * sin(g * 5.0 + 1.0 + k * 0.5)) * Vector2(1.0, 0.72))
			if i: far += q[i].distance_to(q[i - 1])
		_rings.append(q); _long.append(far)
func _process(dt: float) -> void:
	var now := Time.get_ticks_msec(); if _last: _gaps.append(now - _last)
	_last = now; dt = minf(dt, 0.05); t += dt
	# an even walk; he hurries only when the world is ahead of him, and never quite closes the last ring before it stands
	var goal := 1.0 if part >= 1.0 else minf(part + 0.32, 0.9); shown = 1.0 if still else move_toward(shown, goal, dt * (0.9 if part >= 1.0 else 0.135 + maxf(part - shown, 0.0) * 1.5)); queue_redraw()
func _exit_tree() -> void:
	if "--play" in OS.get_cmdline_user_args() and _gaps.size(): _gaps.sort(); print("RINGS %d pictures, middle gap %d ms, worst %s ms" % [_gaps.size(), _gaps[_gaps.size() / 2], _gaps.slice(-5)])
static func ease_io(x: float) -> float: x = clampf(x, 0.0, 1.0); return x * x * (3.0 - 2.0 * x)
func _draw() -> void:
	draw_set_transform(size * 0.5)
	for k in N:
		var u := (shown * (N - 1 + LONG) - k) / LONG; var f := ease_io(u); if f <= 0.0: continue
		var q := _rings[k]; var bold := k % 4 == 0; var last := f * STEPS; var n := int(last); var pts := q.slice(0, n + 1); var tip := q[n]
		if n < STEPS: tip = q[n].lerp(q[n + 1], last - n); pts.append(tip)
		var glow := 0.0 if u < 1.0 else 0.6 * pow(maxf(sin(t * 2.4 - k * 0.62), 0.0), 6.0)      # once drawn, a slow wave runs outwards
		if pts.size() > 1: draw_polyline(pts, Color(Look.INK.lerp(Look.EARTH, glow), (0.30 if bold else 0.17) + 0.16 * glow), 2.2 if bold else 1.3, true)
		if u < 1.0 and not bold: draw_circle(tip, 3.2, Color(Look.EARTH, 0.85 * smoothstep(0.0, 0.05, u) * smoothstep(1.0, 0.92, u)), true, -1.0, true)
		if bold and not still: _trail(k, f, u)
## Prints left and right of the line, a little ahead of the ink. The older ones are blown away.
func _trail(k: int, f: float, u: float) -> void:
	var q := _rings[k]; var head := f * _long[k] + 26.0; var gone := 1.0 if k == N - 1 else 1.0 - smoothstep(1.0, 1.5, u); if gone <= 0.0: return
	for j in range(maxi(int((head - 620.0) / STRIDE), 0), int(minf(head, _long[k] - 10.0) / STRIDE) + 1):
		var s := j * STRIDE; var old := (head - s) / STRIDE; if old < 0.0: continue
		var x := clampf(s / _long[k], 0.0, 1.0) * STEPS; var i := mini(int(x), STEPS - 1); var way := (q[i + 1] - q[i]).normalized(); var at := q[i].lerp(q[i + 1], x - i) + way.orthogonal() * (11.0 if j % 2 else -11.0)
		var fresh := smoothstep(0.0, 0.6, old); paw(at, way.angle() + PI * 0.5, lerpf(14.0, 11.0, fresh), Color(Look.EARTH, 0.9 * fresh * gone * smoothstep(620.0, 260.0, head - s)))
func paw(at: Vector2, turn: float, s: float, col: Color) -> void:
	if col.a <= 0.01: return
	draw_set_transform(size * 0.5 + at, turn, Vector2.ONE * s / 10.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -2.6), Vector2(3.4, -0.6), Vector2(5.6, 3.4), Vector2(4.4, 6.2), Vector2(1.8, 5.6), Vector2(0, 6.4), Vector2(-1.8, 5.6), Vector2(-4.4, 6.2), Vector2(-5.6, 3.4), Vector2(-3.4, -0.6)]), col)
	for d: Vector2 in [Vector2(-6.4, -2.2), Vector2(-2.5, -6.6), Vector2(2.5, -6.6), Vector2(6.4, -2.2)]: draw_circle(d, 2.2, col, true, -1.0, true)
	draw_set_transform(size * 0.5)
