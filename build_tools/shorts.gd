extends "res://build_tools/trailer.gd"
## Upright films, 1080 x 1920, for short videos: the scenes of trailer.gd with a camera of their own, and a few new ones. build_tools/shorts.py cuts them.
## How much of the width stays, how far the camera turns to him (0 to 1), where on him: forward, up; and metres to the right, so that he stands further left.
const TALL := {
	stalk_front = [0.44, 0.35, 0.5, 0.75], stalk_back = [0.44, 0.45, 0.6, 0.9, 0.7], herd_look = [0.40, 0.0, 0.0, 0.0], chase_side = [0.52, 1.0, 0.65, 0.7], chase_front = [0.50, 0.0, 0.0, 0.0], pounce = [0.52, 0.0, 0.0, 0.0],
	elephant = [0.50, 0.12, 0.0, 1.0], splash = [0.46, 0.9, 0.25, 0.65], shake = [0.46, 0.5, 0.35, 0.8], skyline = [0.44, 0.5, 0.0, 1.0], dance = [0.42, 0.0, 0.0, 0.0], fire_low = [0.55, 0.0, 0.0, 0.0], pride_rest = [0.52, 0.0, 0.0, 0.0], hyenas = [0.36, 0.0, 0.0, 0.0],
	rival_roar = [0.44, 0.0, 0.0, 0.0, 0.32], cub = [0.50, 0.0, 0.0, 0.0], dawn_face = [0.50, 0.0, 0.0, 0.0], kind_0 = [0.47, 0.0, 0.0, 0.0, 0.30], kind_1 = [0.47, 0.0, 0.0, 0.0, 0.30], kind_2 = [0.47, 0.0, 0.0, 0.0, 0.30], kind_3 = [0.47, 0.0, 0.0, 0.0, 0.30], sun_roar = [0.55, 0.0, 0.0, 0.0]}
const SECS := {stalk_front = 3.4, stalk_back = 2.0, herd_look = 3.0, chase_side = 3.2, chase_front = 3.0, pounce = 5.4, kind_0 = 4.2, kind_1 = 4.2, kind_2 = 4.2, kind_3 = 4.2, cub = 3.0, pride_rest = 3.2, hyenas = 4.2, rival_roar = 4.2, splash = 4.0, shake = 2.4, elephant = 5.6, fire_low = 4.4, dance = 3.4, skyline = 4.6, dawn_face = 4.4, sun_roar = 6.2}
var little := false
func small() -> void: little = true
func ready_to_film() -> void: W = Vector2i(360, 640) if little else Vector2i(1080, 1920); every = 2; super()
func film(n: String, secs: float, cam: Callable, each := Callable(), slow := 1.0) -> void:
	var k: Array = TALL.get(n, [0.55, 0.0, 0.0, 0.0])
	var tall := func(e: float, t: float) -> Array:
		var c: Array = cam.call(e, t); c[2] = rad_to_deg(2.0 * atan(tan(deg_to_rad(float(c[2])) * 0.5) * float(k[0]) * 16.0 / 9.0 * 16.0 / 9.0))
		if k[1] > 0.0: c[1] = (c[1] as Vector3).lerp(at3(L) + Vector3(-sin(L.heading), 0, -cos(L.heading)) * float(k[2]) + Vector3.UP * float(k[3]), float(k[1]))
		if k.size() > 4: c[1] += ((c[1] as Vector3) - (c[0] as Vector3)).cross(Vector3.UP).normalized() * float(k[4])
		return c
	if n.begins_with("n_"): tall = cam
	await super.film("v_" + n, SECS.get(n, secs), tall, each, slow)
	if n == "hyenas":      # and from in front, as the cubs see them
		var ps: Array = herd_of("hyena").members.slice(0, 6); var to := Q.global_position; to.y = 0.0
		await super.film("v_hyena_front", 3.4, func(e: float, _t: float) -> Array: var a := at3(ps[0]); var d := to - a; d.y = 0.0; d = d.normalized(); fill(a + d * 2.6 + d.cross(Vector3.UP) * 1.8 + Vector3.UP * 1.9, 0.8, Color(0.62, 0.74, 1.0), 9.0); return [a + d * lerpf(3.3, 2.7, e) + d.cross(Vector3.UP) * 0.5 + Vector3.UP * 0.55, a + Vector3.UP * 0.72, 46.0], each)
func cars() -> void:
	alone(); king(1, 6.0, 0.27, 0.8); L.pose = 0; light(8.6, 0.0); F.set_physics_process(false); var Vs: Visitors = M.visitors; var c: SafariCar = Vs.cars[0]; c.start(Vs.rings[1], 300); C.global_position = c.position + Vector3.UP * 4.0; put(L, c.middle() + c.fwd() * 200.0); L.visible = false; await frames(10)
	for i in 60 * 4: C.global_position = c.position + Vector3.UP * 4.0; await physics_frame
	await film("n_car_calm", 4.4, func(e: float, _t: float) -> Array: var g := c.fwd(); var s := Vector3(g.x, 0, g.y); var z := at3(c); return [z + s * lerpf(8.5, 7.0, e) + s.cross(Vector3.UP) * lerpf(3.4, 2.8, e) + Vector3.UP * 0.9, z + Vector3.UP * 1.25, 46.0])
	# they see him, stand up and take pictures
	var o := c.middle() + c.fwd() * 24.0 + Vector2(-c.fwd().y, c.fwd().x) * 7.0; L.visible = true; put(L, o, c.heading + 2.0); L.pose = 1; L.auto = {x = 0.0}
	for i in 60 * 7: C.global_position = c.position + Vector3.UP * 4.0; await physics_frame
	print("SAY state ", c.state, " speed ", c.speed, " up ", c.crew.filter(func(q: Dictionary) -> bool: return q.up).size(), " of ", c.crew.size())
	await film("n_car_photo", 4.0, func(e: float, _t: float) -> Array: var z := at3(c); var w := at3(L) - z; w.y = 0.0; w = w.normalized(); return [z + w * lerpf(5.6, 4.9, e) + Vector3.UP * 1.7, z + Vector3.UP * 1.75, 44.0])
	L.pose = 0; o = c.middle() - c.fwd() * 16.0; put(L, o, c.heading); c._tired = 1e9; c.scare()
	var run := func(_t := 0.0, _dt := 0.0) -> void: var v := c.middle() - Vector2(L.position.x, L.position.z); L.stamina = 1.0; L.auto = {x = 0.0, y = -1.0, yaw = atan2(-v.x, -v.y), sprint = true, flat = true}
	for i in 60 * 3: run.call(); C.global_position = L.position + Vector3.UP * 4.0; await physics_frame
	print("SAY gap ", c.middle().distance_to(Vector2(L.position.x, L.position.z)), " car ", c.speed, " lion ", L.speed)
	await film("n_car_back", 3.4, func(e: float, _t: float) -> Array: var z := at3(L); var w := at3(c) - z; w.y = 0.0; w = w.normalized(); return [z - w * lerpf(4.6, 4.0, e) + w.cross(Vector3.UP) * 0.7 + Vector3.UP * 1.5, z + w * 7.0 + Vector3.UP * 0.9, 62.0], run)
	put(L, c.middle() - c.fwd() * 9.0, c.heading); L.speed = 14.0
	await film("n_car_front", 3.4, func(e: float, _t: float) -> Array: var g := c.fwd(); var s := Vector3(g.x, 0, g.y); var z := at3(c); return [z + s * lerpf(7.4, 6.4, e) + s.cross(Vector3.UP) * 2.3 + Vector3.UP * 1.3, z.lerp(at3(L), 0.10) - s.cross(Vector3.UP) * 0.5 + Vector3.UP * 1.0, 56.0], run)
	# and he is alone in the dust
	L.auto = {x = 0.0}; await frames(60); L.pose = 1; await frames(150); await grown(); var f := -L.global_basis.z; for i in 14: call_group("dust", "puff", at3(L) + Vector3(randf_range(-3, 3), 0.2, randf_range(-4, 1)), 1.4)
	await film("n_hello", 4.6, func(e: float, _t: float) -> Array: var h: Vector3 = L.rig.head_position(); return [h + f.rotated(Vector3.UP, 0.3) * lerpf(4.2, 3.0, sm(e)) - Vector3.UP * 0.25, h - Vector3.UP * 0.28, 44.0])
