class_name Savanna
extends Node3D
## Generated savanna: terrain with a dry riverbed, streaming grass, acacias, rock hills and the last waterhole.
static var daylight := 1.0             # 0 night .. 1 day, set by Daytime
const SIZE := 2880.0
const TILE := 48                        # quads along one terrain tile
const STEP := 2.0
const POND := Vector2(26, -44)
## Everywhere there is water: x, z, how wide (1 = the first waterhole). Levels are worked out from the land around.
const WATER := [[26.0, -44.0, 1.0], [320.0, 70.0, 3.4], [0.0, 345.0, 1.3], [0.0, -430.0, 1.5], [-420.0, 60.0, 1.7], [820.0, -290.0, 2.1], [-860.0, -700.0, 1.5], [330.0, 0.0, 1.5], [230.0, 1010.0, 1.6], [900.0, 1010.0, 1.8], [-900.0, 900.0, 1.3]]
const HIPPO := 7                       # this one is a wide bend of the river itself
static var pools: Array[Vector4] = [Vector4(26, -44, 0, 1.0)]      # x, z, ground level at the bank, width
## Named places: name, centre, radius, what to know.
const PLACES := [
	["Simba Kopje", Vector2(-50, 28), 16.0, "The den. Meat keeps here and cubs are safe."],
	["The Last Pool", Vector2(26, -44), 26.0, "Water in the driest month, and crocodiles."],
	["Ziwa Kubwa", Vector2(320, 70), 78.0, "The great dam. Herds come down to drink at dusk."],
	["Pool of Reeds", Vector2(52, 345), 34.0, "A quiet bend of the sand river."],
	["Northern Pool", Vector2(20, -430), 36.0, "Buffalo country."],
	["Mugumo Grove", Vector2(-340, 330), 70.0, "Wild figs older than any pride."],
	["Croton Wood", Vector2(-370, -270), 110.0, "Thick bush. Good cover for a hunter."],
	["The Short Grass", Vector2(300, -330), 130.0, "Open plain. Everything sees everything."],
	["Vulture Rocks", Vector2(470, -110), 34.0, "The highest rocks in the east."],
	["Fisi Hollow", Vector2(-112, -98), 28.0, "The hyena clan rests among these stones."],
	["Western Water", Vector2(-420, 60), 40.0, "A far pool under the hills."],
	["Southern Kopjes", Vector2(260, 420), 44.0, "Leopards live among the rocks and trees."],
	["Langata Forest", Vector2(-860, -620), 190.0, "Tall trees and deep shade, up to the fence."],
	["The City Edge", Vector2(-40, -1010), 130.0, "Beyond the fence are lights that never sleep."],
	["The Long Bridge", Vector2(-150, -719), 60.0, "Trains cross high above the grass."],
	["Embakasi Plain", Vector2(860, -200), 150.0, "The widest grass in the park, and cheetah country."],
	["Hippo Pools", Vector2(330, 700), 52.0, "Deep brown water. Look before you drink."],
	["The Crossing", Vector2(-120, 640), 46.0, "The Mbagathi river. Past it there is no fence."],
	["Kitengela Plains", Vector2(150, 1060), 190.0, "Open land, as far as you can walk."],
	["Athi Kopjes", Vector2(960, 1130), 60.0, "Wild rocks at the end of the plains."],
	["Acacia Camp", Vector2(547.8, -111.8), 42.0, "Tourists sleep here. They think a fire keeps lions away."],
	["The Manyatta", Vector2(-560, 1120), 120.0, "People live here. Their cattle are easy meat, and well guarded."],
]
const VILLAGE := Vector2(-560, 1120); const GRAZE := Vector2(-370, 985)
const GATES := [Vector3(-700, -1120, 3.0), Vector3(940, -580, 0.96)]      # x, z, which way it opens
const RAIL := [Vector2(700, -1022), Vector2(-1400, -275)]
const _TRACKS := [
	[Vector2(-700, -1120), Vector2(-745, -960), Vector2(-690, -790), Vector2(-540, -640), Vector2(-459, -610), Vector2(-330, -560), Vector2(-120, -590), Vector2(130, -640), Vector2(380, -560), Vector2(560, -440), Vector2(640, -240), Vector2(740, -110), Vector2(900, -120), Vector2(985, -270), Vector2(930, -430), Vector2(940, -580)],
	[Vector2(-690, -790), Vector2(-881, -460), Vector2(-960, -230), Vector2(-890, 30), Vector2(-740, 220), Vector2(-590, 330)],
	[Vector2(640, -240), Vector2(590, -130), Vector2(545, -10), Vector2(470, 130)]]
const LOOKOUTS := [Vector3(-590, 330, -1.9), Vector3(470, 130, 1.2), Vector3(130, -632, 2.9)]      # where people may stand outside: x, z, which way they look
const TURNS := [Vector2(-614, 309), Vector2(470, 130), Vector2(130, -632), Vector2(-700, -1120), Vector2(940, -580), Vector2(-690, -790), Vector2(640, -240)]      # cars park or turn round here
static var _roads: Array[PackedVector2Array] = []; static var _road_cells := {}
## The dirt tracks as smooth lines, a point every four metres or so.
static func tracks() -> Array[PackedVector2Array]:
	if _roads.is_empty():
		var all: Array[PackedVector2Array] = []; var cells := {}
		for t: Array in _TRACKS:
			var line := PackedVector2Array(); var n := t.size()
			for i in n - 1:
				var a: Vector2 = t[i]; var b: Vector2 = t[i + 1]; var pre: Vector2 = t[i - 1] if i else a * 2.0 - b; var post: Vector2 = t[i + 2] if i + 2 < n else b * 2.0 - a; var k := maxi(int(a.distance_to(b) / 4.0), 1)
				for q in k: line.append(a.cubic_interpolate(b, pre, post, float(q) / k))
			line.append(t[-1]); all.append(line)
			for p in line:
				var c := Vector2i((p / 12.0).floor())
				for i in 9: (cells.get_or_add(c + Vector2i(i % 3 - 1, i / 3 - 1), []) as Array).append(p)      # a plain Array: a packed one would be a copy
		_road_cells = cells; _roads = all
	return _roads
## Metres to the middle of the nearest track; 99 when none is close.
static func track_dist(p: Vector2) -> float:
	var c: Variant = _road_cells.get(Vector2i((p / 12.0).floor())); if c == null: return 99.0
	var d := 9801.0; for q: Vector2 in c as Array: d = minf(d, q.distance_squared_to(p))
	return sqrt(d)
static func rail_dist(p: Vector2) -> float: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, RAIL[0], RAIL[1]))
## Nothing big may grow here: tracks, bridge, the village and its paths, viewpoints.
## Metres to the park fence; the strip along it is kept mown.
static func fence_dist(p: Vector2) -> float:
	var d := INF; for i in FENCE.size() - 1: d = minf(d, Geometry2D.get_closest_point_to_segment(p, FENCE[i], FENCE[i + 1]).distance_to(p))
	return d
static func kept_clear(p: Vector2) -> bool: return track_dist(p) < 5.5 or rail_dist(p) < 9.0 or p.distance_to(VILLAGE) < 78.0 or TURNS.any(func(q: Vector2) -> bool: return q.distance_to(p) < 24.0)
## 1 where the land lies open and level: the eastern grass and everything south of the river.
static func plain(p: Vector2) -> float: return maxf(maxf(smoothstep(190.0, 90.0, p.distance_to(Vector2(300, -330))), smoothstep(330.0, 160.0, p.distance_to(Vector2(860, -200)))), smoothstep(40.0, 170.0, p.y - mbagathi_z(p.x)) * 0.8)
# ---- the river at the southern border, flowing east all year
static func mbagathi_z(x: float) -> float: return 640.0 + 0.085 * x + 42.0 * sin(x * 0.0062 + 0.6) + 14.0 * sin(x * 0.019)
static func river_level(x: float) -> float: return -3.0 - 0.0022 * x
const RIVER_W := 0.62
## The stretch of river closest to p, as if it were a pool: middle, level, width.
static func river_at(p: Vector2) -> Vector4:
	var x := p.x; for i in 2: var e := 2.0; var s := (mbagathi_z(x + e) - mbagathi_z(x - e)) / (2.0 * e); x += clampf(((p.x - x) + (p.y - mbagathi_z(x)) * s) / (1.0 + s * s), -30.0, 30.0)
	return Vector4(x, mbagathi_z(x), river_level(x) - river_sunk, RIVER_W)
static func river_dist(p: Vector2) -> float:
	var z := p.y - mbagathi_z(p.x); if absf(z) > 160.0: return absf(z) * 0.9
	var q := river_at(p); return Vector2(q.x, q.y).distance_to(p)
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
## The nearest standing water, measured as if every pool were the size of the first.
static func pond_at(p: Vector2) -> Vector4:
	var best := pools[0]; var bd := INF
	for i in pools.size():
		if sunk[i] > 0.5: continue                        # dried out
		var q := pools[i]; var d := Vector2(q.x, q.y).distance_to(p) / q.w; if d < bd: bd = d; best = Vector4(q.x, q.y, q.z - sunk[i], q.w)
	return best
## How far each pool, and the river, stands below its usual height. Weather sets it: in the rains they are fuller.
static var sunk := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]); static var river_sunk := 0.0; var _sheets: Array[Node3D] = []; var _stands_at: Array[float] = []
func set_water() -> void: for i in _sheets.size(): var low := sunk[i] if i < pools.size() else river_sunk; _sheets[i].position.y = _stands_at[i] - low; _sheets[i].visible = low < 0.62
## The pools as they stand today, for the maps.
static func pools_now() -> PackedVector4Array:
	var a := PackedVector4Array(); for i in pools.size(): var q := pools[i]; a.append(Vector4(q.x, q.y, q.z - sunk[i], q.w))
	return a
## The nearest water of any kind: a pool, or the closest stretch of the river.
static func pool_at(p: Vector2) -> Vector4:
	var a := pond_at(p); var d := Vector2(a.x, a.y).distance_to(p) / a.w; return river_at(p) if river_dist(p) / RIVER_W < d else a
## How high the water stands here, or minus infinity where there is none.
static func surface(p: Vector2, more := 0.0) -> float:
	for i in pools.size(): var q := pools[i]; if maxf(absf(p.x - q.x), absf(p.y - q.y)) < 22.0 * q.w + more: return q.z - 1.38 - sunk[i]
	return river_level(p.x) - 1.38 - river_sunk if river_dist(p) < 13.0 + more else -INF
## The usual height of the water: where grass grows does not change with every shower.
static func brim(p: Vector2, more := 0.0) -> float:
	for q in pools: if maxf(absf(p.x - q.x), absf(p.y - q.y)) < 22.0 * q.w + more: return q.z - 1.38
	return river_level(p.x) - 1.38 if river_dist(p) < 13.0 + more else -INF
func flooded(p: Vector2, by := 0.25) -> bool: return ground(p.x, p.y) < brim(p) + by
static func pool_dist(p: Vector2) -> float:
	var bd := river_dist(p) / RIVER_W
	for q in pools: bd = minf(bd, Vector2(q.x, q.y).distance_to(p) / q.w)
	return bd
## The park fence: from the river in the west, along the city in the north, and down to the river in the south-east. South of the river there is none.
const FENCE := [Vector2(-1245, 560), Vector2(-1270, -300), Vector2(-1150, -1010), Vector2(-700, -1120), Vector2(250, -1130), Vector2(760, -830), Vector2(1120, -330), Vector2(1290, 180), Vector2(1330, 700)]
static var _rim := PackedFloat32Array()
## How far one can walk from the middle in this direction: to the fence, or in the open south to the edge of the land.
static func reach(d: Vector2) -> float:
	if _rim.is_empty():
		var r := PackedFloat32Array(); r.resize(720)
		for i in 720:
			var u := Vector2.from_angle(TAU * i / 720.0); r[i] = EDGE / maxf(absf(u.x), absf(u.y))
			for k in FENCE.size() - 1: var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, u * 3000.0, FENCE[k], FENCE[k + 1]); if hit != null: r[i] = minf(r[i], (hit as Vector2).length())
		_rim = r
	var a := fposmod(d.angle() / TAU, 1.0) * 720.0; var j := int(a); return lerpf(_rim[j % 720], _rim[(j + 1) % 720], a - j)
static func inside(p: Vector2, margin: float) -> bool: return p.length_squared() < 90000.0 or p.length() < reach(p) - margin
## The nearest allowed place, back towards the middle.
static func keep(p: Vector2, margin: float) -> Vector2:
	if p.length_squared() < 90000.0: return p
	return p.limit_length(reach(p) - margin)
## 0 open plain .. 1 woodland
func wood(p: Vector2) -> float:
	var w := smoothstep(0.05, 0.45, _wide.get_noise_2d(p.x * 1.4 + 900.0, p.y * 1.4)) * 0.7
	w = maxf(maxf(w, smoothstep(150.0, 60.0, p.distance_to(Vector2(-370, -270)))), smoothstep(400.0, 230.0, (p - Vector2(-880, -640)).length()))
	return clampf(maxf(w - plain(p), 0.7 * smoothstep(70.0, 25.0, river_dist(p))), 0.0, 1.0)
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
		var c := Vector2(w[0], w[1]); if w[0] == 0.0: c.x = river_x(c.y)
		if pools.size() == HIPPO: c.y = mbagathi_z(c.x)
		var low := 0.0
		if c != POND:
			var rim: Array[float] = []      # the level most of the bank can hold
			for i in 16: var p: Vector2 = c + Vector2.from_angle(i * TAU / 16.0) * 27.0 * float(w[2]); rim.append(_land(p.x, p.y))
			rim.sort(); low = rim[4] - 0.4 if pools.size() != HIPPO else river_level(c.x)
		pools.append(Vector4(c.x, c.y, low, w[2]))

## The height of the land at a point: of the drawn ground once there is one.
func height(x: float, z: float) -> float: return ground(x, z) if _hm.size() else _high(x, z)
func _high(x: float, z: float) -> float:
	var h := _land(x, z); var p := Vector2(x, z)
	for q in pools:
		var d := Vector2(q.x, q.y).distance_to(p) / q.w
		if d < 32.0: h = lerpf(q.z - 1.9, h, smoothstep(5.0, 26.0, d + _n2.get_noise_2d(x * 2.0, z * 2.0) * 3.0))
		if q.w > 1.0 and d < 44.0: h = lerpf(h, maxf(h, q.z - 0.9), smoothstep(10.0, 15.0, d) * (1.0 - smoothstep(31.0, 44.0, d)))      # banks hold the water in
		if d < 32.0: h = maxf(h, q.z - 1.94)      # nowhere deeper than he can stand in
	return h
## The land before the water was dug into it.
func _land(x: float, z: float) -> float:
	var h := _n.get_noise_2d(x, z) * 5.5 + _n2.get_noise_2d(x, z) * 0.35
	var p0 := Vector2(x, z); var open := plain(p0)
	h *= smoothstep(4.0, 40.0, Vector2(x, z).length()) * 0.85 + 0.15
	h += smoothstep(170.0, 420.0, Vector2(x, z).length()) * _wide.get_noise_2d(x, z) * 26.0 * (1.0 - maxf(0.6 * open, 0.78 * smoothstep(-90.0, -330.0, z) * smoothstep(760.0, 420.0, absf(x - 60.0))))
	h -= 1.5 * (1.0 - smoothstep(4.0, 12.0, river(x, z))) * smoothstep(-1080.0, -1000.0, z) * (1.0 - smoothstep(-20.0, 5.0, z - mbagathi_z(x)))
	if x > -100.0 and x < -20.0 and z > -5.0 and z < 72.0:
		var p := Vector2(x, z); var hill := p.distance_to(DEN - DEN_OUT * 15.0)
		h += 12.5 * smoothstep(33.0, 3.0, hill)
		# behind the cave the ground closes up to its rocks and goes on uphill gently enough to walk: no trench to slide into
		var from := (p - DEN - DEN_OUT * 1.0).length(); var back := smoothstep(2.0, -2.5, (p - DEN).dot(DEN_OUT)); var cap := DEN_FLOOR + 3.7 * smoothstep(4.9, 6.4, from) + 0.70 * maxf(from - 6.4, 0.0)
		h = lerpf(DEN_FLOOR, lerpf(h, minf(h, cap), back), smoothstep(5.0, lerpf(10.0, 6.5, back), from))
	var r := river_dist(p0)
	if r < 130.0:                                  # its valley, and the bed with steep little banks
		h = lerpf(river_level(x) + 0.5 + h * 0.10, h, smoothstep(16.0, 130.0, r)); h = lerpf(river_level(x) - 1.95, h, smoothstep(2.6, 13.5, r + _n2.get_noise_2d(x * 1.5, z * 1.5) * 2.4))
	var out := p0.length() - reach(p0)
	if out > -240.0 and reach(p0) < EDGE / maxf(absf(x), absf(z)) * p0.length() - 1.0: h = lerpf(h, 3.0 + h * 0.12, smoothstep(-240.0, 0.0, out) * smoothstep(20.0, 90.0, r)); return h      # level ground at the fence and in the city
	return h + pow(smoothstep(1300.0, 1442.0, maxf(absf(x), absf(z)) + _wide.get_noise_2d(x * 3.0, z * 3.0) * 40.0), 2.0) * 34.0 * smoothstep(30.0, 160.0, r)
## The dry river winds from hill to hill; the waterhole is its last pool.
func river_x(z: float) -> float: return POND.x + 30.0 * sin((z - POND.y) * 0.019) + 8.0 * sin((z - POND.y) * 0.047)
func river(x: float, z: float) -> float: return absf(x - river_x(z)) * 0.88 if z > -1060.0 and z < mbagathi_z(x) else 99.0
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
	var w0 := pond_at(p); var q := (p - Vector2(w0.x, w0.y)) / w0.w      # lions walk round a pool, but they do cross the river
	if q.length() < 15.0: s += q.normalized() * (15.0 - q.length()) * 0.35 + Vector2(-q.y, q.x).normalized() * signf(Vector2(-q.y, q.x).dot(w)) * 0.5
	return s
## Ground worn bare around a village: no grass grows there and nothing hides. Looked up by cell, like the obstacles.
var _worn := {}
func wear(b: Vector3) -> void:
	for i in range(floori((b.x - b.z) / 16.0), floori((b.x + b.z) / 16.0) + 1):
		for j in range(floori((b.y - b.z) / 16.0), floori((b.y + b.z) / 16.0) + 1): (_worn.get_or_add(Vector2i(i, j), []) as Array).append(b)
func worn(x: float, z: float, more := 0.0) -> bool:
	for b: Vector3 in _worn.get(Vector2i(floori(x / 16.0), floori(z / 16.0)), []): if Vector2(x - b.x, z - b.y).length() < b.z + more: return true
	return false
func regrow() -> void:
	for k in _cells: _cells[k].queue_free()
	_cells.clear(); _last = Vector2i(9999, 0)
## Tall grass after the rains hides him better than what is left in a drought.
func cover(x: float, z: float) -> float: return 0.0 if worn(x, z) else clampf((smoothstep(0.02, 0.35, _patch.get_noise_2d(x, z)) + lush(x, z) * 0.6) * (1.0 + 0.18 * Weather.green - 0.40 * Weather.parch), 0.0, 1.0)
func lush(x: float, z: float) -> float: var r := river(x, z); return maxf(smoothstep(30.0, 9.0, pool_dist(Vector2(x, z))), 0.62 * smoothstep(22.0, 9.0, r) * smoothstep(4.0, 7.5, r))
func normal(x: float, z: float) -> Vector3: return Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.0, height(x, z - 0.5) - height(x, z + 0.5)).normalized()

func _ready() -> void:
	seed(11)
	_n.seed = 4; _n.frequency = 0.011; _n.fractal_octaves = 3
	_n2.seed = 9; _n2.frequency = 0.09; _n2.fractal_octaves = 2
	_patch.seed = 21; _patch.frequency = 0.035
	_wide.seed = 31; _wide.frequency = 0.0030; _wide.fractal_octaves = 2; reach(Vector2.RIGHT); tracks(); _levels()
	await _terrain(); _clock("ground")
	for f: Callable in [_walls, _water, _trees, _rocks, _den, _make_tuft]: await f.call(); await _breathe(); _clock(f.get_method())
	var fl := Flora.new(); fl.world = self; add_child(fl); await fl.grow(); _clock("plants"); await _far_trees(); _clock("far trees"); built = true
var _t0 := Time.get_ticks_msec()
func _clock(what: String) -> void: if "--hunt" in OS.get_cmdline_user_args(): print("  %s %d ms" % [what, Time.get_ticks_msec() - _t0]); _t0 = Time.get_ticks_msec()
## With a page in front of it the land is made in small steps. Nothing else may use the shared randf() meanwhile, or the land would differ.
var gently := false; var built := false; signal rest; var _since := 0
func _breathe() -> void:
	if gently and Time.get_ticks_msec() - _since > 24: rest.emit(); await get_tree().process_frame; _since = Time.get_ticks_msec()
func _finish(job: int) -> void:
	while gently and not WorkerThreadPool.is_group_task_completed(job): await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job); _since = Time.get_ticks_msec()

## The land itself comes ready-made from world/land.bin. When this script has changed since, it is worked out again on all processor cores and stored.
const LAND := "res://world/land.bin"
func _terrain() -> void:
	var n := int(SIZE / STEP) + 1; var tiles := (n - 1) / TILE; var key := FileAccess.get_file_as_string("res://world/savanna.gd").get_slice("# ---- acacias", 0).md5_text() if FileAccess.file_exists("res://world/savanna.gd") and OS.has_feature("editor") else ""; var f := FileAccess.open(LAND, FileAccess.READ)
	if f == null or key != "" and f.get_pascal_string() != key: f = null; await _bake(n, tiles, key); f = FileAccess.open(LAND, FileAccess.READ)
	f.seek(0); f.get_pascal_string(); var parts: Array[PackedByteArray] = []
	for i in 3: var full := f.get_32(); var size := f.get_32(); parts.append(f.get_buffer(size).decompress(full, FileAccess.COMPRESSION_ZSTD)); await _breathe()
	_hm = parts[0].to_float32_array(); var tall := parts[2].to_float32_array()
	map_height = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, parts[0])); map_paint = ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, parts[1])); await _breathe()      # the map is drawn from these two as well
	var mat := _shader("ground"); mat.set_shader_parameter("land", map_height); mat.set_shader_parameter("paint", map_paint); mat.set_shader_parameter("road", _road_map()); mat.set_shader_parameter("size", SIZE); mat.set_shader_parameter("grid", STEP)
	const G := 5; var big := tiles / G; var w := TILE * STEP; var near_m := _sheet(TILE, 1); var mid_m := _sheet(TILE, 4); var far_m := _sheet(TILE * G, 12); var top: Array[MeshInstance3D] = []
	for k in big * big:                             # five by five tiles as one, for the horizon
		var lo := INF; var hi := -INF; for i in G * G: var t := ((k / big) * G + i / G) * tiles + (k % big) * G + i % G; lo = minf(lo, tall[t * 2]); hi = maxf(hi, tall[t * 2 + 1])
		var mi := _spread(far_m, mat, Vector3((k % big + 0.5) * w * G - SIZE / 2, 0, (k / big + 0.5) * w * G - SIZE / 2), w * G, lo, hi); mi.visibility_range_begin = 1000.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; top.append(mi)
	for k in tiles * tiles:
		for l in 2:
			var mi := _spread(near_m if l == 0 else mid_m, mat, Vector3((k % tiles + 0.5) * w - SIZE / 2, 0, (k / tiles + 0.5) * w - SIZE / 2), w, tall[k * 2], tall[k * 2 + 1])
			if l == 0: mi.visibility_range_end = 240.0
			else: mi.visibility_range_begin = 240.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_parent = mi.get_path_to(top[(k / tiles) / G * big + (k % tiles) / G])      # shown only while the big one is not
		await _breathe()
	var sb := StaticBody3D.new(); sb.collision_layer = 1; var cs := CollisionShape3D.new(); var hs := HeightMapShape3D.new(); hs.map_width = n; hs.map_depth = n; hs.map_data = _hm
	cs.shape = hs; cs.scale = Vector3(STEP, 1, STEP); sb.add_child(cs); add_child(sb)
var map_paint: ImageTexture; var map_height: ImageTexture
func _spread(m: Mesh, mat: Material, at: Vector3, w: float, lo: float, hi: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat; mi.position = at; mi.layers = 1 | 1 << 10; mi.custom_aabb = AABB(Vector3(-w * 0.5, lo - 1.0, -w * 0.5), Vector3(w, hi - lo + 2.0, w)); add_child(mi); return mi
## A flat square of quads; the shader lifts it to the height of the land. One extra ring hangs down as a skirt and hides the seams.
func _sheet(wide: int, st: int) -> ArrayMesh:
	var q := wide / st; var v := PackedVector3Array(); var ix := PackedInt32Array(); var half := wide * STEP * 0.5; var e := q + 3
	for j in range(-1, q + 2):
		for i in range(-1, q + 2):
			var a := clampi(i, 0, q); var b := clampi(j, 0, q); v.append(Vector3(a * st * STEP - half, -1.6 * st if a != i or b != j else 0.0, b * st * STEP - half))
			if i <= q and j <= q: var k := (j + 1) * e + i + 1; ix.append_array([k, k + 1, k + e, k + 1, k + e + 1, k + e])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
## Where cars turn round the slope is only half as steep.
static func _eased(p: Vector2, h: float, mids: Array) -> float:
	for i in TURNS.size(): var d := (TURNS[i] as Vector2).distance_to(p); if d < 44.0: h = lerpf(h, mids[i], 0.62 * smoothstep(44.0, 20.0, d))
	return h
## Tracks are cut and filled a little, as real ones are: level across, and gentler along the way.
static func _graded(p: Vector2, h: float, grade: Dictionary) -> float:
	var c: Variant = _road_cells.get(Vector2i((p / 12.0).floor())); if c == null: return h
	var d := INF; var sum := 0.0; var w := 0.0
	for q: Vector2 in c as Array: var s := q.distance_squared_to(p); d = minf(d, s); var g := exp(-s / 14.0); sum += grade[q] * g; w += g
	return lerpf(h, sum / w, smoothstep(10.0, 3.0, sqrt(d))) if d < 100.0 else h
func _bake(n: int, tiles: int, key: String) -> void:
	var mids := TURNS.map(func(q: Vector2) -> float: return _high(q.x, q.y))
	var grade := {}                                  # how high each point of a track lies: the land there, smoothed out along the way
	for t in tracks():
		var raw := PackedFloat32Array(); for q in t: raw.append(_eased(q, _high(q.x, q.y), mids))
		for i in t.size():
			var sum := 0.0; var w := 0.0; for k in range(-9, 10): var g := exp(-k * k / 30.0); sum += raw[clampi(i + k, 0, t.size() - 1)] * g; w += g
			grade[t[i]] = sum / w
	var rows: Array = []; rows.resize(n); var tints: Array = []; tints.resize(n)
	var job := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var h := PackedFloat32Array(); h.resize(n); var c := PackedByteArray(); c.resize(n * 4); var z := j * STEP - SIZE / 2
		for i in n:
			var x := i * STEP - SIZE / 2; var p := Vector2(x, z); h[i] = snappedf(_graded(p, _eased(p, _high(x, z), mids), grade), 1.0 / 256.0)
			var lu := lush(x, z); var sand := maxf(smoothstep(6.8, 3.6, river(x, z) + _n2.get_noise_2d(x * 3.0, z * 3.0) * 1.5), 0.8 * smoothstep(8.5, 5.0, p.distance_to(DEN + DEN_OUT * 1.5) + _n2.get_noise_2d(x * 3.0, z * 3.0) * 2.0))
			if _road_cells.has(Vector2i((p / 12.0).floor())): lu *= smoothstep(1.5, 5.0, track_dist(p))
			c[i * 4] = int(clampf(_patch.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0) * 255.0); c[i * 4 + 1] = int(clampf(lu, 0.0, 1.0) * 255.0); c[i * 4 + 2] = int(smoothstep(0.42, 0.02, h[i] - surface(p) + _n2.get_noise_2d(x * 3.0, z * 3.0) * 0.3) * 255.0); c[i * 4 + 3] = int(clampf(sand, 0.0, 1.0) * 255.0)
		rows[j] = h; tints[j] = c, n, -1, true)
	await _finish(job)
	var hm := PackedFloat32Array(); var col := PackedByteArray(); var tall := PackedFloat32Array()
	for j in n: hm.append_array(rows[j]); col.append_array(tints[j])
	for k in tiles * tiles:
		var lo := INF; var hi := -INF
		for j in TILE + 1:
			var part := hm.slice(((k / tiles) * TILE + j) * n + (k % tiles) * TILE, ((k / tiles) * TILE + j) * n + (k % tiles) * TILE + TILE + 1); part.sort(); lo = minf(lo, part[0]); hi = maxf(hi, part[-1])
		tall.append_array([lo, hi])
	var f := FileAccess.open(LAND, FileAccess.WRITE); f.store_pascal_string(key)
	for b: PackedByteArray in [hm.to_byte_array(), col, tall.to_byte_array()]: var z := b.compress(FileAccess.COMPRESSION_ZSTD); f.store_32(b.size()); f.store_32(z.size()); f.store_buffer(z)
	f.close(); print("land worked out again and stored")

## The land ends behind the hilltops: solid walls just below the crest keep everyone in.
const EDGE := 1392.0
func _walls() -> void:
	var b := StaticBody3D.new(); b.collision_layer = 2; add_child(b)
	for i in 4:
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); var d := Vector2.from_angle(i * PI / 2.0); s.size = Vector3(20.0 if i % 2 == 0 else 2900.0, 400.0, 2900.0 if i % 2 == 0 else 20.0); c.shape = s; c.position = Vector3(d.x, 0, d.y) * (EDGE + 10.0); b.add_child(c)
func _shader(nm: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://world/%s.gdshader" % nm)
	for t: String in {ground = ["straw", "soil", "clay", "tread", "sand"], leaves = ["leaves"]}.get(nm, []): m.set_shader_parameter("spray" if t == "leaves" else "t_" + t, load("res://world/tex/%s.png" % t))      # painted by build_tools/ground_tex.py
	return m

func _water() -> void:
	var mat := _shader("water"); var rip := Ripples.new(); rip.mat = mat; add_child(rip)
	for q in pools:
		var p := PlaneMesh.new(); p.size = Vector2(44, 44) * q.w; p.subdivide_width = 1
		var mi := MeshInstance3D.new(); mi.mesh = p; mi.position = Vector3(q.x, q.z - 1.38, q.y); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _sheets.append(mi); _stands_at.append(mi.position.y)
	_stream(mat)
## The river: a ribbon of water along its bed, in pieces so that far ones are not drawn.
func _stream(mat: Material) -> void:
	var x := -SIZE / 2.0
	while x < SIZE / 2.0:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var o := Vector3(x + 60.0, river_level(x + 60.0) - 1.38, mbagathi_z(x + 60.0)); var row := []
		for i in 13:
			var a := x + i * 10.0; var t := Vector2(10.0, mbagathi_z(a + 5.0) - mbagathi_z(a - 5.0)).normalized(); var s := Vector3(-t.y, 0, t.x) * 13.0; var c := Vector3(a, river_level(a) - 1.38, mbagathi_z(a)) - o; row.append([c - s, c + s])
		for i in 12:
			for v: Vector3 in [row[i][0], row[i + 1][0], row[i + 1][1], row[i][0], row[i + 1][1], row[i][1]]: st.set_normal(Vector3.UP); st.add_vertex(v)
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.position = o; mi.material_override = mat; mi.visibility_range_end = 900.0; mi.set_instance_shader_parameter("flow", Vector2(0.32, 0.0)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); _sheets.append(mi); _stands_at.append(mi.position.y); x += 120.0

# ---- tracks
## How far each spot is from the middle of a track, to the left or right: the shader draws the two wheel ruts from it.
func _road_map() -> ImageTexture:
	var n := int(SIZE / STEP) + 1; var c := PackedByteArray(); c.resize(n * n * 2); var near := {}
	for t in tracks():
		for i in t.size() - 1:
			var a := t[i]; var v := t[i + 1] - a; var l := v.length(); if l < 0.01: continue
			var lo := Vector2i(((a.min(t[i + 1]) - Vector2(9, 9)) / STEP + Vector2.ONE * SIZE * 0.5 / STEP).floor()).clampi(0, n - 1); var hi := Vector2i(((a.max(t[i + 1]) + Vector2(9, 9)) / STEP + Vector2.ONE * SIZE * 0.5 / STEP).ceil()).clampi(0, n - 1)
			for y in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					var w := Vector2(x, y) * STEP - Vector2.ONE * SIZE * 0.5 - a; var d := w.distance_to(v * clampf(w.dot(v) / (l * l), 0.0, 1.0)); var k := y * n + x
					if d < near.get(k, 11.0): near[k] = d; c[k * 2] = int(clampf(0.5 + d * signf(v.cross(w)) / 16.0, 0.0, 1.0) * 255.0); c[k * 2 + 1] = 255 if d < 9.0 else 0
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RG8, c))
# ---- acacias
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
	var m := wood.commit(); leaf.commit(m); var fine := _shader("leaves"); fine.set_shader_parameter("kind", 1); m.surface_set_material(0, _shader("bark")); m.surface_set_material(1, fine); return m
## A tall forest tree, croton or wild olive: a straight stem and a deep, dense crown.
func _broad(sd: int, far := 0) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = sd; var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES); var leaf := SurfaceTool.new(); leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := r.randf_range(8.5, 11.0); var top := Vector3(r.randf_range(-0.5, 0.5), H * 0.62, r.randf_range(-0.5, 0.5)); _forks[sd] = top
	_tube(wood, [Vector3(0, -0.7, 0), Vector3(0.02, 0.4, 0), top * 0.55, top], [0.52, 0.33, 0.25, 0.15] )
	var balls: Array[Vector4] = [Vector4(top.x, H * 0.80, top.z, 1.9)]
	for i in 9:
		var a := TAU * i / 9.0 * 2.0 + r.randf_range(-0.4, 0.4); var y := H * r.randf_range(0.42, 0.86); var R := lerpf(2.7, 1.3, smoothstep(0.5, 0.9, y / H)) * r.randf_range(0.8, 1.15); var e := Vector3(cos(a) * R, y, sin(a) * R); balls.append(Vector4(e.x, e.y, e.z, r.randf_range(1.15, 1.7)))
		if far < 2: _tube(wood, [top * clampf(y / (H * 0.62) * 0.72, 0.3, 0.95), e * Vector3(0.55, 1, 0.55) - Vector3.UP * 0.35, e], [0.13, 0.075, 0.03])
	for q in balls:
		for k: int in int([150, 20, 5][far]):
			var d := Vector3(r.randfn(), r.randfn() * 0.8 + 0.15, r.randfn()).normalized(); var c := Vector3(q.x, q.y, q.z) + d * q.w * pow(r.randf(), 0.28) * Vector3(1.0, 0.78, 1.0)
			var b := Basis.from_euler(Vector3(r.randf_range(-1.1, 1.1), r.randf() * TAU, r.randf_range(-1.1, 1.1))) * r.randf_range(0.30, 0.50) * float([1.0, 2.2, 3.6][far]); var nrm := (d + Vector3.UP * 0.7).normalized(); var col := Color(r.randf(), clampf((c.y - H * 0.35) / (H * 0.75), 0, 1) * 0.55, 0)
			for w in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: leaf.set_color(col); leaf.set_normal(nrm); leaf.set_uv(Vector2(w[0], w[1]) * 0.5 + Vector2(0.5, 0.5)); leaf.add_vertex(c + b * Vector3(w[0], 0, w[1]))
	var m := wood.commit(); leaf.commit(m); var green := _shader("leaves"); green.set_shader_parameter("dark", 0.62); green.set_shader_parameter("kind", 2); m.surface_set_material(0, _shader("bark")); m.surface_set_material(1, green); return m
const SHAPES := [3, 8, 15, 29, 101, 102, 103]      # four acacias, then three forest trees
var trees: Array = []            # where every tree stands and which of the shapes it is
var _forks := {}
## A long level bough on a big acacia near p, wide enough for a leopard to lie on.
func bough(p: Vector2) -> Dictionary:
	var best := -1; var bs := INF
	for i in trees.size():
		if trees[i][1] > 100: continue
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
	var meshes := []; var small := []; var xf := [[], [], [], [], [], [], []]
	for far in 2:
		for sd: int in SHAPES: (small if far else meshes).append(_acacia(sd, far) if sd < 100 else _broad(sd, far)); await _breathe()
	var sb := StaticBody3D.new(); sb.collision_layer = 2; add_child(sb); var cyl := CylinderShape3D.new(); cyl.radius = 0.34; cyl.height = 3.0
	var spots: Array[Vector2] = [Vector2(9, -13), Vector2(-14, -22), Vector2(17, 9)]
	for i in 146:                              # a green line of trees along the sand river
		var z := -1040.0 + i * 11.5 + randf_range(-3, 3); var p := Vector2(river_x(z) + (1.0 if i % 2 else -1.0) * randf_range(11.0, 16.0), z)
		if p.length() > 13.0 and pool_dist(p) > 15.0 and not kept_clear(p) and not flooded(p): spots.append(p)
	for i in 330:                              # and tall ones on both banks of the Mbagathi
		var x := randf_range(-1370, 1370); var p := Vector2(x, mbagathi_z(x) + (1.0 if i % 2 else -1.0) * randf_range(13.0, 34.0)); if pool_dist(p) > 17.0 and not flooded(p) and spots.all(func(q: Vector2) -> bool: return absf(q.x - p.x) > 5.0 or absf(q.y - p.y) > 5.0): spots.append(p)
	var grid := {}; for p in spots: grid[Vector2i((p / 9.0).floor())] = p
	for i in 60000:
		if spots.size() >= 3300: break
		var p := Vector2(randf_range(-1330, 1330), randf_range(-1330, 1330)); if not inside(p, 12.0): continue
		var w := wood(p)
		if p.length() < 13 or pool_dist(p) < 14 or river(p.x, p.y) < 9.0 or randf() > 0.05 + w * 0.95 - plain(p) * 0.03 or kept_clear(p) or flooded(p): continue
		var c := Vector2i((p / 9.0).floor()); var ok := true; var gap := lerpf(9.0, 5.5, w)
		for k in 9: var g: Variant = grid.get(c + Vector2i(k % 3 - 1, k / 3 - 1)); if g != null and (g as Vector2).distance_to(p) < gap: ok = false
		if ok: spots.append(p); grid[c] = p
	var acacias := spots.size(); grid.clear()
	for p in spots: grid[Vector2i((p / 5.0).floor())] = true
	for i in 9000:                            # the forest in the north-west, and tall trees along the Mbagathi
		var p := Vector2(-880, -640) + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 400.0
		if i % 5 == 0: var x := randf_range(-1370, 1370); p = Vector2(x, mbagathi_z(x) + (1.0 if i % 2 else -1.0) * randf_range(12.0, 46.0))
		if randf() > smoothstep(0.45, 0.95, wood(p) + randf_range(-0.2, 0.1)) or not inside(p, 8.0) or pool_dist(p) < 15.0 or kept_clear(p) or flooded(p): continue
		var c := Vector2i((p / 5.0).floor()); var ok := true
		for k in 9: if grid.has(c + Vector2i(k % 3 - 1, k / 3 - 1)) and (k == 4 or randf() < 0.55): ok = false; break
		if ok: spots.append(p); grid[c] = true
	for i in spots.size():
		var kind := i % 4 if i < acacias else 4 + i % 3
		var p := spots[i]; var o := Vector3(p.x, height(p.x, p.y), p.y); xf[kind].append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.35)), o))
		if p.distance_to(DEN) < 14.0: xf[kind].pop_back(); continue
		var c := CollisionShape3D.new(); c.shape = cyl; c.position = o + Vector3.UP * 1.3; sb.add_child(c); add_obstacle(Vector3(p.x, p.y, 0.45)); trees.append([xf[kind][-1], SHAPES[kind]])
	_kit = [meshes, small, sb, cyl]
	for i in SHAPES.size():                   # single instances, so off-screen trees and their shadows are culled
		for x in xf[i]:
			var t := MeshInstance3D.new(); t.mesh = meshes[i]; t.transform = x; t.visibility_range_end = TREE_NEAR; t.add_to_group("trees_near"); add_child(t)
			var f := MeshInstance3D.new(); f.mesh = small[i]; f.transform = x; f.visibility_range_begin = TREE_NEAR; f.visibility_range_end = TREE_MID; f.add_to_group("trees_far"); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f); await _breathe()
var _kit := []
const TREE_NEAR := 95.0            # closer than this, trees have every leaf
const TREE_MID := 235.0            # beyond this they are drawn together, a patch of land at a time
func _far_trees() -> void:
	var tiny := [_acacia(8, 2), _broad(101, 2)]; var cells := {}; const C := 96.0
	for t in trees:
		var k := Vector2i((Vector2(t[0].origin.x, t[0].origin.z) / C).floor()); if not cells.has(k): cells[k] = []
		cells[k].append(t)
	for k in cells:
		var o := Vector3((k.x + 0.5) * C, 0, (k.y + 0.5) * C); o.y = ground(o.x, o.z); await _breathe()
		for kind in 2:
			var x := []; for t in cells[k]: if int(t[1] > 100) == kind: x.append(Transform3D(t[0].basis, t[0].origin - o))
			if x.is_empty(): continue
			var n := _multi(tiny[kind], x, self); n.position = o; n.visibility_range_begin = TREE_MID - C * 0.71; n.visibility_range_end = 1500.0; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_to_group("trees_tiny")
## One more acacia, after the first lot: kind 0..3.
func plant(p: Vector2, k: int, s: float, yaw: float) -> void:
	var o := Vector3(p.x, height(p.x, p.y), p.y); var x := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), o)
	var c := CollisionShape3D.new(); c.shape = _kit[3]; c.position = o + Vector3.UP * 1.3; _kit[2].add_child(c); add_obstacle(Vector3(p.x, p.y, 0.45)); trees.append([x, SHAPES[k]])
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
	for k in [Vector2(-78, 44), Vector2(98, 66), Vector2(-112, -98), Vector2(20, 118), Vector2(470, -110), Vector2(486, -92), Vector2(455, -126), Vector2(260, 420), Vector2(240, 436), Vector2(-250, 150), Vector2(-210, -430), Vector2(170, -210), Vector2(-520, -80), Vector2(430, 300), Vector2(-150, 480), Vector2(560, -330), Vector2(960, 1130), Vector2(934, 1108), Vector2(985, 1156), Vector2(-960, 180), Vector2(-640, 480), Vector2(420, 1210), Vector2(-160, 870), Vector2(-1040, 960), Vector2(1080, 380), Vector2(700, 480), Vector2(-420, -870), Vector2(1180, 900)]:                      # rock hills
		for i in 13: var a := randf() * TAU; var q := pow(randf(), 0.7) * 9.0; list.append([Vector3(k.x + cos(a) * q, 0, k.y + sin(a) * q), lerpf(4.4, 1.2, q / 9.0) * randf_range(0.75, 1.15), 1.25, maxf(0.0, 1.0 - q / 4.5) * 2.6])
	for i in 1300: list.append([Vector3(randf_range(-1330, 1330), 0, randf_range(-1330, 1330)), pow(randf(), 2.5) * 1.8 + 0.22])
	for i in list.size():
		var p: Vector3 = list[i][0]; var s: float = list[i][1]
		if Vector2(p.x, p.z).length() < 6 or river(p.x, p.z) < 4.0 and s > 0.8 or Vector2(p.x, p.z).distance_to(DEN) < 13.0 or not inside(Vector2(p.x, p.z), 6.0) or river_dist(Vector2(p.x, p.z)) < 9.0 or kept_clear(Vector2(p.x, p.z)): continue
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
var _tuft_far: ArrayMesh; var _herb: ArrayMesh; var _pebble: Mesh
func _make_tuft() -> void:
	_grass_mat = _shader("grass"); _tuft = _tuft_mesh(true); _tuft_far = _tuft_mesh(false)
	# a small herb between the grasses, and a stone
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 12
	for i in 9:
		var a := r.randf() * TAU; var c := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.02, 0.13) + Vector3.UP * r.randf_range(0.03, 0.17); var b := Basis.from_euler(Vector3(r.randf_range(-0.9, 0.9), a, r.randf_range(-0.6, 0.6))) * r.randf_range(0.07, 0.13); var col := Color(r.randf(), r.randf_range(0.3, 0.9), 0)
		for w in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: st.set_color(col); st.set_normal((Vector3.UP + c * 2.0).normalized()); st.set_uv(Vector2(w[0], w[1]) * 0.5 + Vector2(0.5, 0.5)); st.add_vertex(c + b * Vector3(w[0], 0, w[1]))
	_herb = st.commit(); var hm := _shader("leaves"); hm.set_shader_parameter("shade", Color(0.90, 0.80, 0.86)); _herb.surface_set_material(0, hm)
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 9; ball.rings = 5; st.create_from(ball, 0); var arr := st.commit_to_arrays(); var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in P.size(): var p := P[i]; P[i] = p * Vector3(1.0, 0.58, 0.78) * (1.0 + 0.16 * sin(p.x * 4.1 + p.y * 2.0) + 0.12 * sin(p.z * 5.3 + 1.0))
	arr[Mesh.ARRAY_VERTEX] = P; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); st = SurfaceTool.new(); st.create_from(am, 0); st.generate_normals(); _pebble = st.commit(); _pebble.surface_set_material(0, _shader("rock"))
## One tuft: bent blades in several lengths, a few broken ones lying low, and two stalks that carry seed. Far tufts are the same plant with fewer corners.
func _tuft_mesh(fine: bool) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5; var steps: Array = [0.0, 0.34, 0.68, 1.0] if fine else [0.0, 0.55, 1.0]
	for i in (17 if fine else 12):
		var stalk := i % 6 == 5; var a := r.randf() * TAU; var out := Vector3(cos(a), 0, sin(a)); var o := Vector3(cos(a * 2.7 + i), 0, sin(a * 1.9 + i)) * r.randf_range(0.0, 0.16); var h := r.randf_range(1.05, 1.32) if stalk else r.randf_range(0.42, 1.0); var w := 0.0022 if stalk else r.randf_range(0.0030, 0.0062) * (1.0 if fine else 1.7); var lean := r.randf_range(0.10, 0.22) if stalk else r.randf_range(0.16, 0.62); var rr := r.randf(); var turn := r.randf_range(-0.7, 0.7); var s := Vector3(-sin(a + turn), 0, cos(a + turn)); var pts: Array[Vector3] = []
		for t: float in steps: pts.append(o + out * lean * h * t * t + Vector3.UP * h * (t - 0.30 * lean * t * t * t))
		for k in pts.size() - 1:
			var t0: float = steps[k]; var t1: float = steps[k + 1]; var w0 := s * w * (1.0 - 0.55 * t0 * t0); var w1 := s * w * (1.0 - 0.55 * t1 * t1); var last := k == pts.size() - 2
			for q in ([[pts[k] - w0, t0], [pts[k] + w0, t0], [pts[k + 1], t1]] if last else [[pts[k] - w0, t0], [pts[k] + w0, t0], [pts[k + 1] - w1, t1], [pts[k] + w0, t0], [pts[k + 1] + w1, t1], [pts[k + 1] - w1, t1]]): st.set_uv(Vector2(q[1], rr)); st.set_uv2(Vector2.ZERO); st.set_normal(Vector3.UP); st.add_vertex(q[0])
		if stalk:                                  # the hanging ear of red oat grass
			var top := pts[-1]; var d := (out * 0.55 + Vector3.UP * 0.5).normalized()
			for e in (4 if fine else 2):
				var b := top - (top - pts[-2]) * e * (0.16 if fine else 0.30); var g := (d.rotated(Vector3.UP, (e % 2) * 1.5 - 0.75) + Vector3.DOWN * 0.35).normalized() * r.randf_range(0.06, 0.10); var side := s.rotated(Vector3.UP, e * 1.3) * (0.0042 if fine else 0.008)
				for q in [b, b + g * 0.45 - side, b + g * 0.45 + side, b + g * 0.45 - side, b + g, b + g * 0.45 + side]: st.set_uv(Vector2(1.0, rr)); st.set_uv2(Vector2(1.0, 0.0)); st.set_normal(Vector3.UP); st.add_vertex(q)
	var m := st.commit(); m.surface_set_material(0, _grass_mat); return m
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
	var n := 200 if _cells.is_empty() else 1
	if lion is Camera3D and _queue.size() > 24: n = 28 if _queue[0].distance_squared_to(c) <= 2 else 5      # a film has cut to another place: first what stands before the lens
	for i in mini(_queue.size(), n): _cell(_queue.pop_front())
func _cell(k: Vector2i) -> void:
	var r := RandomNumberGenerator.new(); r.seed = hash(k); var x := []; var open := 1.0 - 0.5 * plain(Vector2(k) * CELL); var road := _road_cells.has(Vector2i((Vector2(k) * CELL / 12.0).floor())) or _road_cells.has(Vector2i(((Vector2(k) + Vector2.ONE) * CELL / 12.0).floor())); if (Vector2(k) * CELL).distance_to(VILLAGE) < 120.0: open *= 0.45
	var shore := brim((Vector2(k) + Vector2.ONE * 0.5) * CELL, 8.0)
	for i in 1050:
		var px := (k.x + r.randf()) * CELL; var pz := (k.y + r.randf()) * CELL
		var pt := _patch.get_noise_2d(px, pz); var lu := lush(px, pz)
		if pool_dist(Vector2(px, pz)) < 9.5 or river(px, pz) < 5.2 + pt * 2.0 or in_den(px, pz, 6.0 + pt * 3.0) or r.randf() > 0.46 + pt * 1.6 + lu or road and track_dist(Vector2(px, pz)) < 2.4 + pt or not inside(Vector2(px, pz), 12.0) and fence_dist(Vector2(px, pz)) < 5.4 + pt: continue
		if worn(px, pz, pt * 4.0 - 1.2): continue
		if shore > -999.0:                      # trodden mud at the water's edge, with stands of sedge in places
			var up := ground(px, pz) - shore; if up < (-0.12 if pt > 0.16 else 0.10) or up < 0.55 and pt < 0.16 and r.randf() > up * 1.5: continue
		var h := lerpf(0.17, 0.72, smoothstep(0.02, 0.36, pt)) * r.randf_range(0.6, 1.25) * open + lu * 0.18
		if shore > -999.0: h *= lerpf(0.42, 1.0, smoothstep(0.1, 1.5, ground(px, pz) - shore))      # grazed and trodden short along the bank
		x.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.7 + h, h, 0.7 + h)), Vector3(px, ground(px, pz) - 0.02, pz)))
	var n := _multi(_tuft_far, x, self); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _cells[k] = n; _thin(k)
	for what in 2:                               # herbs and stones, only drawn near the eye
		var y := []
		for i in ([7, 9][what] as int):
			var p := (Vector2(k) + Vector2(r.randf(), r.randf())) * CELL; var g := ground(p.x, p.y)
			if pool_dist(p) < 9.5 or in_den(p.x, p.y, 3.0) or g < shore + 0.1 or road and track_dist(p) < 2.6 or what == 0 and (worn(p.x, p.y, 0.0) or _patch.get_noise_2d(p.x, p.y) < -0.06 or r.randf() > 0.55 + lush(p.x, p.y)) or what == 1 and _patch.get_noise_2d(p.x, p.y) > 0.12: continue
			var s := r.randf_range(0.7, 1.7) if what == 0 else 0.014 + 0.06 * pow(r.randf(), 3.0); y.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, g - 0.02 * float(what == 0) - s * 0.12 * what, p.y)))
		if y.size(): var b := _multi(_herb if what == 0 else _pebble, y, n); b.visibility_range_end = 34.0; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
## Far grass is drawn with fewer tufts: the ground colour carries it there.
func _thin(k: Vector2i) -> void:
	var m: MultiMesh = _cells[k].multimesh; var d := Vector2(k - _last).length()
	var near := _tuft if d < 1.6 else _tuft_far; if m.mesh != near: m.mesh = near
	m.visible_instance_count = int(m.instance_count * Options.grass(d))
