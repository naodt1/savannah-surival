class_name LionCamera
extends Camera3D
## Orbit camera: mouse / right stick to look, wheel to zoom.
var lion: Lion
var yaw := 0.0
var pitch := -0.16
var dist := 4.2
var _dist := 4.2
var _focus := Vector3.ZERO
var _shake := 0.0
var kick := 0.0           # a hard blow: he hits an animal
var _free := 9.0          # seconds since the player last moved the view
var still := false        # the mouse is busy elsewhere
var locked := false       # test runner drives the camera

func _ready() -> void:
	near = 0.05; far = 3400.0; fov = 58.0; _focus = lion.global_position + Vector3.UP
	process_physics_priority = 10

func aim() -> Vector3: return Basis.from_euler(Vector3(pitch + 0.10, yaw, 0)) * Vector3.FORWARD

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e.relative.length() > 1.5: _free = 0.0
		yaw -= e.relative.x * 0.0028 * Options.v.mouse; pitch = clampf(pitch - e.relative.y * 0.0024 * Options.v.mouse * (-1.0 if Options.v.flip else 1.0), -1.25, 0.55)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(dist * 0.9, 1.6)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(dist * 1.1, 14.0)

func _physics_process(dt: float) -> void:
	if locked: return
	var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if rs.length() > 0.15 and not still: _free = 0.0; yaw -= rs.x * 2.6 * dt * Options.v.stick; pitch = clampf(pitch - rs.y * 1.8 * dt * Options.v.stick * (-1.0 if Options.v.flip else 1.0), -1.25, 0.55)
	_free += dt
	if Options.v.follow and lion.lock and is_instance_valid(lion.lock) and lion.hunt.state == Hunt.NONE and _free > 0.7:      # swing round to keep the quarry in view
		var v := lion.lock.position - lion.global_position; var k := smoothstep(0.7, 1.6, _free)
		if v.length() > 2.0: yaw = lerp_angle(yaw, atan2(-v.x, -v.z), 1.0 - exp(-3.6 * k * dt)); pitch = lerpf(pitch, -0.15, 1.0 - exp(-1.2 * k * dt))
	var o := lion.fight.foe                                      # two lions in a fight: a little from the side, so that both can be seen
	if Options.v.follow and is_instance_valid(o) and _free > 0.9 and o.health > 0.0 and lion.lock == null and o.position.distance_to(lion.position) < 9.0 and lion.speed < 5.0:
		var v := o.position - lion.global_position; var a := atan2(-v.x, -v.z); var s := signf(angle_difference(a, yaw)); if s == 0.0: s = 1.0
		var off := angle_difference(a, yaw); var side := 0.95 if lion.fight.busy() else 0.55; var want_y := a + clampf(off, -side - 0.25, side + 0.25) if absf(off) > 0.3 else a + s * 0.4; yaw = lerp_angle(yaw, want_y, 1.0 - exp(-1.7 * smoothstep(0.9, 1.8, _free) * dt))
	var run := clampf(lion.speed / Lion.GALLOP, 0, 1)
	var t := lion.global_position + Vector3.UP * lerpf(1.05, 0.62, maxf(maxf(lion.rig.lie, lion.rig.feed * 0.7), lion.rig.stalk * 0.6)) - lion.global_basis.z * 0.25
	_focus = _focus.lerp(t, 1.0 - exp(-lerpf(9.0, 18.0, run) * dt)) if _focus.distance_to(t) < 6.0 else t
	var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var want := dist * lerpf(1.0, 1.22, run)
	var q := PhysicsRayQueryParameters3D.create(_focus, _focus + b.z * (want + 0.3), 3)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r: want = maxf(_focus.distance_to(r.position) - 0.3, 0.8)
	_dist = lerpf(_dist, want, 1.0 - exp(-(20.0 if want < _dist else 4.0) * dt))
	fov = lerpf(fov, Options.v.wide + 14.0 * run, 1.0 - exp(-3.0 * dt))
	_shake = lion.rig.roar_level() * 0.012 + run * run * 0.003 + kick * 0.035 if Options.v.shake else 0.0; kick = move_toward(kick, 0.0, dt * 2.2)
	var tm := Time.get_ticks_msec() * 0.001
	global_transform = Transform3D(b * Basis.from_euler(Vector3(sin(tm * 37.0), sin(tm * 43.0 + 1.0), 0) * _shake), _focus + b.z * _dist + b.x * 0.18)
	global_position.y = maxf(global_position.y, Savanna.surface(Vector2(global_position.x, global_position.z)) + 0.22)
