class_name Savanna
extends Node3D
## Generated savanna: terrain with a dry riverbed, streaming grass, acacias, rock hills and the last waterhole.
static var daylight := 1.0             # 0 night .. 1 day, set by Daytime
const SIZE := 1440.0
const TILE := 48                        # quads along one terrain tile
const STEP := 2.0
const POND := Vector2(26, -44)
## Everywhere there is water: x, z, how wide (1 = the first waterhole). Levels are worked out from the land around.
const WATER := [[26.0, -44.0, 1.0], [320.0, 70.0, 3.4], [0.0, 345.0, 1.3], [0.0, -430.0, 1.5], [-420.0, 60.0, 1.7]]
static var pools: Array[Vector4] = [Vector4(26, -44, 0, 1.0)]      # x, z, ground level at the bank, width
## Named places: name, centre, radius, what to know.
const PLACES := [
	["Simba Kopje", Vector2(-50, 28), 16.0, "The den. Meat keeps here and cubs are safe."],
	["The Last Pool", Vector2(26, -44), 26.0, "Water in the driest month, and crocodiles."],
	["Ziwa Kubwa", Vector2(320, 70), 78.0, "The great lake. Herds come down to drink at dusk."],
	["Pool of Reeds", Vector2(52, 345), 34.0, "A quiet bend of the sand river."],
	["Northern Pool", Vector2(20, -430), 36.0, "Buffalo country."],
	["Mbuyu Grove", Vector2(-340, 330), 70.0, "Baobabs older than any pride."],
	["Miombo Wood", Vector2(-370, -270), 120.0, "Deep shade. Good cover for a hunter."],
	["The Short Grass", Vector2(300, -330), 130.0, "Open plain. Everything sees everything."],
	["Vulture Rocks", Vector2(470, -110), 34.0, "The highest rocks in the east."],
	["Fisi Hollow", Vector2(-112, -98), 28.0, "The hyena clan rests among these stones."],
	["Western Water", Vector2(-420, 60), 40.0, "A far pool under the hills."],
	["Southern Kopjes", Vector2(260, 420), 44.0, "Leopards live among the rocks and trees."],
]
const CELL := 9.0
const DEN := Vector2(-50, 28)          # the lions' cave, dug into the hillside behind it
const DEN_OUT := Vector2(0.872, -0.489) # which way it opens
const DEN_FLOOR := 4.8
const RANGE := 6
var lion: Node3D
var _n := FastNoiseLite.new(); var _n2 := FastNoiseLite.new(); var _patch := FastNoiseLite.new()
var _cells := {}
var _tuft: ArrayMesh
var _grass_mat: ShaderMaterial
var _queue: Array[Vector2i] = []
var _last := Vector2i(9999, 0)
var _hm := PackedFloat32Array()
var obstacles: Array[Vector3] = []      # x, z, radius of every trunk and boulder
var _wide := FastNoiseLite.new()
## Distance to the nearest water's middle, measured as if every pool were the size of the first.
static func pool_at(p: Vector2) -> Vector4:
	var best := pools[0]; var bd := INF
	for q in pools: var d := Vector2(q.x, q.y).distance_to(p) / q.w; if d < bd: bd = d; best = q
	return best
static func pool_dist(p: Vector2) -> float:
	var bd := INF
	for q in pools: bd = minf(bd, Vector2(q.x, q.y).distance_to(p) / q.w)
	return bd
static func inside(p: Vector2, margin: float) -> bool: return maxf(absf(p.x), absf(p.y)) < EDGE - margin
## 0 open plain .. 1 woodland
func wood(p: Vector2) -> float:
	var w := smoothstep(0.05, 0.45, _wide.get_noise_2d(p.x * 1.4 + 900.0, p.y * 1.4)) * 0.7
	return clampf(maxf(w, smoothstep(150.0, 60.0, p.distance_to(Vector2(-370, -270)))) - smoothstep(190.0, 90.0, p.distance_to(Vector2(300, -330))), 0.0, 1.0)
func add_obstacle(o: Vector3) -> void:
	obstacles.append(o); var c := Vector2i(floori(o.x / 16.0), floori(o.y / 16.0))
	for i in 9:
		var k := c + Vector2i(i % 3 - 1, i / 3 - 1)
		if not _near.has(k): _near[k] = []
		_near[k].append(o)
func is_free(p: Vector2, gap: float) -> bool:
	for o: Vector3 in near(p): if Vector2(o.x, o.y).distance_to(p) < gap + o.z: return false
	return true
func _levels() -> void:
	pools.clear()
	for w in WATER:
		var c := Vector2(w[0], w[1]); if absf(c.y) > 300.0: c.x = river_x(c.y)
		var low := 0.0
		if c != POND:
			var rim: Array[float] = []      # the level most of the bank can hold
			for i in 16: var p: Vector2 = c + Vector2.from_angle(i * TAU / 16.0) * 27.0 * float(w[2]); rim.append(_land(p.x, p.y))
			rim.sort(); low = rim[4] - 0.4
		pools.append(Vector4(c.x, c.y, low, w[2]))

func height(x: float, z: float) -> float:
	var h := _land(x, z); var p := Vector2(x, z)
	for q in pools:
		var d := Vector2(q.x, q.y).distance_to(p) / q.w
		if d < 32.0: h = lerpf(q.z - 1.9, h, smoothstep(5.0, 26.0, d + _n2.get_noise_2d(x * 2.0, z * 2.0) * 3.0))
		if q.w > 1.0 and d < 44.0: h = lerpf(h, maxf(h, q.z - 0.9), smoothstep(10.0, 15.0, d) * (1.0 - smoothstep(31.0, 44.0, d)))      # banks hold the water in
	return h
## The land before the water was dug into it.
func _land(x: float, z: float) -> float:
	var h := _n.get_noise_2d(x, z) * 5.5 + _n2.get_noise_2d(x, z) * 0.35
	h *= smoothstep(4.0, 40.0, Vector2(x, z).length()) * 0.85 + 0.15
	h += smoothstep(170.0, 420.0, Vector2(x, z).length()) * _wide.get_noise_2d(x, z) * 26.0
	h -= 1.5 * (1.0 - smoothstep(4.0, 12.0, river(x, z))) * (1.0 - smoothstep(600.0, 680.0, absf(z)))
	if x > -100.0 and x < -20.0 and z > -5.0 and z < 72.0:
		var p := Vector2(x, z); var hill := p.distance_to(DEN - DEN_OUT * 15.0)
		h += 12.5 * smoothstep(33.0, 3.0, hill)
		h = lerpf(DEN_FLOOR, h, smoothstep(5.0, 10.0, (p - DEN - DEN_OUT * 1.0).length()))
	return h + pow(smoothstep(600.0, 722.0, maxf(absf(x), absf(z)) + _wide.get_noise_2d(x * 3.0, z * 3.0) * 40.0), 2.0) * 52.0
## The dry river winds from hill to hill; the waterhole is its last pool.
func river_x(z: float) -> float: return POND.x + 30.0 * sin((z - POND.y) * 0.019) + 8.0 * sin((z - POND.y) * 0.047)
func river(x: float, z: float) -> float: return absf(x - river_x(z)) * 0.88
var _near := {}
## Obstacles within about 16 m, looked up by cell.
func near(p: Vector2) -> Array: return _near.get(Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)), [])
## Height of the drawn ground (the triangles, not the noise), cheap enough for a whole herd's hooves.
func ground(x: float, z: float) -> float:
	var n := int(SIZE / STEP) + 1
	var gx := clampf((x + SIZE / 2) / STEP, 0.0, n - 1.001); var gz := clampf((z + SIZE / 2) / STEP, 0.0, n - 1.001)
	var i := int(gx); var j := int(gz); var fx := gx - i; var fz := gz - j; var a := j * n + i
	var b := _hm[a + 1]; var c := _hm[a + n]
	if fx + fz < 1.0: return _hm[a] * (1.0 - fx - fz) + b * fx + c * fz
	return _hm[a + n + 1] * (fx + fz - 1.0) + c * (1.0 - fx) + b * (1.0 - fz)
## Sideways push that takes a runner around trunks, boulders and the water.
func avoid(p: Vector2, want: Vector2, speed: float) -> Vector2:
	var s := Vector2.ZERO; var w := want.normalized(); var look := 3.0 + speed * 0.8
	for o: Vector3 in near(p):
		var q := Vector2(o.x, o.y) - p; var a := q.dot(w)
		if a < -0.5 or a > look: continue
		var side := q - w * a; var clear: float = o.z + 0.9; var l := side.length()
		if l < clear: s -= (side / l if l > 0.05 else Vector2(-w.y, w.x)) * (1.0 - l / clear) * 2.0 * (1.3 - a / look)
	var w0 := pool_at(p); var q := (p - Vector2(w0.x, w0.y)) / w0.w
	if q.length() < 15.0: s += q.normalized() * (15.0 - q.length()) * 0.35 + Vector2(-q.y, q.x).normalized() * signf(Vector2(-q.y, q.x).dot(w)) * 0.5
	return s
func cover(x: float, z: float) -> float: return clampf(smoothstep(0.02, 0.35, _patch.get_noise_2d(x, z)) + lush(x, z) * 0.6, 0.0, 1.0)
func lush(x: float, z: float) -> float: var r := river(x, z); return maxf(smoothstep(30.0, 9.0, pool_dist(Vector2(x, z))), 0.62 * smoothstep(22.0, 9.0, r) * smoothstep(4.0, 7.5, r))
func normal(x: float, z: float) -> Vector3: return Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.0, height(x, z - 0.5) - height(x, z + 0.5)).normalized()

func _ready() -> void:
	seed(11)
	_n.seed = 4; _n.frequency = 0.011; _n.fractal_octaves = 3
	_n2.seed = 9; _n2.frequency = 0.09; _n2.fractal_octaves = 2
	_patch.seed = 21; _patch.frequency = 0.035
	_wide.seed = 31; _wide.frequency = 0.0030; _wide.fractal_octaves = 2; _levels()
	await _terrain()
	for f: Callable in [_walls, _water, _trees, _rocks, _den, _make_tuft]: await f.call(); await _breathe()
	var fl := Flora.new(); fl.world = self; add_child(fl); await fl.grow(); await _far_trees(); built = true
## With a page in front of it the land is made in small steps. Nothing else may use the shared randf() meanwhile, or the land would differ.
var gently := false; var built := false; signal rest; var _since := 0
func _breathe() -> void:
	if gently and Time.get_ticks_msec() - _since > 24: rest.emit(); await get_tree().process_frame; _since = Time.get_ticks_msec()
func _finish(job: int) -> void:
	while gently and not WorkerThreadPool.is_group_task_completed(job): await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job); _since = Time.get_ticks_msec()

## Heights and ground colours are worked out on all processor cores, then cut into tiles with a coarse version for far away.
func _terrain() -> void:
	var n := int(SIZE / STEP) + 1; var rows: Array = []; rows.resize(n); var tints: Array = []; tints.resize(n)
	var job := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var h := PackedFloat32Array(); h.resize(n); var c := PackedColorArray(); c.resize(n); var z := j * STEP - SIZE / 2
		for i in n:
			var x := i * STEP - SIZE / 2; var p := Vector2(x, z); h[i] = height(x, z)
			c[i] = Color(_patch.get_noise_2d(x, z) * 0.5 + 0.5, lush(x, z), smoothstep(10.5, 6.0, pool_dist(p)), maxf(smoothstep(6.8, 3.6, river(x, z) + _n2.get_noise_2d(x * 3.0, z * 3.0) * 1.5), 0.8 * smoothstep(8.5, 5.0, p.distance_to(DEN + DEN_OUT * 1.5) + _n2.get_noise_2d(x * 3.0, z * 3.0) * 2.0)))
		rows[j] = h; tints[j] = c, n, -1, true)
	await _finish(job)
	var hm := PackedFloat32Array(); var col := PackedColorArray()
	for j in n: hm.append_array(rows[j]); col.append_array(tints[j])
	_hm = hm; var tiles := (n - 1) / TILE; var done: Array = []; done.resize(tiles * tiles)
	job = WorkerThreadPool.add_group_task(func(k: int) -> void: done[k] = [_tile(k % tiles, k / tiles, n, hm, col, 1), _tile(k % tiles, k / tiles, n, hm, col, 4)], tiles * tiles, -1, true)
	await _finish(job)
	var mat := _shader("ground"); var w := TILE * STEP
	for k in done.size():
		for l in 2:
			var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done[k][l]); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = Vector3((k % tiles + 0.5) * w - SIZE / 2, 0, (k / tiles + 0.5) * w - SIZE / 2)
			if l == 0: mi.visibility_range_end = 240.0
			else: mi.visibility_range_begin = 240.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		await _breathe()
	var sb := StaticBody3D.new(); sb.collision_layer = 1; var cs := CollisionShape3D.new(); var hs := HeightMapShape3D.new(); hs.map_width = n; hs.map_depth = n; hs.map_data = hm
	cs.shape = hs; cs.scale = Vector3(STEP, 1, STEP); sb.add_child(cs); add_child(sb)
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)      # one pixel per ground point: the map is drawn from these two
	for j in n:
		for i in n: img.set_pixel(i, j, col[j * n + i])
		await _breathe()
	map_paint = ImageTexture.create_from_image(img); map_height = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, hm.to_byte_array()))
var map_paint: ImageTexture; var map_height: ImageTexture
func _tile(tx: int, tz: int, n: int, hm: PackedFloat32Array, col: PackedColorArray, st: int) -> Array:
	var q := TILE / st; var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array(); var half := TILE * STEP * 0.5; var e := q + 3
	for j in range(-1, q + 2):
		for i in range(-1, q + 2):                                 # one extra ring hangs down as a skirt and hides the seams
			var a := clampi(i, 0, q); var b := clampi(j, 0, q); var gi := tx * TILE + a * st; var gj := tz * TILE + b * st; var o := gj * n + gi
			var skirt := a != i or b != j
			v.append(Vector3(a * st * STEP - half, hm[o] - (1.6 * st if skirt else 0.0), b * st * STEP - half)); c.append(col[o])
			var l := maxi(gi - 1, 0); var r := mini(gi + 1, n - 1); var u := maxi(gj - 1, 0); var d := mini(gj + 1, n - 1)
			nn.append(Vector3((hm[gj * n + l] - hm[gj * n + r]) / ((r - l) * STEP), 1.0, (hm[u * n + gi] - hm[d * n + gi]) / ((d - u) * STEP)).normalized())
			if i <= q and j <= q: var k := (j + 1) * e + i + 1; ix.append_array([k, k + 1, k + e, k + 1, k + e + 1, k + e])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = ix; return arr

## The land ends behind the hilltops: solid walls just below the crest keep everyone in.
const EDGE := 690.0
func _walls() -> void:
	var b := StaticBody3D.new(); b.collision_layer = 2; add_child(b)
	for i in 4:
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); var d := Vector2.from_angle(i * PI / 2.0); s.size = Vector3(20.0 if i % 2 == 0 else 1500.0, 400.0, 1500.0 if i % 2 == 0 else 20.0); c.shape = s; c.position = Vector3(d.x, 0, d.y) * (EDGE + 10.0); b.add_child(c)
func _shader(nm: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://world/%s.gdshader" % nm); return m

func _water() -> void:
	var mat := _shader("water")
	for q in pools:
		var p := PlaneMesh.new(); p.size = Vector2(44, 44) * q.w; p.subdivide_width = 1
		var mi := MeshInstance3D.new(); mi.mesh = p; mi.position = Vector3(q.x, q.z - 1.38, q.y); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

# ---------------------------------------------------------------- acacias
func _tube(st: SurfaceTool, pts: Array, radii: Array) -> void:
	var seg := 9
	for i in pts.size() - 1:
		for j in seg:
			var q := []
			for o in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var d: Vector3 = (pts[mini(o[0] + 1, pts.size() - 1)] - pts[maxi(o[0] - 1, 0)]).normalized(); var s := d.cross(Vector3(0.31, 0.1, 0.95)).normalized(); var u := s.cross(d); var a: float = TAU * o[1] / seg
				var e := s * cos(a) + u * sin(a); q.append([pts[o[0]] + e * radii[o[0]] * (1.0 + 0.12 * sin(a * 3.0 + o[0])), e, Vector2(float(o[1]) / seg * 2.0, o[0] * 0.7)])
			for k in [0, 1, 2, 0, 2, 3]: st.set_normal(q[k][1]); st.set_uv(q[k][2]); st.add_vertex(q[k][0])
## far 0: every leaf. 1: from a hundred metres. 2: a shape on the horizon, a few dozen triangles.
func _acacia(sd: int, far := 0) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = sd
	var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES); var leaf := SurfaceTool.new(); leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := r.randf_range(4.6, 6.4); var fork := Vector3(r.randf_range(-0.3, 0.3), H * 0.34, r.randf_range(-0.3, 0.3)); _forks[sd] = fork
	_tube(wood, [Vector3(0, -0.6, 0), Vector3(0.03, 0.3, 0), fork * 0.6, fork], [0.42, 0.29, 0.23, 0.21])
	var tips: Array[Vector3] = []
	var nb := r.randi_range(4, 6)
	for i in nb:
		var a := TAU * i / nb + r.randf_range(-0.4, 0.4); var R := r.randf_range(1.5, 2.6); var e := Vector3(cos(a) * R, H * r.randf_range(0.82, 0.92), sin(a) * R)
		var m1 := fork.lerp(e, 0.4) + Vector3(cos(a), 0.4, sin(a)) * 0.25; _tube(wood, [fork - Vector3(0, 0.1, 0), m1, e] if far < 2 else [fork, e], [0.15, 0.10, 0.055] if far < 2 else [0.13, 0.055])
		for k in 5:
			var b := a + r.randf_range(-0.9, 0.9); var t := e + Vector3(cos(b), r.randf_range(0.15, 0.45), sin(b)) * r.randf_range(0.7, 1.7); var from := m1.lerp(e, r.randf_range(0.5, 1.0)); tips.append(t)
			if far < 2: _tube(wood, [from, e.lerp(t, 0.5) + Vector3(0, 0.12, 0), t], [0.05, 0.034, 0.014])
	tips.append(Vector3(fork.x, H * 0.97, fork.z))
	for t in tips:
		for k: int in int([46, 7, 2][far]):
			var a := r.randf() * TAU; var q := sqrt(r.randf()) * 1.25
			var c := t + Vector3(cos(a) * q, r.randf_range(-0.12, 0.26) + 0.22 * (1.0 - q / 1.25), sin(a) * q)
			var b := Basis.from_euler(Vector3(r.randf_range(-0.7, 0.7), r.randf() * TAU, r.randf_range(-0.7, 0.7))) * r.randf_range(0.24, 0.42) * float([1.0, 2.3, 3.6][far])
			var nrm := (Vector3(c.x * 0.25, 1.2, c.z * 0.25)).normalized(); var col := Color(r.randf(), clampf((c.y - H * 0.8) / 1.2, 0, 1), 0)
			for w in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: leaf.set_color(col); leaf.set_normal(nrm); leaf.set_uv(Vector2(w[0], w[1]) * 0.5 + Vector2(0.5, 0.5)); leaf.add_vertex(c + b * Vector3(w[0], 0, w[1]))
	var m := wood.commit(); leaf.commit(m); m.surface_set_material(0, _shader("bark")); m.surface_set_material(1, _shader("leaves")); return m
var trees: Array = []            # where every acacia stands and which of the four shapes it is
var _forks := {}
## A long level bough on a big acacia near p, wide enough for a leopard to lie on.
func bough(p: Vector2) -> Dictionary:
	var best := -1; var bs := INF
	for i in trees.size():
		var x: Transform3D = trees[i][0]; var d := Vector2(x.origin.x, x.origin.z).distance_to(p) - x.basis.get_scale().x * 60.0
		if d < bs: bs = d; best = i
	var t: Transform3D = trees[best][0]; var s := t.basis.get_scale().x; var f: Vector3 = _forks[trees[best][1]]; var at := Vector2(t.origin.x, t.origin.z); var yaw := 0.0; var room := -INF
	for i in 12:                                             # out over the most open ground
		var a := TAU * i / 12.0; var e := at - Vector2(sin(a), cos(a)) * 4.0; var c := INF; for o: Vector3 in near(e): if Vector2(o.x, o.y).distance_to(at) > 1.0: c = minf(c, Vector2(o.x, o.y).distance_to(e))
		if c > room: room = c; yaw = a
	var h := t.origin.y + f.y * s * 0.92; var o := Vector3(-sin(yaw), 0, -cos(yaw)); var c0 := Vector3(at.x, h, at.y); var side := Vector3(o.z, 0, -o.x)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, [c0 - Vector3.UP * 0.25, c0 + o * 0.5 + Vector3.UP * 0.05, c0 + o * 1.3 + Vector3.UP * 0.20, c0 + o * 2.3 + Vector3.UP * 0.26, c0 + o * 3.3 + side * 0.25 + Vector3.UP * 0.62, c0 + o * 4.1 + side * 0.5 + Vector3.UP * 1.25], [0.20, 0.175, 0.150, 0.125, 0.075, 0.03])
	_tube(st, [c0 + o * 2.2 + Vector3.UP * 0.24, c0 + o * 2.9 - side * 0.5 + Vector3.UP * 0.55, c0 + o * 3.4 - side * 0.9 + Vector3.UP * 1.2], [0.08, 0.055, 0.02])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.mesh.surface_set_material(0, _shader("bark")); m.visibility_range_end = 130.0; add_child(m)
	return {trunk = at, at = c0 + o * 1.5 + Vector3.UP * 0.35, yaw = yaw}
func _trees() -> void:
	var meshes := []; var small := []; var xf := [[], [], [], []]
	for far in 2:
		for sd: int in [3, 8, 15, 29]: (small if far else meshes).append(_acacia(sd, far)); await _breathe()
	var sb := StaticBody3D.new(); sb.collision_layer = 2; add_child(sb); var cyl := CylinderShape3D.new(); cyl.radius = 0.34; cyl.height = 3.0
	var spots: Array[Vector2] = [Vector2(9, -13), Vector2(-14, -22), Vector2(17, 9)]
	for i in 112:                              # a green line of trees along the river
		var z := -640.0 + i * 11.5 + randf_range(-3, 3); var p := Vector2(river_x(z) + (1.0 if i % 2 else -1.0) * randf_range(11.0, 16.0), z)
		if p.length() > 13.0 and pool_dist(p) > 15.0: spots.append(p)
	var grid := {}; for p in spots: grid[Vector2i((p / 9.0).floor())] = p
	for i in 14000:
		if spots.size() >= 1250: break
		var p := Vector2(randf_range(-640, 640), randf_range(-640, 640)); var w := wood(p)
		if p.length() < 13 or pool_dist(p) < 14 or river(p.x, p.y) < 9.0 or randf() > 0.07 + w * 0.93: continue
		var c := Vector2i((p / 9.0).floor()); var ok := true; var gap := lerpf(9.0, 5.5, w)
		for k in 9: var g: Variant = grid.get(c + Vector2i(k % 3 - 1, k / 3 - 1)); if g != null and (g as Vector2).distance_to(p) < gap: ok = false
		if ok: spots.append(p); grid[c] = p
	for i in spots.size():
		var p := spots[i]; var o := Vector3(p.x, height(p.x, p.y), p.y); xf[i % 4].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.35)), o))
		if p.distance_to(DEN) < 14.0: xf[i % 4].pop_back(); continue
		var c := CollisionShape3D.new(); c.shape = cyl; c.position = o + Vector3.UP * 1.3; sb.add_child(c); add_obstacle(Vector3(p.x, p.y, 0.45)); trees.append([xf[i % 4][-1], [3, 8, 15, 29][i % 4]])
	_kit = [meshes, small, sb, cyl]
	for i in 4:                               # single instances, so off-screen trees and their shadows are culled
		for x in xf[i]:
			var t := MeshInstance3D.new(); t.mesh = meshes[i]; t.transform = x; t.visibility_range_end = TREE_NEAR; t.add_to_group("trees_near"); add_child(t)
			var f := MeshInstance3D.new(); f.mesh = small[i]; f.transform = x; f.visibility_range_begin = TREE_NEAR; f.visibility_range_end = TREE_MID; f.add_to_group("trees_far"); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f); await _breathe()
var _kit := []
const TREE_NEAR := 95.0            # closer than this, trees have every leaf
const TREE_MID := 235.0            # beyond this they are drawn together, a patch of land at a time
func _far_trees() -> void:
	var tiny := {}; var cells := {}; const C := 64.0
	for sd in [3, 8, 15, 29]: tiny[sd] = _acacia(sd, 2); await _breathe()
	for t in trees:
		var k := Vector2i((Vector2(t[0].origin.x, t[0].origin.z) / C).floor()); if not cells.has(k): cells[k] = []
		cells[k].append(t)
	for k in cells:
		var o := Vector3((k.x + 0.5) * C, 0, (k.y + 0.5) * C); o.y = height(o.x, o.z); var m: ArrayMesh = null
		for sf in 2:
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); for t in cells[k]: st.append_from(tiny[t[1]], sf, Transform3D(t[0].basis, t[0].origin - o))
			st.index(); m = st.commit(m); m.surface_set_material(sf, _shader("bark" if sf == 0 else "leaves"))
		var n := MeshInstance3D.new(); n.mesh = m; n.position = o; n.visibility_range_begin = TREE_MID - C * 0.71; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_to_group("trees_tiny"); add_child(n); await _breathe()
## One more acacia, after the first lot: kind 0..3.
func plant(p: Vector2, k: int, s: float, yaw: float) -> void:
	var o := Vector3(p.x, height(p.x, p.y), p.y); var x := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), o)
	var c := CollisionShape3D.new(); c.shape = _kit[3]; c.position = o + Vector3.UP * 1.3; _kit[2].add_child(c); add_obstacle(Vector3(p.x, p.y, 0.45)); trees.append([x, [3, 8, 15, 29][k]])
	var t := MeshInstance3D.new(); t.mesh = _kit[0][k]; t.transform = x; t.visibility_range_end = TREE_NEAR; t.add_to_group("trees_near"); add_child(t)
	var f := MeshInstance3D.new(); f.mesh = _kit[1][k]; f.transform = x; f.visibility_range_begin = TREE_NEAR; f.visibility_range_end = TREE_MID; f.add_to_group("trees_far"); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)
func _multi(m: Mesh, x: Array, parent: Node) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = x.size()
	for i in x.size(): mm.set_instance_transform(i, x[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; parent.add_child(n); return n

# ---------------------------------------------------------------- rocks
func _rocks() -> void:
	var nz := FastNoiseLite.new(); nz.frequency = 0.55; nz.fractal_octaves = 4; var mat := _shader("rock"); var list := []; var kinds := {}
	for i in 7: list.append([Vector3(-21 + randf_range(-4, 4), 0, 11 + randf_range(-4, 4)), randf_range(0.9, 2.4)])      # kopje
	for k in [Vector2(-78, 44), Vector2(98, 66), Vector2(-112, -98), Vector2(20, 118), Vector2(470, -110), Vector2(486, -92), Vector2(455, -126), Vector2(260, 420), Vector2(240, 436), Vector2(-250, 150), Vector2(-210, -430), Vector2(170, -210), Vector2(-520, -80), Vector2(430, 300), Vector2(-150, 480), Vector2(560, -400)]:                      # rock hills
		for i in 13: var a := randf() * TAU; var q := pow(randf(), 0.7) * 9.0; list.append([Vector3(k.x + cos(a) * q, 0, k.y + sin(a) * q), lerpf(4.4, 1.2, q / 9.0) * randf_range(0.75, 1.15), 1.25, maxf(0.0, 1.0 - q / 4.5) * 2.6])
	for i in 430: list.append([Vector3(randf_range(-630, 630), 0, randf_range(-630, 630)), pow(randf(), 2.5) * 1.8 + 0.22])
	for i in list.size():
		var p: Vector3 = list[i][0]; var s: float = list[i][1]
		if Vector2(p.x, p.z).length() < 6 or river(p.x, p.z) < 4.0 and s > 0.8 or Vector2(p.x, p.z).distance_to(DEN) < 13.0: continue
		p.y = height(p.x, p.z) - s * 0.12 + (float(list[i][3]) if list[i].size() > 2 else 0.0); nz.seed = i
		if s > 0.3: add_obstacle(Vector3(p.x, p.z, s * 1.15))
		var tall: bool = list[i].size() > 2; var key := i if i < 7 else 10 + i % 14 if tall else 30 + i % 14      # hills and loose stones share shapes, turned and sized differently
		if not kinds.has(key): kinds[key] = _boulder(nz, float(list[i][2]) if tall else 1.0)
		var turn := Basis(Vector3.UP, randf() * TAU); var mi := MeshInstance3D.new(); mi.mesh = kinds[key][0]; mi.material_override = mat; mi.transform = Transform3D(turn.scaled(Vector3.ONE * s), p); add_child(mi)
		if s < 1.0: mi.visibility_range_end = 90.0 + s * 130.0
		var sb := StaticBody3D.new(); sb.collision_layer = 1; var cs := CollisionShape3D.new(); var hull := ConvexPolygonShape3D.new(); var pts: PackedVector3Array = kinds[key][1].duplicate()
		for k in pts.size(): pts[k] *= s
		hull.points = pts; cs.shape = hull; sb.transform = Transform3D(turn, p); sb.add_child(cs); add_child(sb); await _breathe()
## One boulder of about unit size: its mesh and the corners of its hull.
func _boulder(nz: FastNoiseLite, high: float) -> Array:
	var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.radial_segments = 28; sp.rings = 16
	var a := sp.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var sq := Vector3(randf_range(0.8, 1.35), randf_range(0.5, 0.8) * high, randf_range(0.8, 1.35))
	for k in v.size(): var d := v[k].normalized(); var f := 1.0 + nz.get_noise_3dv(d * 1.7) * 0.6; v[k] = (d * f).clamp(Vector3(-0.92, -0.9, -0.95), Vector3(0.9, 0.86, 0.93)) * sq
	a[Mesh.ARRAY_VERTEX] = v; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var st := SurfaceTool.new(); st.create_from(m, 0); st.generate_normals(); m = st.commit()
	return [m, m.create_convex_shape(true, true).points]

# ---------------------------------------------------------------- the den
static func in_den(x: float, z: float, r := 6.5) -> bool: return Vector2(x, z).distance_squared_to(DEN + DEN_OUT) < r * r
## A cave of boulders under one great slab. Meat laid down here keeps, and hyenas stay away.
func _den() -> void:
	var nz := FastNoiseLite.new(); nz.frequency = 0.5; nz.fractal_octaves = 4; var mat := _shader("rock"); var r := RandomNumberGenerator.new(); r.seed = 6
	var b := Basis(Vector3.UP, atan2(-DEN_OUT.x, -DEN_OUT.y)); var o := Vector3(DEN.x, DEN_FLOOR, DEN.y)      # local -z looks out of the cave
	#            place                    half size               lean
	var list := [[Vector3(-4.1, 0.9, -1.2), Vector3(1.3, 1.9, 1.7), 0.10], [Vector3(-4.2, 1.1, 1.7), Vector3(1.4, 2.2, 1.9), -0.06], [Vector3(-3.0, 1.1, 4.3), Vector3(1.8, 2.3, 1.5), 0.0],
		[Vector3(4.1, 1.0, -1.0), Vector3(1.3, 2.0, 1.6), -0.10], [Vector3(4.2, 1.1, 1.8), Vector3(1.4, 2.2, 1.9), 0.08], [Vector3(3.0, 1.1, 4.3), Vector3(1.8, 2.3, 1.5), 0.0], [Vector3(0.0, 1.1, 5.0), Vector3(2.2, 2.3, 1.4), 0.0],
		[Vector3(0.0, 3.75, 1.6), Vector3(5.8, 0.95, 5.0), 0.0], [Vector3(1.6, 5.2, 3.6), Vector3(3.2, 1.3, 2.4), 0.12], [Vector3(-2.6, 4.9, 4.4), Vector3(2.2, 1.2, 1.9), -0.1],
		[Vector3(-6.4, 0.2, -2.9), Vector3(1.1, 0.9, 1.0), 0.0], [Vector3(6.3, 0.2, -2.6), Vector3(1.2, 1.0, 1.3), 0.0], [Vector3(-7.0, 1.2, 1.4), Vector3(1.8, 1.7, 1.9), 0.0], [Vector3(7.0, 1.2, 1.7), Vector3(1.9, 1.6, 2.0), 0.0], [Vector3(-5.2, 0.05, -5.2), Vector3(0.6, 0.45, 0.7), 0.0]]
	for i in list.size():
		var c: Vector3 = list[i][0]; var s: Vector3 = list[i][1]; nz.seed = 300 + i; var at := o + b * c
		var sp := SphereMesh.new(); sp.radius = 1.0; sp.height = 2.0; sp.radial_segments = 36; sp.rings = 20
		var a := sp.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size(): var d := v[k].normalized(); v[k] = (d * (1.18 + nz.get_noise_3dv(d * 1.8) * 0.45)).clamp(Vector3(-0.92, -0.9, -0.95), Vector3(0.94, 0.88, 0.93)) * s
		a[Mesh.ARRAY_VERTEX] = v; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var st := SurfaceTool.new(); st.create_from(m, 0); st.generate_normals(); m = st.commit()
		var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.transform = Transform3D(b * Basis.from_euler(Vector3(0, r.randf_range(-0.12, 0.12), float(list[i][2]))), at); add_child(mi)
		var sb := StaticBody3D.new(); sb.collision_layer = 1 if c.y < 3.0 else 2; var cs := CollisionShape3D.new(); cs.shape = m.create_convex_shape(true, true); sb.add_child(cs); mi.add_child(sb)      # the roof is not ground for paws
		if c.y < 3.0: add_obstacle(Vector3(at.x, at.z, maxf(s.x, s.z) * 0.95))
		await _breathe()

# ---------------------------------------------------------------- grass follows the lion in cells
func _make_tuft() -> void:
	_grass_mat = _shader("grass"); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 9:
		var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.16); var h := r.randf_range(0.55, 1.0); var w := r.randf_range(0.006, 0.011); var s := Vector3(-sin(a * 3.1), 0, cos(a * 3.1)) * w; var ln := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.10, 0.42) * h
		var P := [o - s, o + s, o + Vector3(0, h * 0.55, 0) + ln * 0.35 - s * 0.7, o + Vector3(0, h * 0.55, 0) + ln * 0.35 + s * 0.7, o + Vector3(0, h, 0) + ln]; var T := [0.0, 0.0, 0.55, 0.55, 1.0]; var rr := r.randf()
		for k in [0, 1, 2, 1, 3, 2, 2, 3, 4]: st.set_uv(Vector2(T[k], rr)); st.set_normal(Vector3.UP); st.add_vertex(P[k])
	_tuft = st.commit(); _tuft.surface_set_material(0, _grass_mat)
func _process(_dt: float) -> void:
	if lion == null: return
	RenderingServer.global_shader_parameter_set("lion_pos", lion.global_position)
	var c := Vector2i(floori(lion.global_position.x / CELL), floori(lion.global_position.z / CELL))
	if c != _last:
		_last = c; _queue.clear()
		for k in _cells.keys():
			if maxi(absi(k.x - c.x), absi(k.y - c.y)) > RANGE + 1: _cells[k].queue_free(); _cells.erase(k)
		for k in _cells: _thin(k)
		for dx in range(-RANGE, RANGE + 1):
			for dz in range(-RANGE, RANGE + 1):
				if not _cells.has(c + Vector2i(dx, dz)): _queue.append(c + Vector2i(dx, dz))
		_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(c) < b.distance_squared_to(c))
	for i in mini(_queue.size(), 200 if _cells.is_empty() else 1): _cell(_queue.pop_front())
func _cell(k: Vector2i) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var x := []; var open := 1.0 - 0.55 * smoothstep(170.0, 80.0, (Vector2(k) * CELL).distance_to(Vector2(300, -330)))
	for i in 1050:
		var px := (k.x + r.randf()) * CELL; var pz := (k.y + r.randf()) * CELL
		var pt := _patch.get_noise_2d(px, pz); var lu := lush(px, pz)
		if pool_dist(Vector2(px, pz)) < 9.5 or river(px, pz) < 5.2 + pt * 2.0 or in_den(px, pz, 6.0 + pt * 3.0) or r.randf() > 0.46 + pt * 1.6 + lu: continue
		var h := lerpf(0.17, 0.72, smoothstep(0.02, 0.36, pt)) * r.randf_range(0.6, 1.25) * open + lu * 0.18
		x.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.7 + h, h, 0.7 + h)), Vector3(px, ground(px, pz) - 0.02, pz)))
	var n := _multi(_tuft, x, self); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _cells[k] = n; _thin(k)
## Far grass is drawn with fewer tufts: the ground colour carries it there.
func _thin(k: Vector2i) -> void:
	var m: MultiMesh = _cells[k].multimesh; var d := Vector2(k - _last).length()
	m.visible_instance_count = int(m.instance_count * Options.grass(d))
