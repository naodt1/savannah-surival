extends Node
## The long road, tested: -- --hunt goal rivals [mate sister]  <what>. what: rules (scent, sons, daughters, saving, ending) or fight land=N allies=K age=A
var M; var L: Lion; var P: Prides; var R: Realm; var F: Life
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func ok(t: String, c: bool) -> void: print("%s  %s" % ["ok  " if c else "WRONG", t])
func put(at: Vector2) -> void: L.global_position = Vector3(at.x, M.world.ground(at.x, at.y) + 0.1, at.y); L._safe = L.global_position; L.speed = 0.0; L.velocity = Vector3.ZERO
func _arg(a: PackedStringArray, k: String, d: float) -> float:
	for q in a: if q.begins_with(k + "="): return float(q.get_slice("=", 1))
	return d
func _ready() -> void:
	M = get_parent(); L = M.lion; P = M.prides; R = M.realm; F = M.life; L.auto = {x = 0.0}; P.next = 999.0; await frames(5); var a := OS.get_cmdline_user_args()
	R.note.connect(func(t: String) -> void: print("     note: ", t)); P.note.connect(func(t: String) -> void: print("     note: ", t)); F.note.connect(func(t: String) -> void: print("     note: ", t)); F.died.connect(func(c: String, _h: Variant) -> void: print("     DIED ", c))
	if a.has("fight"): await fight(a)
	elif a.has("company"): await company()
	elif a.has("pics"): await pics()
	else: await rules()
	get_tree().quit()
func fight(a: PackedStringArray) -> void:
	var g: Pride = P.list[int(_arg(a, "land", 0))]; F.age = _arg(a, "age", 5.0); F.apply(); g.at = g.centre; g.goal = g.at; g._wait = 9999.0; put(g.at + Vector2(0, 45)); L.hunt.food = 1.0; L.hunt.water = 1.0
	for i in int(_arg(a, "allies", 0)): R.add({name = ["Tano", "Rafi"][i], age = F.age, genes = Genes.wild()}, L.global_position + Vector3(2.5 * (i + 1), 0.2, 1))
	for q in [M.mate, M.sister]: if q and not q.gone: q.me.global_position = L.global_position + Vector3(-2.5, 0.2, 1)
	await frames(60); print("%s, %d males, might %.2f against %.2f: %s" % [g.name, g.males(), g.might(), P.our_might(L.position), R.odds(g)]); var t := 0; var hurt := 1.0
	for i in 60 * 170:
		var r := P.rival_near(L.position, 90.0)
		if r == null: L.auto = {x = 0.0}
		else:
			var v := r.position - L.position; var d := v.length(); L.auto = {x = 0.0, y = -1.0 if d > 1.7 else -0.12, yaw = atan2(-v.x, -v.z), sprint = d > 8.0, attack = d < 2.0 and i % 75 == 0}
			if F.health < 0.3 and not a.has("brave"): L.auto = {x = 0.0, y = -1.0, yaw = atan2(v.x, v.z), sprint = true}
		await frames(1); t += 1; hurt = minf(hurt, F.health)
		if g.yours or F.over: break
		if i % 600 == 599: print("  %ds me %.2f allies %s them %s mood %d" % [t / 60, F.health, R.allies.map(func(q: Ally) -> String: return "%.2f" % q.me.health), g.bodies.map(func(b: Rival) -> String: return "%s%.2f" % ["m" if b.card.male else "f", b.me.health]), g.mood])
	print("RESULT %s allies %d: %s after %d s, lowest health %.2f, allies left %d" % [g.name, int(_arg(a, "allies", 0)), "WON" if g.yours else "died" if F.over else "not won", t / 60, hurt, R.brothers().size()])
func company() -> void:
	put(Vector2(-15, 5)); var q := R.add({name = "Tano", age = 4.0, genes = Genes.wild()}, L.global_position + Vector3(6, 0.2, 6), false); await frames(60); ok("he keeps his distance as a stranger", not q.joined and R.brothers().is_empty())
	put(Vector2(q.me.position.x + 3.0, q.me.position.z)); await frames(30); ok("he can be asked", R.offer() == q); F.court(); ok("B makes him an ally", q.joined and R.brothers().size() == 1)
	L.auto = {x = 0.0, y = -1.0, yaw = 1.2, jog = true}; var worst := 0.0
	for i in 60 * 25: await frames(1); if i > 300: worst = maxf(worst, q.me.position.distance_to(L.position))
	ok("he keeps up on a walk, furthest %.0f m" % worst, worst < 45.0); L.auto = {x = 0.0}; L.pose = 2; await frames(60 * 12); ok("he lies down when you do (pose %d, %.0f m)" % [q.me.pose, q.me.position.distance_to(L.position)], q.me.pose == 2)
	L.pose = 0; put(Vector2(300, -300)); await frames(60 * 14); ok("he catches up after a jump (%.0f m)" % q.me.position.distance_to(L.position), q.me.position.distance_to(L.position) < 70.0)
	R._asked = M.day.days; for k in R.allies.duplicate(): R._drop(k)
	R._asked = M.day.days - 0.1; await frames(120); ok("a lone male turns up by himself", R.stranger() != null); if R.stranger(): print("     %.0f m away, %s, %.1f years" % [R.stranger().me.position.distance_to(L.position), R.stranger().called, R.stranger().age])
func rules() -> void:
	ok("eight prides in the park, three beyond", R.lands().size() == 8 and R.lands(false).size() == 3); ok("one land held at first, %d of %d" % [R.held(), R.total()], R.held() == 1 and R.total() == 9)
	ok("every wild lion has the natural type", P.list.all(func(p: Pride) -> bool: return p.cards.all(func(c: Dictionary) -> bool: return Genes.kind(c.genes) == Genes.BLACK_MANE)))
	var words := {}; for i in 400: var w := Genes.coat_word(Genes.wild(), true); words[w] = words.get(w, 0) + 1
	print("     manes in the wild: ", words)
	for p in P.list: ok("%s: free ground at the middle, %.0f m inside" % [p.name, Savanna.reach(p.centre)], Savanna.inside(p.centre, 40.0))
	put(Vector2(-15, 5)); var p: Pride = P.list[1]; P._won(p); ok("a land is won", R.held() == 2 and p.yours and p.scent == 1.0)
	var c0 := F.age; R.pass_time(4.2, 1.0); ok("scent grows old, %.2f" % p.scent, p.scent < 0.35); put(p.centre); P.mark_here(); ok("marking freshens it, %.2f" % p.scent, p.scent == 1.0); put(Vector2(-15, 5)); R.pass_time(7.0, 1.0); ok("left alone, strangers settle there", not p.yours and p.males() > 0 and R.lost == 1)
	P._won(p); var son := F.add_cub(3.7, true); son.called = "Baraka"; ok("a grown son stays", R.keep_son(son) and R.brothers().size() == 1 and R.brothers()[0].son); var g := F.add_cub(3.7, false); g.called = "Neema"; var at := R.settle(g); ok("a daughter keeps a land", at == p and p.kin == "Neema")
	await frames(30); var d := Save.take(M); var j: String = JSON.stringify(d); R.allies[0].me.health = 0.4; p.yours = false; Save.put(M, JSON.parse_string(j)); await frames(20); var p2: Pride = P.list[1]; ok("saved and loaded again (%d kB)" % (j.length() / 1024), p2.yours and p2.kin == "Neema" and R.allies.size() == 1 and R.allies[0].called == "Baraka" and R.allies[0].me.health > 0.9 and R.held() == 2)
	var got := [0]; R.crown.connect(func(all: bool) -> void: got[0] += 1; print("     the crown, all: ", all))
	for q in P.list: if q.park and not q.yours: P._won(q)
	await frames(40); ok("the whole park: the ending comes once", got[0] == 1 and R.crowned); for q in P.list: if not q.yours: P._won(q)
	await frames(40); ok("the wild land too", got[0] == 2 and R.beyond); var heir := F.add_cub(3.0, true); heir.called = "Simba"; F.carry_on(heir); await frames(30); ok("the son goes on with the land, %d of 9, brothers %s" % [R.held(), R.brothers().map(func(q: Ally) -> String: return q.called)], R.held() >= 7)
	F.leap(6); await frames(20); ok("half a year on: %d of 9, scents %s" % [R.held(), P.list.map(func(q: Pride) -> float: return snappedf(q.scent, 0.01))], R.held() >= 6)
	for t in F.story.slice(-8): print("     story: ", t)

func snap(nm: String) -> void:
	for i in 3: RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build_tools/out/goal_%s.png" % nm))
func pics() -> void:
	var U = M.screens; M.walked.fill(255); for p in P.list: p.met = true
	for i in 4: P._won(P.list[i])
	P.list[1].scent = 0.2; P.list[2].kin = "Neema"; for q in Savanna.PLACES.slice(0, 14): M.hud.known[q[0]] = true
	put(Vector2(20, 90)); R.add({name = "Tano", age = 5.0, genes = Genes.wild()}, L.global_position + Vector3(4, 0.3, -5)); var b := R.add({name = "Kito", age = 3.4, genes = Genes.wild()}, L.global_position + Vector3(-3, 0.3, -6)); b.me.genes.dark = 0.05; b.me.genes.gold = 0.1; b.me.set_male(true); M.cam.yaw = L.heading; await frames(150); M.cam.yaw = L.heading + 0.2; await frames(20); await snap("allies")
	U._chart(); for i in 40: await get_tree().process_frame
	await snap("map"); U._resume(); U._journal(); for i in 40: await get_tree().process_frame
	await snap("journal"); U._resume(); F.tell("Jabari and Tano go together from now on."); U.crowned(false); await get_tree().create_timer(6.5).timeout; await snap("crown"); U._resume()
	Options.v.natural = true; U._create(); await get_tree().create_timer(1.5).timeout; await snap("create"); Options.v.natural = false; U._begin(); await get_tree().create_timer(3.5).timeout; await snap("reel")
