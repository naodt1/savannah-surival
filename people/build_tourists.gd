extends SceneTree
## Makes the tourists from Microsoft's Rocketbox avatars (MIT): godot --headless --path . --script res://people/build_tourists.gd -- <folder with the fbx files>
## One scene for each person, and two sets of movements that all of them share.
const WHO := {Female_Adult_01 = "f001", Female_Adult_04 = "f004", Female_Adult_08 = "f008", Female_Adult_17 = "f006", Male_Adult_01 = "m002", Male_Adult_05 = "m009", Male_Adult_12 = "m007", Male_Adult_14 = "m012"}
const MOVES := {stand = "idle_neutral_01", look = "idle_look_around_01", walk = "walk_neutral_01", run = "run_neutral_01", ride = "sit_chair_idle_neutral_01", talk = "gestic_talk_neutral_01"}
const DIR := "res://people/tourists/"
var from := ""
func _init() -> void:
	from = OS.get_cmdline_user_args()[0] + "/"
	for w: String in WHO: person(w, WHO[w])
	for g in ["m", "f"]:
		var lib := AnimationLibrary.new(); var all := MOVES.duplicate(); all.phone = "cell_phone_talk_01" if g == "m" else "cell_phone_textmessage"
		for k: String in all: lib.add_animation(k, move(from + "%s_%s.max.fbx" % [g, all[k]], k))
		ResourceSaver.save(lib, DIR + "moves_%s.res" % g, ResourceSaver.FLAG_COMPRESS)
	quit()
func read(f: String) -> Node:
	var d := FBXDocument.new(); var s := FBXState.new(); d.append_from_file(f, s); return d.generate_scene(s, 30.0)
func find(n: Node, c: String) -> Node: return n.find_children("*", c, true, false)[0]
func person(w: String, tex: String) -> void:
	var n := read(from + w + ".fbx"); var sk: Skeleton3D = find(n, "Skeleton3D"); var mi: MeshInstance3D = find(n, "MeshInstance3D"); var im := ImporterMesh.new(); var old: ArrayMesh = mi.mesh
	for i in old.get_surface_count():
		var part: String = old.surface_get_material(i).resource_name.get_slice("_", 1); var m := StandardMaterial3D.new(); m.roughness = 0.62 if part == "head" else 0.86; m.metallic_specular = 0.35; m.resource_name = part
		var f := DIR + "%s_%s.%s" % [tex, part, "png" if part == "opacity" else "jpg"]; m.albedo_texture = load(f); m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if part == "opacity": m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; m.alpha_scissor_threshold = 0.4; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, old.surface_get_arrays(i), [], {}, m, part, old.surface_get_format(i))
	im.generate_lods(25.0, 60.0, []); var top := Node3D.new(); top.name = w; var turn := Node3D.new(); turn.name = "Turn"; turn.rotation.y = PI; top.add_child(turn); turn.owner = top
	var s2: Skeleton3D = sk.duplicate(0); for c in s2.get_children(): s2.remove_child(c); c.free()
	s2.name = "Skeleton"; turn.add_child(s2); s2.owner = top; var m2 := MeshInstance3D.new(); m2.name = "Body"; m2.mesh = im.get_mesh(); m2.skin = mi.skin; s2.add_child(m2); m2.owner = top; m2.skeleton = NodePath("..")
	var a := AnimationPlayer.new(); a.name = "Moves"; turn.add_child(a); a.owner = top; a.add_animation_library("", AnimationLibrary.new())
	var p := PackedScene.new(); p.pack(top); print(w, " ", mi.get_aabb().size, " ", ResourceSaver.save(p, DIR + w.to_lower() + ".scn", ResourceSaver.FLAG_COMPRESS)); n.free(); top.free()
## Only the bones that people have, turning only; the hips also move. The face keeps still.
func move(f: String, k: String) -> Animation:
	var have := []; var n := read(f); var ap: AnimationPlayer = find(n, "AnimationPlayer"); var src := ap.get_animation(ap.get_animation_list()[0]); var a := Animation.new(); a.length = src.length; a.loop_mode = Animation.LOOP_LINEAR
	for t in src.get_track_count():
		var bone := String(src.track_get_path(t).get_concatenated_subnames()); var type := src.track_get_type(t)
		if not body(bone): continue
		if type != Animation.TYPE_ROTATION_3D and not (type == Animation.TYPE_POSITION_3D and bone == "Bip01"): continue
		if type == Animation.TYPE_ROTATION_3D: have.append(bone)
		var u := a.add_track(type); a.track_set_path(u, NodePath("Skeleton:" + bone))
		if type == Animation.TYPE_POSITION_3D: a.track_set_interpolation_type(u, Animation.INTERPOLATION_LINEAR)
		var step := 1.0 / 15.0; var c := int(ceil(src.length / step))
		for i in c + 1:
			var at := minf(i * step, src.length)
			if type == Animation.TYPE_ROTATION_3D: a.rotation_track_insert_key(u, at, src.rotation_track_interpolate(t, at))
			else:
				var p := src.position_track_interpolate(t, at); a.position_track_insert_key(u, at, Vector3(p.x, p.y, 0.0))      # they walk on the spot; the game moves them
		if type == Animation.TYPE_POSITION_3D: print(f.get_file(), " ", snappedf(src.length, 0.01), " s, ", a.get_track_count(), ", hips ", src.position_track_interpolate(t, 0.0), " -> ", src.position_track_interpolate(t, src.length))
	var sk: Skeleton3D = find(n, "Skeleton3D")           # what stands still the whole time has no track in the file: its first pose is the one to keep
	for i in sk.get_bone_count():
		var bone := sk.get_bone_name(i); if not body(bone) or bone in have: continue
		var u := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(u, NodePath("Skeleton:" + bone)); a.rotation_track_insert_key(u, 0.0, sk.get_bone_rest(i).basis.get_rotation_quaternion())
	a.optimize(0.004, 0.004, 3); n.free(); return a
func body(b: String) -> bool: return not b.ends_with("Nub") and (b in ["Bip01", "Bip01 Pelvis", "Bip01 Neck", "Bip01 Head"] or b.contains("Spine") or b.contains(" L ") or b.contains(" R "))
