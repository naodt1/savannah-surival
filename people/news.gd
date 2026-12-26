class_name News
extends RefCounted
## What people know about him. Everything he does near them is remembered with its day, and word gets around: what happens at the village is known at the camp a few hours later, and the other way round.
const TRAVEL := 0.3                       # days until the others have heard of it
const KEEP := 40.0
static var all: Array[Dictionary] = []    # k: what happened, day, place, and whatever else is worth knowing
static var now := 0.0
static func add(k: String, place: String, more := {}) -> Dictionary:
	var e := {k = k, day = now, place = place}; e.merge(more); all.append(e)
	while all.size() > 90 or not all.is_empty() and now - float(all[0].day) > KEEP: all.pop_front()
	return e
static func age(e: Dictionary) -> float: return maxf(now - float(e.day), 0.0)
## All of this kind that they know of at a place, the oldest first.
static func of(k: String, place: String, within := KEEP) -> Array:
	return all.filter(func(e: Dictionary) -> bool: return e.k == k and age(e) <= within and (e.place == place or e.place == "" or age(e) >= TRAVEL))
static func count(k: String, place: String, within := KEEP) -> int: return of(k, place, within).size()
static func last(k: String, place: String, within := KEEP) -> Dictionary: var l := of(k, place, within); return l[-1] if not l.is_empty() else {}
## Not twice in a short time: he ran after three women, but it is one story.
static func once(k: String, place: String, gap: float, more := {}) -> void:
	for e in all: if e.k == k and e.place == place and age(e) < gap: return
	add(k, place, more)
## How much of it is still felt: half of it is gone after so many days.
static func felt(k: String, place: String, half: float) -> float: return of(k, place).reduce(func(s: float, e: Dictionary) -> float: return s + pow(0.5, age(e) / half), 0.0)
## Another lion has his place now, or time went by in a way people forget faster.
static func older(days: float) -> void: for e in all: e.day = float(e.day) - days
static func to_list() -> Array: return all.duplicate(true)
static func from_list(l: Array) -> void:
	all.clear(); for e: Dictionary in l: all.append(e.duplicate())
static func clear() -> void: all.clear()
