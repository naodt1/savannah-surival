class_name Rival
extends Node
## One strange lion: the body is a Lion like yours, steered here from the mood of its group.
var me: Lion
var group: Pride
var world: Savanna
var card: Dictionary              # its entry in the group's roster: male, age, hp, name
var slot := 0
var _t := 0.0; var _roar := 0.0; var _hit := 0.0
var _stuck := 0.0; var _turn := 0.0; var _way := 1.0
var target: Lion
var fled := false                 # he has had enough
func _ready() -> void: process_physics_priority = -3; _roar = randf_range(0.5, 2.5) + slot
func _p(n: Node3D) -> Vector2: return Vector2(n.position.x, n.position.z)
func _go(to: Vector2, gait: String, amount := 1.0) -> void:
	var here := _p(me); var w := (to - here).normalized(); w = (w + world.avoid(here, w, me.speed)).normalized(); var dt := get_physics_process_delta_time()
	_stuck = _stuck + dt if me.is_on_wall() and me.get_real_velocity().length() < 0.3 else maxf(_stuck - dt, 0.0); _turn -= dt
	if _stuck > 0.8: _stuck = 0.0; _turn = 1.6; _way = -_way
	if _turn > 0.0: w = w.rotated(_way * 1.6)
	me.pose = 0; me.auto.y = -amount; me.auto.yaw = atan2(-w.x, -w.y); me.jogging = gait == "trot"
	if gait == "run": me.auto.sprint = true
func broken() -> bool: return me.health < (0.42 if card.male else 0.5)
func might() -> float: return 0.0 if me.health <= 0.0 or broken() or group.aside(card) else (1.0 if card.male else 0.6) * Life.vigour_at(card.age) * (1.0 + 0.16 * float(me.genes.build)) * lerpf(0.4, 1.0, me.health)
func _physics_process(dt: float) -> void:
	_t += dt; _roar -= dt; _hit -= dt; me.auto = {x = 0.0, y = 0.0}; card.hp = me.health
	if me.health <= 0.0: return
	if not broken() and not card.get("out", false): fled = false
	me.vigour = Life.vigour_at(card.age) * lerpf(0.65, 1.0, smoothstep(0.0, 0.6, me.health)) * (1.0 - 0.16 * clampf(group.doubt, 0.0, 1.0)); var foe := group.nearest_foe(me.position); var gap := foe.position.distance_to(me.position) if foe else INF
	var off := Vector2.from_angle(slot * 2.4 + 0.6) * (3.0 + slot * 1.7); var home := group.at + off; var look := -me.global_basis.z
	if foe and gap < 90.0 and group.mood != Pride.CALM: look = foe.position - me.position + Vector3.UP * 0.1
	var you := group.land.lion; var near := you.position.distance_to(me.position)
	if card.get("out", false):                                 # beaten: he leaves for good
		if not fled: _yield(foe, gap)
		if me.fight.state != Fight.YIELD: _flee(you, near)
		if near > 95.0: group.land.release(self); return
	elif group.yours and near < 16.0 and not card.male:         # she looks the new male over, and lets him come close
		look = you.position - me.position; me.pose = 0 if near > 7.0 else 1
		if absf(angle_difference(me.heading, atan2(-look.x, -look.z))) > 0.5 and me.pose == 0: _go(_p(you), "walk", 0.2)
	elif group.aside(card) and group.mood in [Pride.ADVANCE, Pride.FIGHT]:
		if foe and gap < 13.0: _go(_p(me) + (_p(me) - _p(foe)).normalized() * 8.0, "trot")
		else: me.pose = 0
	elif broken() and group.mood != Pride.CALM:
		if not fled: _yield(foe, gap)
		if me.fight.state != Fight.YIELD: _flee(foe, gap)
	else: match group.mood:
		Pride.CALM:
			var d := home.distance_to(_p(me))
			if d > (6.0 if group.moving else 2.5) or group.moving and d > 2.0: _go(home, "trot" if d > 14.0 else "walk")
			elif not group.moving: me.pose = 2 if slot % 3 != 1 else 1
		Pride.WARN:
			me.pose = 0; if foe and absf(angle_difference(me.heading, atan2(-look.x, -look.z))) > 0.4: _go(_p(foe), "walk", 0.3)
			if card.male or slot == 0: _call()
		Pride.ADVANCE:
			var keep := 7.5 + slot * 1.6
			me.auto.look = look
			if foe and gap < 11.0 and me.speed < 3.0: me.auto.face = foe; me.fight.foe = foe
			if foe and gap > keep: _go(_p(foe) + off * 0.6, "trot" if gap > 40.0 else "walk")
			elif foe and absf(angle_difference(me.heading, atan2(-look.x, -look.z))) > 0.4: _go(_p(foe), "walk", 0.3)
			if gap < 34.0: _call()
		Pride.FIGHT: _fight(dt)
		Pride.LEAVE: _flee(foe, gap)
	me.auto.look = look.normalized()
## Beaten: often he first drops low before the winner, teeth bared, and only then slips away.
func _yield(foe: Lion, gap: float) -> void:
	if me.fight.busy(): return
	fled = true; if foe and gap < 4.5 and randf() < 0.75: me.fight.give_up(foe)
func _call() -> void:
	if _roar <= 0.0 and me.speed < 0.4: _roar = randf_range(7.0, 12.0); me.auto.roar = true
func _flee(foe: Lion, gap: float) -> void:
	var to := group.way_out(_p(me))
	if foe and gap < 9.0 and me.health > 0.12 and randf() < 0.012: target = foe; _strike()      # turns to snap at whoever follows
	_go(to, "run" if gap < 30.0 and not me.winded else "trot")
func _fight(dt: float) -> void:
	if Engine.get_physics_frames() % 12 == slot % 12 or not is_instance_valid(target) or target.health <= 0.0: target = group.pick_target(self)
	if target == null: return
	var v := _p(target) - _p(me); var d := v.length()
	if d > 6.5: _go(_p(target), "run" if not me.winded else "trot")
	elif target.cub:
		if d > 1.75: _go(_p(target), "trot")
		elif _hit <= 0.0: _strike()
	else: me.fight.wage(target, dt)
func _strike() -> void: _hit = randf_range(1.15, 1.9); me.auto.attack = true
