class_name Itch
extends Node
## The game's page on itch.io: a way to rate the game there, and a look whether a newer version is out.
## It reads the public page and nothing else, sends nothing about the player, and never downloads anything by itself. Settings, Game: "Look for updates" turns it off.
## itch.io has no version for files that are uploaded in the browser, so the version stands in their names: savannah-survival-mac-3.5.0.zip (build_tools/make_itch.sh does that).
const PAGE := "https://naodt1.itch.io/savannah-survival"
static var page := PAGE             # tests put a page of their own here
static var newest := ""             # a version newer than this one, once it is known
static var asked := false
signal told(newer: String, trouble: bool)
var _http: HTTPRequest
static func mine() -> String: return str(ProjectSettings.get_setting("application/config/version"))
static func rate() -> void: OS.shell_open(PAGE + "/rate")
static func visit() -> void: OS.shell_open(PAGE)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; _http = HTTPRequest.new(); _http.timeout = 12.0; _http.use_threads = true; _http.body_size_limit = 2000000; add_child(_http); _http.request_completed.connect(_read)
## Once when the game starts, and whenever the player presses on the version.
func look() -> void:
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: return
	asked = true; if _http.request(page, ["User-Agent: SavannahSurvival/" + mine()]) != OK: told.emit("", true)
func _read(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200: told.emit("", true); return
	var v := best(body.get_string_from_utf8(), "mac" if OS.get_name() == "macOS" else "windows" if OS.get_name() == "Windows" else "linux"); newest = v if newer(v, mine()) else ""; told.emit(newest, false)
## The highest version among the files for this computer, or "" if their names do not say.
static func best(html: String, system: String) -> String:
	var r := RegEx.create_from_string("savannah-survival-%s-(\\d{1,3}(?:\\.\\d{1,3}){1,2})\\.zip" % system); var b := ""
	for m in r.search_all(html): if b == "" or newer(m.get_string(1), b): b = m.get_string(1)
	return b
static func newer(a: String, b: String) -> bool:
	if a == "": return false
	var x := a.split("."); var y := b.split(".")
	for i in 3:
		var p := int(x[i]) if i < x.size() else 0; var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false
