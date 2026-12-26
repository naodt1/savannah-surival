class_name Daytime
extends Node
## Sun, moon, sky, haze and light through the day. Lying down makes time pass quickly.
var hour := 7.6
var days := 0.0                # days since the story began
func advance(d: float) -> void: days += d; hour = fmod(hour + d * 24.0, 24.0); apply()
var frozen := false
var aloft := false              # the drone is up: the sun moves on, the story does not
var lion: Lion
var sun: DirectionalLight3D
var env: Environment
var sky: ShaderMaterial
var night_eyes := false          # a lion sees in light about six times too dim for us; the player opens these eyes himself
var _eyes := 0.0
var weather: Weather
var haze := 1.0                  # how thick the air is; the drone needs to know
var veil: ShaderMaterial
func label() -> String: return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0 / 5.0) * 5]
func _process(dt: float) -> void:
	_eyes = move_toward(_eyes, 1.0 if night_eyes else 0.0, dt * 1.4); if night_eyes and Savanna.daylight > 0.75: night_eyes = false      # closed again by morning
	if frozen: if weather: weather.look(dt); return
	var h := dt * 24.0 / (Options.day_minutes() * 60.0)
	if hour > 19.0 or hour < 5.0: h *= 1.7                       # nights are shorter than days
	if lion and not aloft and lion.pose == 2 and lion.rig.lie > 0.95: h *= 18.0
	hour = fmod(hour + h, 24.0); if not aloft: days += h / 24.0
	if weather: weather.look(dt)
	apply()
## How green the land is, 0 .. 1.
func wet() -> float: return weather.grass(days) if weather else 0.0
## Dark enough for the other eyes.
func dim() -> bool: return Savanna.daylight < 0.30
func apply() -> void:
	var a := (hour - 6.0) / 12.0 * PI; var az := deg_to_rad(90.0 - (hour - 6.0) * 15.0); var el := sin(a) * deg_to_rad(66.0); var grey := Weather.grey; var storm := Weather.storm; var flash := weather.flash if weather else 0.0; var dust := Weather.parch * (0.35 + 0.65 * Weather.gust) * (1.0 - Weather.damp)
	var d := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)); var up := rad_to_deg(el)
	var day := smoothstep(-5.0, 11.0, up); var dusk := smoothstep(-9.0, 0.0, up) * (1.0 - smoothstep(4.0, 22.0, up)); var maz := az + 0.9; var mel := clampf(-el * 0.9, deg_to_rad(-20.0), deg_to_rad(58.0)); var m := Vector3(sin(maz) * cos(mel), sin(mel), cos(maz) * cos(mel))
	RenderingServer.global_shader_parameter_set("night", 1.0 - smoothstep(0.10, 0.45, day))
	Savanna.daylight = smoothstep(-6.0, 6.0, up)
	var by_sun := smoothstep(-2.5, 5.0, up); var night := up < -2.5; var from := m if night else Vector3(d.x, maxf(d.y, 0.07), d.z).normalized(); var by_moon := Weather.moon * (1.0 - 0.85 * grey)
	sun.look_at_from_position(from * 10.0, Vector3.ZERO, Vector3.UP); sun.shadow_opacity = 1.0 - 0.55 * grey
	sun.light_color = Color(0.50, 0.62, 1.0) if night else Color(1.0, 0.50, 0.26).lerp(Color(1.0, 0.90, 0.75), smoothstep(0.0, 26.0, up)).lerp(Color(0.80, 0.86, 0.95), grey * 0.6); sun.light_energy = lerpf(0.012, 0.20, by_moon) * smoothstep(-2.5, -9.0, up) if night else 1.9 * by_sun * (1.0 - 0.86 * grey)
	var see := _eyes * (1.0 - smoothstep(-7.0, 1.0, up)); if night: sun.light_energy *= 1.0 + 2.2 * see
	for q: Array in [["sun_dir", d], ["moon_dir", m], ["day", day], ["dusk", dusk * (1.0 - 0.75 * grey)], ["cloud", lerpf(0.45 - 0.14 * Weather.parch, 1.02, grey)], ["grey", grey], ["storm", storm], ["dust", dust], ["flash", flash], ["phase", weather.phase() if weather else 0.5], ["moonlit", Weather.moon]]: sky.set_shader_parameter(q[0], q[1])
	# at night only the moon and the stars: with a new moon, or under clouds, next to nothing
	env.ambient_light_color = (Color(0.205, 0.245, 0.340) * (1.0 + 0.35 * Weather.damp)).lerp(Color(0.150, 0.185, 0.280), by_moon).lerp(Color(0.56, 0.57, 0.60).lerp(Color(0.44, 0.48, 0.54) * lerpf(1.0, 0.80, storm), grey), day).lerp(Color(0.48, 0.36, 0.38), dusk * 0.7 * (1.0 - 0.8 * grey)); env.ambient_light_energy = 1.0; env.tonemap_exposure = lerpf(1.25, 1.0, day)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.25, 0.32, 0.37) * lerpf(0.82, 1.0, by_moon), see); env.tonemap_exposure = lerpf(env.tonemap_exposure, 2.5, see); env.adjustment_saturation = lerpf(lerpf(1.22, 0.98, grey), 0.55, see); if veil: veil.set_shader_parameter("eyes", see)
	env.ambient_light_color += Color(0.50, 0.56, 0.72) * flash / env.tonemap_exposure
	var far := Color(0.80, 0.72, 0.60).lerp(Color(0.50, 0.53, 0.57) * lerpf(1.0, 0.62, storm), grey).lerp(Color(0.74, 0.58, 0.41), dust * (1.0 - grey))
	env.fog_light_color = Color(0.006, 0.009, 0.017).lerp(Color(0.014, 0.020, 0.036), by_moon).lerp(far, day).lerp(Color(0.85, 0.45, 0.28), dusk * 0.6 * (1.0 - grey)).lerp(Color(0.040, 0.054, 0.070), see) + Color(0.30, 0.34, 0.44) * flash; env.fog_sun_scatter = 0.18 * by_sun * (1.0 - grey)
	haze = 1.0 + 4.6 * Weather.rain + 0.6 * storm + 1.5 * dust; if not aloft and (weather == null or weather.M.drone == null): env.fog_density = Drone.HAZE * haze
