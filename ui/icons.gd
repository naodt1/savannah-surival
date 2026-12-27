class_name Icons
## Small ink drawings, all on a 24 by 24 grid: white here, coloured where they are used.
const F := 'fill="#fff" stroke="none" '; const L := 'fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" '
const ALL := {
	"food": '<path FF fill-rule="evenodd" d="M14.6 3.2c4.2.4 7 3.6 6.6 7.4-.4 4-4 5.6-7 6.6-1.7.6-2.3 1.5-3.4 2.8-1 1.2-2.5 1.5-3.6.6-.8-.6-1-1.4-.7-2.3-.9.4-1.9.3-2.6-.4-.9-.9-.8-2.3.2-3.2.9-.8 1.9-1.3 2.3-2.6C7.5 8.3 9.3 2.7 14.6 3.2zM15.2 7a3 3 0 1 0 0 6 3 3 0 0 0 0-6z"/>',
	"water": '<path FF d="M12 2.5c3.2 4.2 6.5 7.8 6.5 12a6.5 6.5 0 0 1-13 0c0-4.2 3.3-7.8 6.5-12z"/>',
	"breath": '<path LL d="M3 9h10.5a2.7 2.7 0 1 0-2.6-3.5M3 13h15.5a2.7 2.7 0 1 1-2.6 3.5M3 17h7.5a2 2 0 1 1-1.9 2.6"/>',
	"hidden": '<path FF d="M12 21C11 14 11.5 8 14 2.5c0 6-.8 12 .4 18.5zM10.5 21C9.5 15 7.5 11 4 7.5 5 13 6.5 17 7.5 21zM15.5 21c.3-4 1.8-7.5 5-10.5-.9 4-1.5 7-1.7 10.5zM6 21c-.6-2.5-1.7-4.3-3.5-6 0 2.3.5 4 1 6z"/>',
	"health": '<path FF d="M12 21C5.5 16.2 2.5 12.8 2.5 8.8A4.9 4.9 0 0 1 12 6.6a4.9 4.9 0 0 1 9.5 2.2c0 4-3 7.4-9.5 12.2z"/>',
	"paw": '<g FF><ellipse cx="4.6" cy="11" rx="2.1" ry="2.9" transform="rotate(-24 4.6 11)"/><ellipse cx="9.2" cy="6" rx="2.2" ry="3.2" transform="rotate(-7 9.2 6)"/><ellipse cx="14.8" cy="6" rx="2.2" ry="3.2" transform="rotate(7 14.8 6)"/><ellipse cx="19.4" cy="11" rx="2.1" ry="2.9" transform="rotate(24 19.4 11)"/><path d="M12 11c3 0 6 3.5 6 6.7 0 2.2-1.7 3.3-3.3 2.8-1.7-.5-3.7-.5-5.4 0C7.7 21 6 19.9 6 17.7 6 14.5 9 11 12 11z"/></g>',
	"den": '<path FF fill-rule="evenodd" d="M1.5 20.5 7 9.5l3.5-2L13 4l4 3 1.5 5 4 8.5zM8.5 20.5h7c.3-4-.8-7-3.5-7s-3.8 3-3.5 7z"/>',
	"sunrise": '<path FF d="M5 17a7 7 0 0 1 14 0z"/><path LL d="M2 20.5h20M12 3.5v3M4 7.5l2 2M20 7.5l-2 2"/>',
	"moon": '<path FF d="M15 3a9.3 9.3 0 1 0 6 13.5A8 8 0 0 1 15 3z"/>',
	"go": '<path FF d="M6 3.5 20 12 6 20.5z"/>',
	"book": '<path LL d="M12 6c-2.5-1.8-5.5-2.2-9-1.8v14c3.5-.4 6.5 0 9 1.8 2.5-1.8 5.5-2.2 9-1.8v-14C17.5 3.8 14.5 4.2 12 6zM12 6v14"/>',
	"guide": '<path LL d="M5 3.5h13.5v17H5zM8.5 3.5v17"/><path LL d="M12 9.2c.2-2.4 3.7-2.2 3.5.1-.1 1.4-1.7 1.5-1.7 3M13.8 15.5v.1"/>',
	"gear": '<path FF fill-rule="evenodd" d="M10.3 2h3.4l.6 2.7 1.7.7 2.4-1.5 2.4 2.4-1.5 2.4.7 1.7 2.7.6v3.4l-2.7.6-.7 1.7 1.5 2.4-2.4 2.4-2.4-1.5-1.7.7-.6 2.7h-3.4l-.6-2.7-1.7-.7-2.4 1.5-2.4-2.4 1.5-2.4-.7-1.7L1.3 14.4V11l2.7-.6.7-1.7-1.5-2.4 2.4-2.4L8 5.4l1.7-.7zM12 8.6a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z"/>',
	"leave": '<path LL d="M13.5 3.5H5v17h8.5M10 12h11M17 8l4 4-4 4"/>',
	"save": '<path FF d="M6 2.5h12V21l-6-4.6L6 21z"/>',
	"load": '<path FF d="M2.5 5h7l2.2 2.6H21.5V19.5h-19z"/>',
	"map": '<path LL d="M3 6l6-2.5 6 2.5 6-2.5V18l-6 2.5L9 18l-6 2.5zM9 3.5V18M15 6v14.5"/>',
	"journal": '<path FF d="M21 2.5C12.5 3 7 7.5 6 15l-3 6 1.5.5L7.3 17c6.7-.5 9.7-3.5 10.7-7l-3-.3 3.9-1.7c1.1-1.9 1.7-3.5 2.1-5.5z"/>',
	"claw": '<path LL2 d="M5.5 3.5c1.5 6 1 11-1.5 17M12 3.5c1.5 6 1 11-1.5 17M18.5 3.5c1.5 6 1 11-1.5 17"/>',
	"roar": '<path FF d="M2.5 9h4L12 4.5v15L6.5 15h-4z"/><path LL d="M15 9c1.3 2 1.3 4 0 6M18 6.5c2.7 3.5 2.7 7.5 0 11"/>',
	"carry": '<path LL d="M12 3v11M7.5 9.5 12 14l4.5-4.5M4 16v4.5h16V16"/>',
	"flag": '<path LL d="M5.5 21V3.5"/><path FF d="M6 4c4-2 7 2 13 0v9.5c-6 2-9-2-13 0z"/>',
	"run": '<path LL2 d="M4 5l7 7-7 7M12.5 5l7 7-7 7"/>',
	"danger": '<path FF fill-rule="evenodd" d="M12 2.5 23 21H1zM10.9 9.5h2.2l-.4 6h-1.4zM12 16.7a1.3 1.3 0 1 0 0 2.6 1.3 1.3 0 0 0 0-2.6z"/>',
	"rival": '<path FF fill-rule="evenodd" d="M12 1.8l2.7 1.9 3.3.1 1 3.1 2.6 2-.9 3.1.9 3.2-2.6 2-1 3.1-3.3.1L12 22.2l-2.7-1.8-3.3-.1-1-3.1-2.6-2 .9-3.2-.9-3.1 2.6-2 1-3.1 3.3-.1zM8.3 9.2a1.3 1.3 0 1 0 0 2.6 1.3 1.3 0 0 0 0-2.6zm7.4 0a1.3 1.3 0 1 0 0 2.6 1.3 1.3 0 0 0 0-2.6zM9.8 14l2.2 2.6 2.2-2.6z"/>',
	"family": '<path FF d="M8 3.5a3.5 3.5 0 1 1 0 7 3.5 3.5 0 0 1 0-7zM1.5 20c0-5 2.5-8 6.5-8s6.5 3 6.5 8z"/><path FF d="M17.5 8.5a2.6 2.6 0 1 1 0 5.2 2.6 2.6 0 0 1 0-5.2zM16 20c.1-2-.2-3.6-.8-5 4-1 7.3 1 7.3 5z"/>',
	"leaf": '<path FF d="M20.5 3.5C10 3 4 8 4.5 15.5L3 20.5l1.5.5 2-3.5C15 18.5 20.5 13 20.5 3.5z"/>',
	"tree": '<path FF d="M12 3c5 0 10 2.5 10.5 6 .1 1-4 1.3-6.5.8L13 14v7h-2v-7L8 9.8C5.5 10.3 1.4 10 1.5 9 2 5.5 7 3 12 3z"/>',
	"eye": '<path FF fill-rule="evenodd" d="M12 5c5 0 8.5 3.3 10.5 7-2 3.7-5.5 7-10.5 7S3.5 15.7 1.5 12C3.5 8.3 7 5 12 5zM12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 10a2 2 0 1 0 0 4 2 2 0 0 0 0-4z"/>',
	"picture": '<path LL d="M3 4.5h18v15H3z"/><path FF d="M5 17.5l5-7 3.5 4.5 2-2.5 3.5 5z"/><circle FF cx="16.5" cy="8.7" r="1.7"/>',
	"mouse": '<path LL d="M12 2.5a6 6 0 0 1 6 6v7a6 6 0 0 1-12 0v-7a6 6 0 0 1 6-6zM12 6.5v3.5"/>',
	"key": '<path LL d="M4 4h16v16H4z"/><path LL d="M9.5 15.5 12 8.5l2.5 7M10.3 13.3h3.4"/>',
	"horns": '<path FF fill-rule="evenodd" d="M1.5 5c.3 4 2.6 6 6 5.6C8.7 9.3 10.3 8.8 12 8.800s3.3.5 4.5 1.800c3.4.4 5.7-1.6 6-5.6 1.3 5.6-1 9-5.3 9.2-.3 3.3-1.5 7.8-5.2 7.800S7.1 17.5 6.8 14.200C2.5 14 .2 10.6 1.5 5zM9.6 12.800a1 1 0 1 0 0 2 1 1 0 0 0 0-2zm4.8 0a1 1 0 1 0 0 2 1 1 0 0 0 0-2z"/>',
	"paws": '<g FF transform="translate(0 7.5) scale(.62)"><ellipse cx="4.6" cy="11" rx="2.3" ry="3"/><ellipse cx="9.2" cy="6" rx="2.3" ry="3.2"/><ellipse cx="14.8" cy="6" rx="2.3" ry="3.2"/><ellipse cx="19.4" cy="11" rx="2.3" ry="3"/><path d="M12 11c3 0 6 3.5 6 6.7 0 5-12 5-12 0C6 14.5 9 11 12 11z"/></g><g FF transform="translate(10.5 .5) scale(.52)"><ellipse cx="4.6" cy="11" rx="2.3" ry="3"/><ellipse cx="9.2" cy="6" rx="2.3" ry="3.2"/><ellipse cx="14.8" cy="6" rx="2.3" ry="3.2"/><ellipse cx="19.4" cy="11" rx="2.3" ry="3"/><path d="M12 11c3 0 6 3.5 6 6.7 0 5-12 5-12 0C6 14.5 9 11 12 11z"/></g>',
	"hoof": '<path FF d="M7.6 2.500C4.5 4 2.8 8 3.4 12.500c.3 1.6 3.2 1.6 3.9.2C8.3 9.5 8.5 6 7.6 2.500zM9.4 2.500c3.1 1.5 4.4 5.5 3.6 10-.3 1.3-2.5 1.5-3.2.2C9.2 9.5 9 6 9.4 2.500zM16.4 11c-2.4 1.2-3.7 4.2-3.2 8 .2 1.5 2.5 1.5 3 .2.8-2.6.9-5.4.2-8.200zM18 11c2.4 1.2 3.7 4.2 3.2 8-.2 1.5-2.5 1.5-3 .2-.8-2.6-.9-5.4-.2-8.200z"/>',
	"rain": '<path FF d="M7 14a4.5 4.5 0 0 1-.4-9A6 6 0 0 1 18 6.5 3.8 3.8 0 0 1 17.8 14z"/><path LL d="M7.5 17l-1.3 3.500M12.5 17l-1.3 3.500M17.5 17l-1.3 3.5"/>',
	"flags": '<path LL d="M3.5 21V8M10.5 21V3M17.5 21V8"/><path FF d="M3.5 8l5.5 2.3-5.5 2.300zM10.5 3l6 2.5-6 2.500zM17.5 8l5.5 2.3-5.5 2.300z"/>',
	"crown": '<path FF d="M2.5 7l5 4L12 4l4.5 7 5-4-2 10.500h-15zM4.5 19h15v2h-15z"/>',
	"shield": '<path FF fill-rule="evenodd" d="M12 2c3 2 6 2.8 9 2.8 0 8-2.5 14-9 17.200C5.5 18.8 3 12.8 3 4.8 6 4.8 9 4 12 2zM12 7.5 7 11.800h1.500V16h7v-4.200H17z"/>',
	"compass": '<circle LL cx="12" cy="12" r="9.3"/><path FF d="M17 7l-3.2 6.800L7 17l3.2-6.800z"/>',
	"pin": '<path FF fill-rule="evenodd" d="M12 1.800c4 0 6.8 2.9 6.8 6.7 0 4.5-4.3 7.2-6.8 11.5-2.5-4.3-6.8-7-6.8-11.500C5.2 4.7 8 1.8 12 1.800zm-1 9.7 5-5-1.4-1.400L11 8.7 9.3 7 7.9 8.400z"/><path LL d="M6 21.500h12"/>',
	"cubs": '<g FF fill-rule="evenodd"><path transform="translate(-.6 -.5) scale(.56)" d="M4 4.500c2-1.2 4-.8 5 .6 2-.6 4-.6 6 0 1-1.4 3-1.8 5-.6 1.3 1.8.9 4-.4 5 1.5 5.5-1.6 11-7.6 11S2.9 15 4.4 9.500C3.1 8.5 2.7 6.3 4 4.500z"/><path transform="translate(11.2 -.5) scale(.56)" d="M4 4.500c2-1.2 4-.8 5 .6 2-.6 4-.6 6 0 1-1.4 3-1.8 5-.6 1.3 1.8.9 4-.4 5 1.5 5.5-1.6 11-7.6 11S2.9 15 4.4 9.500C3.1 8.5 2.7 6.3 4 4.500z"/><path transform="translate(5.3 10.5) scale(.56)" d="M4 4.500c2-1.2 4-.8 5 .6 2-.6 4-.6 6 0 1-1.4 3-1.8 5-.6 1.3 1.8.9 4-.4 5 1.5 5.5-1.6 11-7.6 11S2.9 15 4.4 9.500C3.1 8.5 2.7 6.3 4 4.500z"/></g>',
	"sun": '<circle FF cx="12" cy="8.5" r="4"/><path LL d="M12 1.200v.6M4.7 8.500h.6M18.7 8.500h.6M6.8 3.300l.4.4M17.2 3.300l-.4.4M2 17h20M7 17l2 2.5-1.5 2.500M15 17l-1.5 2.5 2.5 2.5"/>',
	"tent": '<path FF fill-rule="evenodd" d="M11 4.2 10 2.500l1.7-1L12.3 2.700l.8-1.2 1.7 1-1.2 1.800L23 20.500H1zM12 10.500l-4 10h8z"/>',
	"sausage": '<path FF d="M4.2 8.200c1.9-1.9 3.9-.9 5 .5 2.2 2.8 4.6 4.7 7.6 5.9 2 .8 3.4 2.5 2.1 4.7-1.2 2-3.5 2-5.6 1.2-4-1.5-7.3-4.2-9.5-7.800C2.9 11.3 2.7 9.6 4.2 8.200z"/><path LL d="M3.8 7.8 2.5 5.500M19.5 18.500l2.5 1M11 7.500c-1.5-2 1.5-3 0-5M16 9.500c-1.5-2 1.5-3 0-5"/>',
	"hourglass": '<path LL d="M5 2.500h14M5 21.500h14M7 2.500c0 5 1.5 7 5 9.5 3.5-2.5 5-4.5 5-9.500M7 21.500c0-5 1.5-7 5-9.5 3.5 2.5 5 4.5 5 9.5"/><path FF d="M8.5 20.500c.4-2.3 1.6-3.6 3.5-4.6 1.9 1 3.1 2.3 3.5 4.600zM9.3 7h5.400c-.6 1.3-1.5 2.3-2.7 3.300C10.8 9.3 9.9 8.3 9.3 7z"/>',
	"star": '<path FF d="M12 1.800l3.1 6.6 7.2.9-5.3 5 1.4 7.200L12 18l-6.4 3.500L7 14.300l-5.3-5 7.2-.9z"/>',
	"hyena": '<path FF fill-rule="evenodd" d="M2.5 6.500C2.2 3.5 5 1.5 7.3 3.200c1 .8 1.5 1.9 1.7 3 2-.6 4-.6 6 0 .2-1.1.7-2.2 1.7-3 2.3-1.7 5.1.3 4.8 3.3-.2 2-1.4 3.2-2.7 3.7.3 3-1 5-2.5 6.3-.3 3.2-1.5 6-4.3 6s-4-2.8-4.3-6C6.2 15.2 4.9 13.2 5.2 10.2 3.9 9.7 2.7 8.5 2.5 6.500zM8.5 10.300l.6 2 2 .3zM15.5 10.300l-.6 2-2 .3zM10.2 17.500h3.600L12 19.500z"/>',
	"cub": '<path FF fill-rule="evenodd" d="M4 4.5c2-1.2 4-.8 5 .6 2-.6 4-.6 6 0 1-1.4 3-1.8 5-.6 1.3 1.8.9 4-.4 5 1.5 5.5-1.6 11-7.6 11S2.9 15 4.4 9.5C3.1 8.5 2.7 6.3 4 4.5zM8.8 10.5a1.2 1.2 0 1 0 0 2.4 1.2 1.2 0 0 0 0-2.4zm6.4 0a1.2 1.2 0 1 0 0 2.4 1.2 1.2 0 0 0 0-2.4zM10 15l2 2.2L14 15z"/>'}
static var _t := {}
static func tex(nm: String, px := 24, up := 0.0) -> Texture2D:
	var k := nm + str(px) + str(up)
	if not _t.has(k):
		var i := Image.new(); var s: String = ALL[nm]; s = s.replace("LL2", L.replace('"2"', '"2.8"')).replace("LL", L).replace("FF", F)
		i.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 %.1f 24 24">%s</svg>' % [up, s], px / 12.0); i.generate_mipmaps(); _t[k] = ImageTexture.create_from_image(i)      # twice as fine as it is shown, for sharp screens
	return _t[k]
static func draw(c: CanvasItem, nm: String, at: Vector2, px: float, col: Color, dark := 0.0) -> void:
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; var r := Rect2(at - Vector2.ONE * px * 0.5, Vector2.ONE * px); var t := tex(nm, ceili(px))
	if dark > 0.0: for o in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]: c.draw_texture_rect(t, Rect2(r.position + o, r.size), false, Color(0, 0, 0, dark * col.a))
	c.draw_texture_rect(t, r, false, col)
static func rect(nm: String, px: float, col: Color) -> TextureRect:
	var r := TextureRect.new(); r.texture = tex(nm, ceili(px)); r.custom_minimum_size = Vector2.ONE * px; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.modulate = col; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; return r
## Puts a drawing in front of a line that can be pressed; it takes the colour of the writing.
static func on(b: Button, nm: String, px := 26) -> Button:
	b.icon = tex(nm, px, 2.2); b.expand_icon = false; b.add_theme_constant_override("icon_max_width", px); b.add_theme_constant_override("h_separation", int(px * 0.55)); b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.add_theme_color_override("icon_normal_color", Look.EARTH); b.add_theme_color_override("icon_disabled_color", Color(Look.INK, 0.3))
	for s in ["hover", "focus", "pressed", "hover_pressed"]: b.add_theme_color_override("icon_%s_color" % s, Look.EARTH)
	return b
## What a key sign is about.
const SIGNS := [["wrestle", "claw"], ["throw", "claw"], ["kick", "claw"], ["eat", "food"], ["feed", "food"], ["drink", "water"], ["roar", "roar"], ["put", "carry"], ["carry", "carry"], ["drag", "carry"], ["run", "run"], ["mark", "leaf"], ["stay with", "family"], ["help", "family"], ["strike", "claw"], ["swipe", "claw"], ["pounce", "claw"], ["leap", "claw"], ["attack", "claw"], ["bite", "claw"], ["hold", "claw"], ["climb", "claw"], ["lock", "eye"], ["choose", "eye"], ["rest", "moon"], ["sleep", "moon"]]
static func sign_for(t: String) -> String:
	for s in SIGNS: if t.to_lower().contains(s[0]): return s[1]
	return ""
