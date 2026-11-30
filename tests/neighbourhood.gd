extends SceneTree

const Street = preload("res://neighbourhood.gd")
var errors := 0
var destinations: Array[String] = []
var written := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		errors += 1
		push_error(reason)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var street := Street.new()
	root.add_child(street)
	street.size = Vector2(864,684)
	street.set_physics_process(false)
	var state := {"flags":{}, "lang":"en"}
	street.setup(state)
	street.entered.connect(func(id: String): destinations.append(id))
	street.movement_saved.connect(func(): written += 1)
	check(street.hero == Street.START, "Fresh case starts outside the flat")
	for id in Street.FEET:
		check(street.walkable(Street.FEET[id]),"Reachable landmark "+id)
	# Strike the E key while near a landmark only after we have walked there.
	var action := InputEventKey.new()
	action.keycode = KEY_E
	action.pressed = true
	street._input(action)
	check(destinations.is_empty(),"E at the doorstep cannot trigger the locker")
	var last := street.hero
	var north := InputEventKey.new()
	north.keycode = KEY_W
	north.physical_keycode = KEY_W
	north.pressed = true
	Input.parse_input_event(north)
	Input.flush_buffered_events()
	await process_frame
	for frame in 4: street._physics_process(1.0/60.0)
	var release := north.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await process_frame
	check(street.hero.y < last.y,"Physical W moves the on-screen player")
	for i in 90: street.advance(1.0/60.0,Vector2.UP)
	check(street.walkable(street.hero),"Walking into building stays on the paving")
	var edge := street.hero
	for i in 12: street.advance(1.0/60.0,Vector2.UP)
	check(street.hero.distance_to(edge)<2,"Building wall stops further walking")
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = street.map_origin()+street.scale_factor()*street.sign_rect("locker").get_center()
	street._gui_input(click)
	check(street.route.size()>0 and destinations.is_empty(),"Click schedules approach instead of teleportation")
	var start_companion := street.companion
	for i in 280: street.advance(1.0/60.0,Vector2.ZERO)
	check(destinations==["locker"],"Clicking reaches locker once")
	check(street.companion.distance_to(start_companion)>95,"Iben follows the player from the steps")
	check(street.companion.distance_to(street.hero)<100,"Iben stays near the player on arrival")
	street._input(action)
	check(destinations==["locker","locker"],"E works at contact")
	var changed := street.hero
	street.walk_to_place("alley")
	street.advance(0.1,Vector2.DOWN)
	check(street.route.is_empty() and changed.distance_to(street.hero)>1,"Keyboard takes over a pending click route")
	street.walk_to_place("yard")
	check(street.route.is_empty(),"No passage into the yard before gate unlock")
	street.set_blocked(true)
	var at_modal := street.hero
	street.walk_to_place("gate")
	street._input(action)
	street.advance(0.5,Vector2.RIGHT)
	check(street.hero==at_modal and street.route.is_empty(),"Modal casebook and dialogues block movement")
	street.set_blocked(false)
	state.flags.gate_open = true
	street.walk_to_place("yard")
	for i in 400: street.advance(1.0/60.0,Vector2.ZERO)
	check(destinations[-1]=="yard" and street.hero.distance_to(Street.FEET.yard)<=Street.REACH,"Open gate leads to yard")
	check(written>0,"Walking requests persistent saves")
	var resumed := Street.new()
	root.add_child(resumed)
	resumed.set_physics_process(false)
	resumed.setup(state)
	check(street.hero.distance_to(resumed.hero)<0.2 and street.companion.distance_to(resumed.companion)<0.2,"Both positions survive save / restore")
	var entry := LineEdit.new()
	root.add_child(entry)
	entry.grab_focus()
	resumed._input(action)
	check(not resumed.walking_allowed(),"Typing in dialogue cannot move the figures")
	entry.release_focus()
	Street.place_at(state,"gate")
	resumed.setup(state)
	check(resumed.hero == Street.FEET.gate,"Returning from close-up can restore its location")
	street.queue_free()
	resumed.queue_free()
	entry.queue_free()
	print("World navigation: ",errors," errors")
	quit(1 if errors else 0)
