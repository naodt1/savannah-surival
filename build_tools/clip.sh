#!/bin/zsh
# Turns any video into the format the game plays (Ogg Theora), at full size: zsh build_tools/clip.sh in.mp4 out.ogv [frames per second]
# ffmpeg takes it apart, Godot's own movie writer puts it together again. A small window shows up meanwhile.
set -e
in="${1:a}"; out="${2:a}"; fps=${3:-60}; d=$(mktemp -d); mkdir $d/f
ffmpeg -v error -i "$in" -vf "fps=$fps,scale=1920:1080:force_original_aspect_ratio=decrease,pad=1920:1080:-1:-1" $d/f/%05d.png & ffmpeg -v error -i "$in" -vn -ar 48000 -c:a pcm_s16le $d/a.wav & wait
n=$(ls $d/f | wc -l | tr -d ' '); touch $d/f/.gdignore
cat > $d/project.godot <<P
config_version=5
[application]
config/name="clip"
run/main_scene="res://m.tscn"
[audio]
driver/mix_rate=48000
[display]
window/size/viewport_width=1920
window/size/viewport_height=1080
window/size/window_width_override=480
window/size/window_height_override=270
window/size/no_focus=true
window/stretch/mode="viewport"
[editor]
movie_writer/mix_rate=48000
movie_writer/video_quality=0.92
movie_writer/ogv/audio_quality=0.7
movie_writer/ogv/encoding_speed=1
[rendering]
renderer/rendering_method="gl_compatibility"
P
print '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://m.gd" id="1"]\n[node name="M" type="TextureRect"]\nscript = ExtResource("1")' > $d/m.tscn
cat > $d/m.gd <<P
extends TextureRect
var n := 0
func _ready() -> void:
	size = Vector2(1920, 1080); var a := AudioStreamPlayer.new(); a.stream = AudioStreamWAV.load_from_file("$d/a.wav"); add_child(a); a.play(); _process(0.0)
func _process(_d: float) -> void:
	n += 1; if n > $n: get_tree().quit(); return
	texture = ImageTexture.create_from_image(Image.load_from_file("$d/f/%05d.png" % n))
P
godot --path $d --write-movie "$out" --fixed-fps $fps --disable-vsync 2>&1 | grep -iE 'error|done|movie' || true
rm -r $d
