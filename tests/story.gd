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
	normal.log.clear()
	normal.trust.vesper = 3
	var memory := Story.fallback(normal,"vesper",personal)
	check(memory.reply.contains("bass") and not intro.reply.contains("bass"),"trusted witness shares personal history")

func check_companion(lang: String) -> void:
	var game := CompanionScene.new()
	game.state = Story.new_game(lang)
	game.active_actor = "iben"
	var line := "I don’t know what to say." if lang == "en" else "Jeg vet ikke hva jeg skal si."
	check(Story.companion_exchange(game.state,"iben",line).is_empty(),"kitchen cannot disclose Ren's statement")
	game.state.scene = "yard"
	game.state.flags.gate_open = true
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
	check(not Story.act(s,"opening","  ").ok,"empty opening blocked")
	check(not Story.act(s,"lift").ok,"gate bypass blocked")
	check(not Story.grant(s,"ren_sale"),"evidence bypass blocked")
	step(s,"opening","Nice stitches, Mio!")
	step(s,"jacket")
	step(s,"pocket")
	step(s,"scan_again")
	check(Story.travel(s,"alley"),"walk alley")
	ask(s,"bo","did you see mio","")
	check(Story.travel(s,"kiosk"),"walk kiosk")
	ask(s,"vesper","you see him or just card?" if lang == "en" else "se han selv el kort?", "vesper_saw")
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
	check(str(fin.body).contains("Nice stitches, Mio!"),"ending remembers player's words")
	check(Story.evidence(s).size() == 9,"all nine entries available")
	var kept := Story.replay(s,true)
	check(kept.scene == "home" and kept.flags.is_empty() and Story.evidence(kept).size() == 9,"replay preserves only knowledge")
	for e in Story.evidence(kept):
		check(e.archived, "carryover marked")
	check(Story.evidence(Story.replay(s,false)).is_empty(),"fresh replay clears knowledge")

func _initialize() -> void:
	play("en","sealed")
	play("no","named")
	check_relationships("en")
	check_relationships("no")
	check_companion("en")
	check_companion("no")
	for failure in errors: printerr(failure)
	print("%d story errors" % errors.size())
	quit(1 if not errors.is_empty() else 0)
