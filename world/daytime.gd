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
var night_eyes := true           # a lion sees in light about six times too dim for us
var _eyes := 1.0
var veil: ShaderMaterial
func label() -> String: return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0 / 5.0) * 5]
func _process(dt: float) -> void:
	_eyes = move_toward(_eyes, 1.0 if night_eyes else 0.0, dt * 0.8)
	if frozen: return
	var h := dt * 24.0 / (Options.day_minutes() * 60.0)
	if hour > 19.0 or hour < 5.0: h *= 1.7                       # nights are shorter than days
	if lion and not aloft and lion.pose == 2 and lion.rig.lie > 0.95: h *= 18.0
	hour = fmod(hour + h, 24.0); if not aloft: days += h / 24.0
	apply()
## The rains: the story opens in October, dry; it is green from about January to June.
func wet() -> float: var y := fmod(days, Life.DAYS_PER_YEAR) / Life.DAYS_PER_YEAR; return smoothstep(0.10, 0.28, y) * (1.0 - smoothstep(0.68, 0.90, y))
func apply() -> void:
	RenderingServer.global_shader_parameter_set("wet", wet())
	var a := (hour - 6.0) / 12.0 * PI; var az := deg_to_rad(90.0 - (hour - 6.0) * 15.0); var el := sin(a) * deg_to_rad(66.0)
	var d := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el)); var up := rad_to_deg(el)
	var day := smoothstep(-5.0, 11.0, up); var dusk := smoothstep(-9.0, 0.0, up) * (1.0 - smoothstep(4.0, 22.0, up)); var maz := az + 0.9; var mel := clampf(-el * 0.9, deg_to_rad(-20.0), deg_to_rad(58.0)); var m := Vector3(sin(maz) * cos(mel), sin(mel), cos(maz) * cos(mel))
	Savanna.daylight = smoothstep(-6.0, 6.0, up)
	var by_sun := smoothstep(-2.5, 5.0, up); var night := up < -2.5; var from := m if night else Vector3(d.x, maxf(d.y, 0.07), d.z).normalized()
	sun.look_at_from_position(from * 10.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color(0.50, 0.62, 1.0) if night else Color(1.0, 0.50, 0.26).lerp(Color(1.0, 0.90, 0.75), smoothstep(0.0, 26.0, up)); sun.light_energy = 0.24 * smoothstep(-2.5, -9.0, up) if night else 1.9 * by_sun
	var see := _eyes * (1.0 - smoothstep(-7.0, 1.0, up)); if night: sun.light_energy *= 1.0 + 1.6 * see
	sky.set_shader_parameter("sun_dir", d); sky.set_shader_parameter("moon_dir", m); sky.set_shader_parameter("day", day); sky.set_shader_parameter("dusk", dusk)
	env.ambient_light_color = Color(0.085, 0.115, 0.20).lerp(Color(0.56, 0.57, 0.60), day).lerp(Color(0.48, 0.36, 0.38), dusk * 0.7); env.ambient_light_energy = 1.0; env.tonemap_exposure = lerpf(1.35, 1.0, day)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.33, 0.44, 0.45), see); env.tonemap_exposure = lerpf(env.tonemap_exposure, 3.0, see); env.adjustment_saturation = lerpf(1.22, 0.62, see); if veil: veil.set_shader_parameter("eyes", see)
	env.fog_light_color = Color(0.012, 0.018, 0.034).lerp(Color(0.80, 0.72, 0.60), day).lerp(Color(0.85, 0.45, 0.28), dusk * 0.6).lerp(Color(0.045, 0.060, 0.075), see); env.fog_sun_scatter = 0.18 * by_sun
