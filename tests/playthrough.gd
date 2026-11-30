extends SceneTree

var game
var failures := []

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, reason: String) -> void:
	if not ok:
		failures.append(reason)
		push_error(reason)

func button(name: String) -> void:
	var node = game.root_layer.find_child(name,true,false)
	verify(node is Button,"Missing button: "+name)
	if node is Button: node.pressed.emit()

func enter_action(id: String, text: String) -> void:
	button("Action_"+id)
	var input = game.root_layer.find_child("ActionInput",true,false)
	verify(input is LineEdit, "Missing text field: "+id)
	if input is LineEdit:
		input.text = text
		input.text_submitted.emit(text)

func examine(id: String) -> void:
	button("Spot_"+id)
	var plate = game.root_layer.find_child("InspectionPlate",true,false)
	verify(plate != null,"Missing magnifier: "+id)
	if plate:
		plate.glass = Vector2(0,0)
		plate.attempt()
		verify(not plate.marked,"A random corner should not pin evidence")
		plate.glass = plate.target
		plate.attempt()

func dialogue(actor: String, question: String, clue: String) -> void:
	button("Talk_"+actor)
	var input = game.root_layer.find_child("ChatInput",true,false)
	verify(input is LineEdit,"Missing free dialogue field: "+actor)
	if input is LineEdit:
		input.text = question
		input.text_submitted.emit(question)
	var deadline := Time.get_ticks_msec()+3500
	while game.busy and Time.get_ticks_msec() < deadline:
		await create_timer(0.03).timeout
	verify(not game.busy,"Fallback did not answer")
	verify(game.state.flags.get(clue,false),"Follow-up clue missing: "+clue)
	game.end_chat()

func load_case() -> void:
	if is_instance_valid(game):
		root.remove_child(game)
		game.free()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.dialogue_origin = "http://127.0.0.1:1"
	game.offline_mode = true
	game.dialogue_timeout = 0.20

func key_event(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key)
	Input.flush_buffered_events()

func walk_to(id: String) -> void:
	if game.state.get("view","inspect") != "street": button("BackToStreet")
	var map = game.street
	verify(map != null,"Missing street on the way to "+id)
	if map == null: return
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = map.map_origin() + map.sign_rect(id).get_center() * map.scale_factor()
	var distance: float = map.hero.distance_to(map.FEET[id])
	map._gui_input(event)
	if distance > map.REACH:
		verify(game.street == map and not map.route.is_empty(),"Click teleported to "+id)
		for i in range(400):
			if game.street != map: break
			map._physics_process(1.0/60.0)
	verify(game.state.scene == id and game.state.get("view") == "inspect","Walking did not enter "+id)

func run() -> void:
	if OS.get_environment("LSN_UI_TEST") != "isolated":
		printerr("Run with an isolated user data directory and LSN_UI_TEST=isolated.")
		quit(2)
		return
	load_case()
	game.restart(false)
	await process_frame
	verify(game.root_layer.find_child("OpeningComic",true,false) != null,"Fresh game did not open the comic")
	verify(game.root_layer.find_children("*","LineEdit",true,false).is_empty(),"Opening requested student writing")
	button("ComicNext")
	button("ComicNext")
	button("ComicBack")
	verify(game.state.prologue_page == 1,"Comic back did not return to the previous panel")
	load_case()
	await process_frame
	verify(game.state.prologue_page == 1 and game.state.scene == "home","Reload lost the reader's place")
	for i in range(6): button("ComicNext")
	verify(game.state.scene == "home" and game.state.prologue_page == 7,"Comic skipped the final panel")
	button("ComicNext")
	verify(game.state.flags.get("prologue_done",false) and game.street != null,"Comic did not end on the street")
	if game.street == null:
		quit(1)
		return
	verify(game.street.hero == game.street.START,"Did not start at the flat door")
	verify(game.state.log.is_empty() and game.state.xp == 0,"Authored comic was scored as student writing")
	var start: Vector2 = game.street.hero
	key_event(KEY_RIGHT,true)
	for i in range(24): game.street._physics_process(1.0/60.0)
	key_event(KEY_RIGHT,false)
	game.street._physics_process(1.0/60.0)
	verify(game.street.hero.x > start.x + 50,"Arrow key did not walk out of the doorway")
	var saved_pos: Vector2 = game.street.hero
	var saved_iben: Vector2 = game.street.companion
	verify(saved_iben.x > start.x,"Iben did not follow the player")
	button("Casebook")
	key_event(KEY_RIGHT,true)
	game.street._physics_process(0.5)
	key_event(KEY_RIGHT,false)
	verify(game.street.hero.distance_to(saved_pos) < 0.2,"Casebook allowed movement")
	button("ReviewComic")
	button("ComicNext")
	button("ComicClose")
	verify(game.active_page == "clues" and game.state.prologue_page == 7,"Comic review lost the open casebook or hit the first-run bookmark")
	button("CloseModal")
	load_case()
	await process_frame
	verify(game.street != null and game.street.hero.distance_to(saved_pos) < 0.2 and game.street.companion.distance_to(saved_iben) < 0.2,"Reload did not restore both walkers")
	button("Talk_iben")
	verify(game.root_layer.find_child("ChatInput",true,false) != null and game.street.blocked,"Talking to Iben did not pause walking")
	game.end_chat()
	verify(game.state.log.is_empty() and game.state.xp == 0,"Opening a conversation scored unwritten words")
	# Finish the walk manually and interact using the same E key as the player.
	key_event(KEY_RIGHT,true)
	for i in range(100):
		if game.street.nearest == "locker": break
		game.street._physics_process(1.0/60.0)
	key_event(KEY_RIGHT,false)
	key_event(KEY_E,true)
	key_event(KEY_E,false)
	verify(game.state.scene == "locker" and game.state.view == "inspect","E did not open the nearby locker")
	examine("jacket")
	button("Spot_pocket")
	button("Action_scan_again")
	verify(game.state.flags.get("scanned",false),"Reader experiment did not pin account activity")
	walk_to("kiosk")
	await dialogue("vesper","you see him or just card?","vesper_saw")
	button("Action_take_fork")
	button("Action_give_fork")
	walk_to("alley")
	await dialogue("bo","Where did Mio go after the kiosk?","bo_gate")
	walk_to("gate")
	examine("card_back")
	examine("route_map")
	enter_action("keypad","999")
	verify(not game.state.flags.get("unlatched",false),"Invalid code opened gate")
	var corrected = game.root_layer.find_child("ActionInput",true,false)
	if corrected: corrected.text_submitted.emit("417")
	button("Action_lift")
	verify(game.state.flags.get("gate_open",false) and game.street != null,"Correct gate solution did not open the yard on foot")
	walk_to("yard")
	await dialogue("ren","What did you see that night?","ren_witness")
	await dialogue("ren","What proof or record did you keep?","ren_sale")
	examine("statement")
	enter_action("final_report","The reader recorded his card. Ren saw what happened to Mio.")
	button("Action_file_sealed")
	verify(game.state.scene == "ending","No ending after filing")
	verify(game.state.xp > 30,"No meaningful writing score accumulated")
	game.open_page("notes")
	var notes = game.root_layer.find_child("PersonalNotes",true,false)
	if notes:
		notes.text = "Mio had a crooked stitch."
		notes.text_changed.emit()
	game.dismiss()
	game.open_page("language")
	verify(game.active_page == "language","Language ledger failed to open")
	game.dismiss()
	game.open_page("settings")
	game.pages.set_lang(game,"no")
	verify(game.state.lang == "no","Language switch failed")
	game.dismiss()
	var before: int = game.state.log.size()
	game.restart(true)
	verify(game.state.scene == "home" and not game.state.flags.get("scanned",false),"Replay leaked progression")
	verify(game.state.notes == "Mio had a crooked stitch.","Replay lost notes")
	verify(not game.state.archives.is_empty() and game.state.archives.back().size() == before,"Replay lost student writing")
	verify(game.root_layer.find_child("ComicNext",true,false) != null and game.state.lang == "no","Replay did not return to the Norwegian comic")
	# March 1.0 saves had no street positions or comic flag.
	var legacy: Dictionary = game.state.duplicate(true)
	legacy.scene = "alley"
	legacy.log = [{"kind":"note","scene":"kiosk","text":"My original pupil text."}]
	var save_file := FileAccess.open(game.SAVE_FILE,FileAccess.WRITE)
	save_file.store_string(JSON.stringify(legacy))
	save_file.close()
	root.set_meta("review_prologue",true)
	load_case()
	verify(game.reviewing and game.state.flags.get("prologue_done",false),"Legacy save did not offer a read-only comic")
	button("ComicClose")
	verify(game.state.scene == "alley" and game.street == null and game.state.log == legacy.log,"Comic review overwrote an older investigation")
	button("BackToStreet")
	verify(game.street.hero.distance_to(game.street.FEET.alley)<0.2,"Legacy investigation did not return to the matching street entrance")
	print("UI playthrough: %s. Eight-panel bilingual comic, bookmarks, legacy saves, walking, keyboard interaction, click-to-walk, companion, witnesses, evidence, gate, writing, ending and replay." % ("PASS" if failures.is_empty() else "FAIL"))
	root.remove_child(game)
	game.free()
	quit(0 if failures.is_empty() else 1)
