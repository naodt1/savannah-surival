class_name Genes
## What a lion is born with: its type, build, fur and face. Shown on the body, felt in play, and passed on to cubs.
## The four types of the world's lions, and no others. kind: [the one it shows, one it may carry unseen].
enum {GREY, BLACK_MANE, WHITE, BROWN}
const COAT := [Color(0.93, 0.90, 0.85), Color(1.02, 0.95, 0.85), Color(1.68, 1.64, 1.55), Color(1.0, 0.86, 0.62)]
const PALE := [0.92, 0.46, 0.94, 0.26]                                              # how far the warm colour is washed out of the coat
const MANE := [["b5aca0", "8b837a", "675f58"], ["b8986c", "5f4b38", "1d1915"], ["f7f0e0", "efe5cf", "e0d2b4"], ["a5865c", "594835", "2c241b"]]      # around the face, between, outer edge
const OWN := ["muzzle", "cheeks", "limbs", "belly", "ears", "head", "height"]      # its own face and body, -1 .. 1
const FINE := ["spots", "lines", "nose", "eyes"]                                    # 0 .. 1
## How far each may go and still look like a lion, tried out on the model: a slimmer muzzle bares the teeth, larger ears belong in a cartoon. In the wild they stay
## within -1 .. 1; the lion you make, and its cubs, may use all of it.
const SPAN := {muzzle = [-1.2, 2.2], cheeks = [-2.0, 2.2], limbs = [-1.6, 1.5], belly = [-1.2, 2.0], ears = [-1.2, 1.0], head = [-1.2, 1.2], height = [-1.6, 1.6], shade = [-2.0, 2.0], marks = [-2.0, 2.0], build = [-1.0, 1.0],
	spots = [0.0, 1.5], lines = [0.0, 1.0], nose = [0.0, 1.0], eyes = [0.0, 1.0], dark = [0.0, 1.0], gold = [0.08, 1.0], fur = [0.0, 1.0], reach = [0.05, 1.0]}
## The colour of the eyes: brown, amber or gold; paler and greyer in white lions. Never blue as in a cub.
static func iris(g: Dictionary) -> Vector3:
	var x := float(g.eyes); var c := Vector3(0.50, 0.44, 0.42).lerp(Vector3(1.0, 1.0, 0.95), smoothstep(0.0, 0.45, x)).lerp(Vector3(1.45, 1.55, 1.05), smoothstep(0.5, 1.0, x))
	return c.lerp(Vector3(1.0, 1.45, 2.6), 0.75) if kind(g) == WHITE else c
## build -1 lean .. 1 heavy; fur 0 thin .. 1 thick; reach: how far a mane covers shoulders and belly; shade: a touch lighter or darker than others of its type.
## marks -1 pale belly, legs and muzzle .. 1 dark back and dark legs.
static func plain() -> Dictionary: return {dark = 0.85, gold = 0.45, kind = [BLACK_MANE, BLACK_MANE], shade = 0.0, build = 0.0, fur = 0.5, reach = 0.65, marks = 0.0, muzzle = 0.0, cheeks = 0.0, limbs = 0.0, belly = 0.0, ears = 0.0, head = 0.0, height = 0.0, spots = 0.25, lines = 0.3, nose = 0.7, eyes = 0.5, seed = 0.0}
## A lion from the wild. All of them are of the one natural type here, sandy to golden, with manes from blond to almost black.
static func wild(k := BLACK_MANE) -> Dictionary:
	var g := {kind = [k, k], dark = pow(randf(), 0.75), gold = randf(), shade = randf_range(-1.0, 1.0), build = clampf(randfn(0.0, 0.45), -1.0, 1.0), fur = clampf(randfn(0.5, 0.25), 0.0, 1.0), reach = clampf(randfn(0.45, 0.25), 0.0, 1.0), marks = randf_range(-1.0, 1.0)}
	own(g); return g
## Gives it a face of its own.
static func own(g: Dictionary) -> void:
	for k in OWN: g[k] = clampf(randfn(0.0, 0.6), -1.0, 1.0)
	for k in FINE: g[k] = randf()
	g.spots = pow(randf(), 1.6); g.seed = randf() * 90.0
## A cub is of one parent's type, now and then of one that a parent only carried. Everything else lands between the two, usually nearer to one of them.
static func mix(a: Dictionary, b: Dictionary) -> Dictionary:
	var g := {}; a = read(a); b = read(b)
	for k in ["build", "shade", "fur", "reach", "marks", "dark", "gold"]: g[k] = clampf(lerpf(a[k], b[k], smoothstep(0.1, 0.9, randf())) + randfn(0.0, 0.16 if k in ["build", "marks"] else 0.08), minf(SPAN[k][0], 0.0), SPAN[k][1])
	for k in OWN: g[k] = clampf(lerpf(a[k], b[k], smoothstep(0.1, 0.9, randf())) + randfn(0.0, 0.22), SPAN[k][0], SPAN[k][1])
	for k in FINE: g[k] = clampf(lerpf(a[k], b[k], smoothstep(0.1, 0.9, randf())) + randfn(0.0, 0.12), SPAN[k][0], SPAN[k][1])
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
static func tint(g: Dictionary) -> Color:
	var c: Color = COAT[kind(g)] * (1.0 + 0.06 * float(g.shade))
	if kind(g) == BLACK_MANE: c *= Color(1.04, 1.03, 1.02).lerp(Color(1.03, 0.92, 0.74), float(g.gold))
	c.a = 1.0; return c
static func pale(g: Dictionary) -> float: return lerpf(0.62, 0.34, float(g.gold)) if kind(g) == BLACK_MANE else float(PALE[kind(g)])
static func mane_colours(g: Dictionary) -> Array[Color]: var out: Array[Color] = []; out.assign((_natural(g) if kind(g) == BLACK_MANE else MANE[kind(g)]).map(func(q: String) -> Color: return Color(q).lightened(maxf(float(g.shade), 0.0) * 0.05).darkened(maxf(-float(g.shade), 0.0) * 0.08))); return out
## The type in a word. Lionesses and cubs have no mane, so theirs is named by the coat.
static func coat_word(g: Dictionary, maned := false) -> String: return ["greyish", mane_word(g) if maned else "sandy" if g.gold < 0.33 else "tawny" if g.gold < 0.7 else "golden", "white", "dark brown"][kind(g)]
static func mane_word(g: Dictionary) -> String: return "blond-maned" if g.dark < 0.3 else "brown-maned" if g.dark < 0.68 else "black-maned"
const BLOND := ["d6bf95", "b99b6c", "967753"]
static func _natural(g: Dictionary) -> Array:
	var out := []
	for i in 3: out.append("#" + Color(BLOND[i]).lerp(Color(MANE[BLACK_MANE][i]), smoothstep(0.0, 0.9, float(g.dark))).to_html(false))
	return out
static func build_word(g: Dictionary) -> String: return "lean" if g.build < -0.33 else "heavy" if g.build > 0.33 else "medium"
# ---- what it does
static func speed(g: Dictionary, male := true) -> float: return (1.0 - 0.06 * g.build) * (1.0 if male else 1.04)
static func wind(g: Dictionary) -> float: return 1.0 - 0.12 * g.build                         # breath for a long run
static func grip(g: Dictionary, male := true) -> float: return (1.0 + 0.28 * g.build) * (1.0 if male else 0.86)
static func strike(g: Dictionary, male := true) -> float: return (1.0 + 0.16 * g.build) * (1.0 if male else 0.66)
static func guard(g: Dictionary, male := true) -> float: return 1.0 + 0.14 * g.build + (0.16 * (g.fur - 0.5) if male else 0.0)      # a thick mane softens blows to the neck
static func hunger(g: Dictionary, male := true) -> float: return (1.0 + 0.14 * g.build) * (1.0 if male else 0.92)
static func thirst(g: Dictionary) -> float: return 1.0 + 0.16 * (g.fur - 0.5)                # and is hot to wear
