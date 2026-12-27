extends "res://build_tools/trailer.gd"
## The background of the itch.io page: animals on a ridge at sunrise, all of them at the sides, because the page covers the middle.
##   godot --audio-driver Dummy --path . --script res://build_tools/page_background.gd -- <folder> back
## build_tools/make_background.py colours it.
func back() -> void:
	alone(); king(1, 7.0, 0.27, 1.0); L.pose = 0; var far := 34.0; var at := Vector2(642, -148); light(6.2, 0.0); var E: Environment = M.day.env; var sun: Vector3 = (M.day.sky.get_shader_parameter("sun_dir") as Vector3).normalized(); var fw := Vector2(sun.x, sun.z).normalized(); var rt := Vector2(-fw.y, fw.x); var R := Vector3(rt.x, 0, rt.y); var F := Vector3(fw.x, 0, fw.y)
	for h: Herd in M.herds: h.set_physics_process(false); for p: Prey in h.members: p.set_physics_process(false); p.visible = false
	var line := func(side: float, near := -9.0, wide := 18.0) -> Vector2:      # where the ridge meets the sky, side metres from the middle
		var b := 0.0; var bs := -INF; var c := at - fw * far; var ey: float = M.world.ground(c.x, c.y) + 0.6
		for i in 100: var u := near + i * wide / 100.0; var p: Vector2 = at + fw * u + rt * side * (far + u) / far; var a: float = (M.world.ground(p.x, p.y) - ey) / (far + u); if a > bs: bs = a; b = u
		return at + fw * b + rt * side * (far + b) / far
	stand(L, line.call(4.95), atan2(rt.x, rt.y), 0, -R + Vector3.UP * 0.1); var g := herd_of("giraffe"); var ps: Array = []
	for q in [[-4.85, 1.0, 0.0], [-6.45, 0.55, 1.0]]:
		var p: Prey = g.members[ps.size()]; var w: Vector2 = line.call(q[0]); hold(p, w, atan2(-rt.x, -rt.y) + 0.25 * q[2]); p.rig.alert = 1.0; p.rig.look_at_point = up(w + rt * 12.0, 4.4 if q[2] == 0.0 else 3.4); ps.append(p)
	await frames(130); await grown(); animate(ps, 140); L.set_physics_process(false); E.fog_density *= 0.12; E.glow_intensity *= 0.3
	var c := at - fw * far; var e := up(c, 0.6); var mid := up(at); print("NOTE sun ", sun, " ridge ", mid.y - e.y)
	await shot("back", Vector2i(2560, 1440), e, mid + Vector3.UP * 1.45, 17.6, 0.0, 6)
