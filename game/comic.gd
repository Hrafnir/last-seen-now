extends Control

signal page_changed(index: int)
signal completed
signal closed

const UI := preload("res://field_ui.gd")
const Lines := preload("res://prologue_lines.gd")
const INK := Color("#171923")
const PAPER := Color("#f2e8d5")
const MUSTARD := Color("#f5bc53")
const TEAL := Color("#075c62")

var language := "en"
var current := 0
var reviewing := false
var spread: VBoxContainer
var narrow := false

func configure(lang: String, page: int, review: bool) -> void:
	language = "no" if lang == "no" else "en"
	current = clampi(page, 0, Lines.PANELS.size() - 1)
	reviewing = review
	if is_node_ready():
		_print_page()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	narrow = size.x < size.y * 1.14
	resized.connect(_on_resize)
	_print_page()

func _on_resize() -> void:
	var use_stack := size.x < size.y * 1.14
	if use_stack != narrow:
		narrow = use_stack
		_print_page.call_deferred()

func tr_line(en: String, no: String) -> String:
	return no if language == "no" else en

func _print_page() -> void:
	if is_instance_valid(spread):
		remove_child(spread)
		spread.queue_free()
	spread = UI.stack(self, 0)
	spread.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var plate := _paper(spread, PAPER)
	plate.size_flags_vertical = SIZE_EXPAND_FILL
	var margins := UI.margin(plate, 22, 14, 22, 10)
	var page := UI.stack(margins, 10)
	var heading := UI.row(page, 12)
	heading.add_child(UI.label(tr_line("TEN MINUTES", "TI MINUTTER"), 30, INK, false))
	UI.space(heading)
	if reviewing:
		var leave := UI.button(tr_line("Back to case", "Tilbake til saken"), func(): closed.emit(), false, true)
		leave.name = "ComicClose"
		heading.add_child(leave)
	var pair: BoxContainer = VBoxContainer.new() if narrow else HBoxContainer.new()
	pair.add_theme_constant_override("separation", 12)
	page.add_child(pair)
	pair.size_flags_vertical = SIZE_EXPAND_FILL
	var scene: Dictionary = Lines.PANELS[current]
	var picture := _paper(pair, INK)
	picture.size_flags_horizontal = SIZE_EXPAND_FILL
	picture.size_flags_vertical = SIZE_EXPAND_FILL
	picture.size_flags_stretch_ratio = 2.0
	var frame := UI.margin(picture, 4, 4, 4, 4)
	var layers := Control.new()
	frame.add_child(layers)
	layers.clip_contents = true
	var art := TextureRect.new()
	art.name = "ComicArt"
	art.texture = load("res://art/comic/p%02d.webp" % (current + 1))
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	layers.add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var stamp := _paper(layers, MUSTARD, 11, 3, INK)
	stamp.position = Vector2(10, 10)
	stamp.add_child(UI.label(scene.time[1 if language == "no" else 0], 23, INK, false))
	var lines := UI.stack(pair, 12)
	lines.size_flags_horizontal = SIZE_EXPAND_FILL
	lines.size_flags_vertical = SIZE_SHRINK_CENTER if not narrow else SIZE_SHRINK_BEGIN
	for line: Array in scene[language]:
		_add_line(lines, line)
	var footer := UI.row(page, 12)
	var back := UI.button(tr_line("Previous", "Forrige"), previous)
	back.name = "ComicBack"
	back.disabled = current == 0
	footer.add_child(back)
	UI.space(footer)
	footer.add_child(UI.label("%d / %d" % [current + 1, Lines.PANELS.size()], 20, INK, false))
	UI.space(footer)
	var next_text := tr_line("Next panel", "Neste rute")
	if current == Lines.PANELS.size() - 1:
		next_text = tr_line("Back to case", "Tilbake til saken") if reviewing else tr_line("Step outside with Iben", "Gå ut med Iben")
	var advance := UI.button(next_text, next, true)
	advance.name = "ComicNext"
	footer.add_child(advance)

func _add_line(parent: VBoxContainer, line: Array) -> void:
	var who: String = line[0]
	var caption := who in ["Caption", "Forteller"]
	var message := who in ["Vesper, text", "Melding fra Vesper"]
	var fill := Color("#ded3bc") if caption else (Color("#d3e9e1") if message else Color("#fffcf3"))
	var balloon := _paper(parent, fill, 16, 13, INK)
	var stack := UI.stack(balloon, 3)
	if not caption:
		var nameplate := tr_line("TEXT FROM VESPER", "MELDING FRA VESPER") if message else who.to_upper()
		stack.add_child(UI.label(nameplate, 17, TEAL, false))
	stack.add_child(UI.label(line[1], 24 if narrow else 27, INK))
	if not caption and not message:
		var tail := Control.new()
		tail.custom_minimum_size.y = 7
		tail.mouse_filter = MOUSE_FILTER_IGNORE
		parent.add_child(tail)
		tail.draw.connect(func():
			var edge := PackedVector2Array([Vector2(24, -14), Vector2(24, 4), Vector2(49, -14)])
			tail.draw_colored_polygon(edge, INK)
			tail.draw_colored_polygon(PackedVector2Array([Vector2(27, -16), Vector2(27, -1), Vector2(45, -16)]), fill)
		)

func _paper(parent: Control, color: Color, pad_x := 0, pad_y := 0, border := Color.TRANSPARENT) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := UI.style(color, border, 0, pad_x, pad_y)
	if border.a > 0.0: box.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", box)
	parent.add_child(panel)
	return panel

func previous() -> void:
	if current == 0: return
	current -= 1
	page_changed.emit(current)
	_print_page()

func next() -> void:
	if current == Lines.PANELS.size() - 1:
		if reviewing: closed.emit()
		else: completed.emit()
		return
	current += 1
	page_changed.emit(current)
	_print_page()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_RIGHT, KEY_PAGEDOWN:
			get_viewport().set_input_as_handled()
			next()
		KEY_LEFT, KEY_PAGEUP:
			get_viewport().set_input_as_handled()
			previous()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			var focus := get_viewport().gui_get_focus_owner()
			if focus != null and focus is Button and is_ancestor_of(focus): return
			get_viewport().set_input_as_handled()
			next()
		KEY_ESCAPE:
			if reviewing:
				get_viewport().set_input_as_handled()
				closed.emit()
