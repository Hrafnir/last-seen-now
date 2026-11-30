extends SceneTree

const Story = preload("res://story.gd")
var errors := PackedStringArray()

class CompanionScene:
	extends "res://main.gd"
	func sound(_cue_id: String) -> void: pass

func check(condition: bool,context: String) -> void:
	if not condition:
		errors.append(context)

func step(s: Dictionary,id: String,value: String = "") -> void:
	check(Story.act(s,id,value).ok,id + " should work: " + s.lang)

func ask(s: Dictionary,actor: String,text: String,want: String) -> void:
	var turn: Dictionary = Story.fallback(s,actor,text)
	check(turn.clue == want,"Unexpected result for " + text + ": " + str(turn.clue))
	check(turn.points == turn.words * turn.quality * turn.effect,"score breakdown")
	if want != "":
		check(Story.grant(s,want),"new evidence " + want)
		check(not Story.grant(s,want),"evidence cannot be awarded twice")

func check_relationships(lang: String) -> void:
	var s := Story.new_game(lang)
	s.flags.scanned = true
	s.scene = "kiosk"
	s.trust.vesper = -8
	var plain := "Where did Mio go?" if lang == "en" else "Hvor gikk Mio?"
	var first := Story.fallback(s,"vesper",plain)
	check(first.clue == "" and first.delta == 1,"witness regains trust before sharing")
	check(first.reply.find("please") >= 0 or first.reply.find("snill") >= 0, "repair hint is clear")
	var civil := Story.fallback(s,"vesper","please tell me" if lang == "en" else "vær så snill og fortell")
	check(civil.clue == "vesper_saw","courtesy works even at very low trust")
	s.log.append({"actor":"vesper","kind":"dialogue","text":plain,"reply":first.reply})
	var again := Story.fallback(s,"vesper",plain)
	check(again.clue == "vesper_saw","a calmer second try opens clue")
	var normal := Story.new_game(lang)
	normal.scene = "kiosk"
	var personal := "What music do you like?" if lang == "en" else "Hva slags musikk liker du?"
	var intro := Story.fallback(normal,"vesper",personal)
	check(intro.delta == 1, "curiosity grows trust")
	normal.log.append({"actor":"vesper","kind":"dialogue","text":personal,"reply":intro.reply})
	check(Story.fallback(normal,"vesper",personal).delta == 0,"repeating the same question does not grow trust")
	var more := exchange(normal,"vesper","Tell me more" if lang == "en" else "Fortell mer")
	check(more.reply != intro.reply and more.clue == "","personal follow-up reveals another detail")
	var private_fact := "I play bass" if lang == "en" else "Jeg spiller bass"
	var guarded := Story.fallback(normal,"vesper",personal)
	check(not guarded.reply.contains(private_fact),"private memories need trust")
	normal.trust.vesper = 3
	var memory := Story.fallback(normal,"vesper",personal)
	check(memory.reply.contains(private_fact),"trusted witness shares a private memory after the earlier details")

func exchange(s: Dictionary, actor: String, line: String) -> Dictionary:
	var turn := Story.fallback(s,actor,line)
	if not turn.clue.is_empty(): Story.grant(s,turn.clue)
	s.log.append({"kind":"dialogue","actor":actor,"text":line,"reply":turn.reply})
	return turn

func check_conversation(lang: String) -> void:
	var en := lang == "en"
	var s := Story.new_game(lang)
	s.scene = "alley"
	s.flags.vesper_saw = true
	var first := exchange(s,"bo","Hi Bo, when did you last see Mio?" if en else "Hei Bo, når så du Mio sist?")
	check(first.clue == "bo_gate" and (first.reply.contains("Tuesday") if en else first.reply.contains("Tirsdag")),"last sighting dates Bo's evidence")
	var yard := exchange(s,"bo","Thank you. Do you know what is beyond the gate?" if en else "Takk. Vet du hva som er på andre siden av porten?")
	check(yard.clue == "" and yard.effect == 1 and str(yard.reply).to_lower().contains("laundry yard" if en else "vaskerigården"),"gate geography answers what is beyond it")
	exchange(s,"piff","What did the card reader verify?" if en else "Hva registrerte kortleseren?")
	var repair := exchange(s,"bo","Not what I asked!" if en else "Det var ikke det jeg spurte om!")
	check(repair.reply != yard.reply and repair.delta >= 0 and str(repair.reply).to_lower().contains("yard" if en else "gård"),"Bo revisits his own topic when the player corrects him")
	var repeat := exchange(s,"bo","What is beyond the gate?" if en else "Hva er bak porten?")
	check(repeat.reply != repair.reply and repeat.reply != first.reply and repeat.clue == "" and repeat.delta == 0,"rephrasing the gate question stays on topic")
	var where := exchange(s,"bo","God dammit man! where is Mio!" if en else "For pokker! Hvor er Mio!")
	check(where.reply.to_lower().contains("don’t know where" if en else "vet ikke hvor") and where.delta >= 0 and where.clue == "","frustrated present whereabouts receives honest uncertainty")
	var bike := exchange(s,"bo","Did Mio help you with the wheel?" if en else "Hjalp Mio deg med hjulet?")
	check(bike.reply.to_lower().contains("wheel" if en else "hjulet"),"Bo answers a question about the wheel")
	var code := exchange(s,"bo","Do you know the gate code?" if en else "Kan du koden til porten?")
	check(code.reply.contains("Iben") and code.clue == "" and not code.reply.contains("417"),"Bo neither unlocks nor reveals the gate code")
	var unrelated := exchange(s,"bo","When is the next election?" if en else "Når er neste valg?")
	check(unrelated.clue == "" and not unrelated.reply.contains("Tuesday") and not unrelated.reply.contains("Tirsdag"),"unrelated time questions never return the sighting")
	var insult := exchange(s,"bo","You idiot!" if en else "Din drittsekk!")
	check(insult.delta < 0,"direct abuse still has consequences")
	for actor in ["iben","vesper","piff","ren"]:
		var by_card := exchange(s,actor,"Is he online?" if en else "Er han på nett?")
		var place := exchange(s,actor,"What is beyond the gate?" if en else "Hva er på andre siden av porten?")
		check(by_card.reply != place.reply and place.clue == "","different new subjects receive distinct replies from "+actor)
	s.flags.gate_open = true
	var ren := exchange(s,"ren","What happened to Mio?" if en else "Hva skjedde med Mio?")
	check(ren.clue == "ren_witness","Ren speaks for her own sighting")
	var time := exchange(s,"ren","When was that?" if en else "Når var det?")
	check(time.clue == "" and time.reply.to_lower().contains("tuesday" if en else "tirsdag"),"Ren dates her shift without revealing sale record")
	var culprit := exchange(s,"ren","Who killed him?" if en else "Hvem drepte ham?")
	check(culprit.clue == "" and culprit.reply.contains("name" if en else "navn"),"Ren does not invent the killer's name")

func check_personal_topics(lang: String) -> void:
	var records: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resident_memories.json"))
	var s := Story.new_game(lang)
	s.flags.gate_open = true
	var prompts := [
		["bo",2,"What do you listen to on your radio?","Hva hører du på radioen?"],
		["iben",0,"Do you like drawing?","Liker du å tegne?"],
		["piff",1,"Do you remember the flood?","Husker du flommen?"],
		["vesper",2,"Do you paint your nails?","Bruker du neglelakk?"],
		["ren",0,"What is your night shift like?","Hvordan går det på vakt?"]]
	for row in prompts:
		var id: String = row[0]
		var subject: Dictionary = records[id].topics[row[1]]
		var answer := exchange(s,id,row[2] if lang == "en" else row[3])
		check(answer.reply == subject.first[lang] and answer.clue == "","resident can answer about "+str(subject.name))
		var detail := exchange(s,id,"Tell me more" if lang == "en" else "Fortell mer")
		check(detail.reply == subject.more[lang] and detail.effect == 1,"specific follow-up expands "+str(subject.name))
	s.flags.ren_witness = true
	var emotional := exchange(s,"iben","How are you?" if lang == "en" else "Hvordan går det?")
	check(emotional.reply == records.grief.first[lang],"Iben's personal memories change after Ren speaks")
	var pause := exchange(s,"bo","Wait a second" if lang == "en" else "Vent litt")
	check(pause.reply == records.bo.pause[lang] and pause.delta == 0,"Bo lets the pupil interrupt")

func check_companion(lang: String) -> void:
	var game := CompanionScene.new()
	game.state = Story.new_game(lang)
	game.active_actor = "iben"
	var line := "I don’t know what to say." if lang == "en" else "Jeg vet ikke hva jeg skal si."
	check(Story.companion_exchange(game.state,"iben",line).is_empty(),"kitchen cannot disclose Ren's statement")
	game.state.scene = "yard"
	game.state.flags.gate_open = true
	game.state.view = "street"
	check(Story.companion_exchange(game.state,"iben",line).is_empty(),"Ren can only speak in the courtyard")
	game.state.view = "inspect"
	check(Story.companion_exchange(game.state,"iben","Please don’t ask her.").is_empty(),"respect request for silence")
	check(Story.companion_exchange(game.state,"iben","How are you doing?").is_empty(),"normal Iben conversation stays personal")
	game.state.log.append({"actor":"iben","kind":"dialogue","pending":true,"text":line})
	var response := Story.fallback(game.state,"iben",line)
	game._finish_turn(0,response)
	var turn: Dictionary = game.state.log[0]
	check(game.active_actor == "ren","witness is the next speaker")
	check(turn.clue == "ren_witness" and turn.companion.witness == "ren" and turn.companion.asker == "iben","the person who saw it gives testimony")
	check(turn.reply.contains("Iben  ·") and turn.reply.contains("Ren  ·") and turn.text == line,"transcript preserves both voices and student text")
	check(turn.effect == 2 and turn.points == turn.words*turn.quality*2 and not Story.has(game.state,"ren_sale"),"one clue and exactly one effect bonus")
	var xp: int = game.state.xp
	game._finish_turn(0,response)
	check(game.state.xp == xp and Story.companion_exchange(game.state,"iben",line).is_empty(),"recovery cannot duplicate a witnessed event")
	check(Story.fallback(game.state,"ren","what paper did you keep?").clue == "ren_sale","Ren can answer the follow-up")
	game.free()

func play(lang: String, ending: String) -> void:
	var s := Story.new_game(lang)
	check(s.scene == "home", "opening scene")
	check(not Story.travel(s,"yard"),"courtyard stays shut")
	check(not Story.act(s,"opening","Nice sleeve!").ok,"no writing action in comic")
	check(not Story.act(s,"lift").ok,"gate bypass blocked")
	check(not Story.grant(s,"ren_sale"),"evidence bypass blocked")
	step(s,"finish_prologue")
	check(s.scene == "locker" and Story.has(s,"prologue_done"),"comic leads to first outdoor objective")
	check(s.log.is_empty() and s.xp == 0 and s.opening == "","authored comic is not student writing")
	check(Story.can_enter(s,"kiosk") and not Story.can_enter(s,"yard"),"street opens before locker inspection")
	Story.travel(s,"kiosk")
	check(Story.fallback(s,"vesper","Who brought the jacket?").clue == "","scanner comes before eyewitness")
	Story.travel(s,"locker")
	step(s,"jacket")
	step(s,"pocket")
	step(s,"scan_again")
	check(Story.travel(s,"alley"),"walk alley")
	ask(s,"bo","did you see mio","")
	check(Story.travel(s,"kiosk"),"walk kiosk")
	var question := "Who brought it in?" if lang == "en" else "Hvem leverte jakka?"
	var answer: String = Story.fallback(s,"vesper",question).reply
	check(answer.contains("Thursday") or answer.contains("torsdag"),"Vesper explains the coat handover")
	check(answer.contains("Bo") and not answer.contains("Ren"),"Vesper knows the next witness but cannot identify the worker")
	ask(s,"vesper",question, "vesper_saw")
	ask(s,"vesper","you see him or just card?", "")
	step(s,"take_fork")
	var friendship: int = s.trust.iben
	step(s,"give_fork")
	check(s.trust.get("iben",0) == friendship+1 and not Story.act(s,"give_fork").ok, "gift can be given once")
	check(Story.travel(s,"alley"),"walk to Bo")
	ask(s,"bo","where he go" if lang == "en" else "hvor gikk han","bo_gate")
	check(Story.travel(s,"gate"),"walk gate")
	step(s,"route_map")
	check(not Story.act(s,"keypad","417").ok,"must compare both sources")
	step(s,"card_back")
	check(not Story.act(s,"keypad","147").ok,"wrong code keeps gate shut")
	check(not Story.has(s,"unlatched"),"wrong code keeps latch set")
	step(s,"keypad","417")
	step(s,"lift")
	check(s.scene == "yard" and Story.has(s,"gate_open"),"shutter opens onto courtyard")
	ask(s,"ren","you see mio?" if lang == "en" else "du så mio?", "ren_witness")
	ask(s,"ren","what proof" if lang == "en" else "hvilke bevis", "ren_sale")
	step(s,"statement")
	step(s,"final_report","I held the card myself. Ren was there with Mio.")
	step(s,"file_" + ending)
	check(s.ending == ending and s.scene == "ending","valid case filing")
	var fin := Story.scene_data(s)
	check(str(fin.body).contains("seat, Mio") or str(fin.body).contains("plass til deg, Mio"),"ending returns to the saved chair")
	check(Story.evidence(s).size() == 9,"all nine entries available")
	var kept := Story.replay(s,true)
	check(kept.scene == "home" and kept.flags.is_empty() and Story.evidence(kept).size() == 9,"replay preserves only knowledge")
	for e in Story.evidence(kept):
		check(e.archived, "carryover marked")
	check(Story.evidence(Story.replay(s,false)).is_empty(),"fresh replay clears knowledge")

func _initialize() -> void:
	var legacy := Story.new_game()
	legacy.opening = "I remember these stitches."
	legacy.scene = "kiosk"
	legacy.log.append({"text":legacy.opening,"kind":"writing"})
	legacy.notes = "My notebook"
	legacy.xp = 12
	legacy.flags.scanned = true
	var saved := legacy.duplicate(true)
	Story.migrate(legacy)
	Story.migrate(legacy)
	check(Story.has(legacy,"prologue_done"),"a progressed save resumes after the comic")
	legacy.flags.erase("prologue_done")
	check(legacy == saved,"migration preserves previous pupil data and progress")
	var start := Story.new_game()
	Story.migrate(start)
	check(start.scene == "home" and not Story.has(start,"prologue_done"),"an old unstarted save opens the comic")
	play("en","sealed")
	play("no","named")
	check_relationships("en")
	check_relationships("no")
	check_conversation("en")
	check_conversation("no")
	check_personal_topics("en")
	check_personal_topics("no")
	check_companion("en")
	check_companion("no")
	for failure in errors: printerr(failure)
	print("%d story errors" % errors.size())
	quit(1 if not errors.is_empty() else 0)
