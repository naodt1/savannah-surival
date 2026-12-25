class_name Skyline
extends RefCounted
## The towers of the city as they stand over the savanna: the famous ones by their true shape and height, more by chance between them, the low roofs and trees before them.
const P = preload("res://city/shapes.gd")
var s := Shapes.new()
var r := RandomNumberGenerator.new()
var tops: Array[Vector3] = []          # where the red lamps blink
var base := 0.0
var ground: Callable                   # height of the land at x, z
var stands: Array[Vector3] = []        # x, z, radius of every tower
var count := 0
const CREAM := Color(0.62, 0.55, 0.43); const WHITE := Color(0.70, 0.69, 0.66); const GREY := Color(0.42, 0.42, 0.42); const TAN := Color(0.52, 0.37, 0.22); const BROWN := Color(0.33, 0.18, 0.115); const PALE := Color(0.56, 0.57, 0.58); const ROOF := Color(0.30, 0.29, 0.28); const BRICK := Color(0.44, 0.20, 0.13)
func at(x: float, z: float, yaw := 0.0) -> void:
	count += 1; s.shift = 320.0 * count; s.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, base, z))
func top(p: Vector3) -> void: tops.append(s.xf * p)
func flat() -> Array: return P.wall(ROOF)
func mast(p: Vector3, h: float, thick := 1.3) -> void: s.prism(P.box2(thick, thick, Vector2(p.x, p.z)), p.y, P.box2(thick * 0.45, thick * 0.45, Vector2(p.x, p.z)), p.y + h, P.wall(Color(0.45, 0.45, 0.46))); top(p + Vector3.UP * h)
## Lift house, tanks and aerials: no roof in the city is bare.
func clutter(w: float, d: float, h: float, high := 5.0) -> void:
	s.box(Vector3(w * r.randf_range(-0.2, 0.2), h, d * r.randf_range(-0.15, 0.15)), Vector3(w * 0.42, high, d * 0.45), P.wall(PALE * 0.8), flat())
	for i in 3: s.box(Vector3(w * r.randf_range(-0.42, 0.42), h, d * r.randf_range(-0.4, 0.4)), Vector3(2.5, r.randf_range(1.8, 3.4), 2.5), P.wall(Color(0.2, 0.2, 0.21)))

# ---------------------------------------------------------------- the ones everybody knows
## The round brown tower with its saucer, and the clay-coloured tent of the assembly hall at its foot.
func round_tower(x: float, z: float) -> void:
	at(x, z, 0.3); var w := P.wall(BROWN, P.RIBBON, 2.6, 3.1, 3); s.prism(P.round2(15.2, 24), 0, P.round2(15.2, 24), 88, w, flat(), true)
	for i in 12: var a := TAU * i / 12.0; s.xf = Transform3D(Basis(Vector3.UP, a), Vector3(x, base, z)); s.box(Vector3(0, 0, 15.6), Vector3(1.5, 88, 1.6), P.wall(BROWN * 1.15))
	at(x, z); s.prism(P.round2(12.0, 24), 88, P.round2(12.0, 24), 91.5, P.wall(BROWN * 0.6), null, true); s.prism(P.round2(12.5, 24), 91.5, P.round2(20.5, 24), 98, P.wall(BROWN * 1.1), null, true); s.prism(P.round2(20.5, 24), 98, P.round2(19.6, 24), 99.6, P.wall(BROWN * 1.3), flat(), true)
	s.prism(P.round2(11.5, 24), 99.6, P.round2(11.5, 24), 102.6, P.wall(BROWN, P.RIBBON, 2.6, 3.0, 3), flat(), true); s.prism(P.round2(7, 12), 102.6, P.round2(7, 12), 105, P.wall(BROWN), flat(), true); top(Vector3(0, 106.5, 0))
	at(x + 34, z + 30); s.prism(P.round2(23, 12), 0, P.round2(24, 12), 7, P.wall(BROWN * 1.1, P.GRID), null); s.prism(P.round2(25, 12), 7, P.round2(3.0, 12), 31, P.wall(Color(0.46, 0.27, 0.17)), flat()); s.box(Vector3(-20, 0, 6), Vector3(70, 11, 24), P.wall(WHITE * 0.9, P.RIBBON), flat())
## Tapers from a square foot to a narrow blade, with a tall open mast on it.
func blade(x: float, z: float) -> void:
	at(x, z, 0.10); var w := P.wall(Color(0.55, 0.56, 0.57), P.FINS, 3.0, 3.8, 4); var f := P.box2(37, 34); var t := P.box2(17, 24)
	s.prism(f, 0, t, 140, w, flat()); s.prism(P.box2(4.2, 34.8), 6, P.box2(3.4, 24.8), 137, P.wall(Color(0.10, 0.12, 0.14), P.CURTAIN, 2.1, 3.8, 5)); s.prism(P.box2(15.5, 22), 140, P.box2(13, 20), 146, P.wall(PALE * 0.75, P.FINS, 2.0, 4.0), flat())
	for i in 3: var a := TAU * i / 3.0; var p := Vector3(cos(a) * 1.8, 146, sin(a) * 1.8); s.prism(P.box2(1.5, 1.5, Vector2(p.x, p.z)), 146, P.box2(1.5, 1.5, Vector2(p.x, p.z) * 1.5), 172, P.wall(PALE * 0.8)); s.prism(P.box2(1.5, 1.5, Vector2(p.x, p.z) * 1.5), 172, P.box2(0.9, 0.9), 186, P.wall(PALE * 0.8))
	mast(Vector3(0, 184, 0), 16, 1.4); s.box(Vector3(-30, 0, 2), Vector3(30, 42, 36), P.wall(PALE * 0.85, P.RIBBON, 3.2, 3.3, 7), flat()); s.box(Vector3(0, 0, 10), Vector3(62, 14, 42), P.wall(PALE, P.CURTAIN, 3.2, 4.0, 1), flat())
## Sand-coloured, stepped twice, under a copper pyramid with a needle.
func pyramid_tower(x: float, z: float) -> void:
	at(x, z, -0.2); var w := P.wall(Color(0.58, 0.50, 0.38), P.FINS, 3.1, 3.5, 1)
	s.box(Vector3.ZERO, Vector3(35, 24, 35), P.wall(Color(0.36, 0.12, 0.08), P.GRID), flat()); s.box(Vector3(0, 24, 0), Vector3(32, 84, 32), w, flat()); s.box(Vector3(0, 108, 0), Vector3(25, 20, 25), w, flat())
	for i in 4: var c := Vector2.from_angle(PI / 4 + i * PI / 2) * 21.5; s.box(Vector3(c.x, 24, c.y), Vector3(4, 80, 4), P.wall(Color(0.66, 0.58, 0.45)))
	s.prism(P.round2(15.5, 8), 128, P.round2(14.0, 8), 133, P.wall(CREAM), null); s.prism(P.round2(15.5, 8), 133, P.round2(1.0, 8), 147, P.wall(Color(0.50, 0.30, 0.22)), null); mast(Vector3(0, 146, 0), 17)
	s.box(Vector3(24, 0, 10), Vector3(34, 26, 40), P.wall(CREAM * 0.9, P.GRID), flat())
## Two pale glass blades side by side, one stepping up over the other, and its lower sisters.
func glass_twins(x: float, z: float) -> void:
	at(x, z, 0.12); var w := P.wall(Color(0.50, 0.54, 0.58), P.CURTAIN, 2.4, 4.2, 4); var lean := [184.0, 176.0, 176.0, 184.0]
	s.prism(P.box2(20, 36, Vector2(-9, 0)), 0, P.box2(20, 36, Vector2(-9, 0)), lean, w, flat()); s.prism(P.box2(18, 34, Vector2(11.5, 2)), 0, P.box2(18, 34, Vector2(11.5, 2)), [158.0, 164.0, 164.0, 158.0], P.wall(Color(0.45, 0.50, 0.56), P.CURTAIN, 2.4, 4.2, 1), flat()); s.box(Vector3(1.6, 0, 0), Vector3(3.2, 170, 30), P.wall(Color(0.12, 0.13, 0.15)))
	mast(Vector3(-9, 180, 0), 14); s.box(Vector3(0, 0, 6), Vector3(70, 20, 60), P.wall(PALE, P.CURTAIN, 3.2, 4.2, 1), flat())
	for q in [[-62.0, 30.0, 143.0, 0], [58.0, -26.0, 116.0, 1], [92.0, 18.0, 109.0, 1], [-104.0, -10.0, 109.0, 1], [126.0, -30.0, 103.0, 1]]:
		at(x + q[0], z + q[1], 0.12); var k := P.wall(WHITE * 0.85 if q[3] else Color(0.48, 0.52, 0.56), P.GRID if q[3] else P.CURTAIN, 3.0, 3.4, 4); s.box(Vector3.ZERO, Vector3(24, q[2] - 6, 20), k, flat()); s.box(Vector3(0, 0, 0), Vector3(9, q[2], 24), P.wall(PALE * 0.72, P.FINS), flat()); top(Vector3(0, q[2] + 1.0, 0))
## Slim shaft with cut corners and dark glass stripes; the landing deck on top is wider than the tower.
func deck_tower(x: float, z: float) -> void:
	at(x, z, 0.12); var c := 7.0; var h := 16.0; var p := PackedVector2Array([Vector2(-h + c, -h), Vector2(h - c, -h), Vector2(h, -h + c), Vector2(h, h - c), Vector2(h - c, h), Vector2(-h + c, h), Vector2(-h, h - c), Vector2(-h, -h + c)])
	s.prism(p, 0, p, 122, P.wall(Color(0.52, 0.54, 0.57), P.FINS, 4.4, 3.5, 5), flat())
	for i in 4: s.xf = Transform3D(Basis(Vector3.UP, 0.12 + i * PI / 2), Vector3(x, base, z)); for k in [-6.0, 6.0]: s.box(Vector3(k, 0, 16.3), Vector3(3.0, 122, 1.4), P.wall(Color(0.60, 0.61, 0.62)))
	s.xf = Transform3D(Basis(Vector3.UP, 0.12), Vector3(x, base, z)); s.prism(p, 122, P.grown(p, 1.18), 126, P.wall(PALE), null); s.prism(P.grown(p, 1.18), 126, P.grown(p, 1.18), 130, P.wall(PALE * 1.05), flat()); s.prism(P.grown(p, 0.72), 130, P.grown(p, 0.70), 136, P.wall(PALE * 0.7, P.FINS), flat()); s.box(Vector3(0, 136, 0), Vector3(9, 4, 9), P.wall(PALE * 0.8), flat()); top(Vector3(0, 141, 0)); top(Vector3(17, 131, 17)); top(Vector3(-17, 131, 17))
	s.box(Vector3(8, 0, 10), Vector3(60, 14, 50), P.wall(WHITE * 0.85, P.RIBBON), flat())
## Two round-ended slabs, one higher, full of dishes and aerials.
func aerial_towers(x: float, z: float) -> void:
	at(x, z, -0.25); var w := P.wall(Color(0.57, 0.50, 0.40), P.RIBBON, 3.0, 3.4, 7)
	for q in [[-11.0, 112.0], [12.0, 98.0]]: s.prism(P.round2(11.5, 18, Vector2(q[0], 0), 15.0), 0, P.round2(11.5, 18, Vector2(q[0], 0), 15.0), q[1], w, flat(), true)
	s.box(Vector3(0, 0, 0), Vector3(8, 118, 14), P.wall(CREAM * 0.8), flat()); mast(Vector3(0, 118, 0), 22); mast(Vector3(-13, 112, 3), 12, 0.9); mast(Vector3(-8, 112, -4), 9, 0.9); mast(Vector3(13, 98, 0), 14, 0.9)
func tan_house(x: float, z: float) -> void:
	at(x, z, 0.5); var w := P.wall(TAN, P.GRID, 2.8, 3.1, 3)
	s.box(Vector3(-13, 0, 0), Vector3(16, 84, 20), w, flat()); s.box(Vector3(3, 0, 3), Vector3(16, 74, 20), w, flat()); s.box(Vector3(18, 0, 6), Vector3(14, 62, 20), w, flat()); s.box(Vector3(-4.5, 0, -8), Vector3(7, 89, 7), P.wall(TAN * 0.75), flat()); top(Vector3(-4.5, 90, -8))
func stair_glass(x: float, z: float) -> void:      # blue glass in a white frame, stepping up to a point
	at(x, z, -0.1); var w := P.wall(WHITE, P.CURTAIN, 2.8, 3.8, 1)
	for i in 5: s.box(Vector3(0, 0, i * 1.5), Vector3(38 - i * 6.5, 62 + i * 8, 24 - i * 2), w, flat())
	mast(Vector3(0, 94, 5), 10); s.box(Vector3(-20.5, 0, 0), Vector3(3, 66, 25), P.wall(WHITE)); s.box(Vector3(20.5, 0, 0), Vector3(3, 66, 25), P.wall(WHITE))
func bent_glass(x: float, z: float, h: float, tint: int) -> void:      # a slab with a hollow round front
	at(x, z, r.randf_range(-0.3, 0.3)); var p := PackedVector2Array()
	for i in 9: var t := i / 8.0 * 2.0 - 1.0; p.append(Vector2(-t * 20.0, 12.0 - 5.0 * (1.0 - t * t)))
	var w := P.wall(Color(0.34, 0.40, 0.44), P.CURTAIN, 2.2, 3.7, tint)
	for i in 8: s.prism(PackedVector2Array([Vector2(p[i].x, -8), Vector2(p[i + 1].x, -8), p[i + 1], p[i]]), 0, PackedVector2Array([Vector2(p[i].x, -8), Vector2(p[i + 1].x, -8), p[i + 1], p[i]]), h - absf(i - 6.0) * 1.2, w, flat())
	s.box(Vector3(0, h - 9, -4), Vector3(12, 14, 7), P.wall(PALE * 0.8), flat()); top(Vector3(0, h + 6, -4))
func crystal(x: float, z: float) -> void:      # cut like a gem: every face leans another way
	at(x, z, 0.35); var a := P.box2(34, 30); var m := PackedVector2Array([Vector2(-13, -17), Vector2(19, -12), Vector2(14, 17), Vector2(-18, 12)]); var t := PackedVector2Array([Vector2(-15, -9), Vector2(8, -14), Vector2(15, 8), Vector2(-7, 14)])
	var w := P.wall(Color(0.26, 0.33, 0.38), P.CURTAIN, 2.6, 3.9, 2); s.prism(a, 0, m, 66, w); s.prism(m, 66, t, [112.0, 128.0, 133.0, 118.0], w, P.wall(Color(0.2, 0.27, 0.32), P.CURTAIN, 2.6, 3.9, 2)); mast(Vector3(8, 126, 4), 12, 1.0)
func brown_pair(x: float, z: float) -> void:
	at(x, z, 0.08); var w := P.wall(Color(0.42, 0.30, 0.20), P.GRID, 2.7, 3.4, 3)
	for k in [-1.0, 1.0]: s.box(Vector3(k * 15, 0, k * 3), Vector3(19, 96, 22), w, flat()); s.box(Vector3(k * 15, 96, k * 3), Vector3(12, 5, 12), P.wall(TAN * 0.8), flat())
	s.box(Vector3.ZERO, Vector3(12, 103, 12), P.wall(TAN * 0.9), flat()); top(Vector3(0, 104, 0)); s.box(Vector3(0, 0, 8), Vector3(70, 16, 50), P.wall(TAN, P.RIBBON), flat())
func drums(x: float, z: float) -> void:      # two silver drums with a red band between
	at(x, z); for k in [-1.0, 1.0]: s.prism(P.round2(11, 20, Vector2(k * 14, 0)), 0, P.round2(11, 20, Vector2(k * 14, 0)), 78, P.wall(WHITE, P.RIBBON, 3.0, 4.0, 1), flat(), true); s.prism(P.round2(8, 16, Vector2(k * 14, 0)), 78, P.round2(8, 16, Vector2(k * 14, 0)), 83, P.wall(BRICK), flat(), true)
	s.box(Vector3.ZERO, Vector3(14, 80, 12), P.wall(PALE * 0.8, P.CURTAIN, 2.8, 4, 1), flat()); mast(Vector3(0, 80, 0), 11, 1.0)
func wavy(x: float, z: float) -> void:      # swells and draws in again, floor by floor
	at(x, z, 0.4); var w := P.wall(Color(0.60, 0.62, 0.64), P.RIBBON, 3.0, 3.6, 4); var k := 10; var rad := func(i: int) -> float: return 14.5 + 3.0 * sin(i * 1.45 + 0.5)
	for i in k: s.prism(P.round2(rad.call(i), 18, Vector2.ZERO, rad.call(i) * 0.86), i * 12.0, P.round2(rad.call(i + 1), 18, Vector2.ZERO, rad.call(i + 1) * 0.86), (i + 1) * 12.0, w, flat() if i == k - 1 else null, true)
	s.prism(P.round2(8, 12), 120, P.round2(8, 12), 126, P.wall(PALE), flat(), true); top(Vector3(0, 127, 0))
func clock_tower(x: float, z: float) -> void:
	at(x, z); s.box(Vector3.ZERO, Vector3(8, 34, 8), P.wall(CREAM), flat()); s.box(Vector3(0, 34, 0), Vector3(9.5, 9, 9.5), P.wall(WHITE), flat()); s.box(Vector3(0, 43, 0), Vector3(6, 4, 6), P.wall(CREAM * 0.8), flat()); s.box(Vector3(24, 0, 4), Vector3(90, 13, 22), P.wall(WHITE * 0.95, P.GRID), flat())
func spike_house(x: float, z: float) -> void:      # white, three-cornered, drawn up to a point
	at(x, z, 0.2); var a := PackedVector2Array([Vector2(-17, 11), Vector2(17, 11), Vector2(0, -17)]); s.prism(a, 0, a, 66, P.wall(WHITE * 1.1, P.RIBBON, 3.0, 3.8, 1), flat()); s.prism(P.grown(a, 0.8), 66, P.grown(a, 0.1), 80, P.wall(WHITE)); mast(Vector3(0, 78, 0), 14, 1.0)
func sail(x: float, z: float, h: float) -> void:      # a slanted roof line, glass towards the park
	at(x, z, r.randf_range(-0.2, 0.2)); var p := P.box2(30, 20); s.prism(p, 0, p, [h * 0.80, h, h, h * 0.80], P.wall(Color(0.36, 0.42, 0.47), P.CURTAIN, 2.4, 3.8, 1), flat()); s.box(Vector3(16.5, 0, 0), Vector3(4, h * 1.03, 21), P.wall(WHITE)); top(Vector3(16.5, h * 1.03 + 1, 0))
func lantern(x: float, z: float) -> void:      # the new parliament offices
	at(x, z, 0.2); var p := P.round2(17, 8, Vector2.ZERO, 0.0, PI / 8); s.prism(p, 0, p, 108, P.wall(Color(0.56, 0.52, 0.45), P.FINS, 3.0, 3.8, 1), flat()); s.prism(P.grown(p, 0.8), 108, P.grown(p, 0.74), 119, P.wall(Color(0.40, 0.44, 0.48), P.CURTAIN, 2.4, 3.6, 4), flat()); mast(Vector3(0, 119, 0), 9, 1.1)
## Still being built: bare floors on pillars and a crane over it.
func unfinished(x: float, z: float, h: float) -> void:
	at(x, z, r.randf_range(-0.4, 0.4)); s.box(Vector3.ZERO, Vector3(26, h, 22), P.wall(Color(0.33, 0.32, 0.31), P.GRID, 4.2, 3.4, 0), flat()); s.box(Vector3(4, h, 0), Vector3(8, 6, 8), P.wall(GREY), flat())
	var c := P.wall(Color(0.55, 0.40, 0.08)); var y := h + 26.0; s.box(Vector3(17, 0, 0), Vector3(1.7, y, 1.7), c); s.box(Vector3(17 - 17, y - 2, 0), Vector3(48, 1.6, 1.4), c); s.box(Vector3(17 + 13, y - 2, 0), Vector3(16, 1.8, 1.6), c); s.box(Vector3(36, y - 5, 0), Vector3(4, 4, 3), P.wall(GREY)); s.beam(Vector3(17, y + 6, 0), Vector3(-16, y, 0), 0.6, c); s.beam(Vector3(17, y + 6, 0), Vector3(36, y, 0), 0.6, c); s.box(Vector3(17, y, 0), Vector3(1.6, 6, 1.6), c); top(Vector3(17, y + 7, 0))
## An office or flats like a hundred others, never twice the same.
func common(x: float, z: float, h: float) -> void:
	at(x, z, r.randf_range(-0.35, 0.35)); var c: Color = [CREAM, WHITE, PALE, TAN * 1.1, GREY * 1.2, Color(0.60, 0.50, 0.40), WHITE * 0.9, Color(0.52, 0.36, 0.30)][r.randi() % 8]; var a := r.randf_range(18, 34); var b := r.randf_range(15, 24); var g := r.randi() % 8
	var w := P.wall(c, [P.GRID, P.GRID, P.RIBBON, P.FINS, P.CURTAIN, P.BALCONY][r.randi() % 6], r.randf_range(2.6, 3.8), r.randf_range(3.1, 3.8), g)
	match r.randi() % 6:
		0: s.box(Vector3.ZERO, Vector3(a, h, b), w, flat()); s.box(Vector3(a * 0.5, 0, 0), Vector3(5, h + 5, b * 0.6), P.wall(c * 0.75), flat())
		1: s.box(Vector3.ZERO, Vector3(a, h * 0.74, b), w, flat()); s.box(Vector3(-a * 0.12, h * 0.74, 0), Vector3(a * 0.7, h * 0.26, b * 0.85), w, flat())
		2: s.box(Vector3(-a * 0.32, 0, 0), Vector3(a * 0.55, h, b), w, flat()); s.box(Vector3(a * 0.32, 0, 2), Vector3(a * 0.55, h * 0.86, b), w, flat()); s.box(Vector3.ZERO, Vector3(5, h + 4, b * 0.7), P.wall(c * 0.7), flat())
		3: var p := P.round2(a * 0.5, 16, Vector2.ZERO, b * 0.5); s.prism(p, 0, p, h, w, flat(), true)
		4: s.prism(P.box2(a, b), 0, P.box2(a, b), [h * 0.9, h * 0.9, h, h], w, flat())
		5: s.box(Vector3.ZERO, Vector3(a, h - 4, b), w, flat()); s.box(Vector3(0, h - 4, 0), Vector3(a + 2.4, 1.2, b + 2.4), P.wall(c * 0.85), flat()); s.box(Vector3(0, h - 3, 0), Vector3(a * 0.8, 3.5, b * 0.8), P.wall(c * 0.8), flat())
	clutter(a, b, h); if h > 55.0 and r.randf() < 0.5: mast(Vector3(r.randf_range(-4, 4), h, 0), r.randf_range(8, 17), 0.9)
	elif h > 70.0: top(Vector3(0, h + 5, 0))
	if r.randf() < 0.5: s.box(Vector3(0, 0, 4), Vector3(a + 18, 12, b + 14), P.wall(c * 0.95, P.RIBBON), flat())

func towers(c: Vector2, level: float) -> void:
	r.seed = 254; base = level; var x := c.x; var z := c.y
	for q: Array in [[blade, -330, 40], [pyramid_tower, -395, -60], [crystal, -232, -20], [spike_house, -175, 70], [glass_twins, -800, -520], [wavy, -930, -430],
		[round_tower, 40, 40], [deck_tower, 292, 90], [aerial_towers, 118, -110], [tan_house, 78, -40], [stair_glass, 205, -70], [brown_pair, -60, -70], [drums, 250, -30], [clock_tower, -28, 130], [lantern, -8, 10]]: (q[0] as Callable).call(x + q[1], z + q[2]); stands.append(Vector3(x + q[1], z + q[2], 30.0))
	stands.append(Vector3(x - 800, z - 520, 130.0)); stands.append(Vector3(x + 74, z + 70, 26.0))
	bent_glass(x + 158, z + 20, 88, 1); bent_glass(x + 345, z - 60, 83, 2); sail(x - 265, z - 90, 109); sail(x + 395, z + 10, 66); for q in [Vector2(158, 20), Vector2(345, -60), Vector2(-265, -90), Vector2(395, 10)]: stands.append(Vector3(x + q.x, z + q.y, 26.0))
	unfinished(x - 440, z + 50, 74); unfinished(x + 455, z - 90, 52); stands.append(Vector3(x - 440, z + 50, 26.0)); stands.append(Vector3(x + 455, z - 90, 26.0))
	# the rest: thick around the middle and on the hill to the west, thinning out
	for q in [[Vector2(190, -40), Vector2(215, 170), 27, 34.0, 88.0], [Vector2(-320, 0), Vector2(170, 130), 15, 36.0, 98.0], [Vector2(-820, -480), Vector2(260, 160), 7, 34.0, 80.0], [Vector2(-30, -60), Vector2(620, 240), 14, 24.0, 48.0]]:
		var left: int = q[2]
		for i in 900:
			if left == 0: break
			var p: Vector2 = c + q[0] + Vector2(r.randfn(0, 0.5), r.randf_range(-1, 1)) * (q[1] as Vector2); var ok := true
			for o in stands: if Vector2(o.x, o.y).distance_to(p) < o.z + 13.0: ok = false; break
			if ok: left -= 1; common(p.x, p.y, lerpf(q[3], q[4], pow(r.randf(), 1.7))); stands.append(Vector3(p.x, p.y, 17.0))
## The low city: thousands of plain houses, each one stretched box. Returns places, sizes and colours for one MultiMesh, and the same for the trees between them.
func low(c: Vector2, half: float, ok: Callable) -> Array:
	var houses := []; var trees := []; var walls := [CREAM, WHITE, WHITE * 0.85, PALE, TAN, Color(0.58, 0.46, 0.33), Color(0.52, 0.44, 0.40), GREY * 1.1, BRICK * 1.1, Color(0.46, 0.52, 0.56)]
	for i in 3300:
		var t := pow(r.randf(), 1.15); var z := lerpf(-half - 40.0, c.y - 750.0, t); var x := r.randf_range(-1.0, 1.0) * lerpf(half * 1.12, 2300.0, t) + c.x * t * 0.5
		if i % 11 == 0: x = half + r.randf_range(40, 700); z = r.randf_range(-half, 350)
		if not ok.call(Vector2(x, z)): continue
		var mid := exp(-pow((x - c.x + 60.0) / 620.0, 2.0)) * smoothstep(half + 200.0, half + 620.0, -z); var green := smoothstep(200.0, -1300.0, x - c.x) * 0.45 + 0.24
		if r.randf() < green * (1.0 - mid * 0.45): var q := r.randf_range(7, 13); trees.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(q * r.randf_range(0.9, 1.6), q * r.randf_range(0.7, 1.05), q)), Vector3(x, ground.call(x, z) + q * 0.35, z)), Color(0.085, 0.115, 0.045).lerp(Color(0.13, 0.15, 0.06), r.randf())]); continue
		var h := lerpf(r.randf_range(4, 13), r.randf_range(12, 34), mid) + (r.randf_range(4, 16) if r.randf() < 0.16 else 0.0); var a := r.randf_range(10, 26); var b := r.randf_range(9, 18)
		if h < 9.0 and r.randf() < 0.3: a *= 2.0; b *= 1.6
		var near := false; for o in stands: if absf(o.x - x) < o.z + 9.0 and absf(o.y - z) < o.z + 7.0: near = true; break
		if near: continue
		houses.append([Transform3D(Basis(Vector3.UP, (r.randi() % 2) * PI / 2 + 0.22 * sin(x * 0.004) + r.randf_range(-0.06, 0.06)).scaled(Vector3(a, h + 3.0, b)), Vector3(x, ground.call(x, z) - 3.0, z)), (walls[r.randi() % walls.size()] as Color) * r.randf_range(0.62, 0.90)])
	return [houses, trees]
