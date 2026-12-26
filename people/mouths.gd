class_name Mouths
extends Object
## How a mouth moves while it speaks. The table is made from the recordings by build_tools/mouths.py: two letters for each 1/25 second.
static var busy := false                  # somebody is speaking now: the others listen
static var _all := {}
## At this moment of a recording: x how far open, y its shape from round (0) to broad (1).
static func at(line: String, t: float) -> Vector2:
	if _all.is_empty(): _all = JSON.parse_string(FileAccess.get_file_as_string("res://audio/people/mouths.json"))
	var s: String = _all.get(line, ""); var f := maxf(t, 0.0) * 25.0; var i := int(f); return Vector2(0.0, 0.5) if i * 2 + 1 >= s.length() else _one(s, i).lerp(_one(s, i + 1), f - i)
static func _one(s: String, i: int) -> Vector2: return Vector2(s.unicode_at(i * 2) - 97, s.unicode_at(i * 2 + 1) - 97) / 25.0 if i * 2 + 1 < s.length() else Vector2(0.0, 0.5)
