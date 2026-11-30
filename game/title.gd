extends Control

const StreetView = preload("res://street_view.gd")
const BASE_FONT = preload("res://art/fonts/sans.ttf")
const SAVE := "user://last_seen_case_v1.json"
const LIME := Color("#d8f983")
const PAPER := Color("#fff7df")
var lang := "en"
var saved := false
var changed_language := false
var controls: Control
var film: Control
var shadow: TextureRect
var headline: FontVariation
var compact: FontVariation
var confirm_reset := false

func _ready() -> void:
	headline = FontVariation.new()
	headline.base_font = BASE_FONT
	headline.variation_embolden = 1.6
	headline.variation_transform = Transform2D(Vector2(0.94,0),Vector2(-0.08,1),Vector2.ZERO)
	headline.spacing_glyph = -3
	compact = FontVariation.new()
	compact.base_font = BASE_FONT
	compact.spacing_glyph = 2
	saved = FileAccess.file_exists(SAVE)
	if saved:
		var previous = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		saved = previous is Dictionary
		if saved:
			lang = str(previous.get("lang","en"))
	film = StreetView.new()
	add_child(film)
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.set_scene_art("title")
	shadow = TextureRect.new()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0,0.24,0.50,0.77,1])
	ramp.colors = PackedColorArray([Color("#07121af8"),Color("#09131cde"),Color("#0a111a94"),Color("#09151c19"),Color("#09151c08")])
	var tex := GradientTexture2D.new()
	tex.gradient = ramp
	tex.fill_to = Vector2.RIGHT
	shadow.texture = tex
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow)
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls = Control.new()
	add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(refresh)
	refresh()

func tr_text(en: String, no: String) -> String:
	return no if lang == "no" else en

func refresh() -> void:
	if not is_instance_valid(controls) or size.y < 1:
		return
	for node in controls.get_children():
		controls.remove_child(node)
		node.queue_free()
	var margin := clampf(size.x * 0.06, 48, 110)
	var field := size.y * 0.47
	var font_scale := clampf(size.y / 790.0,0.92,1.22)
	var title_size := roundi(114 * font_scale)
	var second_size := roundi(152 * font_scale)
	var date := tr_text("TUESDAY   /   18:00","TIRSDAG   /   18.00")
	label(date, Vector2(margin, field - 218*font_scale), 17, LIME, compact)
	label("LAST SEEN", Vector2(margin-4,field-197*font_scale), title_size, PAPER,headline)
	label("NOW.", Vector2(margin-4,field-108*font_scale), second_size, LIME,headline)
	var hook := tr_text("Mio went out for noodles.\nHe said he’d be ten minutes.", "Mio gikk for å kjøpe nudler.\nHan skulle være tilbake om ti minutter.")
	label(hook,Vector2(margin,field+94*font_scale),30,PAPER)
	var bx := margin
	var by := field+211*font_scale
	if confirm_reset:
		button(tr_text("Start over","Start på nytt"),Vector2(bx,by),Vector2(186,56),true,func(): enter_game(true))
		button(tr_text("Go back","Tilbake"),Vector2(bx+200,by),Vector2(122,56),false,func(): confirm_reset=false; refresh())
	else:
		var start := button(tr_text("Continue","Fortsett") if saved else tr_text("Start the story","Begynn historien"),Vector2(bx,by),Vector2(205,58),true,func(): enter_game(false))
		if saved:
			button(tr_text("Read opening comic","Les tegneserien"),Vector2(bx+218,by),Vector2(194,58),false,read_opening)
			button(tr_text("New game","Nytt spill"),Vector2(bx+425,by),Vector2(140,58),false,func(): confirm_reset=true; refresh())
		start.grab_focus()
	button("English" if lang=="no" else "Norsk",Vector2(size.x-margin-127,38),Vector2(127,50),false,switch_language)
	var audio_label := tr_text("Sound on","Lyd på") if Soundscape.enabled else tr_text("Sound off","Lyd av")
	button(audio_label,Vector2(margin,size.y-84),Vector2(132,42),false,toggle_audio)

func label(caption: String, at: Vector2, point: int, ink: Color, face: Font = BASE_FONT) -> Label:
	var node := Label.new()
	node.text = caption
	node.position = at
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_override("font",face)
	node.add_theme_font_size_override("font_size",point)
	node.add_theme_color_override("font_color",ink)
	controls.add_child(node)
	return node

func skin(fill: Color, edge: Color, border: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(border)
	box.set_corner_radius_all(2)
	return box

func button(caption: String, at: Vector2, extent: Vector2, primary: bool, callback: Callable) -> Button:
	var node := Button.new()
	node.position = at
	node.size = extent
	node.text = caption
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size",23 if primary else 19)
	var ink := Color("#112027") if primary else PAPER
	for kind in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		node.add_theme_color_override(kind,ink)
	node.add_theme_stylebox_override("normal",skin(LIME if primary else Color("#0a1724d9"), LIME if primary else Color("#698080"),1))
	node.add_theme_stylebox_override("hover",skin(Color("#eeffb1") if primary else Color("#263941"),LIME,1))
	node.add_theme_stylebox_override("pressed",skin(Color("#beda73") if primary else Color("#28363b"),LIME,2))
	node.add_theme_stylebox_override("focus",skin(Color.TRANSPARENT,Color("#e9fba5"),2))
	node.pressed.connect(callback)
	controls.add_child(node)
	return node

func switch_language() -> void:
	lang = "en" if lang=="no" else "no"
	changed_language = true
	refresh()

func toggle_audio() -> void:
	Soundscape.set_enabled(not Soundscape.enabled)
	refresh()

func read_opening() -> void:
	get_tree().root.set_meta("review_prologue",true)
	enter_game(false)

func enter_game(fresh: bool) -> void:
	if not saved or changed_language or fresh:
		get_tree().root.set_meta("start_lang",lang)
	if fresh:
		get_tree().root.set_meta("replay",true)
	Soundscape.start_audio()
	get_tree().change_scene_to_file("res://main.tscn")
