extends Control

const Story = preload("res://story.gd")
const UI = preload("res://field_ui.gd")
const StreetView = preload("res://street_view.gd")
const Pages = preload("res://case_pages.gd")
const Plate = preload("res://inspection_plate.gd")
const Comic = preload("res://comic.gd")
const Neighbourhood = preload("res://neighbourhood.gd")
const SAVE_FILE := "user://last_seen_case_v1.json"
const JOURNAL_TABS := ["clues","people","notes","language","settings"]

var state: Dictionary
var layout: VBoxContainer
var root_layer: Control
var art: Control
var rail: VBoxContainer
var overlay: ColorRect
var active_actor := ""
var active_page := ""
var pending_action := ""
var draft := ""
var action_draft := ""
var notice := ""
var connected_request: HTTPRequest
var busy := false
var compact := false
var active_report := -1
var chat_scroller: ScrollContainer
var entry: LineEdit
var note_timer: Timer
var last_seen_art := ""
var dialogue_origin := "http://127.0.0.1:8874"
var dialogue_timeout := 20.0
var pages = Pages.new()
var reviewing := false
var review_page := 0
var street: Control

func say(en: String, no: String) -> String:
	return no if state.get("lang","en") == "no" else en

func _ready() -> void:
	if OS.has_feature("web"):
		var host := str(JavaScriptBridge.eval("window.location.hostname")).to_lower()
		dialogue_origin = str(JavaScriptBridge.eval("window.location.origin")) if host in ["localhost","127.0.0.1","[::1]"] else ""
	var tree_root := get_tree().root
	var raw: Variant = null
	if FileAccess.file_exists(SAVE_FILE):
		var file := FileAccess.open(SAVE_FILE,FileAccess.READ)
		if file: raw = JSON.parse_string(file.get_as_text())
	state = Story.new_game("en")
	if raw is Dictionary and raw.get("flags") is Dictionary and raw.get("log") is Array:
		state.merge(raw,true)
		Story.migrate(state)
		if state.scene not in ["home","ending"] and not state.has("street_pos"):
			Neighbourhood.place_at(state,state.scene)
	if tree_root.get_meta("replay",false):
		state = new_playthrough(tree_root.get_meta("keep_notes",false))
	reviewing = tree_root.get_meta("review_prologue",false) and state.scene != "home"
	for key in ["replay","keep_notes","review_prologue"]:
		if tree_root.has_meta(key): tree_root.remove_meta(key)
	if tree_root.has_meta("start_lang"):
		state.lang = "no" if tree_root.get_meta("start_lang") == "no" else "en"
		tree_root.remove_meta("start_lang")
	note_timer = Timer.new()
	note_timer.one_shot = true
	note_timer.wait_time = 0.35
	note_timer.timeout.connect(save)
	add_child(note_timer)
	_recover_unanswered()
	compact = size.x / maxf(size.y,1.0) < 1.14
	resized.connect(_resized)
	paint()
	save()

func _resized() -> void:
	var single := size.x / maxf(size.y,1.0) < 1.14
	if compact != single and is_node_ready():
		compact = single
		paint.call_deferred()

func save() -> void:
	var f := FileAccess.open(SAVE_FILE,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(state))

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and not state.is_empty():
		save()

func commit_note() -> void:
	if state.get("notes_dirty",false):
		state["notes_dirty"] = false
		if not str(state.notes).strip_edges().is_empty():
			record_writing(state.scene,say("Personal note","Eget notat"),state.notes,"note")
		save()

func new_playthrough(keep: bool) -> Dictionary:
	commit_note()
	var previous: Array = state.get("archives",[]).duplicate(true)
	if not state.log.is_empty(): previous.append(state.log.duplicate(true))
	var fresh: Dictionary = Story.replay(state,keep)
	fresh["archives"] = previous
	return fresh

func sound(cue_id: String) -> void:
	var s := get_node_or_null("/root/Soundscape")
	if s and s.has_method("cue"): s.cue(cue_id)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if state.scene == "home" or reviewing: return
	if event.keycode == KEY_ESCAPE:
		if active_page != "" or pending_action != "":
			dismiss()
		elif active_actor != "" and not busy:
			end_chat()
		elif state.scene != "ending" and state.get("view","inspect") == "inspect" and not busy:
			back_to_street()
		else: return
		get_viewport().set_input_as_handled()
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	if not busy and pending_action == "" and event.keycode == KEY_N:
		if active_page == "clues": dismiss()
		else: open_page("clues")
		get_viewport().set_input_as_handled()

func paint() -> void:
	if is_instance_valid(root_layer):
		remove_child(root_layer)
		root_layer.queue_free()
	overlay = null
	chat_scroller = null
	entry = null
	street = null
	root_layer = Control.new()
	add_child(root_layer)
	root_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if reviewing or state.scene == "home":
		_draw_comic()
		return
	var bg := ColorRect.new()
	bg.color = UI.NIGHT
	root_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout = UI.stack(root_layer,0)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_header()
	if state.get("view","inspect") == "street" and state.scene != "ending":
		_draw_street()
		return
	var split: BoxContainer = VBoxContainer.new() if compact else HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation",1)
	layout.add_child(split)
	var left := UI.stack(split,0)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.85
	art = Control.new()
	left.add_child(art)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	var view := StreetView.new()
	art.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var painting_id: String = state.scene
	if state.scene == "locker":
		if not state.flags.get("jacket",false): painting_id = "locker_idle"
		elif state.flags.get("pocket",false): painting_id = "locker_after"
		if not ResourceLoader.exists("res://art/%s.webp" % painting_id): painting_id = "locker"
	view.set_scene_art(painting_id)
	if painting_id == last_seen_art: view.reveal = 1.0
	last_seen_art = painting_id
	_draw_hotspots()
	_routes(left)
	var rail_panel := UI.panel(split,UI.PANEL,0)
	rail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_panel.size_flags_stretch_ratio = 1.0
	if not compact: rail_panel.custom_minimum_size.x = 390
	var pad := UI.margin(rail_panel,22,16,22,18)
	rail = UI.stack(pad,10)
	if active_actor != "": _conversation()
	else: _investigation()
	if active_page != "": pages.draw(self,active_page)
	elif pending_action != "": _action_form()

func _draw_comic() -> void:
	var comic := Comic.new()
	comic.name = "OpeningComic"
	comic.page_changed.connect(_comic_page)
	comic.completed.connect(_comic_complete)
	comic.closed.connect(_comic_close)
	comic.configure(state.lang,review_page if reviewing else clampi(int(state.get("prologue_page",0)),0,7),reviewing)
	root_layer.add_child(comic)
	comic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _comic_page(index: int) -> void:
	if reviewing:
		review_page = index
	else:
		state.prologue_page = index
		save()

func review_comic() -> void:
	if busy or state.scene == "home": return
	review_page = 0
	reviewing = true
	paint()

func _comic_close() -> void:
	if not reviewing: return
	reviewing = false
	paint()

func _comic_complete() -> void:
	if reviewing:
		_comic_close()
	elif Story.act(state,"finish_prologue").get("ok",false):
		state.view = "street"
		notice = ""
		paint()
		save()

func _draw_street() -> void:
	var map := Neighbourhood.new()
	map.name = "Neighbourhood"
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(map)
	street = map
	map.movement_saved.connect(save)
	map.entered.connect(_reached_place)
	map.setup(state)
	map.set_blocked(active_page != "" or active_actor != "")
	if active_page != "" or active_actor != "": save()
	var bar := UI.row(UI.panel(layout,UI.PANEL,9),12)
	var next := UI.stack(bar,2)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.add_child(UI.label(say("Walk with WASD or arrows · E to inspect · Or tap where you want to go","Gå med WASD eller piltaster · Undersøk med E · Eller trykk der du vil gå"),15,UI.LIME))
	if notice != "": next.add_child(UI.label(notice,18,UI.APRICOT))
	next.add_child(UI.label(Story.objective(state),18))
	var iben := UI.button(say("Talk to Iben","Snakk med Iben"),talk.bind("iben"),false,true)
	iben.name = "Talk_iben"
	bar.add_child(iben)
	if active_page != "":
		pages.draw(self,active_page)
	elif active_actor != "":
		rail = modal_shell(say("On the street","På gata"),true)
		_conversation()

func _reached_place(id: String) -> void:
	if active_page != "" or active_actor != "" or busy: return
	if id == "iben":
		talk("iben")
		return
	if not Story.can_enter(state,id): return
	state.scene = id
	state.view = "inspect"
	notice = ""
	save()
	paint()

func _header() -> void:
	var top := UI.panel(layout,UI.NIGHT,0)
	var pad := UI.margin(top,18,8,18,8)
	var bar := UI.row(pad,12)
	bar.add_child(UI.label("LAST SEEN",25,UI.PALE,false))
	bar.add_child(UI.label("/ NOW",25,UI.LIME,false))
	UI.space(bar)
	var book := UI.button(say("Casebook","Saksbok"),open_page.bind("clues"),false,true)
	book.name = "Casebook"
	book.tooltip_text = say("Pinned evidence and notes [N]","Festede spor og notater [N]")
	bar.add_child(book)
	bar.add_child(UI.button(say("Language","Språk") + "  ·  %d XP" % int(state.xp),open_page.bind("language"),false,true))
	var lang := UI.button("EN / NO",open_page.bind("settings"),false,true)
	lang.tooltip_text = say("Language, sound and replay","Språk, lyd og omstart")
	bar.add_child(lang)

func _draw_hotspots() -> void:
	if active_actor != "": return
	var index := 0
	for item in Story.scene_data(state).actions:
		index += 1
		var b := UI.button(str(index),choose.bind(str(item.id)),false,true)
		b.name = "Spot_" + str(item.id)
		b.tooltip_text = str(item.label)
		b.custom_minimum_size = Vector2(39,39)
		b.add_theme_font_size_override("font_size",19)
		b.add_theme_color_override("font_color",UI.LIME)
		b.add_theme_stylebox_override("normal",UI.style(Color("#10262be9"),UI.LIME,20,2,2))
		b.add_theme_stylebox_override("hover",UI.style(UI.PLATE,UI.APRICOT,20,2,2))
		art.add_child(b)
		b.anchor_left = clampf(float(item.get("x",0.52)),0.06,0.94)
		b.anchor_right = b.anchor_left
		b.anchor_top = clampf(float(item.get("y",0.54)),0.09,0.91)
		b.anchor_bottom = b.anchor_top
		b.offset_left = -20
		b.offset_top = -20
		b.offset_right = 20
		b.offset_bottom = 20
		var source := Vector2(float(item.get("x",0.52)),float(item.get("y",0.54)))
		b.set_meta("source_point",source)
		_position_marker(art,b,source)
	art.resized.connect(_position_markers.bind(art))

func _position_markers(canvas: Control) -> void:
	for child in canvas.get_children():
		if child is Button and child.has_meta("source_point"):
			_position_marker(canvas,child,child.get_meta("source_point"))

func _position_marker(canvas: Control, button: Button, source: Vector2) -> void:
	if not is_instance_valid(canvas) or not is_instance_valid(button) or canvas.size.x < 42 or canvas.size.y < 42: return
	var view = canvas.get_child(0)
	if not view or not view.painting: return
	var image_size: Vector2 = view.painting.get_size()
	var drawn := image_size * maxf(canvas.size.x / image_size.x,canvas.size.y / image_size.y)
	var point: Vector2 = source*drawn-(drawn-canvas.size)*0.5
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	button.position = point.clamp(Vector2(22,22),canvas.size-Vector2(22,22))-Vector2(20,20)
	button.size = Vector2(40,40)

func _routes(parent: VBoxContainer) -> void:
	var foot := UI.panel(parent,UI.NIGHT,9)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation",8)
	flow.add_theme_constant_override("v_separation",3)
	foot.add_child(flow)
	var place_name := UI.label(Story.name_of(state.scene,state.lang),18,UI.APRICOT,false)
	place_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place_name.custom_minimum_size.y = 34
	flow.add_child(place_name)
	if state.scene == "ending": return
	var back := UI.button(say("Back to the street","Tilbake til gata"),back_to_street,false,true)
	back.name = "BackToStreet"
	back.disabled = busy
	flow.add_child(back)

func _investigation() -> void:
	var sc := UI.scroll(rail)
	var data: Dictionary = Story.scene_data(state)
	sc.add_child(UI.label(str(data.kicker).to_upper(),15,UI.APRICOT))
	sc.add_child(UI.label(data.title,37))
	sc.add_child(UI.label(data.body,21))
	if notice != "": message_card(sc,notice,UI.APRICOT)
	if state.scene != "ending" and not str(data.objective).is_empty():
		var goal := UI.stack(UI.panel(sc,UI.NIGHT,12),3)
		goal.add_child(UI.label(say("NEXT MOVE","NESTE TREKK"),14,UI.LIME))
		goal.add_child(UI.label(data.objective,18))
	var index := 0
	for item in data.actions:
		index += 1
		var b := UI.button("%d   %s" % [index,item.label],choose.bind(str(item.id)),index == 1)
		b.name = "Action_" + str(item.id)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sc.add_child(b)
	for actor in data.actors:
		var person := UI.row(sc,8)
		person.add_child(UI.portrait(str(actor),43))
		var b := UI.button(say("Talk to ","Snakk med ") + Story.name_of(actor,state.lang),talk.bind(str(actor)))
		b.name = "Talk_" + str(actor)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		person.add_child(b)
	if state.scene == "ending":
		sc.add_child(UI.button(say("My writing & export","Mine tekster og eksport"),open_page.bind("notes")))
		sc.add_child(UI.button(say("Play again","Spill igjen"),open_page.bind("replay"),true))

func message_card(parent: Node, copy: String, color: Color) -> void:
	var p := UI.panel(parent,UI.PLATE,10)
	p.add_child(UI.label(copy,18,color))

func back_to_street() -> void:
	if busy or state.scene in ["home","ending"]: return
	state.view = "street"
	notice = ""
	active_actor = ""
	draft = ""
	save()
	paint()

func choose(action_id: String) -> void:
	if busy: return
	var info := action_info(action_id)
	if info.is_empty(): return
	if info.kind in ["code","write"] or (info.kind == "pin" and action_id != "pocket") or action_id == "route_map":
		pending_action = action_id
		action_draft = ""
		_action_form()
		return
	do_action(action_id,"")

func action_info(action_id: String) -> Dictionary:
	for item in Story.scene_data(state).actions:
		if item.id == action_id: return item
	return {}

func do_action(action_id: String, value: String) -> void:
	var before: String = state.scene
	var info := action_info(action_id)
	if info.is_empty(): return
	if str(info.kind) == "write" and value.strip_edges() == "": return
	var result: Dictionary = Story.act(state,action_id,value)
	var ok: bool = result.get("ok",false)
	if not value.strip_edges().is_empty():
		if info.kind == "write":
			var response: Dictionary = Story.fallback(state,"piff",value)
			var effect := 2 if ok and action_id == "final_report" else 1
			response.effect = effect
			response.points = roundi(float(response.get("words",0))*float(response.get("quality",1))*effect)
			add_turn(before,Story.name_of("piff",state.lang),value,str(result.get("message","")),response,action_id)
		else: record_writing(before,str(info.label),value,"code")
	notice = str(result.get("message",""))
	if ok:
		if action_id in ["jacket","scan_again"]: sound("scan")
		elif action_id in ["lift","keypad"]: sound("gate")
		elif info.kind == "pin": sound("pin")
		pending_action = ""
		action_draft = ""
		if action_id == "lift":
			state.view = "street"
	save()
	paint()

func _action_form() -> void:
	var item := action_info(pending_action)
	if item.is_empty(): return
	var inspect: bool = item.kind == "pin" or pending_action == "route_map"
	var frame := modal_shell(str(item.label),inspect)
	if inspect:
		var prompts := {
			"jacket":say("Find the uneven violet patch at the elbow.","Finn den skjeve, lilla lappen på albuen."),
			"pocket":say("Find the edge of the travel card in the pocket.","Finn kanten av reisekortet i lomma."),
			"statement":say("Find Mio’s name on the printed settlement.","Finn Mios navn i det trykte oppgjøret."),
			"card_back":say("Find the three monsters Mio drew on the card.","Finn de tre monstrene Mio tegnet på kortet."),
			"route_map":say("Find the monsters next to the numbered stops.","Finn monstrene ved de nummererte stoppestedene.")}
		frame.add_child(UI.label(prompts.get(pending_action,""),20,UI.PALE))
		var surround := AspectRatioContainer.new()
		surround.ratio = 1.5
		surround.stretch_mode = AspectRatioContainer.STRETCH_FIT
		surround.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.add_child(surround)
		var plate := Plate.new()
		plate.name = "InspectionPlate"
		surround.add_child(plate)
		plate.prepare(pending_action,state.lang)
		var directions := UI.label(say("Move the glass and click the marked detail. Keyboard: arrows and Enter.","Flytt lupa og klikk på den markerte detaljen. Tastatur: piltaster og Enter."),17,UI.LIME)
		frame.add_child(directions)
		plate.pinned.connect(func(): do_action(pending_action,""))
		plate.searching.connect(func(): directions.text = say("Look for the four green corners, then pin the detail.","Se etter de fire grønne hjørnene og fest detaljen."))
		focus_soon(plate)
		return
	if str(item.get("detail","")) != "": frame.add_child(UI.label(item.detail,21))
	else: frame.add_child(UI.label(Story.scene_data(state).body,21))
	if notice != "" and item.kind == "code": message_card(frame,notice,UI.APRICOT)
	var field := LineEdit.new()
	field.name = "ActionInput"
	UI.edit(field)
	field.custom_minimum_size.y = 49
	field.max_length = 1400 if item.kind == "write" else 16
	field.placeholder_text = say("Type the code…","Skriv inn koden …") if item.kind == "code" else say("In your own words…","Med dine egne ord …")
	field.text = action_draft
	field.text_changed.connect(func(value): action_draft = value)
	field.text_submitted.connect(func(value): do_action(pending_action,value))
	frame.add_child(field)
	var send := UI.button(say("Enter code","Tast inn kode") if item.kind == "code" else say("Send","Send"),func(): do_action(pending_action,field.text),true)
	send.name = "ActionConfirm"
	frame.add_child(send)
	focus_soon(field)

func talk(actor: String) -> void:
	if busy: return
	active_actor = actor
	notice = ""
	draft = ""
	paint()

func end_chat() -> void:
	if busy: return
	active_actor = ""
	notice = ""
	draft = ""
	paint()

func signed_value(value: int) -> String:
	return "+%d" % value if value > 0 else ("−%d" % absi(value) if value < 0 else "–")

func stage(actor: String) -> String:
	var n := int(state.trust.get(actor,0))
	if n <= -3: return say("On guard","På vakt")
	if n < 2: return say("Finding your feet","Blir kjent")
	if n < 6: return say("Warming to you","Mykner opp")
	if n < 12: return say("Trusting","Tillitsfull")
	return say("Confiding","Fortrolig")

func last_turn(actor: String) -> Dictionary:
	for i in range(state.log.size()-1,-1,-1):
		var t: Dictionary = state.log[i]
		if t.get("actor","") == actor and t.get("kind","") == "dialogue" and not t.get("pending",false):
			return t
	return {}

func portrait_for(actor: String, pixels: int) -> TextureRect:
	var last := last_turn(actor)
	var change := int(last.get("delta",0)) + int(last.get("liking",0))
	var variant := ""
	if change < 0 or int(state.trust.get(actor,0)) < 0: variant = "_guarded"
	elif state.flags.get("ren_witness",false) and actor in ["iben","ren"]: variant = "_guarded"
	elif change > 0 or int(state.trust.get(actor,0)) > 2: variant = "_open"
	var id := actor + variant
	if not ResourceLoader.exists("res://art/portraits/%s.webp" % id): id = actor
	return UI.portrait(id,pixels)

func _conversation() -> void:
	var who: String = Story.name_of(active_actor,state.lang)
	var head := UI.row(rail,12)
	head.add_child(portrait_for(active_actor,78))
	var person := UI.stack(head,1)
	person.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	person.add_child(UI.label(say("IN CONVERSATION","I SAMTALE"),13,UI.APRICOT))
	person.add_child(UI.label(who,30))
	var relation := UI.button(stage(active_actor),open_page.bind("relationship"),false,true)
	relation.alignment = HORIZONTAL_ALIGNMENT_LEFT
	person.add_child(relation)
	var done := UI.button("×",end_chat,false,true)
	done.tooltip_text = say("Leave conversation [Esc]","Avslutt samtalen [Esc]")
	done.disabled = busy
	head.add_child(done)
	var hint: String = Story.prompt_for(active_actor,state)
	if hint != "":
		var tip := UI.stack(UI.panel(rail,UI.NIGHT,9),1)
		tip.add_child(UI.label(say("FOLLOW UP","FØLG OPP"),13,UI.LIME))
		tip.add_child(UI.label(hint,17))
	var facts := related_evidence(active_actor)
	if not facts.is_empty():
		rail.add_child(UI.button(say("What we know","Dette vet vi") + "  ·  %d" % facts.size(),open_page.bind("context"),false,true))
	var convo := UI.scroll(rail)
	chat_scroller = convo.get_parent() as ScrollContainer
	convo.add_child(UI.label(Story.greeting(active_actor,state),19))
	for t in state.log:
		var exchange: Dictionary = t.get("companion",{})
		var witness_chat: bool = exchange.get("witness","") == active_actor
		if t.get("kind","") != "dialogue" or (t.get("actor","") != active_actor and not witness_chat): continue
		var words := UI.stack(UI.panel(convo,UI.PLATE,9),1)
		words.add_child(UI.label(say("YOU → IBEN","DU → IBEN") if not exchange.is_empty() else say("YOU","DU"),13,UI.LIME))
		words.add_child(UI.label(str(t.text),18))
		if t.get("pending",false):
			convo.add_child(UI.label(who + say(" is thinking…"," tenker …"),18,UI.MUTED))
			continue
		convo.add_child(UI.label(str(t.get("reply","")),19))
		var owner := "Iben · " if not exchange.is_empty() else ""
		convo.add_child(UI.label(owner + say("Trust ","Tillit ") + signed_value(int(t.get("delta",0))) + say("   ·   Liking ","   ·   Sympati ") + signed_value(int(t.get("liking",0))) + "   ·   +%d XP" % int(t.get("points",0)),15,UI.APRICOT))
	if notice != "": message_card(convo,notice,UI.LIME)
	var write := UI.row(rail,6)
	entry = LineEdit.new()
	entry.name = "ChatInput"
	UI.edit(entry)
	entry.max_length = 1400
	entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry.placeholder_text = say("Write to %s…","Skriv til %s …") % who
	entry.text = draft
	entry.editable = not busy
	entry.text_changed.connect(func(value): draft = value)
	entry.text_submitted.connect(send_turn)
	write.add_child(entry)
	var send := UI.button(say("Send","Send"),func(): send_turn(entry.text),true)
	send.name = "ChatSend"
	send.disabled = busy
	write.add_child(send)
	_scroll_chat(weakref(chat_scroller))

func _scroll_chat(ref: WeakRef) -> void:
	await get_tree().process_frame
	var sc = ref.get_ref()
	if sc and sc.is_inside_tree(): sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)

func focus_soon(node: Control) -> void:
	var ref: WeakRef = weakref(node)
	await get_tree().process_frame
	var control = ref.get_ref()
	if control and control.is_inside_tree(): control.grab_focus()

func related_evidence(actor: String) -> Array:
	var ids := {"iben":[],"mio":["jacket"],"vesper":["jacket","scanned","vesper_saw"],"bo":["vesper_saw","bo_gate"],"piff":["scanned","ren_witness","statement"],"ren":["bo_gate","ren_witness","ren_sale","statement"]}
	var result := []
	for evidence in Story.evidence(state):
		if actor == "iben" or evidence.id in ids.get(actor,[]): result.append(evidence)
	return result

func send_turn(text_value: String) -> void:
	var raw := text_value.strip_edges()
	if raw == "" or busy or active_actor == "": return
	var history := []
	for t in state.log:
		var exchange: Dictionary = t.get("companion",{})
		if not exchange.is_empty():
			if exchange.witness == active_actor:
				history.append({"speaker":exchange.asker,"text":exchange.question})
				history.append({"speaker":exchange.witness,"text":exchange.answer})
			elif exchange.asker == active_actor:
				history.append({"speaker":"player","text":t.text})
				history.append({"speaker":exchange.asker,"text":exchange.question})
			continue
		if t.get("kind","") != "dialogue" or t.get("actor","") != active_actor: continue
		history.append({"speaker":"player","text":t.text})
		if t.get("reply","") != "": history.append({"speaker":active_actor,"text":t.reply})
	if history.size() > 24: history = recalled_history(history,raw)
	var request_id := Crypto.new().generate_random_bytes(16).hex_encode()
	var location: String = "street" if state.get("view","inspect") == "street" else state.scene
	var request_data := {"actor":active_actor,"scene":location,"text":raw,"lang":state.lang,"flags":state.flags,"history":history,"trust":int(state.trust.get(active_actor,0)),"request_id":request_id}
	var item := {"kind":"dialogue","actor":active_actor,"speaker":Story.name_of(active_actor,state.lang),"scene":location,"text":raw,"pending":true,"lang":state.lang,"request_id":request_id}
	state.log.append(item)
	var turn_index: int = state.log.size()-1
	draft = ""
	notice = ""
	busy = true
	save()
	if dialogue_origin.is_empty():
		_response(HTTPRequest.RESULT_SUCCESS, 0, PackedStringArray(), PackedByteArray(), turn_index)
		return
	paint()
	connected_request = HTTPRequest.new()
	add_child(connected_request)
	connected_request.timeout = dialogue_timeout
	connected_request.request_completed.connect(_response.bind(turn_index),CONNECT_ONE_SHOT)
	var error := connected_request.request(dialogue_origin + "/api/dialogue",["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(request_data))
	if error != OK: _response(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray(),turn_index)

func recalled_history(full: Array, question: String) -> Array:
	var cut := full.size()-20
	var words := question.to_lower().replace("?","").replace(".","").split(" ",false)
	var scores := []
	for i in range(0,cut-1,2):
		var pair := (str(full[i].text)+" "+str(full[i+1].text)).to_lower()
		var score := 0
		for word in words:
			if word.length() >= 4 and pair.contains(word): score += 1
		if score: scores.append({"index":i,"score":score})
	scores.sort_custom(func(a,b): return a.score > b.score if a.score != b.score else a.index > b.index)
	var selected := []
	for i in mini(2,scores.size()): selected.append(int(scores[i].index))
	selected.sort()
	var found := []
	for index in selected: found.append_array(full.slice(index,index+2))
	found.append_array(full.slice(cut))
	return found

func _response(result: int, code: int, _headers: PackedStringArray, bytes: PackedByteArray, index: int) -> void:
	if not busy or index < 0 or index >= state.log.size(): return
	var t: Dictionary = state.log[index]
	var data: Variant = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		data = JSON.parse_string(bytes.get_string_from_utf8())
	if not data is Dictionary or str(data.get("reply","")).strip_edges() == "":
		data = Story.fallback(state,t.actor,t.text)
	_finish_turn(index,data)
	if is_instance_valid(connected_request): connected_request.queue_free()
	connected_request = null
	busy = false
	save()
	paint()
	if active_page == "" and is_instance_valid(entry): focus_soon(entry)

func _finish_turn(index: int, response: Dictionary) -> void:
	var item: Dictionary = state.log[index]
	if not item.get("pending",false): return
	var actor: String = item.actor
	var exchange := Story.companion_exchange(state,actor,str(item.text))
	var new_clue := str(exchange.get("clue",response.get("clue","")))
	var learned: bool = new_clue != "" and Story.grant(state,new_clue)
	if learned:
		notice = say("New evidence pinned to your casebook.","Nytt spor festet i saksboka.")
		sound("pin")
	for field in ["reply","delta","liking","words","quality","effect","points","feedback","mode"]:
		item[field] = response.get(field,"" if field in ["reply","feedback","mode"] else 0)
	if response.has("reply_source"):
		item.reply_source = response.reply_source
	elif item.mode in ["local", "fallback"]:
		item.reply_source = "local"
	if learned and not exchange.is_empty():
		item.reply_source = "authored"
		item.companion = exchange
		item.speaker = "Iben / Ren"
		item.reply = "Iben  ·  " + str(exchange.question) + "\n\nRen  ·  " + str(exchange.answer)
		item.effect = 2
		item.points = roundi(float(item.words)*float(item.quality)*2)
		item.feedback = str(item.feedback) + say(" Asking Iben for help brought out Ren’s eyewitness testimony."," Da du ba Iben om hjelp, fikk dere Rens øyenvitneforklaring.")
		if active_actor == exchange.asker: active_actor = exchange.witness
	if int(item.effect) > 1 and not learned:
		item.effect = 1
		item.points = roundi(float(item.words)*float(item.quality))
	item["clue"] = new_clue if learned else ""
	item["pending"] = false
	state.trust[actor] = clampi(int(state.trust.get(actor,0))+int(item.delta),-30,30)
	state.liking[actor] = clampi(int(state.liking.get(actor,0))+int(item.liking),-30,30)
	state.xp = int(state.xp) + int(item.points)
	state.log[index] = item

func _recover_unanswered() -> void:
	for i in range(state.log.size()):
		var t: Dictionary = state.log[i]
		if t.get("kind","") == "dialogue" and t.get("pending",false):
			_finish_turn(i,Story.fallback(state,str(t.actor),str(t.text)))

func add_turn(scene_id: String, who: String, raw: String, reply: String, data: Dictionary, kind: String) -> void:
	var item := {"kind":kind,"scene":scene_id,"speaker":who,"text":raw,"reply":reply,"lang":state.lang}
	for field in ["words","quality","effect","points","feedback"]:
		item[field] = data.get(field,"" if field == "feedback" else 0)
	state.log.append(item)
	state.xp = int(state.xp) + int(item.points)

func record_writing(scene_id: String, who: String, raw: String, kind: String) -> void:
	state.log.append({"kind":kind,"scene":scene_id,"speaker":who,"text":raw,"lang":state.lang})

func open_page(page: String) -> void:
	if state.scene == "home" or reviewing: return
	if active_page == "notes": commit_note()
	pending_action = ""
	active_page = page
	paint()

func dismiss() -> void:
	if active_page.is_empty() and pending_action.is_empty() and not active_actor.is_empty():
		end_chat()
		return
	if active_page == "notes": commit_note()
	active_page = ""
	pending_action = ""
	action_draft = ""
	paint()

func modal_shell(title: String, wide := false) -> VBoxContainer:
	if is_instance_valid(overlay):
		root_layer.remove_child(overlay)
		overlay.queue_free()
	overlay = ColorRect.new()
	overlay.color = Color(0.015,0.035,0.045,0.80)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root_layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for ctrl in layout.find_children("*","Control",true,false): ctrl.focus_mode = Control.FOCUS_NONE
	var modal := UI.panel(overlay,UI.PANEL,18,UI.LINE)
	modal.anchor_left = 0.13 if wide else 0.23
	modal.anchor_right = 0.87 if wide else 0.77
	modal.anchor_top = 0.08 if wide else 0.22
	modal.anchor_bottom = 0.92 if wide else 0.77
	if compact:
		modal.anchor_left = 0.05
		modal.anchor_right = 0.95
	var col := UI.stack(modal,12)
	var head := UI.row(col)
	var heading := UI.label(title,30)
	head.add_child(heading)
	var close := UI.button(say("Close","Lukk") + "  ×",dismiss,false,true)
	close.name = "CloseModal"
	close.disabled = busy and active_page.is_empty()
	head.add_child(close)
	focus_soon(close)
	return col

func restart(keep: bool) -> void:
	if busy: return
	state = new_playthrough(keep)
	reviewing = false
	active_page = ""
	active_actor = ""
	pending_action = ""
	draft = ""
	action_draft = ""
	notice = ""
	save()
	paint()
