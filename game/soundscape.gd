extends Node

const SETTINGS := "user://lsn_sound.cfg"
var enabled := true
var started := false
var scene := ""
var bed_id := ""
var bed := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS) == OK:
		enabled = config.get_value("audio", "enabled", true)
	add_child(bed)
	add_child(effect)
	bed.volume_db = -9
	effect.volume_db = -11

func set_enabled(value: bool) -> void:
	enabled = value
	var config := ConfigFile.new()
	config.set_value("audio","enabled",enabled)
	config.save(SETTINGS)
	if not enabled:
		bed.stop()
		effect.stop()
	else:
		start_audio()

func start_audio() -> void:
	started = true
	location(scene)

func location(id: String) -> void:
	scene = id
	if not enabled or not started:
		return
	var next := "room" if id in ["home", "ending"] else "street"
	if bed_id == next and bed.playing:
		return
	var path := "res://art/audio/%s.wav" % next
	if not ResourceLoader.exists(path):
		return
	var wav := load(path) as AudioStreamWAV
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	if wav.loop_end <= 0:
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
	bed_id = next
	bed.stream = wav
	bed.play()

func cue(id: String) -> void:
	if not enabled or not started or id not in ["scan", "gate", "pin"]:
		return
	var path := "res://art/audio/%s.wav" % id
	if ResourceLoader.exists(path):
		effect.stream = load(path)
		effect.play()
