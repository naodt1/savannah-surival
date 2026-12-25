class_name Shapes
extends RefCounted
## Builds houses, towers, trains and bridges out of straight prisms and gives back one mesh. Every surface carries what the shaders need:
## UV metres along the wall and up, UV2.x width of a window bay, UV2.y storey height + 10 x glass colour, COLOR wall colour, COLOR.a what kind of wall (see KIND).
enum {PLAIN, GRID, RIBBON, FINS, CURTAIN, CABIN, SHEET, LAMP, BALCONY, CONCRETE, THATCH, STONE}
var xf := Transform3D.IDENTITY
var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var u2 := PackedVector2Array(); var col := PackedColorArray(); var ix := PackedInt32Array()
var shift := 0.0                       # slides the windows along, so that no two houses have the same ones lit
## A wall: colour, kind, bay width, storey height, glass colour 0..7
static func wall(c: Color, kind := PLAIN, bay := 3.2, storey := 3.3, glass := 0) -> Array: return [Color(c.r, c.g, c.b, (kind + 0.5) / 16.0), Vector2(bay, storey + 10.0 * glass)]
static func box2(w: float, d: float, at := Vector2.ZERO) -> PackedVector2Array: return PackedVector2Array([at + Vector2(-w, -d) * 0.5, at + Vector2(w, -d) * 0.5, at + Vector2(w, d) * 0.5, at + Vector2(-w, d) * 0.5])
static func round2(r: float, k: int, at := Vector2.ZERO, rz := 0.0, turn := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array(); for i in k: var a := TAU * i / k + turn; p.append(at + Vector2(cos(a) * r, sin(a) * (rz if rz > 0.0 else r)))
	return p
static func grown(p: PackedVector2Array, f: float, by := Vector2.ZERO) -> PackedVector2Array:
	var q := PackedVector2Array(); for a in p: q.append(a * f + by)
	return q
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nn: Array, t: Array, w: Array) -> void:
	var o := v.size(); v.append_array([xf * a, xf * b, xf * c, xf * d])
	for q: Vector3 in nn: n.append((xf.basis * q).normalized())
	uv.append_array(t); for i in 4: u2.append(w[1]); col.append(w[0])
	ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
## Ground plan a at height y0 up to plan b at height y1 (one height, or one for every corner). soft: a round wall. roof: what covers it.
func prism(a: PackedVector2Array, y0: float, b: PackedVector2Array, y1: Variant, w: Array, roof: Variant = null, soft := false) -> void:
	var k := a.size(); var tops := PackedFloat32Array(); for i in k: tops.append(y1[i] if y1 is Array else y1)
	var area := 0.0; for i in k: area += a[i].cross(a[(i + 1) % k])
	var turn := 1.0 if area > 0.0 else -1.0; var side: Array[Vector3] = []; var along := 0.0; var bay: float = w[1].x
	for i in k:
		var j := (i + 1) % k; var e := a[j] - a[i]
		if e.length() < 0.001: e = b[j] - b[i]
		var lean := (a[i] + a[j] - b[i] - b[j]).length() * 0.5 * signf((a[i] + a[j]).length() - (b[i] + b[j]).length()); side.append(Vector3(e.y * turn, lean / maxf(tops[i] - y0, 0.01) * e.length(), -e.x * turn).normalized())
	for i in k:
		var j := (i + 1) % k; var l := a[i].distance_to(a[j]); var l2 := b[i].distance_to(b[j]); if maxf(l, l2) < 0.002: continue
		var na := side[i]; var nb := side[i]
		if soft: na = (side[i] + side[(i + k - 1) % k]).normalized(); nb = (side[i] + side[j]).normalized()
		var s := along if soft else (roundf(maxf(l, l2) / bay) * 0.5 * bay - l * 0.5 if l > bay else 0.0); var off := roundf(shift / bay) * bay; s += off; along += l; var way := (a[j] - a[i]) / maxf(l, 0.001); var t := s + (b[i] - a[i]).dot(way) if l > 0.002 else s - l2 * 0.5; var t2 := t + (b[j] - b[i]).dot(way)      # window bays start whole at the corner
		var p0 := Vector3(a[i].x, y0, a[i].y); var p1 := Vector3(a[j].x, y0, a[j].y); var p2 := Vector3(b[j].x, tops[j], b[j].y); var p3 := Vector3(b[i].x, tops[i], b[i].y)
		if turn > 0.0: quad(p0, p1, p2, p3, [na, nb, nb, na], [Vector2(s, y0), Vector2(s + l, y0), Vector2(t2, tops[j]), Vector2(t, tops[i])], w)
		else: quad(p1, p0, p3, p2, [nb, na, na, nb], [Vector2(s + l, y0), Vector2(s, y0), Vector2(t, tops[i]), Vector2(t2, tops[j])], w)
	if roof == null: return
	var o := v.size(); var up := (Vector3(b[1].x, tops[1], b[1].y) - Vector3(b[0].x, tops[0], b[0].y)).cross(Vector3(b[2].x, tops[2], b[2].y) - Vector3(b[0].x, tops[0], b[0].y)).normalized(); if up.y < 0.0: up = -up
	for i in k: v.append(xf * Vector3(b[i].x, tops[i], b[i].y)); n.append(xf.basis * up); uv.append(b[i]); u2.append(roof[1]); col.append(roof[0])
	for i in range(1, k - 1): ix.append_array([o, o + i, o + i + 1] if turn > 0.0 else [o, o + i + 1, o + i])      # plans are convex
## The underside of a plan, for things one can stand below.
func below(p: PackedVector2Array, y: float, w: Array) -> void:
	var o := v.size(); var k := p.size(); var area := 0.0
	for i in k: area += p[i].cross(p[(i + 1) % k]); v.append(xf * Vector3(p[i].x, y, p[i].y)); n.append(xf.basis * Vector3.DOWN); uv.append(p[i]); u2.append(w[1]); col.append(w[0])
	for i in range(1, k - 1): ix.append_array([o, o + i + 1, o + i] if area > 0.0 else [o, o + i, o + i + 1])
func slab(at: Vector3, size: Vector3, w: Array, roof: Variant = null) -> void: box(at, size, w, roof); below(box2(size.x, size.z, Vector2(at.x, at.z)), at.y, w)
func box(at: Vector3, size: Vector3, w: Array, roof: Variant = null) -> void: var p := box2(size.x, size.z, Vector2(at.x, at.z)); prism(p, at.y, p, at.y + size.y, w, roof if roof != null else w)
## A beam between two points, square, for masts and lattices.
func beam(a: Vector3, b: Vector3, thick: float, w: Array) -> void:
	var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * thick * 0.5; var u := s.cross(d); var c := [s + u, s - u, -s - u, -s + u]
	for i in 4:
		var p: Vector3 = c[i]; var q: Vector3 = c[(i + 1) % 4]; var f := (p + q).normalized(); quad(a + p, b + p, b + q, a + q, [f, f, f, f], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], w)
func mesh(into: ArrayMesh = null) -> ArrayMesh:
	var m := into if into else ArrayMesh.new(); if v.is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = u2; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
## The same, as loose triangles, ready to be put into one mesh with many others: far quicker than fetching finished meshes back from the graphics card.
func loose() -> Array:
	var a := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray()]
	for i in ix: a[0].append(v[i]); a[1].append(n[i]); a[2].append(uv[i]); a[3].append(u2[i]); a[4].append(col[i])
	return a
static func heap() -> Array: return [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray()]
static func drop(into: Array, what: Array, x: Transform3D) -> void:
	into[0].append_array(x * (what[0] as PackedVector3Array)); into[1].append_array(Transform3D(x.basis.orthonormalized(), Vector3.ZERO) * (what[1] as PackedVector3Array)); for k in [2, 3, 4]: into[k].append_array(what[k])
static func pile(h: Array) -> ArrayMesh:
	var m := ArrayMesh.new(); if h[0].is_empty(): return m
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = h[0]; a[Mesh.ARRAY_NORMAL] = h[1]; a[Mesh.ARRAY_TEX_UV] = h[2]; a[Mesh.ARRAY_TEX_UV2] = h[3]; a[Mesh.ARRAY_COLOR] = h[4]; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
