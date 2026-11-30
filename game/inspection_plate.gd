extends Control

signal pinned
signal searching

const UI = preload("res://field_ui.gd")
const BASE_FONT = preload("res://art/fonts/sans.ttf")
const LOUPE_SHADER := """
shader_type canvas_item;
uniform vec2 lens = vec2(0.5);
uniform vec2 aspect = vec2(1.5,1.0);
uniform float radius = 0.125;
void fragment(){
	vec2 offset = (UV - lens) * aspect;
	float d = length(offset);
	if (d < radius) {
		vec2 sample_uv = lens + (UV - lens) * 0.57;
		COLOR = vec4(texture(TEXTURE,clamp(sample_uv,vec2(0.0),vec2(1.0))).rgb*1.08,1.0);
	}
	if (abs(d-radius) < .0033) COLOR = vec4(.80,.95,.45,1.0);
	if (abs(d-radius-.006) < .002) COLOR = vec4(.035,.075,.083,1.0);
}
"""
var id := ""
var lang := "en"
var glass := Vector2(0.44,0.52)
var target := Vector2(0.53,0.53)
var image_view: TextureRect
var lens_mat: ShaderMaterial
var has_picture := false
var marked := false

func prepare(action_id: String, language: String) -> void:
	id = action_id
	lang = language
	target = {"jacket":Vector2(0.61,0.40),"pocket":Vector2(0.72,0.55),"statement":Vector2(0.54,0.38),"card_back":Vector2(0.48,0.54),"route_map":Vector2(0.50,0.55)}.get(id,Vector2(0.50,0.50))
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	custom_minimum_size.y = 162
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var path := {"jacket":"res://art/detail_jacket.webp","pocket":"res://art/detail_jacket.webp","statement":"res://art/detail_statement.webp"}.get(id,"") as String
	if not path.is_empty() and ResourceLoader.exists(path):
		has_picture = true
		image_view = TextureRect.new()
		image_view.texture = load(path)
		image_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image_view.stretch_mode = TextureRect.STRETCH_SCALE
		image_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(image_view)
		image_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var shader := Shader.new()
		shader.code = LOUPE_SHADER
		lens_mat = ShaderMaterial.new()
		lens_mat.shader = shader
		image_view.material = lens_mat
		var rings := Control.new()
		rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rings)
		rings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rings.draw.connect(func(): marker(rings))
	resized.connect(refresh)
	refresh()

func refresh() -> void:
	if lens_mat:
		lens_mat.set_shader_parameter("lens",glass)
		lens_mat.set_shader_parameter("aspect",Vector2(size.x/maxf(size.y,1.0),1))
	queue_redraw()
	for child in get_children():
		if child is Control: child.queue_redraw()

func marker(canvas: Control) -> void:
	var at := target*size
	var width := maxf(1.5,size.y*0.005)
	var r := maxf(11.0,size.y*0.042)
	for i in 4:
		canvas.draw_arc(at,r,i*PI*0.5+0.12,i*PI*0.5+1.32,12,UI.LIME,width,true)
	if has_focus(): canvas.draw_rect(Rect2(Vector2.ZERO,size),Color("#d0f284"),false,2)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if size.x < 2 or size.y < 2: return
		glass = (event.position / size).clamp(Vector2.ZERO,Vector2.ONE)
		refresh()
		if event is InputEventMouseButton:
			grab_focus()
			attempt()
			accept_event()
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: glass.x -= 0.035
			KEY_RIGHT: glass.x += 0.035
			KEY_UP: glass.y -= 0.055
			KEY_DOWN: glass.y += 0.055
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: attempt()
			_: return
		glass = glass.clamp(Vector2.ZERO,Vector2.ONE)
		refresh()
		accept_event()

func attempt() -> void:
	if marked: return
	if glass.distance_to(target) < 0.215:
		marked = true
		pinned.emit()
	else: searching.emit()

func _draw() -> void:
	if has_picture or size.y < 2 or size.x < 2: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#0f262d"))
	var origin := size*Vector2(0.06,0.07)
	var ext := size*Vector2(0.88,0.86)
	var face := Rect2(origin,ext)
	draw_rect(face,Color("#ded5ad"))
	draw_rect(face,Color("#172e37"),false,3.0)
	var ink := Color("#203a40")
	if id in ["card_back","route_map","keypad"]:
		var is_card := id == "card_back"
		var ids := ["tooth","moth","fish"] if is_card else ["moth","tooth","fish"]
		var title := ("MIO   /   RETURN PASS" if lang == "en" else "MIO   /   RETURKORT") if is_card else ("NIGHT BUS   /   RETURN ROUTE" if lang == "en" else "NATTBUSS   /   RETURRUTE")
		draw_string(BASE_FONT,origin+Vector2(ext.x*0.04,ext.y*0.17),title,HORIZONTAL_ALIGNMENT_LEFT,-1,clampi(int(ext.y*0.071),15,29),ink)
		draw_line(origin+ext*Vector2(0.04,0.23),origin+ext*Vector2(0.96,0.23),ink,1.5,true)
		draw_polyline(PackedVector2Array([origin+ext*Vector2(0.12,0.54),origin+ext*Vector2(0.48,0.54),origin+ext*Vector2(0.53,0.43),origin+ext*Vector2(0.86,0.43)]),Color("#9b7453"),4,true)
		for i in 3:
			var at := origin + ext*Vector2(0.2 + 0.30*i,0.54)
			draw_circle(at,minf(ext.x/10,ext.y*0.22),Color("#ddd4af"),true,-1,true)
			monster(ids[i],at,minf(ext.y*0.15,ext.x*0.059),ink)
			var names := {"tooth":["Tooth","Tann"],"moth":["Moth","Møll"],"fish":["Fish","Fisk"]}
			var caption := str(names[ids[i]][1 if lang == "no" else 0])
			if not is_card: caption = str([1,4,7][i]) + "   " + caption
			draw_string(BASE_FONT,Vector2(at.x-ext.x*0.13,origin.y+ext.y*0.88),caption,HORIZONTAL_ALIGNMENT_CENTER,ext.x*0.26,clampi(int(ext.y*0.10),15,29),ink)
	else:
		var caption := "MIO    /    MUNICIPAL RECORD"
		draw_string(BASE_FONT,origin+ext*Vector2(0.14,0.48),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,26,ink)
		for i in 4:
			var line_y := origin.y+ext.y*(0.55+0.08*i)
			draw_line(Vector2(origin.x+ext.x*0.14,line_y),Vector2(origin.x+ext.x*0.82,line_y),ink,2)
	marker(self)
	var radius := clampf(size.y*0.12,23,65)
	draw_arc(glass*size,radius,0,TAU,48,UI.LIME,2.5,true)
	draw_line(glass*size+Vector2.ONE*radius*0.70,glass*size+Vector2.ONE*radius*1.06,UI.LIME,4,true)

func monster(species: String, center: Vector2, scale_px: float, ink: Color) -> void:
	var shape: Array
	match species:
		"tooth": shape = [[-0.7,-0.72],[-0.17,-0.61],[0.12,-0.8],[0.72,-0.62],[0.69,0.02],[0.35,0.86],[0.11,0.18],[-0.19,0.85],[-0.66,0.12]]
		"moth": shape = [[0,-0.1],[-0.88,-0.69],[-0.73,0.08],[-0.87,0.43],[-0.38,0.61],[0,0.28],[0.4,0.60],[0.91,0.39],[0.72,0.01],[0.90,-0.70]]
		_: shape = [[-0.91,-0.52],[-0.91,0.5],[-0.42,0.18],[0.04,0.53],[0.61,0.32],[0.95,-0.03],[0.49,-0.42],[0.06,-0.53],[-0.38,-0.20]]
	var poly := PackedVector2Array()
	for pt in shape: poly.append(center + Vector2(pt[0],pt[1])*scale_px)
	poly.append(poly[0])
	draw_polyline(poly,ink,maxf(2.0,scale_px*0.085),true)
	if species == "fish":
		draw_circle(center+Vector2(0.46,-0.08)*scale_px,scale_px*0.085,ink)
	else:
		for side in [-1,1]:
			var x: float = float(side)*0.20
			draw_circle(center+Vector2(x,-0.16)*scale_px,maxf(1.7,scale_px*0.08),ink)
