extends Control

signal entered(location_id: String)
signal prompt_changed(text: String)
signal movement_saved()

const WORLD := Vector2(1536, 1024)
const STEP := 24
const SPEED := 292.0
const REACH := 60.0
const START := Vector2(158, 651)
const FEET := {
	"locker":Vector2(475, 640), "kiosk":Vector2(710, 640),
	"alley":Vector2(955, 642), "gate":Vector2(1392, 640), "yard":Vector2(1386, 619)
}
const SIGNS := {
	"locker":Vector2(474, 339), "kiosk":Vector2(717, 310),
	"alley":Vector2(981, 320), "gate":Vector2(1388, 330), "yard":Vector2(1388, 330)
}
const FACADES := {
	"locker":Rect2(380,351,193,250), "kiosk":Rect2(588,347,245,254),
	"alley":Rect2(859,345,234,256), "gate":Rect2(1261,354,270,248),
	"yard":Rect2(1261,354,270,248)
}
const NAMES := {
	"locker":["Lost-property locker","Hittegodsskapet"], "kiosk":["Vesper’s kiosk","Vespers kiosk"],
	"alley":["Bo’s workshop","Bos verksted"], "gate":["Return gate","Returporten"],
	"yard":["Laundry yard","Vaskerigården"]
}
const FLOOR := [
	Vector2(54, 620), Vector2(133, 617), Vector2(174, 606), Vector2(252, 622),
	Vector2(375, 608), Vector2(503, 608), Vector2(657, 609), Vector2(780, 612),
	Vector2(870, 623), Vector2(1008, 615), Vector2(1075, 624), Vector2(1203, 604),
	Vector2(1355, 607), Vector2(1486, 614), Vector2(1500, 893), Vector2(1392, 948), Vector2(1194, 938),
	Vector2(1068, 964), Vector2(900, 940), Vector2(675, 968), Vector2(421, 950),
	Vector2(225, 965), Vector2(44, 930)
]
const INK := Color("#0b1922")
const PALE := Color("#fff5db")
const LIME := Color("#d6f580")
# Each painted pose has its own bounds. Align the soles through stance changes.
const FRAMES := [
	[Rect2(143,6,128,462), Rect2(446,9,258,459), Rect2(847,10,161,458), Rect2(1160,13,306,455)],
	[Rect2(89,506,174,498), Rect2(416,505,291,493), Rect2(833,507,173,494), Rect2(1145,509,347,490)]
]

var state: Dictionary
var hero := START
var companion := START + Vector2(-50, 21)
var target_id := ""
var route := PackedVector2Array()
var trail := PackedVector2Array()
var grid := AStarGrid2D.new()
var floor_polygon := PackedVector2Array(FLOOR)
var blocked := false
var nearest := ""
var hovered := ""
var last_prompt := ""
var moving := false
var companion_moving := false
var facing := 1
var companion_facing := 1
var phase := 0.0
var friend_phase := 0.0
var ripple := 0.0
var marker := Vector2.ZERO
var save_clock := 0.0
var painting: Texture2D
var sprites: Texture2D
var yard: Texture2D
var badge_font: Font
var backing := StyleBoxFlat.new()
var nearby_backing := StyleBoxFlat.new()

static func place_at(case: Dictionary, id: String) -> void:
	var pos: Vector2 = FEET.get(id,START)
	case["street_pos"] = [pos.x, pos.y]
	case["street_iben_pos"] = [pos.x - 44, pos.y + 22]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK
	clip_contents = true
	badge_font = get_theme_default_font()
	for box in [backing, nearby_backing]:
		box.set_corner_radius_all(9)
		box.set_border_width_all(2)
	backing.bg_color = Color("#0a1a25e8")
	backing.border_color = Color("#8baba9")
	nearby_backing.bg_color = INK
	nearby_backing.border_color = LIME
	if ResourceLoader.exists("res://art/world/street.webp"):
		painting = load("res://art/world/street.webp")
	if ResourceLoader.exists("res://art/world/walkers.webp"):
		sprites = load("res://art/world/walkers.webp")
	yard = preload("res://art/yard.webp")
	grid.region = Rect2i(0, 0, ceili(WORLD.x / STEP) + 1, ceili(WORLD.y / STEP) + 1)
	grid.cell_size = Vector2.ONE * STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			grid.set_point_solid(Vector2i(x,y), not walkable(Vector2(x * STEP,y * STEP)))
	resized.connect(queue_redraw)

func setup(case: Dictionary) -> void:
	state = case
	hero = restored("street_pos", START)
	companion = restored("street_iben_pos", hero + Vector2(-44,22))
	trail = PackedVector2Array([companion, hero])
	remember()
	update_nearest()
	queue_redraw()

func restored(key: String, fallback: Vector2) -> Vector2:
	var pair: Variant = state.get(key, [])
	if pair is Array and pair.size() == 2 and str(pair[0]).is_valid_float() and str(pair[1]).is_valid_float():
		var point := Vector2(float(pair[0]),float(pair[1]))
		if walkable(point): return point
	return fallback if walkable(fallback) else START

func remember() -> void:
	state["street_pos"] = [snappedf(hero.x,0.1), snappedf(hero.y,0.1)]
	state["street_iben_pos"] = [snappedf(companion.x,0.1), snappedf(companion.y,0.1)]

func set_blocked(value: bool) -> void:
	blocked = value
	if value:
		route.clear()
		target_id = ""
		trail = PackedVector2Array([companion, hero])
		moving = false
		companion_moving = false
		remember()
	queue_redraw()

func walking_allowed() -> bool:
	if blocked or state.is_empty() or not is_visible_in_tree(): return false
	var focused := get_viewport().gui_get_focus_owner()
	return not (focused is LineEdit or focused is TextEdit)

func street_places() -> Array:
	return ["locker","kiosk","alley","yard" if state.get("flags",{}).get("gate_open",false) else "gate"]

func current_lead() -> String:
	var clues: Dictionary = state.get("flags",{})
	if not clues.get("scanned",false): return "locker"
	if not clues.get("vesper_saw",false): return "kiosk"
	if not clues.get("bo_gate",false): return "alley"
	return "yard" if clues.get("gate_open",false) else "gate"

func place_name(id: String) -> String:
	return NAMES[id][1 if state.get("lang","en") == "no" else 0]

func walk_to_place(id: String) -> void:
	if not walking_allowed(): return
	if id == "gate" and not street_places().has(id): id = "yard"
	if not street_places().has(id): return
	var point: Vector2 = FEET[id]
	if hero.distance_to(point) <= REACH:
		activate(id)
	else:
		start_route(point,id)

func activate(id: String) -> void:
	route.clear()
	target_id = ""
	moving = false
	remember()
	movement_saved.emit()
	entered.emit(id)

func walkable(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, floor_polygon)

func clear_line(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1,ceili(a.distance_to(b)/12.0))
	for i in range(1,steps+1):
		if not walkable(a.lerp(b, float(i)/steps)): return false
	return true

func cell_for(p: Vector2) -> Vector2i:
	var near := Vector2i((p / STEP).round())
	var found := Vector2i(-1,-1)
	var best := INF
	for y in range(near.y-2, near.y+3):
		for x in range(near.x-2, near.x+3):
			var cell := Vector2i(x,y)
			var world := Vector2(cell)*STEP
			if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell) or not clear_line(p,world): continue
			var distance := world.distance_squared_to(p)
			if distance < best:
				best = distance
				found = cell
	return found

func start_route(p: Vector2, id := "") -> void:
	if not walking_allowed() or not walkable(p): return
	var next := PackedVector2Array()
	if not clear_line(hero,p):
		var first := cell_for(hero)
		var last := cell_for(p)
		if first.x < 0 or last.x < 0: return
		var path := grid.get_point_path(first,last)
		if path.is_empty(): return
		var anchor := hero
		var i := 0
		while i < path.size():
			var last_visible := i
			while last_visible+1 < path.size() and clear_line(anchor,path[last_visible+1]):
				last_visible += 1
			anchor = path[last_visible]
			next.append(anchor)
			i = last_visible+1
	next.append(p)
	route = next
	target_id = id
	marker = p
	ripple = 1.0
	queue_redraw()

func move_on_floor(p: Vector2, offset: Vector2) -> Vector2:
	if clear_line(p,p+offset): return p+offset
	if clear_line(p,p+Vector2(offset.x,0)): return p+Vector2(offset.x,0)
	if clear_line(p,p+Vector2(0,offset.y)): return p+Vector2(0,offset.y)
	return p

func scale_factor() -> float:
	return maxf(0.001,minf(size.x/WORLD.x,size.y/WORLD.y))

func map_origin() -> Vector2:
	return (size-WORLD*scale_factor())*0.5

func sign_rect(id: String) -> Rect2:
	var label := place_name(id)
	var anchor: Vector2 = SIGNS[id]
	var extent := Vector2(badge_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+39,40)
	return Rect2(anchor-extent*0.5,extent)

func target_under(p: Vector2) -> String:
	for id in street_places():
		if sign_rect(id).grow(9).has_point(p): return id
		if FACADES[id].has_point(p): return id
	return ""

func _gui_input(event: InputEvent) -> void:
	if not walking_allowed(): return
	if event is InputEventMouseMotion:
		hovered = target_under((event.position-map_origin())/scale_factor())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hovered != "" else Control.CURSOR_ARROW
		queue_redraw()
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		grab_focus()
		var p: Vector2 = (event.position-map_origin())/scale_factor()
		var id := target_under(p)
		if Rect2(companion-Vector2(25,139),Vector2(50,134)).has_point(p):
			activate("iben")
		elif id != "": walk_to_place(id)
		else: start_route(p)
		accept_event()

func _input(event: InputEvent) -> void:
	if not walking_allowed() or not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_E and nearest != "":
		get_viewport().set_input_as_handled()
		activate(nearest)

func update_nearest() -> void:
	var best := REACH
	nearest = ""
	for id in street_places():
		var d := hero.distance_to(FEET[id])
		if d <= best:
			best = d
			nearest = id
	var prompt := "" if nearest == "" else "E   "+place_name(nearest)
	if prompt != last_prompt:
		last_prompt = prompt
		prompt_changed.emit(prompt)

func _physics_process(dt: float) -> void:
	if not walking_allowed(): return
	var keys := Vector2(int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	advance(dt,keys)

func advance(dt: float, direction: Vector2) -> void:
	if blocked: return
	var budget := SPEED * dt
	var before := hero
	var hero_was_moving := moving
	var was_walking := moving or companion_moving
	if direction.length_squared() > 0:
		route.clear()
		target_id = ""
		hero = move_on_floor(hero,direction.normalized()*budget)
	else:
		while not route.is_empty() and budget > 0:
			var gap := hero.distance_to(route[0])
			hero = hero.move_toward(route[0],budget)
			budget -= gap
			if hero.distance_squared_to(route[0]) < 0.01: route.remove_at(0)
	moving = before.distance_squared_to(hero)>0.001
	if moving:
		var motion := hero-before
		phase += motion.length()/28.0
		if absf(motion.x)>0.05: facing = 1 if motion.x>0 else -1
		if trail.is_empty() or trail[-1].distance_to(hero)>10: trail.append(hero)
	var distance := 0.0
	for i in range(1,trail.size()): distance += trail[i-1].distance_to(trail[i])
	companion_moving = false
	if trail.size()>1 and distance + companion.distance_to(trail[0]) > 64:
		var previous := companion
		var allowance := minf(dt * SPEED * 1.16, distance+companion.distance_to(trail[0])-60.0)
		while allowance>0 and trail.size()>1:
			var dest := trail[0]
			var gap := companion.distance_to(dest)
			companion = move_on_floor(companion,companion.direction_to(dest)*minf(allowance,gap))
			allowance -= gap
			if companion.distance_to(dest) < 1: trail.remove_at(0)
			else: break
		companion_moving = previous.distance_squared_to(companion)>0.01
		friend_phase += previous.distance_to(companion)/26
		if absf(companion.x-previous.x)>0.05: companion_facing = 1 if companion.x>previous.x else -1
	ripple = maxf(0,ripple-dt*1.35)
	update_nearest()
	if moving or companion_moving or was_walking:
		remember()
		save_clock += dt
		if save_clock>0.65 or (hero_was_moving and not moving) or (was_walking and not moving and not companion_moving):
			save_clock = 0.0
			movement_saved.emit()
	if moving or companion_moving or was_walking or ripple>0: queue_redraw()
	if route.is_empty() and target_id != "":
		var arrived := target_id
		target_id = ""
		if hero.distance_to(FEET[arrived])<=REACH: activate(arrived)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#101e27"))
	if state.is_empty() or not badge_font: return
	var scale_by := Vector2.ONE*scale_factor()
	var world_transform := Transform2D(0,scale_by,0,map_origin())
	draw_set_transform_matrix(world_transform)
	if painting: draw_texture_rect(painting,Rect2(Vector2.ZERO,WORLD),false)
	if state.get("flags",{}).get("gate_open",false):
		draw_texture_rect_region(yard,Rect2(1272,365,255,232),Rect2(800,224,734,670),Color("#bdc6d1"))
		draw_rect(Rect2(1272,365,255,7), Color("#292b37"))
	if not route.is_empty() or ripple>0:
		var pulse := 9.0+11.0*(1-ripple)
		draw_arc(marker,pulse,0,TAU,30,LIME,2.5,true)
		draw_circle(marker,2.5,Color.WHITE,true,-1,true)
	for row in ([0,1] if hero.y<companion.y else [1,0]):
		var feet := hero if row==0 else companion
		var side := facing if row==0 else companion_facing
		var anim := phase if row==0 else friend_phase
		var walking := moving if row==0 else companion_moving
		draw_walker(world_transform,feet,row,side,anim,walking)
	draw_set_transform_matrix(world_transform)
	for id in street_places():
		var selected: bool = id==nearest or id==hovered
		var rect := sign_rect(id)
		var foot: Vector2 = FEET[id]
		if id==current_lead() or selected:
			draw_arc(foot,13,0,TAU,24,Color(LIME,0.92 if selected else 0.58),2.5,true)
		draw_style_box(nearby_backing if selected or id==current_lead() else backing,rect)
		var mark := Vector2(rect.position.x+13,rect.get_center().y)
		draw_circle(mark,4.5,LIME if id==current_lead() else Color("#cf9f7d"),true,-1,true)
		draw_string(badge_font,Vector2(rect.position.x+26,rect.get_center().y+8),place_name(id),HORIZONTAL_ALIGNMENT_LEFT,-1,24,PALE)
	if nearest != "":
		var caption := "E  ·  "+place_name(nearest)
		var w := badge_font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+24
		var origin := Vector2(clampf(hero.x-w/2,8,WORLD.x-w-8),hero.y+16)
		var rect := Rect2(origin,Vector2(w,34))
		draw_style_box(nearby_backing,rect)
		draw_string(badge_font,origin+Vector2(12,24),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,21,LIME)
	elif hero.distance_to(START)<80 and not state.get("flags",{}).get("jacket",false):
		var guide := "You · WASD / arrows to walk" if state.get("lang","en")=="en" else "Du · Gå med WASD / piltastene"
		var length := badge_font.get_string_size(guide,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+27
		var bubble := Rect2(Vector2(clampf(hero.x-length/2,8,WORLD.x-length-8), hero.y+20), Vector2(length,38))
		draw_style_box(backing,bubble)
		draw_string(badge_font,bubble.position+Vector2(13,26),guide,HORIZONTAL_ALIGNMENT_LEFT,-1,22,PALE)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_walker(world_transform: Transform2D, foot: Vector2, row: int, side: int, anim: float, walking: bool) -> void:
	var depth := clampf(0.95+(foot.y-650)/820,0.9,1.36)
	draw_set_transform_matrix(world_transform*Transform2D(0,Vector2(depth,depth*0.32),0,foot+Vector2(0,2)))
	draw_circle(Vector2.ZERO,23,Color("#07131bb0"),true,-1,true)
	if not sprites: return
	draw_set_transform_matrix(world_transform*Transform2D(0,Vector2(side*depth,depth),0,foot))
	var frame := int(anim)%4 if walking else 0
	var region: Rect2 = FRAMES[row][frame]
	var height := 169.0 if row==0 else 165.0
	var width := height*region.size.aspect()
	draw_texture_rect_region(sprites,Rect2(-width*0.5,-height,width,height),region)
