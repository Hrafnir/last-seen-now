extends RefCounted

const UI = preload("res://field_ui.gd")
const Story = preload("res://story.gd")
const EvidenceIcon = preload("res://evidence_icon.gd")

func draw(game, page: String) -> void:
	var tabs := {
		"clues":game.say("Evidence","Spor"),"people":game.say("People","Personer"),
		"notes":game.say("My writing","Mine tekster"),"language":game.say("Language","Språk"),
		"settings":game.say("Settings","Innstillinger")}
	var title: String = game.say("Casebook","Saksbok")
	if page == "relationship" or page == "context": title = Story.name_of(game.active_actor,game.state.lang)
	if page == "replay": title = game.say("Play again","Spill igjen")
	var sheet: VBoxContainer = game.modal_shell(title,true)
	if page in tabs:
		var nav := HFlowContainer.new()
		nav.add_theme_constant_override("h_separation",7)
		sheet.add_child(nav)
		for id in tabs:
			var tab := UI.button(tabs[id],game.open_page.bind(id),page == id,true)
			tab.name = "Tab_" + str(id)
			nav.add_child(tab)
	var col := UI.scroll(sheet)
	match page:
		"clues":
			col.add_child(UI.label(Story.objective(game.state),21,UI.LIME))
			var comic := UI.button(game.say("Reread the opening comic","Les åpningstegneserien igjen"),game.review_comic,false,true)
			comic.name = "ReviewComic"
			comic.disabled = game.busy
			col.add_child(comic)
			show_evidence(game,col,Story.evidence(game.state))
		"context":
			col.add_child(UI.label(Story.prompt_for(game.active_actor,game.state),21,UI.LIME))
			show_evidence(game,col,game.related_evidence(game.active_actor))
		"people":
			var actors := ["iben","mio"]
			if game.state.scene != "home": actors.append_array(["vesper","piff"])
			if game.state.flags.get("vesper_saw",false): actors.append("bo")
			if game.state.flags.get("gate_open",false): actors.append("ren")
			for actor in actors: relationship(game,col,actor)
		"relationship": relationship(game,col,game.active_actor)
		"notes": show_notes(game,col)
		"language": show_language(game,col)
		"settings":
			if game.class_mode:
				col.add_child(UI.label(game.say("Class dialogue sends your message and relevant earlier replies to the AI service. Notes and your casebook are saved on this device.","I klassedialogen sendes meldingen og relevante tidligere replikker til KI-tjenesten. Notater og saksbok lagres på denne enheten."),18,UI.MUTED))
				if game.classroom.active(game.dialogue_origin):
					var leave := UI.button(game.say("Leave class session","Logg ut av klasseøkten"),func():
						game.classroom.clear()
						game.paint())
					leave.disabled = game.busy
					col.add_child(leave)
			else:
				var mode := UI.button(game.say("Dialogue · written offline","Dialog · skrevet, frakoblet") if game.offline_mode else game.say("Dialogue · live AI","Dialog · direkte KI"),func():
					game.offline_mode = not game.offline_mode
					game.state.offline_dialogue = game.offline_mode
					game.save()
					game.paint())
				mode.tooltip_text = game.say("Switch between the local AI server and written offline dialogue.","Bytt mellom den lokale KI-tjeneren og skrevet, frakoblet dialog.")
				mode.disabled = game.busy
				col.add_child(mode)
			col.add_child(UI.label(game.say("Game language","Spillspråk"),20))
			var languages := UI.row(col)
			for locale in ["en","no"]:
				var lang_btn := UI.button("English" if locale == "en" else "Norsk",func(): set_lang(game,locale),game.state.lang == locale)
				lang_btn.disabled = game.busy
				languages.add_child(lang_btn)
			var soundscape = game.get_node_or_null("/root/Soundscape")
			if soundscape and soundscape.has_method("set_enabled"):
				var toggle := UI.button(game.say("Sound on","Lyd på") if soundscape.enabled else game.say("Sound off","Lyd av"),func():
					soundscape.set_enabled(not soundscape.enabled)
					game.paint())
				col.add_child(toggle)
			var replay := UI.button(game.say("Start a new playthrough","Start en ny gjennomspilling"),game.open_page.bind("replay"))
			replay.disabled = game.busy
			col.add_child(replay)
		"replay":
			col.add_child(UI.label(game.say("Start again on the night Mio borrowed your jacket. Earlier writing stays in your export. Would you like to carry your notes and pinned evidence into the next run?","Start på nytt den kvelden Mio lånte jakka di. Tidligere tekster blir med i eksporten. Vil du ta med notater og festede spor videre?"),22))
			col.add_child(UI.button(game.say("Keep my case notes","Behold saksnotatene mine"),game.restart.bind(true),true))
			col.add_child(UI.button(game.say("Start with a fresh casebook","Start med en tom saksbok"),game.restart.bind(false)))

func set_lang(game, code: String) -> void:
	if game.busy: return
	game.state.lang = code
	game.notice = ""
	game.save()
	game.paint()

func relationship(game, col: VBoxContainer, actor: String) -> void:
	var box := UI.stack(UI.panel(col,UI.NIGHT,12),8)
	var row := UI.row(box,13)
	row.add_child(game.portrait_for(actor,70))
	var detail := UI.stack(row,1)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_child(UI.label(Story.name_of(actor,game.state.lang),25))
	detail.add_child(UI.label(game.stage(actor),16,UI.LIME))
	detail.add_child(UI.label(game.say("Trust %d   ·   Liking %d","Tillit %d   ·   Sympati %d") % [int(game.state.trust.get(actor,0)),int(game.state.liking.get(actor,0))],17,UI.APRICOT))
	box.add_child(UI.label(Story.bio(actor,game.state.lang),18,UI.MUTED))

func show_evidence(game, col: VBoxContainer, items: Array) -> void:
	var kinds := {"object":game.say("Physical evidence","Gjenstand"),"account":game.say("Account activity","Kontoaktivitet"),"witness":game.say("Seen in person","Sett med egne øyne"),"document":game.say("Document","Dokument")}
	if items.is_empty():
		col.add_child(UI.label(game.say("Inspect a detail in the scene to pin your first piece of evidence.","Undersøk en detalj i scenen for å feste ditt første spor."),20,UI.MUTED))
	for item in items:
		var c := UI.stack(UI.panel(col,UI.NIGHT,12),3)
		var kind: String = kinds.get(item.kind,item.kind)
		if item.get("archived",false): kind += game.say("   /   Prior playthrough","   /   Forrige gjennomspilling")
		var tint: Color = UI.LIME if item.kind == "account" else UI.APRICOT
		var source := UI.row(c,5)
		var badge := EvidenceIcon.new()
		badge.setup(item.kind,tint)
		source.add_child(badge)
		source.add_child(UI.label(kind.to_upper(),14,tint))
		c.add_child(UI.label(item.title,23))
		c.add_child(UI.label(item.body,18,UI.MUTED))

func show_notes(game, col: VBoxContainer) -> void:
	col.add_child(UI.label(game.say("Your notes","Dine notater"),22))
	var edit := TextEdit.new()
	UI.edit(edit)
	edit.name = "PersonalNotes"
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.placeholder_text = game.say("What can you prove? Who saw Mio?","Hva kan du bevise? Hvem så Mio?")
	edit.text = game.state.notes
	edit.custom_minimum_size.y = 126
	edit.text_changed.connect(func():
		game.state.notes = edit.text
		game.state["notes_dirty"] = true
		game.note_timer.start())
	col.add_child(edit)
	var downloads := HFlowContainer.new()
	col.add_child(downloads)
	downloads.add_child(UI.button(game.say("Download text (.txt)","Last ned tekst (.txt)"),export_log.bind(game,false)))
	downloads.add_child(UI.button(game.say("Download highlighted (.html)","Last ned med utheving (.html)"),export_log.bind(game,true)))
	if game.notice != "": col.add_child(UI.label(game.notice,16,UI.LIME))
	var history: Array = game.state.log.duplicate()
	history.reverse()
	for t in history:
		var c := UI.stack(UI.panel(col,UI.NIGHT,10),1)
		c.add_child(UI.label(str(t.get("speaker","")) + "   /   " + Story.name_of(t.get("scene","home"),game.state.lang),14,UI.MUTED))
		c.add_child(UI.label(str(t.get("text","")),19,UI.LIME))
		if str(t.get("reply","")) != "": c.add_child(UI.label(str(t.reply),17))

func show_language(game, col: VBoxContainer) -> void:
	col.add_child(UI.label("%d XP" % int(game.state.xp),35,UI.LIME))
	col.add_child(UI.label(game.say("Each word earns a base point. Clear language and fresh evidence can multiply the score. You can still learn a clue with imperfect spelling.","Hvert ord gir ett grunnpoeng. Godt språk og nye spor kan gange opp poengene. Du kan finne spor selv med skrivefeil."),19,UI.MUTED))
	var items: Array = game.state.log.duplicate()
	items.reverse()
	for t in items:
		if not t.has("points"): continue
		var c := UI.stack(UI.panel(col,UI.NIGHT,12),5)
		c.add_child(UI.label(str(t.get("text","")),21))
		c.add_child(UI.label(game.say("%s words × %s language × %s effect = %s XP","%s ord × %s språk × %s effekt = %s XP") % [number(t.words),number(t.quality),number(t.effect),number(t.points)],18,UI.LIME))
		if t.get("feedback","") != "": c.add_child(UI.label(str(t.feedback),18,UI.MUTED))
		if int(t.effect) > 1: c.add_child(UI.label(game.say("Effect bonus for advancing the case.","Effektbonus for å føre saken videre."),15,UI.APRICOT))
		match t.get("reply_source", ""):
			"ai": c.add_child(UI.label(game.say("Reply written by AI", "Replikk skrevet av KI"),14,UI.MUTED))
			"authored": c.add_child(UI.label(game.say("Scripted story reply", "Replikk fra manus"),14,UI.MUTED))
			"local": c.add_child(UI.label(game.say("Built-in dialogue", "Innebygd dialog"),14,UI.MUTED))
		if t.get("mode","") in ["local","fallback"]: c.add_child(UI.label(game.say("Local language feedback","Lokal språktilbakemelding"),14,UI.MUTED))

func number(value: Variant) -> String:
	return str(int(value)) if float(value) == float(int(value)) else str(value)

func export_log(game, html: bool) -> void:
	game.commit_note()
	var runs: Array = game.state.get("archives",[]).duplicate()
	runs.append(game.state.log)
	var title: String = game.say("Last Seen: Now · My writing","Last Seen: Now · Mine tekster")
	var output: String = ("<!doctype html><html lang=\"" + str(game.state.lang) + "\"><meta charset=\"utf-8\"><title>" + title.xml_escape() + "</title><style>body{font:18px/1.5 system-ui;color:#152830;max-width:52rem;margin:3rem auto;padding:0 1rem}mark{background:#e1f6a3;padding:.1em .2em}article{border-top:1px solid #9ba6a3;padding:.8rem 0;break-inside:avoid}p{white-space:pre-wrap;margin:.4em 0}small{color:#45565a}</style><h1>" + title.xml_escape() + "</h1>") if html else title + "\n"
	var run_index := 0
	for run in runs:
		run_index += 1
		var run_label: String = game.say("Playthrough %d","Gjennomspilling %d") % run_index
		output += "<h2>" + run_label + "</h2>" if html else "\n=== " + run_label + " ===\n"
		for t in run:
			var where: String = Story.name_of(str(t.get("scene","home")),str(t.get("lang",game.state.lang)))
			var role := str(t.get("speaker",""))
			var student := str(t.get("text",""))
			var reply := str(t.get("reply",""))
			var feedback := str(t.get("feedback",""))
			var score := ""
			if t.has("points"): score = "%s × %s × %s = %s XP" % [number(t.words),number(t.quality),number(t.effect),number(t.points)]
			if html:
				output += "<article><small>" + (where + " · " + role).xml_escape() + "</small><p><strong><mark>" + student.xml_escape() + "</mark></strong></p>"
				if reply != "": output += "<p>" + reply.xml_escape() + "</p>"
				if score != "": output += "<small>" + (score + "   " + feedback).xml_escape() + "</small>"
				output += "</article>"
			else:
				output += "\n" + where + " · " + role + "\n" + game.say("STUDENT","ELEV") + "  »  **" + student + "**\n"
				if reply != "": output += reply + "\n"
				if score != "": output += score + "   " + feedback + "\n"
	if html: output += "</html>"
	var file_name := "last-seen-now-" + Time.get_datetime_string_from_system().replace(":","-") + (".html" if html else ".txt")
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(output.to_utf8_buffer(),file_name,"text/html" if html else "text/plain")
		game.notice = game.say("Writing exported.","Teksten er eksportert.")
	else:
		var path := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS).path_join(file_name)
		var file := FileAccess.open(path,FileAccess.WRITE)
		if not file:
			path = "user://" + file_name
			file = FileAccess.open(path,FileAccess.WRITE)
		if file:
			file.store_string(output)
			game.notice = game.say("Saved to ","Lagret i ") + ProjectSettings.globalize_path(path)
		else: game.notice = game.say("Could not save the export.","Kunne ikke lagre eksporten.")
	game.paint()
