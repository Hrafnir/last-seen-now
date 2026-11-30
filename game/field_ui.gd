extends RefCounted

const NIGHT := Color("#0c171e")
const PANEL := Color("#14232b")
const PLATE := Color("#1b3038")
const LINE := Color("#355057")
const PALE := Color("#f6eada")
const MUTED := Color("#adc2bf")
const LIME := Color("#d3f578")
const APRICOT := Color("#ffb68a")

static func style(fill: Color, border := Color.TRANSPARENT, corners := 5, pad_x := 12, pad_y := 7) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(corners)
	box.border_color = border
	box.set_border_width_all(0 if border.a == 0.0 else 1)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box

static func label(copy: String, font_size := 18, color := PALE, wrap := true) -> Label:
	var node := Label.new()
	node.text = copy
	node.add_theme_font_size_override("font_size",font_size)
	node.add_theme_color_override("font_color",color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node

static func button(copy: String, action: Callable, primary := false, compact := false) -> Button:
	var b := Button.new()
	b.text = copy
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size.y = 34 if compact else 43
	b.add_theme_font_size_override("font_size",16 if compact else 18)
	b.add_theme_color_override("font_color",NIGHT if primary else PALE)
	b.add_theme_color_override("font_hover_color",NIGHT if primary else LIME)
	b.add_theme_color_override("font_pressed_color",NIGHT if primary else PALE)
	b.add_theme_stylebox_override("normal",style(LIME if primary else PLATE,Color.TRANSPARENT if primary else LINE,5,12,3))
	b.add_theme_stylebox_override("hover",style(Color("#e4ff9e") if primary else Color("#294149"),LIME,5,12,3))
	b.add_theme_stylebox_override("pressed",style(APRICOT if primary else Color("#294149"),APRICOT,5,12,3))
	var focus := style(Color.TRANSPARENT,APRICOT,5,0,0)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus",focus)
	b.pressed.connect(action)
	return b

static func panel(parent: Node, fill: Color, pad := 15, border := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",style(fill,border,7,pad,pad))
	parent.add_child(p)
	return p

static func stack(parent: Node, gap := 8) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation",gap)
	parent.add_child(b)
	return b

static func row(parent: Node, gap := 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation",gap)
	parent.add_child(b)
	return b

static func space(parent: Node) -> void:
	var blank := Control.new()
	blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(blank)

static func margin(parent: Node, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var m := MarginContainer.new()
	for key in {"margin_left":left,"margin_top":top,"margin_right":right,"margin_bottom":bottom}:
		m.add_theme_constant_override(key,{"margin_left":left,"margin_top":top,"margin_right":right,"margin_bottom":bottom}[key])
	parent.add_child(m)
	return m

static func scroll(parent: Node) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	parent.add_child(sc)
	var col := stack(sc,12)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return col

static func edit(node: Control) -> void:
	node.add_theme_font_size_override("font_size",18)
	node.add_theme_color_override("font_color",PALE)
	node.add_theme_color_override("font_placeholder_color",MUTED)
	node.add_theme_color_override("caret_color",LIME)
	node.add_theme_stylebox_override("normal",style(NIGHT,LINE,5,12,8))
	node.add_theme_stylebox_override("focus",style(NIGHT,LIME,5,12,8))

static func portrait(actor: String, size_px: int) -> TextureRect:
	var tex := TextureRect.new()
	tex.custom_minimum_size = Vector2(size_px,size_px)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var path := "res://art/portraits/%s.webp" % actor
	if ResourceLoader.exists(path):
		tex.texture = load(path)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex
