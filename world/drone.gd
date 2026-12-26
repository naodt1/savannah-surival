class_name Drone
extends Camera3D
## A small camera drone: one key and it rises from beside the lion, free to fly over the whole park; the same key brings it back to him.
## While it flies his story stands still. The sun moves on and the park lives, but nobody ages, goes hungry or is attacked. See Lion.away and Daytime.aloft.
## Another key gives him back his legs: he is played as always, and the drone hangs over him and follows. Then his story goes on.
const LOW := 1.3; const HIGH := 320.0; const RISE := 1.5; const HAZE := 0.0016
var M: Node
var yaw := 0.0; var pitch := -0.2; var fast := 1.0
var _v := Vector3.ZERO; var _t := 0.0; var _zoom := 60.0; var _from := Transform3D.IDENTITY; var _lean := 0.0; var _view: CanvasLayer; var _face: Control; var _hum: AudioStreamPlayer; var _hint := 14.0; var _shade := -1.0; var _pose := 0; var _name := ""; var _named := 0.0
var steer := false; var _off := 22.0; var _off_now := 22.0; var _turn := 0.0; var _was := Basis.IDENTITY; var _at := Vector3.ZERO      # he is played from up here: how far away, and where the drone looks

## Why it cannot start now, or nothing.
static func why_not(m: Node) -> String:
	var L: Lion = m.lion; if m.life == null or m.life.over or m.life.together >= 0.0 or L.held: return "Not now"
	if L.hunt.state != Hunt.NONE or L.springing or not L.is_on_floor(): return "Finish what you are doing first"
	if Crocodile.wet(m.world, L.position): return "Come out of the water first"
	if m.prides.is_inside_tree() and (m.prides.hostile() or m.prides.fight_t > 0.0) or L._stagger > 0.0 or Time.get_ticks_msec() - L.foe_at < 8000: return "Not while you are in danger"
	if m.herds.any(func(h: Herd) -> bool: return h.members.any(func(p: Prey) -> bool: return p.state == Prey.CHARGE and p.position.distance_to(L.position) < 60.0)): return "Not while you are in danger"
	if m.village and m.village.state != Village.CALM and m.village.foe == L: return "Not while you are in danger"
	return ""
func _ready() -> void:
	var L: Lion = M.lion; var c: Camera3D = M.cam; near = 0.06; far = 3400.0; fov = c.fov; _zoom = 60.0; global_transform = c.global_transform; _from = c.global_transform; yaw = c.yaw; pitch = clampf(c.pitch, -0.5, 0.0); process_physics_priority = 10
	c.set_physics_process(false); c.set_process_unhandled_input(false); make_current()
	if steer: _lead()
	else: _rest()
	_hum = AudioStreamPlayer.new(); var s: AudioStreamWAV = load("res://audio/drone.wav"); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate); _hum.stream = s; _hum.bus = "Sounds"; _hum.volume_db = -60.0; add_child(_hum); _hum.play()
	_view = CanvasLayer.new(); _view.layer = 1; add_child(_view); _face = Control.new(); _face.set_anchors_preset(Control.PRESET_FULL_RECT); _face.mouse_filter = Control.MOUSE_FILTER_IGNORE; _view.add_child(_face); _face.draw.connect(_draw_face)
## He lies down where he is, and the drone is free.
func _rest() -> void:
	var L: Lion = M.lion; steer = false; L.held = true; L.lock = null; L.speed = 0.0; _pose = L.pose; L.pose = maxi(L.pose, 1); Lion.away = true; Herd.eye = self; M.world.lion = self; M.day.aloft = true; M.voices.ear = self; _hint = 10.0; _v = Vector3.ZERO
	for h: Herd in M.herds: if h is Clan: h.give_up(120.0)
func _wake() -> void: var L: Lion = M.lion; L.held = false; L.pose = _pose
## He is led from up here. The drone turns to him, and comes nearer if it is far away.
func _lead() -> void:
	steer = true; var L: Lion = M.lion; Lion.away = false; if Herd.eye == self: Herd.eye = null
	M.world.lion = L; M.day.aloft = false; M.voices.ear = null; _at = _middle(); var d := global_position - _at; _was = global_basis; _turn = 0.0; _hint = 10.0; _off_now = d.length(); _off = clampf(_off_now, 14.0, 60.0)
	if _off_now > 8.0: yaw = atan2(d.x, d.z); pitch = clampf(-asin(d.y / _off_now), -1.45, -0.12)
	else: pitch = -0.62
	_zoom = 60.0
func _middle() -> Vector3: return M.lion.global_position + Vector3.UP * 0.9
## Changes between flying and leading him.
func swap() -> void:
	if _t < 0.5 or M.life.over: return
	if not steer: _wake(); _lead(); return
	var no := why_not(M); if no == "": _rest()
	else: M.hud.say(no)
## Everything back as it was. The lion's own camera takes over.
func land() -> void:
	var L: Lion = M.lion; var c: LionCamera = M.cam; _loose(); if not steer: _wake()
	M.world.lion = L; M.day.aloft = false; M.voices.ear = null; c.set_physics_process(true); c.set_process_unhandled_input(true); c._focus = L.global_position + Vector3.UP; c.make_current(); M.hud.visible = M.screens.page == ""; M.drone = null
	set_physics_process(false); set_process(false); Options.apply(M, "shadows"); queue_free()
func _loose() -> void: Lion.away = false; (M.day.env as Environment).fog_density = HAZE * M.day.haze; if Herd.eye == self: Herd.eye = null
func _exit_tree() -> void: _loose()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := fov / 60.0; yaw -= e.relative.x * 0.0024 * k * Options.v.mouse; pitch = clampf(pitch - e.relative.y * 0.0021 * k * Options.v.mouse * (-1.0 if Options.v.flip else 1.0), -1.54, 0.1 if steer else 0.9)
	elif e is InputEventMouseButton and e.pressed:
		if steer: _off = clampf(_off * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1.0), 7.0, 140.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom = maxf(_zoom * 0.92, 14.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom = minf(_zoom * 1.08, 80.0)
func _wish() -> Vector3:
	var w := Vector3(Input.get_axis("left", "right"), 0, Input.get_axis("forward", "back")); w.y = Input.get_action_strength("jump") - Input.get_action_strength("stalk"); return w
## How high the ground, or the water on it, lies under a place.
func _floor(p: Vector3) -> float: return maxf(M.world.ground(p.x, p.z), Savanna.surface(Vector2(p.x, p.z)))
func height() -> float: return global_position.y - _floor(global_position)
func _physics_process(dt: float) -> void:
	_t += dt; _hint -= dt; _named -= dt; var up := height()
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if rs.length() > 0.15: yaw -= rs.x * 1.7 * dt * Options.v.stick; pitch = clampf(pitch - rs.y * 1.2 * dt * Options.v.stick, -1.54, 0.1 if steer else 0.9)
	if steer: _follow(dt, up); return
	var w := _wish(); var b := Basis(Vector3.UP, yaw); var top := lerpf(9.0, 46.0, smoothstep(2.0, 160.0, up)) * (2.8 if Input.is_action_pressed("sprint") else 1.0)
	var go := (b * Vector3(w.x, 0, w.z)).limit_length(1.0) * top + Vector3.UP * w.y * lerpf(5.0, 30.0, smoothstep(2.0, 160.0, up)) * (1.8 if Input.is_action_pressed("sprint") else 1.0)
	if _t < RISE: go = Vector3.UP * 7.0 + b * Vector3(0, 0, 3.0) if w == Vector3.ZERO else go + Vector3.UP * 4.0      # it lifts off by itself
	_v = _v.lerp(go, 1.0 - exp(-(2.6 if go.length() > _v.length() else 3.4) * dt)); var p := global_position; var to := p + _v * dt
	var f := Vector2(to.x, to.z); if not Savanna.inside(f, 14.0): f = Savanna.keep(f, 14.0); to = Vector3(f.x, to.y, f.y)      # the park ends here
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, to + _v.normalized() * 0.5, 3)) if _v.length() > 0.2 else {}
	if r: _v = _v.slide(r.normal) * 0.8; to = p + r.normal * 0.02 + _v * dt
	if up < 7.0:                                               # trunks
		for o: Vector3 in M.world.near(Vector2(to.x, to.z)):
			var q := Vector2(to.x - o.x, to.z - o.y); if o.z < 1.4 and q.length() < o.z + 0.35: q = q.normalized() * (o.z + 0.35); to.x = o.x + q.x; to.z = o.y + q.y
	var g := _floor(to); to.y = clampf(to.y, g + LOW, g + HIGH); if to.y <= g + LOW + 0.01: _v.y = maxf(_v.y, 0.0)
	_show(dt, up, to, w.y, b)
## Over him, wherever he goes.
func _follow(dt: float, up: float) -> void:
	var m := _middle(); _at = _at.lerp(m, 1.0 - exp(-7.0 * dt)) if _at.distance_to(m) < 25.0 else m; _turn = minf(_turn + dt / 1.1, 1.0); _off_now = lerpf(_off_now, _off, 1.0 - exp(-2.4 * dt)); var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var to := _at + b.z * _off_now
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_at, to, 3)); if r and _at.distance_to(r.position) < _off_now: to = _at.lerp(r.position, 0.94)
	to.y = maxf(to.y, _floor(to) + LOW); var p := global_position; if _t < RISE: to = p.lerp(to, 1.0 - exp(-3.5 * dt))      # it lifts off his back
	_v = _v.lerp((to - p) / maxf(dt, 0.001), 1.0 - exp(-5.0 * dt)).limit_length(70.0); _show(dt, up, to, 0.0, Basis(Vector3.UP, yaw))
	var c: LionCamera = M.cam; if _turn < 1.0: global_basis = Basis(_was.get_rotation_quaternion().slerp(Quaternion.from_euler(Vector3(pitch, yaw, 0)), smoothstep(0.0, 1.0, _turn)))
	c.yaw = yaw; c.pitch = clampf(pitch, -0.3, 0.1); c.global_transform = global_transform; c.fov = fov      # his own eyes go where the drone looks, and the signs on the screen fit the picture
func _show(dt: float, up: float, to: Vector3, lift: float, b: Basis) -> void:
	_lean = lerpf(_lean, clampf((b.inverse() * _v).x / 60.0, -0.16, 0.16), 1.0 - exp(-3.0 * dt)); var sway := 0.0025 if Options.v.shake else 0.0
	fov = lerpf(fov, _zoom, 1.0 - exp(-6.0 * dt)); global_transform = Transform3D(Basis.from_euler(Vector3(pitch + sin(_t * 1.3) * sway, yaw + sin(_t * 0.9 + 1.0) * sway, -_lean + sin(_t * 1.1) * sway)), to)
	var s: DirectionalLight3D = M.day.sun; if _shade < 0.0: _shade = s.directional_shadow_max_distance
	(M.day.env as Environment).fog_density = lerpf(HAZE, HAZE * 0.22, smoothstep(12.0, 180.0, up)) * M.day.haze      # from up there one sees far
	s.directional_shadow_max_distance = lerpf(_shade, 260.0, smoothstep(6.0, 90.0, up)); _hum.volume_db = lerpf(_hum.volume_db, -21.0 + 4.0 * clampf(_v.length() / 60.0, 0.0, 1.0), 1.0 - exp(-2.0 * dt)); _hum.pitch_scale = lerpf(_hum.pitch_scale, 1.0 + 0.16 * clampf(_v.length() / 60.0, 0.0, 1.0) + 0.05 * lift, 1.0 - exp(-4.0 * dt))
	if Engine.get_physics_frames() % 15 == 0:
		var here := Vector2(to.x, to.z); var n := ""; var bd := INF
		for q: Array in Savanna.PLACES: var d := here.distance_to(q[1]); if d < q[2] * 1.3 + up * 0.5 and d < bd: bd = d; n = q[0]
		if n != _name: _name = n; _named = 5.0
func _process(_dt: float) -> void:
	if steer and M.life.over: land(); return
	var on: bool = M.screens == null or M.screens.page == ""; _view.visible = on; if on: M.hud.visible = steer; _face.queue_redraw()
func _notification(w: int) -> void: if w in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED] and _view: _view.visible = w == NOTIFICATION_UNPAUSED
## The picture's frame: four corners, how high and how fast, the hour, and where the lion is.
func _draw_face() -> void:
	var v := _face.get_viewport_rect().size; var a := smoothstep(0.4, 1.4, _t); var cream := Color(0.965, 0.925, 0.83, 0.85 * a); var m := 34.0; var l := 46.0
	var text := func(kind: String, sz: int, t: String, at: Vector2, side: float, col: Color) -> void:
		var f := Look.font(kind); var o := at - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x * side, 0); _face.draw_string_outline(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, Color(0, 0, 0, 0.5 * col.a)); _face.draw_string(f, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	if steer:                                                  # what he needs stands there already
		if _hint > 0.0: text.call("ital", 20, "%s fly the drone    %s back to %s    wheel nearer or farther" % [Options.key("steer"), Options.key("drone"), M.life.his_name], Vector2(v.x * 0.5, v.y - m - 18), 0.5, Color(cream, 0.9 * smoothstep(0.0, 1.5, _hint) * a))
		return
	for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var c := Vector2(lerpf(m, v.x - m, k.x), lerpf(m, v.y - m, k.y)); var s := Vector2(1.0 - 2.0 * k.x, 1.0 - 2.0 * k.y); var q := PackedVector2Array([c + Vector2(l * s.x, 0), c, c + Vector2(0, l * s.y)]); _face.draw_polyline(q, Color(0, 0, 0, 0.35 * a), 5.0, true); _face.draw_polyline(q, cream, 2.0, true)
	text.call("head", 24, "Drone", Vector2(m + 22, m + 38), 0.0, cream); text.call("", 20, "%d m up    %d km/h    %s" % [roundi(height()), roundi(_v.length() * 3.6), M.day.label()], Vector2(m + 22, m + 66), 0.0, cream)
	if _name != "" and _named > 0.0: text.call("head", 38, _name, Vector2(v.x * 0.5, 120), 0.5, Color(cream, 0.95 * smoothstep(0.0, 1.0, _named) * a))
	if _hint > 0.0: text.call("ital", 20, "%s %s %s %s fly    %s up    %s down    %s faster    wheel zoom" % [Options.key("forward"), Options.key("left"), Options.key("back"), Options.key("right"), Options.key("jump"), Options.key("stalk"), Options.key("sprint")], Vector2(v.x * 0.5, v.y - m - 46), 0.5, Color(cream, 0.9 * smoothstep(0.0, 1.5, _hint) * a))
	text.call("ital", 20, "%s lead %s from up here    %s back to %s%s" % [Options.key("steer"), M.life.his_name, Options.key("drone"), M.life.his_name, "    %s night eyes" % Options.key("sight") if M.day.dim() else ""], Vector2(v.x * 0.5, v.y - m - 18), 0.5, cream)
	var at: Vector3 = M.lion.global_position + Vector3.UP * 1.9; var far_ := global_position.distance_to(at)      # his paw, over him or at the edge he is behind
	if far_ < 14.0: return
	var p := unproject_position(at); var out := is_position_behind(at); if out: p = v - p
	var box := Rect2(Vector2.ZERO, v).grow(-70.0)
	if out or not box.has_point(p): var d := (p - v * 0.5); if d.length() < 1.0: d = Vector2.DOWN; p = v * 0.5 + d * minf(box.size.x * 0.5 / maxf(absf(d.x), 0.01), box.size.y * 0.5 / maxf(absf(d.y), 0.01))
	Icons.draw(_face, "paw", p, 26.0, Color("f0c070", a), 0.7); text.call("", 17, "%s  %d m" % [M.life.his_name, roundi(far_)], p + Vector2(0, 32), 0.5, cream)
