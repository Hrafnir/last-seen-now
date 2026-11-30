extends SceneTree

var game
var failures := []
const QUESTION := "When did you last see Mio?"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func load_case() -> void:
	if is_instance_valid(game):
		root.remove_child(game)
		game.free()
	game = load("res://main.tscn").instantiate()
	game.class_mode = true
	game.dialogue_origin = OS.get_environment("LSN_TEST_SERVICE")
	game.dialogue_timeout = 3.0
	root.add_child(game)

func wait_reply() -> void:
	var deadline := Time.get_ticks_msec() + 5000
	while game.busy and Time.get_ticks_msec() < deadline:
		await create_timer(0.02).timeout
	check(not game.busy,"HTTP request timed out")

func submit(name: String, value: String) -> void:
	var field = game.root_layer.find_child(name,true,false)
	check(field is LineEdit,"Missing field " + name)
	if field is LineEdit: field.text_submitted.emit(value)
	await wait_reply()

func run() -> void:
	if OS.get_environment("LSN_UI_TEST") != "isolated" or not OS.get_environment("LSN_TEST_SERVICE").begins_with("http://127.0.0.1:"):
		quit(2)
		return
	load_case()
	check(game.root_layer.find_child("OpeningComic",true,false) != null,"Comic should open before class login")
	game.state.scene = "kiosk"
	game.state.flags.scanned = true
	game.talk("vesper")
	check(game.root_layer.find_child("ClassCode",true,false) != null and not game.entry,"Public conversation requires class login")
	await submit("ClassCode","wrong-fixture")
	check(game.session_notice == "wrong_code" and game.state.log.is_empty(),"Rejected code should never enter writing or start a turn")
	await submit("ClassCode","fixture")
	check(game.classroom.active(game.dialogue_origin) and game.entry != null,"Class login did not open chat")
	await submit("ChatInput",QUESTION)
	check(game.session_notice == "expired" and not game.classroom.active(game.dialogue_origin),"401 should request a new class session")
	check(game.state.log.size() == 1 and game.state.log[0].pending and game.state.xp == 0,"Unauthorized turn received a fabricated reply or score")
	var id: String = game.state.log[0].request_id
	await submit("ClassCode","fixture")
	check(game.entry != null and game.entry.text == QUESTION,"Renewed class session lost the student's words")
	await submit("ChatInput",QUESTION)
	check(game.entry.text == QUESTION and game.state.log.size() == 1 and game.state.log[0].request_id == id and game.state.xp == 0,"503 lost the draft or duplicated the attempt")
	load_case()
	game.talk("vesper")
	check(game.entry != null and game.entry.text == QUESTION and game.classroom.active(game.dialogue_origin),"Reload lost pending text, idempotency, or session")
	await submit("ChatInput",QUESTION)
	check(game.state.log.size() == 1 and not game.state.log[0].pending and game.state.log[0].reply_source == "ai" and game.state.xp == 12,"Successful retry must count exactly once")
	check(game.state.flags.get("vesper_saw",false) and not game.state.log[0].has("request"),"Answered turn lost the clue or retained its retry payload")
	const FOLLOW := "And who had the jacket?"
	await submit("ChatInput",FOLLOW)
	check(game.state.log[1].pending and game.state.xp == 12,"A local response must never be displayed as an AI answer")
	var follow_id: String = game.state.log[1].request_id
	await submit("ChatInput",FOLLOW)
	check(game.state.log[1].problem == "busy" and game.state.log[1].request_id == follow_id,"In-flight duplicate needs a retry, not a new ID")
	await submit("ChatInput",FOLLOW)
	check(game.state.log[1].problem == "processed" and game.state.xp == 12,"Lost upstream reply was silently replaced")
	await submit("ChatInput",FOLLOW)
	check(game.state.log.size() == 2 and game.state.log[1].request_id != follow_id and not game.state.log[1].pending,"Explicit resend must reuse the local row with a new remote ID")
	check(not JSON.stringify(game.state).contains("test-bearer"),"Class token leaked into the case file")
	print("Class-service HTTP integration: %s" % ("PASS" if failures.is_empty() else "FAIL"))
	root.remove_child(game)
	game.free()
	quit(0 if failures.is_empty() else 1)
