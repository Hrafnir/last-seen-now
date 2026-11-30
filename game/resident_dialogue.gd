extends RefCounted

# The local game and the dialogue server read the same bilingual biographies.
const PATH := "res://resident_memories.json"
static var dossiers := {}
static var expressions := {}
const FOLLOW := ["tell me more","could you tell me more","can you tell me more","please tell me more","say more","what else","go on","continue","and then","why","really","more","fortell mer","kan du fortelle mer","fortell meg mer","si mer","hva mer","fortsett","og så","hvorfor","virkelig"]
const PAUSE := ["wait","wait a second","wait a minute","hold on","one second","one moment","let me finish","i wasn't finished","i was still talking","vent","vent litt","et øyeblikk","ett øyeblikk","la meg snakke ferdig","jeg var ikke ferdig"]
const INTRO := ["yourself","who are you","your story","what do you like","om deg selv","hvem er du","historien din","hva liker du"]
const PARTS := ["first","more","privateMemory"]

static func _load_dossiers() -> void:
	if not dossiers.is_empty(): return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is not Dictionary:
		push_error("Missing or invalid resident dialogue in " + PATH)
		return
	dossiers = data
	for id in dossiers:
		var topics: Array = [dossiers[id]] if id == "grief" else dossiers[id].topics
		for subject in topics:
			var pattern: String = subject.pattern
			if not expressions.has(pattern):
				expressions[pattern] = RegEx.create_from_string("(?i)" + pattern)

static func _topic_from_prompt(topics: Array, line: String) -> Dictionary:
	for topic in topics:
		if expressions[topic.pattern].search(line) != null: return topic
	for intro in INTRO:
		if (" " + line + " ").contains(" " + intro + " "): return topics[0]
	return {}

static func _already_said(spoken: String, alternatives: Dictionary) -> bool:
	return spoken.ends_with(alternatives.en) or spoken.ends_with(alternatives.no)

static func _previous_subject(topics: Array, turns: Array) -> Dictionary:
	if turns.is_empty(): return {}
	var last: String = turns.back().get("reply","")
	for topic in topics:
		for part in PARTS:
			if _already_said(last,topic[part]): return topic
	return {}

static func answer(state: Dictionary, actor: String, words: PackedStringArray, turns: Array, case_topic: String) -> Dictionary:
	_load_dossiers()
	if not dossiers.has(actor) or (actor == "ren" and not state.flags.get("gate_open",false)): return {}
	var normal := " ".join(words).replace("’","'")
	var bio: Dictionary = dossiers[actor]
	var language: String = state.lang
	if normal.trim_prefix("sorry ").trim_prefix("unnskyld ").trim_suffix(" please").trim_suffix(" takk") in PAUSE:
		return {"reply":bio.pause[language],"new_memory":false}
	var topics: Array = bio.topics
	if actor == "iben" and state.flags.get("ren_witness",false):
		topics = topics.duplicate()
		topics[2] = dossiers.grief
	var chosen := {}
	if normal in FOLLOW: chosen = _previous_subject(topics,turns)
	elif case_topic in ["","feelings","life","more"]:
		chosen = _topic_from_prompt(topics,normal)
	if chosen.is_empty(): return {}
	var trust := int(state.trust.get(actor,0))
	for part in PARTS:
		if part == "privateMemory" and trust < 3: break
		var line: Dictionary = chosen[part]
		var told := false
		for turn in turns:
			if _already_said(turn.get("reply",""),line):
				told = true
				break
		if not told: return {"reply":line[language],"new_memory":true}
	var done := "That’s as much as I want to say about that for now. Was there something else on your mind?" if language == "en" else "Det er det jeg har lyst til å si om det akkurat nå. Tenkte du på noe annet?"
	return {"reply":done,"new_memory":false}
