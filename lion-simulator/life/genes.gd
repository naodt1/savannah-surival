class_name Genes
## What a lion is born with: its type, build, fur and face. Shown on the body, felt in play, and passed on to cubs.
## The four types of the world's lions, and no others. kind: [the one it shows, one it may carry unseen].
enum {GREY, BLACK_MANE, WHITE, BROWN}
const COAT := [Color(0.93, 0.90, 0.85), Color(1.02, 0.95, 0.85), Color(1.68, 1.64, 1.55), Color(1.0, 0.86, 0.62)]
const PALE := [0.92, 0.46, 0.94, 0.26]                                              # how far the warm colour is washed out of the coat
const MANE := [["b5aca0", "8b837a", "675f58"], ["b98a52", "704a2c", "1b1618"], ["f7f0e0", "efe5cf", "e0d2b4"], ["b07c3c", "6f4a24", "35241a"]]      # around the face, between, outer edge
const OWN := ["muzzle", "cheeks", "limbs", "belly", "ears", "head", "height"]      # its own face and body, -1 .. 1
const FINE := ["spots", "lines", "nose", "eyes"]                                    # 0 .. 1
## build -1 lean .. 1 heavy; fur 0 thin .. 1 thick; reach: how far a mane covers shoulders and belly; shade: a touch lighter or darker than others of its type.
## marks -1 pale belly, legs and muzzle .. 1 dark back and dark legs.
static func plain() -> Dictionary: return {kind = [BLACK_MANE, BLACK_MANE], shade = 0.0, build = 0.0, fur = 0.5, reach = 0.65, marks = 0.0, muzzle = 0.0, cheeks = 0.0, limbs = 0.0, belly = 0.0, ears = 0.0, head = 0.0, height = 0.0, spots = 0.25, lines = 0.3, nose = 0.7, eyes = 0.5, seed = 0.0}
static func any_kind() -> int: var r := randf(); return BLACK_MANE if r < 0.38 else BROWN if r < 0.70 else GREY if r < 0.87 else WHITE
## A lion from the wild.
static func wild(k := -1) -> Dictionary:
	if k < 0: k = any_kind()
	var g := {kind = [k, any_kind() if randf() < 0.4 else k], shade = randf_range(-1.0, 1.0), build = clampf(randfn(0.0, 0.45), -1.0, 1.0), fur = clampf(randfn(0.5, 0.25), 0.0, 1.0), reach = clampf(randfn(0.45, 0.25), 0.0, 1.0), marks = randf_range(-1.0, 1.0)}
	own(g); return g
## Gives it a face of its own.
static func own(g: Dictionary) -> void:
	for k in OWN: g[k] = clampf(randfn(0.0, 0.6), -1.0, 1.0)
	for k in FINE: g[k] = randf()
	g.spots = pow(randf(), 1.6); g.seed = randf() * 90.0
## A cub is of one parent's type, now and then of one that a parent only carried. Everything else lands between the two, usually nearer to one of them.
static func mix(a: Dictionary, b: Dictionary) -> Dictionary:
	var g := {}; a = read(a); b = read(b)
	for k in ["build", "shade", "fur", "reach", "marks"]: g[k] = clampf(lerpf(a[k], b[k], smoothstep(0.1, 0.9, randf())) + randfn(0.0, 0.16 if k in ["build", "marks"] else 0.08), 0.0 if k in ["fur", "reach"] else -1.0, 1.0)
	for k in OWN: g[k] = clampf(lerpf(a[k], b[k], smoothstep(0.1, 0.9, randf())) + randfn(0.0, 0.22), -1.0, 1.0)
	for k in FINE: g[k] = clampf(lerpf(a[k], b[k], smoothstep(0.1, 0.9, randf())) + randfn(0.0, 0.12), 0.0, 1.0)
	g.seed = randf() * 90.0
	g.kind = [a.kind[int(randf() < 0.15)], b.kind[int(randf() < 0.15)]]; if randf() < 0.5: g.kind.reverse()
	return g
static func read(d: Variant) -> Dictionary:
	var g := plain(); if d is Dictionary: g.merge(d, true)
	if d is Dictionary and not d.has("muzzle"): own(g)      # from before each had a face of its own
	if d is Dictionary and not d.has("kind"): var k := _was(d); g.kind = [k, k]; if not d.has("reach"): g.reach = clampf(randfn(0.5, 0.2), 0.1, 0.9)
	g.kind = [clampi(int(g.kind[0]), 0, 3), clampi(int(g.kind[1]), 0, 3)]
	for k in ["tone", "mane", "ring", "ash", "white", "black"]: g.erase(k)
	return g
## Older saves had many more colours: each becomes the nearest of the four.
static func _was(d: Dictionary) -> int:
	var n := func(k: String) -> int: return int(d[k][0]) + int(d[k][1]) if d.has(k) else 0
	var w: int = n.call("white"); var b: int = n.call("black")
	if w and b or float(d.get("ash", 0.0)) > 0.5: return GREY
	if w: return WHITE
	if b: return BLACK_MANE if b == 2 else BROWN
	return BROWN if float(d.get("tone", 0.33)) > 0.5 else BLACK_MANE
static func kind(g: Dictionary) -> int: return int(g.kind[0])
static func tint(g: Dictionary) -> Color: var c: Color = COAT[kind(g)] * (1.0 + 0.06 * float(g.shade)); c.a = 1.0; return c
static func pale(g: Dictionary) -> float: return PALE[kind(g)]
static func mane_colours(g: Dictionary) -> Array[Color]: var out: Array[Color] = []; out.assign(MANE[kind(g)].map(func(q: String) -> Color: return Color(q).lightened(maxf(float(g.shade), 0.0) * 0.05).darkened(maxf(-float(g.shade), 0.0) * 0.08))); return out
## The type in a word. Lionesses and cubs have no mane, so theirs is named by the coat.
static func coat_word(g: Dictionary, maned := false) -> String: return ["greyish", "black-maned" if maned else "tawny", "white", "dark brown"][kind(g)]
static func build_word(g: Dictionary) -> String: return "lean" if g.build < -0.33 else "heavy" if g.build > 0.33 else "medium"
# ---- what it does
static func speed(g: Dictionary, male := true) -> float: return (1.0 - 0.06 * g.build) * (1.0 if male else 1.04)
static func wind(g: Dictionary) -> float: return 1.0 - 0.12 * g.build                         # breath for a long run
static func grip(g: Dictionary, male := true) -> float: return (1.0 + 0.28 * g.build) * (1.0 if male else 0.86)
static func strike(g: Dictionary, male := true) -> float: return (1.0 + 0.16 * g.build) * (1.0 if male else 0.66)
static func guard(g: Dictionary, male := true) -> float: return 1.0 + 0.14 * g.build + (0.16 * (g.fur - 0.5) if male else 0.0)      # a thick mane softens blows to the neck
static func hunger(g: Dictionary, male := true) -> float: return (1.0 + 0.14 * g.build) * (1.0 if male else 0.92)
static func thirst(g: Dictionary) -> float: return 1.0 + 0.16 * (g.fur - 0.5)                # and is hot to wear
