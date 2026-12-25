extends SceneTree
## Walks each animal over made-up slopes and measures its feet: godot --headless --script res://build_tools/legs_test.gd
## float = how far a planted foot hangs from its spot; dig = how deep a swinging foot passes through the ground; jerk = roughness of the body's height
const LAND := ["flat", "up", "down", "across", "bumpy"]
var land := "flat"
func h(x: float, z: float) -> float:
	var t := tan(deg_to_rad(18.0))
	match land:
		"up": return -z * t
		"down": return z * t
		"across": return x * t
		"bumpy": return sin(x * 1.1) * 0.13 + sin(z * 0.9 + x * 0.3) * 0.22 + sin(z * 2.3) * 0.05
	return 0.0
func n(x: float, z: float) -> Vector3: return Vector3(h(x - 0.1, z) - h(x + 0.1, z), 0.2, h(x, z - 0.1) - h(x, z + 0.1)).normalized()
func _init() -> void:
	await process_frame; var dt := 1.0 / 60.0; var worst := {}
	for who in ["lion", "cub", "wildebeest", "buffalo", "impala", "warthog"]:
		var big: bool = who in ["lion", "cub"]; var r: Node3D = LionRig.new() if big else PreyRig.new()
		if big: r.ground_probe = func(p: Vector3) -> Dictionary: return {position = Vector3(p.x, h(p.x, p.z), p.z), normal = n(p.x, p.z)}
		else: r.species = who; r.ground = func(x: float, z: float) -> float: return h(x, z)
		root.add_child(r); if who == "cub": r.scale = Vector3.ONE * 0.5; r.size = 0.5
		for sp in [1.2, 3.4, 11.0]:
			if who == "cub" and sp > 5.0: sp = 6.0
			var row := "%-11s %4.1f m/s " % [who, sp]
			for l in LAND:
				land = l; var at := Vector3(0.3, 0, 0); at.y = h(at.x, at.z); r.global_position = at; r.speed = sp; r.reset_pose(); var fl: Array[float] = []; var dig := 0.0; var y1 := 0.0; var y2 := 0.0; var jerk := 0.0; var c := 0
				for i in 60 * 6:
					at.z -= sp * dt; at.y = h(at.x, at.z); r.global_position = at; r.update_rig(dt)
					var g := r.global_transform; var ps: Array = r._pos if big else r.pos; var rs: Array = r._rest if big else r.rest; var y: float = ps[(r._id if big else r.id).spine2].y
					if i > 60:
						jerk += absf(y - 2.0 * y1 + y2); c += 1
						for f in (r._feet if big else r.hooves):
							var tip: int = f.bones[3] if big else f.b[3]; var w: Vector3 = g * (ps[tip] - Vector3(0, rs[tip].y, 0))
							if f.swing: dig = maxf(dig, h(w.x, w.z) - w.y)
							else: fl.append(w.distance_to(f.pos))
					y2 = y1; y1 = y
				fl.sort(); row += "| %s float %4.1f/%4.1f dig %4.1f jerk %3.1f " % [l, fl[int(fl.size() * 0.9)] * 100.0, fl[-1] * 100.0, dig * 100.0, jerk / c * 1000.0]
			print(row)
		r.queue_free()
	quit()
