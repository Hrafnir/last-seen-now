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

func run() -> void:
	if OS.get_environment("LSN_UI_TEST") != "isolated":
		printerr("Run with an isolated user data directory and LSN_UI_TEST=isolated.")
		quit(2)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.restart(false)
	game.dialogue_origin = "http://127.0.0.1:1"
	game.dialogue_timeout = 0.20
	await process_frame
	enter_action("opening","I love that crooked purple stitch.")
	verify(game.state.scene == "locker","Opening did not move to locker")
	examine("jacket")
	button("Spot_pocket")
	button("Action_scan_again")
	verify(game.state.flags.get("scanned",false),"Reader experiment did not pin account activity")
	button("Travel_kiosk")
	await dialogue("vesper","you see him or just card?","vesper_saw")
	button("Action_take_fork")
	button("Action_give_fork")
	button("Travel_alley")
	await dialogue("bo","Where did Mio go after the kiosk?","bo_gate")
	button("Travel_gate")
	examine("card_back")
	examine("route_map")
	enter_action("keypad","999")
	verify(not game.state.flags.get("unlatched",false),"Invalid code opened gate")
	var corrected = game.root_layer.find_child("ActionInput",true,false)
	if corrected: corrected.text_submitted.emit("417")
	button("Action_lift")
	verify(game.state.scene == "yard","Correct gate solution did not reach yard")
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
	var before: int = game.state.log.size()
	game.restart(true)
	verify(game.state.scene == "home" and not game.state.flags.get("scanned",false),"Replay leaked progression")
	verify(game.state.notes == "Mio had a crooked stitch.","Replay lost notes")
	verify(not game.state.archives.is_empty() and game.state.archives.back().size() == before,"Replay lost student writing")
	game.open_page("clues")
	game.dismiss()
	game.open_page("settings")
	game.pages.set_lang(game,"no")
	verify(game.state.lang == "no","Language switch failed")
	game.dismiss()
	print("UI playthrough: %s. English dialogue, local fallback, physical clues, gate, report, replay and Norwegian setting." % ("PASS" if failures.is_empty() else "FAIL"))
	root.remove_child(game)
	game.free()
	quit(0 if failures.is_empty() else 1)
