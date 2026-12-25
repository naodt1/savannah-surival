extends SceneTree
## How far the lion's legs fold and stretch on slopes: godot --headless --script res://build_tools/fold_test.gd
## knee = how high the knee or elbow rises above the hip or shoulder joint (cm, along the body's own up, minus is below); fold = shortest leg, reach = longest, in % of its full length;
## high = most air under a swinging paw (cm); crouch = how far the body sinks (cm); snap = fastest turn of a shin or forearm (degrees per frame)
var a := 0.0; var cross := false; var bump := false
func h(x: float, z: float) -> float: return (sin(x * 1.1) * 0.13 + sin(z * 0.9 + x * 0.3) * 0.22 + sin(z * 2.3) * 0.05) if bump else (x if cross else -z) * tan(deg_to_rad(a))
func n(x: float, z: float) -> Vector3: return Vector3(h(x - 0.1, z) - h(x + 0.1, z), 0.2, h(x, z - 0.1) - h(x, z + 0.1)).normalized()
func _init() -> void:
	await process_frame; var dt := 1.0 / 60.0
	for who in [1.0, 0.5]:
		var r := LionRig.new(); r.ground_probe = func(p: Vector3) -> Dictionary: return {position = Vector3(p.x, h(p.x, p.z), p.z), normal = n(p.x, p.z)}
		root.add_child(r); r.scale = Vector3.ONE * who; r.size = who
		for sp: float in [1.2, 3.4, 11.0]:
			if who < 1.0 and sp > 5.0: sp = 6.0
			for l in ["flat", "up 14", "up 24", "down 14", "down 24", "across 24", "bumpy"]:
				var q: PackedStringArray = l.split(" "); a = 0.0 if q.size() < 2 else float(q[1]) * (-1.0 if q[0] == "down" else 1.0); cross = q[0] == "across"; bump = q[0] == "bumpy"
				var at := Vector3(0.3, 0, 0); at.y = h(at.x, at.z); r.global_position = at; r.speed = sp; r.reset_pose(); r._sink = 0.0; var sink := 0.0; var out := {}; var was := {}
				for k in ["hind", "fore"]: out[k] = [-99.0, 9.0, 0.0, 0.0, 0.0]
				for i in 60 * 6:
					at.z -= sp * dt; at.y = h(at.x, at.z); r.global_position = at; r.update_rig(dt); if i < 60: continue
					sink = maxf(sink, r._sink); var j := 0
					for f in r._feet:
						var o: Array = out["fore" if f.fore else "hind"]; var b: Array = f.bones; var hip: Vector3 = r._pos[b[0]]; var knee: Vector3 = r._pos[b[1]]; var ank: Vector3 = r._pos[b[2]]
						o[0] = maxf(o[0], (knee - hip).dot(r._bas[r._id.chest if f.fore else r._id.pelvis].y) * 100.0); var full: float = hip.distance_to(ank) / (float(f.l1) + float(f.l2)); o[1] = minf(o[1], full); o[2] = maxf(o[2], full)
						if f.swing: o[3] = maxf(o[3], (f.pos.y - h(f.pos.x, f.pos.z)) * 100.0)
						var dir := (ank - knee).normalized(); if was.has(j): o[4] = maxf(o[4], rad_to_deg(dir.angle_to(was[j])))
						was[j] = dir; j += 1
				var row := "%.1f %4.1f m/s %-10s crouch %4.1f " % [who, sp, l, sink * 100.0]
				for k in out: row += "| %s knee %5.1f fold %2.0f reach %3.0f high %4.1f snap %4.1f " % [k, out[k][0], out[k][1] * 100.0, out[k][2] * 100.0, out[k][3], out[k][4]]
				print(row)
		r.queue_free()
	quit()
