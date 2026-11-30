extends Control

var scene_id := ""
var painting: Texture2D
var elapsed := 0.0
var reveal := 1.0
var last_draw := 0.0

func set_scene_art(id: String) -> void:
	if id == scene_id:
		return
	scene_id = id
	var artwork := id
	var path := "res://art/%s.webp" % artwork
	if ResourceLoader.exists(path):
		painting = load(path)
	reveal = 0.0
	if is_inside_tree():
		ambience()
	queue_redraw()

func ambience() -> void:
	var sound := get_node_or_null("/root/Soundscape")
	if sound:
		sound.location(scene_id)

func set_instant() -> void:
	reveal = 1.0
	queue_redraw()

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ambience()

func _process(dt: float) -> void:
	elapsed += dt
	last_draw += dt
	if last_draw >= 1.0 / 24.0:
		last_draw = 0.0
		reveal = minf(1.0, reveal + 0.055)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0a151c"))
	if not painting or size.x < 1 or size.y < 1:
		return
	var src := painting.get_size()
	var factor := maxf(size.x / src.x, size.y / src.y)
	var crop := size / factor
	var framing := (src - crop) * 0.5
	if scene_id == "title":
		framing.x = (src.x - crop.x) * 0.78
	draw_texture_rect_region(painting, Rect2(Vector2.ZERO, size), Rect2(framing, crop))
	var indoor := scene_id in ["home", "ending"]
	if indoor:
		# A warm kitchen window breathes; faint dust rises in the light.
		for i in 11:
			var point := Vector2(fposmod(i * 91.3 + 2 * elapsed, size.x), fposmod(i * 173.1 - elapsed * 3, size.y))
			draw_circle(point, 1.1, Color(1, 0.83, 0.52, 0.22 + 0.07 * sin(i + elapsed)), true, -1, true)
	elif scene_id != "yard":
		for i in 40:
			var speed := 0.7 + float(i % 5) * 0.14
			var x := fposmod(i * 147.1 - elapsed * 28.0 * speed, size.x + 15)
			var y := fposmod(i * 201.7 + elapsed * 255.0 * speed, size.y + 18) - 12
			draw_line(Vector2(x,y), Vector2(x-1.5, y+7.0*speed), Color(0.75,0.86,0.99,0.12), 1, true)
	if scene_id == "yard" and reveal < 1:
		# Looking under the shutter as it travels up.
		draw_rect(Rect2(0,0,size.x,size.y * pow(1-reveal, 2.2)), Color("#15212a"))
	if reveal < 1:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.025,0.045,0.06, (1-reveal)*0.65))
