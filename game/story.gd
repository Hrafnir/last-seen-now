extends RefCounted

const ResidentDialogue := preload("res://resident_dialogue.gd")

const NAMES := {
	"home": ["The flat", "Leiligheten"], "street": ["The street", "Gata"], "locker": ["Lost property", "Hittegodset"],
	"kiosk": ["Vesper’s kiosk", "Vespers kiosk"], "alley": ["Bo’s alley", "Smauet til Bo"],
	"gate": ["Return gate", "Returporten"], "yard": ["Laundry yard", "Vaskerigården"],
	"ending": ["Back at the flat", "Hjemme igjen"], "mio": ["Mio", "Mio"],
	"iben": ["Iben", "Iben"], "vesper": ["Vesper", "Vesper"], "bo": ["Bo", "Bo"],
	"piff": ["Piff · P-4", "Piff · P-4"], "ren": ["Ren", "Ren"]
}

const PEOPLE := {
	"mio": ["Your flatmate. Repairs everything that will hold a stitch. Still owes Iben half a packet of noodles.", "En av dem du bor sammen med. Stopper alt det går an å stikke en nål i. Skylder fortsatt Iben en halv pakke nudler."],
	"iben": ["Your friend, 16. Lives in her patched raincoat. Draws little monsters with Mio. Tucks the last dry glove into your pocket.", "Vennen din, 16. Bor i den lappede regnjakka si. Tegner små monstre med Mio. Sniker den siste tørre votten ned i lomma di."],
	"vesper": ["Night clerk, 19. Black lipstick, chipped nails, two bad speakers under the till. Knows which kids need a hot meal slipped across the counter.", "Kioskansatt, 19. Svart leppestift, avskallet neglelakk og to sprengte høyttalere under kassa. Vet hvilke unger som trenger litt varm mat over disken."],
	"bo": ["Lives under the awning with a radio and a bike stand. In his old repair shop he kept a jar of loose change for kids with flat tyres.", "Bor under markisen med radio og sykkelstativ. I det gamle verkstedet hans sto et glass med småpenger til unger med flatt dekk."],
	"piff": ["Municipal unit P-4. Its screen labels any account activity “online”. Has a waterproof speaker and a very literal way of offering comfort.", "Kommunens patruljerobot P-4. På skjermen står det «på nett» ved all kontoaktivitet. Har vanntett høyttaler og et svært bokstavelig forhold til trøst."],
	"ren": ["A night apprentice at the laundry. Returns the things she finds in the carts. Has been waiting for someone to come for the yellow jacket.", "Nattlærling på vaskeriet. Leverer inn det hun finner i vognene. Har ventet på at noen skulle komme etter den gule jakka."]
}

# A booklet entry is unlocked by handling its source or hearing a specific witness.
const EVIDENCE := {
	"jacket": ["object", "Your yellow jacket", "Den gule jakka di", "On Tuesday you lent Mio your yellow jacket. On Friday you recognised its violet elbow patch in Vesper’s lost-property locker.", "Tirsdag lånte du Mio den gule jakka di. Fredag kjente du igjen den lilla albuelappen i hittegodsskapet ved kiosken."],
	"scanned": ["account", "Friday · Card scanned", "Fredag · Kort skannet", "You held Mio’s travel card to the reader yourself. His account appeared online. You never saw him there.", "Du holdt selv reisekortet til Mio mot leseren. Kontoen hans dukket opp som pålogget. Du så ham aldri der."],
	"vesper_saw": ["witness", "Tuesday · At the kiosk", "Tirsdag · Ved kiosken", "Vesper handed Mio a second fork and spoke to him face to face. She saw him walk over to Bo.", "Vesper ga Mio en ekstra gaffel og snakket med ham ansikt til ansikt. Hun så at han gikk bort til Bo."],
	"bo_gate": ["witness", "Tuesday · The return gate", "Tirsdag · Returporten", "Bo and Mio fixed a slipped bike chain together. Bo then saw Mio go through the laundry return gate.", "Bo og Mio fikk på plass et sykkelkjede sammen. Etterpå så Bo at Mio gikk inn gjennom returporten til vaskeriet."],
	"card_back": ["object", "Mio’s monster strip", "Monsterstripen til Mio", "The back of the travel card shows three drawings in order: a tooth, a moth, a fish. Iben remembers it as Mio’s gate-code reminder.", "På baksiden av kortet står tre tegninger i rekkefølge: ei tann, en møll, en fisk. Iben husker at Mio tegnet dem for å huske portkoden."],
	"route_map": ["object", "The old route map", "Det gamle rutekartet", "Iben found their drawings beside three stops. Stop 1: moth. Stop 4: tooth. Stop 7: fish.", "Iben fant tegningene deres ved tre stopp. Stopp 1: møll. Stopp 4: tann. Stopp 7: fisk."],
	"ren_witness": ["witness", "Tuesday · Ren’s testimony", "Tirsdag · Rens forklaring", "Ren knew Mio from crate deliveries. She spoke to him on Tuesday and saw him killed. On Thursday she took the borrowed jacket to the kiosk.", "Ren kjente Mio fra kasseleveringene. På tirsdag snakket hun med ham og så at han ble drept. Torsdag leverte hun lånejakka til kiosken."],
	"ren_sale": ["document", "Ren kept a receipt", "Ren tok vare på et oppgjør", "Ren kept the carbon copy which connects Mio’s death to a sale. Look at the paper together.", "Ren tok vare på gjennomslaget som knytter dødsfallet til et salg. Undersøk papiret sammen."],
	"statement": ["document", "The sale record", "Salgsoppgjøret", "A Tuesday settlement in Mio’s name records payment for parts of his body. Ren’s personal account and the paper can be filed together.", "Et oppgjør i Mios navn fra tirsdag viser betaling for deler av kroppen hans. Rens vitneforklaring og papiret kan leveres sammen."]
}

const NEED := {"vesper_saw": "scanned", "bo_gate": "vesper_saw", "ren_witness": "gate_open", "ren_sale": "ren_witness"}
const STREET := ["locker", "kiosk", "alley", "gate"]
const REN_TESTIMONY := ["“I knew Mio. He used to bring back empty crates. We spoke at this door on Tuesday. I was here when they killed him.” Ren looks down at your jacket. “I took it to the kiosk on Thursday. I wanted his friends to find it.”","«Jeg kjente Mio. Han pleide å komme med tomkassene. Vi snakket sammen ved denne døra på tirsdag. Jeg var her da de drepte ham.» Ren ser ned på jakka di. «Jeg leverte den til kiosken på torsdag. Jeg ville at vennene hans skulle finne den.»"]

static func new_game(lang: String = "en") -> Dictionary:
	return {"lang": "no" if lang == "no" else "en", "scene":"home", "flags":{}, "opening":"", "ending":"", "final_report":"", "notes":"", "log":[], "trust":{"iben":8,"mio":7}, "liking":{"iben":8,"mio":7}, "xp":0, "kept_evidence":{}}

static func migrate(s: Dictionary) -> void:
	if s.get("scene","home") != "home":
		s.flags.prologue_done = true

static func replay(s: Dictionary, keep: bool) -> Dictionary:
	var fresh := new_game(s.get("lang","en"))
	if keep:
		fresh.notes = s.get("notes","")
		fresh.kept_evidence = s.get("kept_evidence",{}).duplicate(true)
		for id in EVIDENCE:
			if has(s,id):
				fresh.kept_evidence[id] = true
	return fresh

static func _pick(pair: Array, lang: String) -> String:
	return pair[1] if lang == "no" else pair[0]

static func _t(s: Dictionary, en: String, no: String) -> String:
	return no if s.get("lang","en") == "no" else en

static func name_of(id: String, lang: String = "en") -> String:
	return _pick(NAMES.get(id,[id,id]),lang)

static func bio(id: String, lang: String = "en") -> String:
	return _pick(PEOPLE.get(id,["",""]),lang)

static func has(s: Dictionary, id: String) -> bool:
	return s.get("flags",{}).get(id,false) == true

static func grant(s: Dictionary, id: String) -> bool:
	if not NEED.has(id) or has(s,id) or not has(s,NEED[id]):
		return false
	s.flags[id] = true
	return true

static func evidence(s: Dictionary) -> Array:
	var result := []
	for id in EVIDENCE:
		var old: bool = s.get("kept_evidence",{}).get(id,false) and not has(s,id)
		if has(s,id) or old:
			var e: Array = EVIDENCE[id]
			result.append({"id":id, "kind":e[0], "title":_t(s,e[1],e[2]), "body":_t(s,e[3],e[4]), "archived":old})
	return result

static func objective(s: Dictionary) -> String:
	if s.scene == "ending":
		return _t(s,"Your report is filed. Your writing is in the notebook.","Rapporten er levert. Du finner det du skrev i notatboka.")
	if s.scene == "home":
		return _t(s,"Read how Mio went missing.","Les om kvelden da Mio forsvant.")
	if not has(s,"jacket"):
		return _t(s,"Find the lost-property locker beside Vesper’s kiosk. Look for the violet patch on your jacket.","Finn hittegodsskapet ved Vespers kiosk. Se etter den lilla lappen på jakka di.")
	if not has(s,"pocket"):
		return _t(s,"At the locker beside the kiosk, reach into the jacket. What made the reader beep?","Kjenn etter i jakka ved skapet utenfor kiosken. Hva fikk leseren til å pipe?")
	if not has(s,"scanned"):
		return _t(s,"At the lost-property locker, try Mio’s card on the reader yourself.","Prøv selv å holde Mios kort mot leseren på hittegodsskapet.")
	if not has(s,"vesper_saw"):
		return _t(s,"Ask Vesper at the kiosk who brought the jacket in, or when she last saw Mio.","Spør Vesper i kiosken hvem som leverte jakka, eller når hun sist så Mio.")
	if not has(s,"bo_gate"):
		return _t(s,"Find Bo in the alley. Where did Mio go after the kiosk?","Finn Bo i smuget. Hvor gikk Mio etter kiosken?")
	if not has(s,"gate_open"):
		if has(s,"unlatched"):
			return _t(s,"Lift the shutter with Iben.","Løft porten sammen med Iben.")
		if has(s,"card_back") and has(s,"route_map"):
			return _t(s,"Read the three stop numbers in the order on Mio’s card.","Les de tre stoppnumrene i den rekkefølgen de står på kortet.")
		return _t(s,"At the return gate, compare Mio’s card with the old route map.","Sammenlign Mios kort med det gamle rutekartet ved returporten.")
	if not has(s,"ren_witness"):
		return _t(s,"Ask Ren in the laundry yard what she saw.","Spør Ren i vaskerigården hva hun så.")
	if not has(s,"ren_sale"):
		return _t(s,"Ask Ren if she kept anything from that night.","Spør Ren om hun tok vare på noe fra den kvelden.")
	if not has(s,"statement"):
		return _t(s,"Inspect the paper Ren kept.","Undersøk papiret som Ren tok vare på.")
	if not has(s,"report"):
		return _t(s,"Use the intercom in the yard. Tell Piff what happened in your own words.","Bruk høyttaleren i vaskerigården. Fortell Piff hva som skjedde, med dine egne ord.")
	return _t(s,"Agree with Ren on how to file the report.","Bestem sammen med Ren hvordan dere vil levere rapporten.")

static func _action(s: Dictionary,id: String,kind: String,x: float,y: float,en: String,no: String) -> Dictionary:
	var hint := objective(s)
	if id == "keypad":
		hint = _t(s,"CARD   Tooth → Moth → Fish\nMAP   1 Moth    4 Tooth    7 Fish","KORT   Tann → Møll → Fisk\nKART   1 Møll    4 Tann    7 Fisk")
	if id == "final_report":
		hint = _t(s,"What did Ren see? What does the receipt show? What did the reader detect on Friday? Start with any one of these.","Hva så Ren? Hva viser kvitteringen? Hva registrerte leseren på fredag? Begynn med det du vil.")
	return {"id":id,"kind":kind,"x":x,"y":y,"label":_t(s,en,no),"detail":hint}

static func _actions(s: Dictionary) -> Array:
	var out := []
	match s.scene:
		"home":
			out.append(_action(s,"finish_prologue","choice",0.59,0.50,"Step outside with Iben","Gå ut med Iben"))
		"locker":
			if not has(s,"jacket"):
				out.append(_action(s,"jacket","pin",0.83,0.71,"Pin the violet patch","Fest den lilla lappen som spor"))
			elif not has(s,"pocket"):
				out.append(_action(s,"pocket","pin",0.85,0.55,"Check the jacket pocket","Kjenn i jakkelomma"))
			elif not has(s,"scanned"):
				out.append(_action(s,"scan_again","use",0.76,0.16,"Tap Mio’s card again","Skann kortet til Mio igjen"))
		"kiosk":
			if has(s,"vesper_saw") and not has(s,"fork"):
				out.append(_action(s,"take_fork","use",0.72,0.68,"Take Vesper’s spare fork","Ta imot den ekstra gaffelen"))
		"gate":
			if has(s,"bo_gate") and not has(s,"gate_open"):
				if not has(s,"card_back"):
					out.append(_action(s,"card_back","pin",0.28,0.67,"Turn over Mio’s card","Snu kortet til Mio"))
				if not has(s,"route_map"):
					out.append(_action(s,"route_map","use",0.15,0.52,"Lift the poster with Iben","Løft plakaten med Iben"))
				if has(s,"card_back") and has(s,"route_map") and not has(s,"unlatched"):
					out.append(_action(s,"keypad","code",0.90,0.48,"Enter the gate code","Tast portkoden"))
				if has(s,"unlatched"):
					out.append(_action(s,"lift","use",0.53,0.79,"Lift together","Løft sammen"))
		"yard":
			if has(s,"ren_sale") and not has(s,"statement"):
				out.append(_action(s,"statement","pin",0.86,0.66,"Read the sale record","Les salgsoppgjøret"))
			if has(s,"statement") and not has(s,"report"):
				out.append(_action(s,"final_report","write",0.34,0.64,"Give your report","Gi din forklaring"))
			if has(s,"report"):
				out.append(_action(s,"file_sealed","choice",0.39,0.68,"Seal Ren’s name","Skjerm Rens navn"))
				out.append(_action(s,"file_named","choice",0.72,0.58,"File by name with Ren","Lever med Rens navn"))
	if has(s,"fork") and not has(s,"fork_given") and s.scene in ["kiosk","alley","gate","yard"]:
		out.append(_action(s,"give_fork","use",0.21,0.42,"Give Iben the spare fork","Gi Iben den ekstra gaffelen"))
	return out

static func can_enter(s: Dictionary,dest: String) -> bool:
	return s.scene != "home" and s.scene != "ending" and (dest in STREET or (dest == "yard" and has(s,"gate_open")))

static func _exits(s: Dictionary) -> Array:
	if s.scene == "home" or s.scene == "ending":
		return []
	var result := STREET.duplicate()
	if has(s,"gate_open"):
		result.append("yard")
	result.erase(s.scene)
	return result

static func travel(s: Dictionary,dest: String) -> bool:
	if s.scene == dest or not can_enter(s,dest):
		return false
	s.scene = dest
	return true

static func scene_data(s: Dictionary) -> Dictionary:
	var body := ""
	var actors := []
	var kicker := _t(s,"Friday · Dawn","Fredag · Daggry")
	match s.scene:
		"home":
			kicker = _t(s,"Tuesday · Three nights ago","Tirsdag · Tre netter tidligere")
			body = _t(s,"Tuesday evening. You’re home with Mio and Iben, deciding what to have for dinner.","Tirsdag kveld. Du er hjemme med Mio og Iben. Hva skal dere ha til middag?")
		"locker":
			kicker = _t(s,"Friday · Dawn","Fredag · Daggry")
			body = _t(s,"This is the lost-property locker in Vesper’s message. The reader beside the door is dark. Iben wipes rain off the glass. “There. Bend down a bit. Can you see the elbow?”","Dette er hittegodsskapet Vesper skrev om. Kortleseren ved døra er mørk. Iben tørker regn av glasset. «Der. Bøy deg litt. Ser du albuen?»")
			if has(s,"jacket"):
				body = _t(s,"Vesper opens the locker. The sleeve brushes the reader. It beeps. MIO · ONLINE. Iben looks up the empty street. “Mio?”","Vesper åpner skapet. Ermet stryker forbi kortleseren. Det piper. MIO · PÅ NETT. Iben ser oppover den tomme gata. «Mio?»")
			if has(s,"pocket"):
				body = _t(s,"The screen lit up when the jacket passed the reader. Iben looked over her shoulder for Mio. His travel card was in the pocket. You’re both still standing here with it.","Skjermen lyste opp da jakka passerte leseren. Iben så seg over skulderen etter Mio. Reisekortet hans lå i lomma. Dere står her fremdeles med kortet i hånda.")
			if has(s,"scanned"):
				body = _t(s,"CARD SCANNED · FRIDAY. You lit up Mio’s account with your own hand. Piff calls that a sign of life. “If I put your badge in a washing machine,” Iben asks it, “are you doing laundry?” Then, quieter: “Let’s find someone who saw him.”","KORT SKANNET · FREDAG. Du fikk Mios konto til å lyse med din egen hånd. Piff kaller det et livstegn. «Hvis jeg legger skiltet ditt i vaskemaskinen,» spør Iben, «er det da du som tar klesvasken?» Så senker hun stemmen. «Vi finner noen som så ham.»")
			actors = ["iben","piff"] if has(s,"scanned") else ["iben"]
		"kiosk":
			body = _t(s,"Vesper lifts the hatch and turns the radio down. Your missing poster hangs beside the noodle prices. “I’m the one who texted Iben,” she says.","Vesper løfter salgsluka og skrur ned radioen. Savnetplakaten deres henger ved siden av nudelprisene. «Det var jeg som sendte melding til Iben», sier hun.")
			actors = ["vesper","iben"]
		"alley":
			body = _t(s,"A wheel spins upside down on Bo’s bike stand. This strip of dry concrete is his bedroom and his workshop. He folds his blanket away to give you somewhere to sit.","Et hjul snurrer rundt på sykkelstativet til Bo. Denne tørre betongstripa er både soverommet og verkstedet hans. Han bretter vekk teppet så du kan sitte.")
			actors = ["bo","iben"]
		"gate":
			body = _t(s,"A steel shutter shuts off the laundry yard. Under a loose poster is an old bus map. “Mio and I used to bring the empties back here,” Iben says. “He drew me a reminder. I always got the numbers backwards.”","En ståldør sperrer av vaskerigården. Under en løs plakat ser du et gammelt busskart. «Mio og jeg pleide å levere tomkasser her», sier Iben. «Han tegnet en huskelapp til meg. Jeg tok alltid tallene baklengs.»")
			if not has(s,"bo_gate"):
				body = _t(s,"Rattle of crates, morning wash behind steel. Iben knows this gate from her old delivery rounds. You still need someone who can tell you which way Mio actually went.","Kasser skramler bak stålet. Morgenvasken er i gang. Iben kjenner porten fra gamle leveringsrunder. Dere trenger fortsatt noen som så hvilken vei Mio gikk.")
			if has(s,"card_back") or has(s,"route_map"):
				var signs := []
				if has(s,"card_back"):
					signs.append(_t(s,"The card gives the order: Tooth → Moth → Fish","Kortet viser rekkefølgen: Tann → Møll → Fisk"))
				if has(s,"route_map"):
					signs.append(_t(s,"The map gives the numbers: 1 Moth, 4 Tooth, 7 Fish","Kartet gir tallene: 1 Møll, 4 Tann, 7 Fisk"))
				body = "\n".join(signs)
			if has(s,"unlatched"):
				body = _t(s,"The pad changes from red to amber. A spring clicks. Iben tucks her shoulder under the shutter. “Ready when you are.”","Låsen skifter fra rødt til ravgult. En fjær klikker. Iben presser skulderen under porten. «Si fra når du er klar.»")
			if has(s,"gate_open"):
				body = _t(s,"The shutter stands open. The lavender stripe leads into the laundry yard.","Porten står åpen. Den lilla stripa leder inn i vaskerigården.")
			actors = ["iben"]
		"yard":
			kicker = _t(s,"Friday · First light","Fredag · Første dagslys")
			body = _t(s,"A worker sets down her thermos. Her name tag says REN. “That jacket. I took it to Vesper last night. Are you the ones who put up the poster?” Iben takes your hand.","En arbeider setter fra seg termosen. På navneskiltet står det REN. «Den jakka. Jeg ga den til Vesper i går kveld. Var det dere som hengte opp plakaten?» Iben tar hånda di.")
			if has(s,"ren_witness"):
				body = _t(s,"Ren has told you she saw Mio killed. Iben sits down beside you. On the crate, Ren unfolds a sheet of carbon paper she saved from that night.","Ren har fortalt at hun så Mio bli drept. Iben setter seg ved siden av deg. På kassa bretter Ren ut et gjennomslag hun tok vare på den natta.")
			if has(s,"statement"):
				body = _t(s,"Piff’s speaker crackles on the gate intercom. Ren will give a statement if you stand with her. Iben squeezes your hand. “Tell it how you’d tell me.”","Piff skurrer i høyttaleren ved porten. Ren vil forklare seg hvis dere står sammen med henne. Iben klemmer hånda di. «Si det som du ville sagt det til meg.»")
			if has(s,"report"):
				body = _t(s,"“I’ll sign either way,” Ren says. “Keep my name between us and the investigator, or say it aloud. If we do that, I want to say it myself.”","«Jeg skriver under uansett», sier Ren. «La etterforskeren få navnet mitt i fortrolighet, eller si det høyt. I så fall vil jeg si det selv.»")
			actors = ["ren","iben","piff"]
		"ending":
			kicker = _t(s,"Friday · Morning","Fredag · Morgen")
			if s.ending == "named":
				body = _t(s,"Ren says her name into Piff’s microphone. It opens an investigation and reads her statement back. This time, someone listens to every word.","Ren sier navnet sitt inn i mikrofonen til Piff. Roboten åpner en etterforskning og leser forklaringen tilbake. Denne gangen er det noen som lytter til hvert ord.")
			else:
				body = _t(s,"Piff seals Ren’s name in the witness file. Her statement and the receipt go to the investigator together. Ren folds the filing number into her sleeve.","Piff skjermer navnet til Ren i vitnemappen. Forklaringen og oppgjøret går samlet til etterforskeren. Ren bretter saksnummeret inn i ermet.")
			body += _t(s,"\n\nBack home, Iben hangs your yellow jacket over the empty chair. She pulls her chair closer to yours. “We saved you a seat, Mio.”","\n\nHjemme henger Iben den gule jakka di over den tomme stolen. Hun trekker stolen sin nærmere din. «Vi holdt av en plass til deg, Mio.»")
	return {"title":name_of(s.scene,s.lang),"kicker":kicker,"body":body,"objective":objective(s),"actions":_actions(s),"actors":actors,"exits":_exits(s)}

static func _result(ok: bool, message: String) -> Dictionary:
	return {"ok":ok,"message":message}

static func act(s: Dictionary,id: String,value: String = "") -> Dictionary:
	var available := false
	for a in _actions(s):
		if a.id == id:
			available = true
			break
	if not available:
		return _result(false,objective(s))
	var typed := value.strip_edges()
	match id:
		"finish_prologue":
			s.flags.prologue_done = true
			s.scene = "locker"
			return _result(true,_t(s,"Iben is on the steps with you. Walk together to the locker beside Vesper’s kiosk.","Iben står sammen med deg på trappa. Gå sammen til skapet ved Vespers kiosk."))
		"jacket":
			s.flags.jacket = true
			return _result(true,_t(s,"One long stitch, two short. It’s yours. Vesper pops the locker open. The reader beeps as the sleeve passes it. MIO · ONLINE.","Ett langt sting, to korte. Den er din. Vesper åpner skapet. Leseren piper idet ermet svinger forbi. MIO · PÅ NETT."))
		"pocket":
			s.flags.pocket = true
			return _result(true,_t(s,"A hard edge catches on the lining: MIO’S TRAVEL CARD. Iben turns around. The pavement behind you is empty.","En hard kant hekter i fôret: REISEKORTET TIL MIO. Iben snur seg rundt. Fortauet bak dere er tomt."))
		"scan_again":
			s.flags.scanned = true
			return _result(true,_t(s,"Beep. MIO · ONLINE. Iben touches your wrist. “You’re holding his card. You made that light come on.” The machine can tell a card was here. A person who saw Mio can tell you where he was.","Pip. MIO · PÅ NETT. Iben tar deg på håndleddet. «Det er du som holder kortet. Det var du som tente det lyset.» Maskinen vet at kortet var her. En som så Mio, kan fortelle hvor han var."))
		"take_fork":
			s.flags.fork = true
			return _result(true,_t(s,"Vesper slips you a wrapped fork. “For the next time hers breaks.” You can give it to Iben whenever you like.","Vesper gir deg en innpakket gaffel. «Til neste gang hennes knekker.» Du kan gi den til Iben når du vil."))
		"give_fork":
			s.flags.fork_given = true
			var bond_before := int(s.trust.get("iben",0))
			var likes_before := int(s.liking.get("iben",0))
			s.trust.iben = mini(30,bond_before + 1)
			s.liking.iben = mini(30,likes_before + 2)
			var delta := [int(s.trust.iben)-bond_before,int(s.liking.iben)-likes_before]
			return _result(true,_t(s,"Iben tucks the fork behind her ear. “Look. Emergency cutlery.” She squeezes your hand. Trust +%d  ·  Liking +%d","Iben setter gaffelen bak øret. «Se. Nødbestikk.» Hun klemmer hånda di. Tillit +%d  ·  Sympati +%d") % delta)
		"card_back":
			s.flags.card_back = true
			return _result(true,_t(s,"You turn the travel card over. Three little monsters march across it. TOOTH → MOTH → FISH. Iben recognises Mio’s way of remembering the code.","Du snur reisekortet. Tre små monstre marsjerer på rekke. TANN → MØLL → FISK. Iben kjenner igjen Mios måte å huske koden på."))
		"route_map":
			s.flags.route_map = true
			return _result(true,_t(s,"Iben holds up the peeling poster; you smooth the map underneath it. Stop 1 has a moth, stop 4 a tooth, stop 7 a fish.","Iben løfter den løse plakaten. Du glatter ut kartet under. Stopp 1 har en møll, stopp 4 ei tann, stopp 7 en fisk."))
		"keypad":
			if typed != "417":
				return _result(false,_t(s,"The latch stays shut. Start with the tooth on Mio’s card. Which number is beside the tooth on the map? Now find the moth, then the fish.","Låsen holder igjen. Begynn med tanna på kortet. Hvilket tall står ved tanna på kartet? Finn møllen etterpå, så fisken."))
			s.flags.unlatched = true
			return _result(true,_t(s,"Three amber lights. Something clicks inside the shutter.","Tre ravgule lys. Det klikker inne i porten."))
		"lift":
			s.flags.gate_open = true
			s.scene = "yard"
			return _result(true,_t(s,"Iben takes one side and you take the other. You raise the shutter into the first light. A worker on a crate sets down her thermos.","Iben tar den ene siden, du den andre. Dere løfter porten mot det første dagslyset. En arbeider på ei kasse setter fra seg termosen."))
		"statement":
			s.flags.statement = true
			return _result(true,_t(s,"SETTLEMENT · TUESDAY. The record names Mio and lists a payment for parts of his body. Ren saw him killed. Now there’s independent evidence of the sale.","OPPGJØR · TIRSDAG. Oppgjøret navngir Mio og viser betaling for deler av kroppen hans. Ren så at han ble drept. Nå har dere et eget spor som bekrefter salget."))
		"final_report":
			if typed.is_empty():
				return _result(false,_t(s,"Piff is listening. Say one thing you know happened to Mio.","Piff lytter. Fortell én ting du vet skjedde med Mio."))
			s.final_report = value
			s.flags.report = true
			return _result(true,_t(s,"Piff saves your exact words with Ren’s testimony and the sale record. Ren has the last say about her name.","Piff lagrer ordene dine sammen med vitneforklaringen og oppgjøret. Ren får siste ord om navnet sitt."))
		"file_named","file_sealed":
			s.ending = "named" if id == "file_named" else "sealed"
			s.scene = "ending"
			return _result(true,_t(s,"Case accepted. A human investigator will hear Ren.","Saken er registrert. En etterforsker skal snakke med Ren."))
	return _result(false,objective(s))

static func prompt_for(actor: String,s: Dictionary) -> String:
	match actor:
		"mio":
			return _t(s,"Ask him where he learned to sew, or tell him what the patch reminds you of.","Spør hvor han lærte å sy, eller hva lappen minner ham om.")
		"iben":
			if s.scene == "home":
				return _t(s,"Ask Iben about the monster on her sleeve.","Spør Iben om monsteret på ermet.")
			if s.scene == "yard" and s.get("view","inspect") == "inspect":
				return _t(s,"You can tell her if you don’t know what to say.","Du kan si fra hvis du ikke vet hva du skal si.")
			return _t(s,"Ask how she’s holding up or what she thinks you could try.","Spør hvordan hun har det, eller hva hun tror dere kan prøve.")
		"vesper":
			if has(s,"vesper_saw"):
				return _t(s,"You can ask about the jacket or the forks, or go and find Bo.","Du kan spørre om jakka eller gaflene, eller gå og finne Bo.")
			if not has(s,"scanned"):
				return _t(s,"Vesper left the jacket in the locker right by her kiosk. Check the violet patch first.","Vesper la jakka i skapet like ved kiosken. Sjekk den lilla lappen først.")
			return _t(s,"Who brought the jacket in? When did Vesper last see Mio in person?","Hvem leverte jakka? Når så Vesper sist Mio med egne øyne?")
		"bo":
			if not has(s,"vesper_saw"):
				return _t(s,"He fixes bicycles. Ask about his wheel or see Vesper first.","Han fikser sykler. Spør om hjulet hans eller besøk Vesper først.")
			return _t(s,"What was he doing with Mio? Which way did Mio go?","Hva gjorde han sammen med Mio? Hvilken vei gikk Mio?")
		"piff":
			return _t(s,"What can its card reader actually verify?","Hva kan kortleseren egentlig bekrefte?")
		"ren":
			if has(s,"ren_sale"):
				return _t(s,"Ask what she wants to happen with her name.","Spør hva hun ønsker at dere gjør med navnet hennes.")
			if has(s,"ren_witness"):
				return _t(s,"What paper did she keep from that night?","Hva slags papir tok hun vare på den natta?")
			return _t(s,"Ask what she saw that night. You can take your time.","Spør hva hun så den natta. Dere har god tid.")
	return ""

static func greeting(actor: String,s: Dictionary) -> String:
	match actor:
		"mio":
			return _t(s,"“Be honest. If you say it’s pretty, I’ll know you’re lying.”","«Vær ærlig. Sier du at den er pen, vet jeg at du lyver.»")
		"iben":
			if s.scene == "yard" and s.get("view","inspect") == "inspect":
				return _t(s,"“Will you sit here with me a minute?”","«Kan du sitte her litt sammen med meg?»")
			if s.scene == "home":
				return _t(s,"“We’re calling that colour heroic purple. It needed a good name.”","«Vi kaller fargen heltlilla. Den trengte et bra navn.»")
			return _t(s,"“Come here. Your sleeve’s dripping into your shoe.” She makes room under the awning.","«Kom hit. Det drypper fra ermet og rett oppi skoen din.» Hun gir deg plass under taket.")
		"vesper":
			return _t(s,"“You two look wrung out. I can put the kettle back on.”","«Dere ser helt ferdige ut. Jeg kan sette over vannkokeren igjen.»")
		"bo":
			return _t(s,"“Grab that rag? Thanks. You’ve got the look of someone with a question.”","«Rekk meg den filla? Takk. Du ser ut som du går og bærer på et spørsmål.»")
		"piff":
			return _t(s,"“You reported Mio missing yesterday. My screen now says ONLINE. Can you tell me who held his card?”","«Dere meldte Mio savnet i går. Nå står det PÅ NETT på skjermen min. Kan dere si hvem som holdt kortet hans?»")
		"ren":
			if has(s,"ren_witness"):
				return _t(s,"“I’m still here. What else do you need from me?”","«Jeg er her fremdeles. Hva mer trenger dere fra meg?»")
			return _t(s,"“I gave that jacket to Vesper on Thursday. I hoped one of Mio’s friends would find it. You can sit here with me.”","«Jeg ga den jakka til Vesper på torsdag. Jeg håpet en av vennene til Mio ville finne den. Dere kan sitte her med meg.»")
	return ""

static func _words(value: String) -> PackedStringArray:
	var re := RegEx.new()
	re.compile("[\\p{L}\\p{N}]+(?:['’][\\p{L}]+)*")
	var result := PackedStringArray()
	for hit in re.search_all(value):
		result.append(hit.get_string().to_lower())
	return result

static func _mentions(words: PackedStringArray, candidates: String) -> bool:
	for key in candidates.split(" ",false):
		if words.has(key):
			return true
	return false

static func _contains_phrase(line: String, phrases: Array) -> bool:
	for phrase in phrases:
		if line.contains(" " + str(phrase) + " "): return true
	return false

# Classify the question, not the name of the missing person. Both "Where is Mio?"
# and "Where did Mio go?" name him, but only the second asks for a witnessed route.
static func _question_topic(words: PackedStringArray, previous: String) -> String:
	var q := " " + " ".join(words).replace("’","'") + " "
	var gate := _mentions(words,"gate gates shutter port porten returporten grinda bommen")
	var someone := _mentions(words,"mio miø him he hans ham han")
	var where := _mentions(words,"where whereabouts hvor kor") or _contains_phrase(q,["where's","wheres"])
	var when := _mentions(words,"when time clock når tidspunkt klokkeslett") or _contains_phrase(q,["what day","which day","hvilken dag","hva var klokka","what night"])
	var route := _mentions(words,"go went going goes headed head walk walked leave left direction vei veien retning gikk dro gå dit forsvant")
	if _mentions(words,"killer perpetrator murderer gjerningsperson gjerningsmannen drapsmann drapsmannen morderen") or _contains_phrase(q,["who killed","who murdered","hvem drepte","who are they","hvem er de"]): return "culprit"
	if _mentions(words,"records proof paper receipt payment settlement evidence papers receipts carbon sale sold kvittering kvitteringen dokument oppgjør oppgjøret bevis papir papiret solgt salget beholdt") or _contains_phrase(q,["what did you keep","did you keep","what happened to his body","tok du vare på"]): return "paper"
	if _mentions(words,"name named anonymous identify navn navnet anonym") and _mentions(words,"file filing report public publish reveal reporten rapport velge offentlig skjerme"): return "filing"
	if someone and _mentions(words,"dead died killed murdered død døde drept dreptes") and not when: return "fate"
	if _mentions(words,"code combination keypad kode koden kodelås kombinasjon") or (gate and _mentions(words,"open unlock åpne åpner låse åpnes")): return "gate_access"
	if _mentions(words,"beyond behind inside past bak innenfor bakenfor forbi") or _contains_phrase(q,["other side","on the far side","andre siden","den andre sida","i gården","there exactly","in there","what's there","what is there","der inne","hva er der"]):
		if gate or previous in ["gate_inside","gate_location","route","sighting","when","now"] or _mentions(words,"yard laundry vaskeriet gården"): return "gate_inside"
	if gate and where and not someone: return "gate_location"
	if _mentions(words,"jacket coat sleeve patch locker jakke jakka jakken erme ermet albuelapp lapp lappen skapet leverte brought ytterjakka") or _contains_phrase(q,["who returned it","who dropped it","who handed it","hvem kom med den","the worker","den ansatte","hun fra vaskeriet"]): return "jacket"
	if previous == "jacket" and _contains_phrase(q,["who was she","her name","hva het hun","navnet hennes","hvem var hun"]): return "jacket"
	if when and previous == "jacket" and not someone: return "jacket"
	if _mentions(words,"bike wheel bicycle chain sykkel sykkelen sykkelkjedet kjede kjedet hjulet") or _contains_phrase(q,["what were you doing","hva gjorde dere"]): return "bike"
	if _mentions(words,"fork forks gaffel gaffelen gaflene gafler cutlery"): return "fork"
	if _mentions(words,"whereabouts") or (where and someone and not route and not _mentions(words,"saw see seen last så sett sist se")) or _contains_phrase(q,["is he still there","is he there now","er han fortsatt der","er han der nå","is he alive","lever han","is mio alive","lever mio"]): return "now"
	if _mentions(words,"scan scanned scans reader screen online register system status card kortleser kortleseren skannet skanna nett pålogget skjerm skjermen kortet reisekort"): return "reader"
	if when and someone: return "when"
	if _mentions(words,"live grew family workshop rent sleep addiction radio childhood home mum mother parent job music favourite favorite memories bass band hobby verksted hyre jobb arbeid familie søvn sover bor husleia musikk oppvekst mamma favoritt"): return "life"
	if _mentions(words,"scared worried afraid lonely feeling redd bekymret alene føler") or _contains_phrase(q,["how are you","are you okay","are you alright","hvordan går det","går det bra","hvordan har du det"]): return "feelings"
	if when and (_mentions(words,"see saw seen last sist så sett") or q.strip_edges() in ["when","when exactly","what time","and when","when was that","when was it","what day","which day","når","når da","når var det","hvilken dag","hva var klokka"]): return "when"
	if route and (someone or gate or where or _mentions(words,"way direction hvilken retning")): return "route"
	if _contains_phrase(q,["what happened next","what then","then what","and then","after that","what about after","og så","hva så","og etterpå","deretter","hva hendte etterpå"]): return "route"
	if _mentions(words,"saw see seen spotted witness happened happen last sighting witnessd whitnes murdered killed så sett skjedde sist drept"):
		if someone or _mentions(words,"happened happen skjedde night natta her here there") or q.strip_edges() in ["did you see","what did you see","hva så du","var du vitne"]: return "sighting"
	if _contains_phrase(q,["how do you know","how can you tell","are you sure","how sure","how could you tell","hvordan vet du","er du sikker","hvordan kan du vite"]): return "certainty"
	if _contains_phrase(q,["what else","anything else","tell me more","go on","explain that","what do you mean","tell me about it","say more","fortell mer","hva mer","noe mer","fortsett","si mer","hva mener du","hvordan da"]) or (words.size() <= 3 and _mentions(words,"why hvorfor")):
		return previous if previous != "" else "more"
	return ""

static func _correcting(words: PackedStringArray) -> bool:
	var line := " " + " ".join(words).replace("’","'") + " "
	return _contains_phrase(line,["not what i asked","not what i meant","that's not my question","you said that","already said","answer my question","not listening","you keep repeating","ikke det jeg spurte om","ikke det jeg mente","det har du sagt","du gjentar deg","svar på spørsmålet","hører du etter"])

# The witness speaks for herself when the player asks Iben to start.
static func companion_exchange(s: Dictionary,actor: String,text: String) -> Dictionary:
	if actor != "iben" or s.scene != "yard" or s.get("view","inspect") != "inspect" or not has(s,"gate_open") or has(s,"ren_witness"):
		return {}
	var q := " ".join(_words(text)).replace("’","").replace("'","")
	if q.contains("dont ask") or q.contains("ikke spør") or q.contains("do not ask"):
		return {}
	for phrase in ["dont know what to say","do not know what to say","dont know what to ask","dont know how to ask","idk what to say","idk what to ask","you ask first","you ask her","ask her for me","can you ask","could you ask","cant ask","cannot ask","vet ikke hva jeg skal si","vet ikke hva jeg skal spørre","veit ikke hva jeg skal si","kan du spørre","kan du ta det første","kan du ta første","vil du spørre","spør for meg","tør ikke spørre","klarer ikke å spørre"]:
		if q.contains(phrase):
			return {"asker":"iben","question":_t(s,"“I’ve got you.” Iben pulls a crate close. “Ren, what happened to Mio when he came through that door?”","«Jeg er her.» Iben trekker ei kasse inntil. «Ren, hva skjedde med Mio da han kom inn den døra?»"),"witness":"ren","answer":_pick(REN_TESTIMONY,s.lang),"clue":"ren_witness"}
	return {}

static func _recent(s: Dictionary, actor: String, text: String) -> Dictionary:
	var past := {"repeat":false,"paused":false,"topic":"","counts":{},"reply":""}
	var current := " ".join(_words(text))
	var log_items: Array = s.get("log",[])
	var turns := []
	for i in range(log_items.size()-1,-1,-1):
		var turn: Dictionary = log_items[i]
		if turn.get("actor","") != actor or turn.get("kind","") != "dialogue" or turn.get("pending",false):
			continue
		turns.push_front(turn)
		if turns.size() == 12: break
	for turn in turns:
		var earlier := _words(str(turn.get("text","")))
		if current == " ".join(earlier):
			past["repeat"] = true
		var topic := _question_topic(earlier,past.topic)
		if topic.is_empty() and _correcting(earlier): topic = past.topic
		if not topic.is_empty():
			past.topic = topic
			past.counts[topic] = int(past.counts.get(topic,0)) + 1
		past.reply = str(turn.get("reply",""))
	past.paused = str(past.reply).begins_with("“Give me a moment.") or str(past.reply).begins_with("«Gi meg et øyeblikk.")
	past.turns = turns
	return past

static func _turn(s: Dictionary,reply: String,clue: String,delta: int,likes: int,words: PackedStringArray,original: String) -> Dictionary:
	var count := words.size()
	var unique := {}
	for w in words:
		unique[w] = true
	var sentence := original.strip_edges()
	var usual_case := not sentence.is_empty() and sentence.substr(0,1) != sentence.substr(0,1).to_lower()
	var punctuation := sentence.ends_with("?") or sentence.ends_with(".") or sentence.ends_with("!")
	var quality := 1
	var substantial := count >= 4 and unique.size() >= 3
	if substantial and usual_case and punctuation:
		quality = 2
	var effect := 2 if not clue.is_empty() else 1
	var explain := _t(s,"The local check counts your words. An initial capital and end punctuation earn the writing bonus.","Lokalsjekken teller ordene dine. Stor forbokstav og tegn ved slutten gir skrivebonus.")
	if substantial and quality == 2:
		explain = _t(s,"A clear sentence shape: initial capital and end punctuation.","Tydelig setningsform med stor forbokstav og slutt-tegn.")
	elif substantial:
		explain = _t(s,"One small edit to try: start with a capital and finish with a full stop or question mark.","Prøv en liten endring: Begynn med stor bokstav og avslutt med punktum eller spørsmålstegn.")
	if not clue.is_empty():
		explain += _t(s," Your question uncovered new evidence."," Spørsmålet ditt avdekket et nytt spor.")
	return {"reply":reply,"clue":clue,"delta":delta,"liking":likes,"words":count,"quality":quality,"effect":effect,"points":count*quality*effect,"feedback":explain,"mode":"local"}

static func _unknown(s: Dictionary, actor: String, last_reply: String) -> String:
	var line := ""
	var second := ""
	match actor:
		"bo":
			line = _t(s,"“Couldn’t tell you that one. I work out here. Was it something by my bike you wanted to ask about, or the yard through that gate?”","«Det kan jeg ikke svare på. Jeg jobber her ute. Tenkte du på noe ved sykkelen min, eller gården bak den porten?»")
			second = _t(s,"“Which bit matters to you? I can describe the entrance, the bike or the time I was here.”","«Hvilken del lurer du på? Jeg kan beskrive inngangen, sykkelen eller når jeg var her.»")
		"vesper":
			line = _t(s,"“I don’t know about that. Most of what I see is from this counter. Are you asking about my customers or something someone handed in?”","«Det vet jeg ikke. Det meste ser jeg her fra disken. Tenker du på en kunde eller noe noen leverte inn?»")
			second = _t(s,"“You lost me there. Start with the thing you’re wondering about. Mio? The jacket? My shift?”","«Nå mistet du meg litt. Begynn med det du lurer på. Mio? Jakka? Skiftet mitt?»")
		"piff":
			line = _t(s,"“No matching entry. Would you like me to explain a card scan or how I take a witness statement?”","«Ingen tilsvarende oppføring. Skal jeg forklare hvordan jeg leser et kort eller registrerer et vitne?»")
			second = _t(s,"“That detail is unknown to this unit. Which entry shall we look at together?”","«Den opplysningen har jeg ikke. Hvilken registrering skal vi se på sammen?»")
		"ren":
			line = _t(s,"“I don’t know the answer to that. If it helps, I can talk about my own shift or the things I took home after it.”","«Det vet jeg ikke. Hvis det hjelper, kan jeg fortelle om mitt eget skift eller det jeg tok med da jeg gikk hjem.»")
			second = _t(s,"“Can we take it one piece at a time? Tell me which part you need me to explain.”","«Kan vi ta én ting av gangen? Si hvilken del du vil at jeg skal forklare.»")
		_:
			line = _t(s,"“I wish I knew. Which part are you trying to work out? We can look at it together.”","«Skulle ønske jeg visste det. Hva er det du prøver å finne ut? Vi kan se på det sammen.»")
			second = _t(s,"“Okay, let’s go slowly. Is it something we saw ourselves, or something somebody told us?”","«Okei, vi tar det rolig. Er det noe vi så selv, eller noe vi ble fortalt?»")
	return second if last_reply.contains(line) else line

static func _brief_followup(s: Dictionary, actor: String, topic: String) -> String:
	match topic:
		"reader":
			return _t(s,"“Someone held up his card. That’s the bit the screen can prove.”","«Noen holdt fram kortet hans. Det er den delen skjermen kan bekrefte.»")
		"when","sighting","certainty","route":
			match actor:
				"bo": return _t(s,"“I had my hands on the chain when the match finished. Mio was right beside me. I couldn’t see him once he passed the shutter.”","«Jeg hadde hendene på kjedet da kampen var slutt. Mio sto rett ved meg. Da han gikk gjennom porten, mistet jeg ham av syne.»")
				"vesper": return _t(s,"“From my counter I could see him reach Bo’s bike. That’s where my part of the story ends.”","«Fra disken kunne jeg se at han kom fram til sykkelen til Bo. Der slutter min del av historien.»") if has(s,"vesper_saw") else ""
				"ren": return _t(s,"“He came through this door on Tuesday. I was on shift. The jacket reached the kiosk two nights later.”","«Han kom inn denne døra på tirsdag. Jeg var på jobb. Jakka kom fram til kiosken to kvelder senere.»") if has(s,"ren_witness") else ""
				"iben": return _t(s,"“I held the door for him. Then it was just us and his empty chair.”","«Jeg holdt døra for ham. Etter det var det bare oss og den tomme stolen hans.»")
		"jacket":
			match actor:
				"vesper": return _t(s,"“A woman from the laundry, Thursday night. She didn’t leave her name with me.”","«En kvinne fra vaskeriet, torsdag kveld. Hun la ikke igjen noe navn hos meg.»") if has(s,"vesper_saw") else ""
				"ren": return _t(s,"“I handed it in myself. I wanted whoever lent him that jacket to get it back.”","«Jeg leverte den selv. Jeg ville at den som lånte ham jakka, skulle få den tilbake.»")
				"iben": return _t(s,"“Remember the violet patch? I watched you give that jacket to him.”","«Husker du den lilla lappen? Jeg så at du ga jakka til ham.»")
		"now","fate":
			if has(s,"ren_witness") and actor in ["iben","ren"]:
				return _t(s,"“We know he died here. What happened afterwards is still unknown.”","«Vi vet at han døde her. Det som hendte etterpå, vet vi fortsatt ikke.»")
			return _t(s,"“I can’t give you a present location. I have no sighting that recent.”","«Jeg kan ikke si hvor han er akkurat nå. Jeg har ingen så fersk observasjon.»") if actor == "piff" else _t(s,"“I wish I could take you to him. I don’t know where he is.”","«Skulle ønske jeg kunne tatt deg med til ham. Jeg vet ikke hvor han er.»")
		"gate_inside","gate_location","gate_access":
			if actor == "bo": return _t(s,"“I can point out the delivery entrance from here. Anything farther inside? Ask someone who works in the laundry.”","«Jeg kan peke ut vareinngangen herfra. Lurer du på noe lenger inne? Spør noen som jobber på vaskeriet.»")
			return _t(s,"“It’s the entrance for laundry deliveries. The courtyard is on the other side.”","«Det er vareinngangen til vaskeriet. Gårdsplassen ligger på den andre siden.»") if topic != "gate_access" else ""
		"filing","paper":
			if actor == "ren" and has(s,"ren_sale"):
				return _t(s,"“Take the copy with my statement. The investigator needs both.”","«Ta med gjennomslaget sammen med forklaringen min. Etterforskeren trenger begge.»")
	return ""

static func fallback(s: Dictionary,actor: String,text: String) -> Dictionary:
	var words := _words(text)
	var rude := _mentions(words,"idiot moron bitch drittsekk dust") or (_mentions(words,"stupid useless dum idiotisk") and (words.size() == 1 or _contains_phrase(" " + " ".join(words).replace("’","'") + " ",["you are","you're","du er"])))
	var thanks := _mentions(words,"thanks thank cheers takk takker appreciate")
	var sorry := _mentions(words,"sorry unnskyld beklager")
	var care := _mentions(words,"please afraid scared okay alright help worried care trust ready safe trygg redd greit hjelp hjelpe bekymret")
	var courtesy := _mentions(words,"please pls plz snill vennligst") or thanks or sorry
	var back_up := _mentions(words,"jacket fork forks chain patch receipt paper jakke jakka gaffel gafler kjede sykkelkjede lapp oppgjør oppgjøret papiret kvittering")
	var bond := int(s.get("trust",{}).get(actor,0))
	var past := _recent(s,actor,text)
	var direct := courtesy and _mentions(words,"tell ask share talk fortell spør si snakk")
	var topic := _question_topic(words,past.topic)
	var correction := _correcting(words)
	if correction and topic == "": topic = past.topic
	var times := int(past.counts.get(topic,0))
	var sight := topic in ["sighting","when","certainty"]
	var route := topic == "route"
	var jacket := topic == "jacket"
	var paper := topic == "paper"
	var reply := ""
	var clue := ""
	var delta := 0
	var likes := 0
	if rude:
		reply = _t(s,"“That hurt. Ask me again without calling me names.”","«Det der gjorde vondt. Spør meg igjen uten å kalle meg ting.»")
		return _turn(s,reply,"",-2,-2,words,text)
	var personal := ResidentDialogue.answer(s,actor,words,past.turns,topic)
	if not personal.is_empty() and not correction:
		var friendly := 1 if personal.new_memory and not past["repeat"] else 0
		return _turn(s,personal.reply,"",friendly,1 if (thanks or care) and not past["repeat"] else 0,words,text)
	if sorry:
		reply = _t(s,"“Thanks for saying that. We can start again.”","«Takk for at du sier det. Vi kan prøve igjen.»")
		delta = 1
		likes = 1
	match actor:
		"vesper":
			if topic in ["gate_inside","gate_access","gate_location","culprit"]:
				reply = _t(s,"“I stayed at the till. The gate serves the laundry; Bo works much closer to it than I do.”","«Jeg sto her i kassa. Porten hører til vaskeriet. Bo jobber mye nærmere den enn jeg gjør.»")
			elif topic in ["now","fate"]:
				reply = _t(s,"“I don’t know where Mio is now. If he’d come back for his jacket, I’d have told Iben straight away.”","«Jeg vet ikke hvor Mio er nå. Hadde han kommet tilbake for å hente jakka, hadde jeg sagt fra til Iben med én gang.»")
			elif topic == "reader" and has(s,"scanned") and not _mentions(words,"see saw sett se så"):
				reply = _t(s,"“My till does the same thing. I can scan your card while you’re home in bed. A name on the screen can’t tell you who carried it in.”","«Kassa mi gjør det samme. Jeg kan lese av kortet ditt mens du ligger hjemme i senga. Navnet på skjermen forteller ikke hvem som kom med det.»")
			elif (sight or route or direct or jacket or topic in ["fork","reader","bike"]) and has(s,"scanned"):
				if jacket:
					if has(s,"vesper_saw"):
						reply = _t(s,"“Thursday night. She had laundry cuffs and handed me the jacket over this counter. She left before I could get her name.”","«Torsdag kveld. Hun hadde på seg arbeidsklær fra vaskeriet og rakte meg jakka over disken. Hun gikk før jeg fikk spurt hva hun het.»")
					else:
						reply = _t(s,"“A laundry worker brought it in on Thursday night. I didn’t catch her name. Mio himself was here on Tuesday. I handed him an extra fork for Iben and saw him walk over to Bo’s bike.”","«En fra vaskeriet leverte den torsdag kveld. Jeg fikk ikke med meg navnet hennes. Mio selv var her på tirsdag. Jeg ga ham en ekstra gaffel til Iben og så at han gikk bort til sykkelen til Bo.»")
				elif has(s,"vesper_saw") and topic in ["bike","route"]:
					reply = _t(s,"“Over to Bo in the alley. I went back to the till after that. Bo can tell you what happened at his bike.”","«Bort til Bo i smuget. Så måtte jeg tilbake til kassa. Bo kan fortelle hva som skjedde ved sykkelen hans.»")
				elif has(s,"vesper_saw") and (times > 0 or topic == "fork"):
					reply = _t(s,"“I remember putting the forks in his hand. He looked right at me and said one was for Iben. That’s how I know it was Mio.”","«Jeg husker at jeg la gaflene i hånda hans. Han så meg rett i øynene og sa at den ene var til Iben. Derfor vet jeg at det var Mio.»")
				else:
					reply = _t(s,"“I saw him here on Tuesday. He asked for two forks because Iben always breaks hers. I put both in his hand. Then I saw him walk over to Bo’s bike.”","«Jeg så ham her på tirsdag. Han ba om to gafler fordi Iben alltid knekker sin. Jeg la begge i hånda hans. Så så jeg at han gikk bort til sykkelen til Bo.»")
				if not has(s,"vesper_saw"):
					clue = "vesper_saw"
			elif not has(s,"scanned") and (sight or route or jacket or topic in ["reader","fork","bike"]):
				reply = _t(s,"“I texted Iben when I saw your poster. The jacket is in the glass locker right beside my kiosk. Take a look at the elbow. Is that your patch?”","«Jeg sendte melding til Iben da jeg så plakaten. Jakka er i glasskapet rett ved kiosken min. Se på albuen. Er det din lapp?»")
			elif _mentions(words,"music job shop noodle noodles kettle kiosk jobb musikk kiosk nudler"):
				reply = _t(s,"“I’m saving for speakers that still have both channels. For now I play everything twice. That’s my official excuse, anyway.”","«Jeg sparer til høyttalere som faktisk har lyd i begge kanaler. Enn så lenge spiller jeg alt to ganger. Det er unnskyldningen min, i hvert fall.»")
			elif topic == "feelings":
				reply = _t(s,"“I keep turning the music down in case I miss him knocking on the shutter. I used to like the quiet part of my shift.”","«Jeg skrur ned musikken hele tida i tilfelle han banker på luka. Før likte jeg den stille delen av skiftet.»")
		"bo":
			if topic == "gate_inside":
				match times % 3:
					0: reply = _t(s,"“The laundry yard. They wheel the empty crates in through that gate. From my bike stand I can see the entrance; the wall hides the rest.”","«Vaskerigården. De triller tomkassene inn gjennom den porten. Fra sykkelstativet ser jeg inngangen. Muren skjuler resten.»")
					1: reply = _t(s,"“Do you mean what’s inside the yard, or where Mio went next? I can point out the laundry entrance. Once someone steps inside, the wall hides them from me.”","«Mener du hva som er inne i gården, eller hvor Mio gikk videre? Jeg kan peke ut vareinngangen. Straks noen går inn, skjuler muren dem for meg.»")
					_: reply = _t(s,"“You’d come out among the laundry crates. If you want to know what went on inside, you’ll need someone who was in that yard.”","«Du kommer ut blant kassene til vaskeriet. Hvis du vil vite hva som hendte der inne, må du finne noen som var i den gården.»")
			elif topic in ["now","fate"]:
				reply = _t(s,"“I don’t know where Mio is now. I wish I did.” Bo lays his spanner down. “I stayed out here with my bike.”","«Jeg vet ikke hvor Mio er nå. Skulle ønske jeg gjorde det.» Bo legger fra seg skiftenøkkelen. «Jeg ble her ute med sykkelen.»")
				if times > 0: reply = _t(s,"“If I knew where to find him, I’d go with you. The yard’s where my view ends.”","«Hadde jeg visst hvor han var, hadde jeg blitt med deg. Fra her jeg står kan jeg bare se bort til gården.»")
			elif topic == "gate_location":
				reply = _t(s,"“See the blue shutter past my bike stand? Follow this pavement to it. That’s the laundry return gate.”","«Ser du den blå porten bortenfor sykkelstativet? Følg fortauet bort. Det er returporten til vaskeriet.»")
			elif topic == "gate_access":
				reply = _t(s,"“There’s a keypad by the shutter. I don’t have the numbers. Iben used to bring crates back here; ask her at the gate.”","«Det er en kodelås ved porten. Jeg kan ikke tallene. Iben pleide å levere tomkasser her. Spør henne borte ved porten.»")
			elif topic in ["culprit","paper","reader","jacket"]:
				reply = _t(s,"“I can’t vouch for that. I was outside repairing a bike. I can tell you who stood beside me and what I saw from here.”","«Det kan jeg ikke bekrefte. Jeg sto ute og reparerte en sykkel. Jeg kan fortelle hvem som sto ved siden av meg og hva jeg så herfra.»")
			elif (sight or route or direct or topic == "bike") and has(s,"vesper_saw"):
				if not has(s,"bo_gate"):
					reply = _t(s,"“Tuesday, when the match ended. Mio held my back wheel while I fixed the chain. Then I watched him go through the laundry return gate. That’s the last place I saw him.”","«Tirsdag, da kampen var slutt. Mio holdt bakhjulet mens jeg fikset kjedet. Så så jeg ham gå inn gjennom returporten til vaskeriet. Det var siste gang jeg så ham.»")
				elif topic == "when":
					reply = _t(s,"“Tuesday evening. The final whistle was on the radio while we worked. I didn’t look at a clock.”","«Tirsdag kveld. Jeg hørte dommeren blåse av på radioen mens vi jobbet. Jeg så ikke på klokka.»")
				elif route:
					reply = _t(s,"“From my bike stand to the return gate. He walked through it on his own. I didn’t follow him inside.”","«Fra sykkelstativet mitt til returporten. Han gikk inn gjennom den alene. Jeg fulgte ikke etter ham.»")
				else:
					reply = _t(s,"“He was close enough to get chain grease on his fingers. I spoke to him while he held the wheel for me.”","«Han sto så nær at han fikk olje fra kjedet på fingrene. Vi snakket mens han holdt hjulet for meg.»")
				if not has(s,"bo_gate"):
					clue = "bo_gate"
			elif sight or route or topic == "bike":
				reply = _t(s,"“Mio helped with my bike, yes. Did you speak to Vesper at the kiosk? She saw him before I did.”","«Ja, Mio hjalp meg med sykkelen. Har du snakket med Vesper i kiosken? Hun så ham før jeg gjorde det.»")
			elif _mentions(words,"match game football kamp kampen fotball radio radioen"):
				reply = _t(s,"“Old set from the bus depot. The aerial’s bent, so I get the goals and half the weather. Mio used to sit with me for the matches.”","«Gammel radio fra bussdepotet. Antenna er bøyd, så jeg får med meg målene og halve værmeldinga. Mio pleide å sitte her med meg under kampene.»")
			elif _mentions(words,"home sleep live cold workshop addict drugs bor hjem kald verksted rus"):
				reply = _t(s,"“They boarded up my workshop when the rent doubled. Some days I manage better than others. But bring me a bent wheel and I still know where to start.”","«De stengte verkstedet da leia doblet seg. Noen dager går bedre enn andre. Gi meg et skjevt hjul, så vet jeg fortsatt hvor jeg skal begynne.»")
			elif topic == "feelings":
				reply = _t(s,"“Better for having someone sit a minute. You can stay if you want. There’s a dry bit of bench on your side.”","«Det hjelper at noen setter seg et øyeblikk. Bli gjerne litt. Benken er tørr på din side.»")
		"ren":
			if topic == "culprit":
				reply = _t(s,"“I can testify to what happened while I was here. I can’t give you a name I’m sure of.”","«Jeg kan fortelle hva som skjedde mens jeg var her. Jeg kan ikke gi deg et navn jeg er sikker på.»")
			elif topic in ["gate_inside","gate_location","gate_access"]:
				reply = _t(s,"“This is the laundry yard. We bring crates through that shutter. You’re standing where I was working that night.”","«Dette er vaskerigården. Vi tar kassene inn gjennom den porten. Du står der jeg jobbet den natta.»")
			elif has(s,"gate_open") and not has(s,"ren_witness") and (sight or paper or route or direct or topic in ["now","fate"]):
				clue = "ren_witness"
				reply = _pick(REN_TESTIMONY,s.lang)
			elif has(s,"gate_open") and jacket:
				reply = _t(s,"“Yes. I was the worker at the kiosk on Thursday. I found the jacket here in the laundry and took it to Vesper. I wanted Mio’s friends to get it back.”","«Ja. Det var jeg som var i kiosken på torsdag. Jeg fant jakka her på vaskeriet og leverte den til Vesper. Jeg ville at vennene til Mio skulle få den tilbake.»")
			elif has(s,"ren_witness") and topic == "filing":
				reply = _t(s,"“I want someone to read what I saw. If my name has to go out there, sit with me while we decide. We could give it just to the investigator.”","«Jeg vil at noen skal lese det jeg så. Sitt hos meg når vi bestemmer hvem som får navnet mitt. Vi kan gi det bare til etterforskeren.»")
			elif has(s,"ren_witness") and (paper or direct or topic == "more"):
				reply = _t(s,"“Here. The settlement names Mio. They were paid for parts of his body. I kept this copy because my word was all I had otherwise. Will you stand with me when I file it?”","«Her. Mios navn står på oppgjøret. De fikk betalt for deler av kroppen hans. Jeg tok vare på dette gjennomslaget, ellers hadde jeg bare ordet mitt. Vil dere stå sammen med meg når jeg leverer det?»")
				if not has(s,"ren_sale"):
					clue = "ren_sale"
				else:
					reply = _t(s,"“Look at the name and the payment on the same sheet. That connects the money to Mio. You can take my copy when we file the report.”","«Se på navnet og betalingen på samme ark. Da kan du knytte pengene til Mio. Dere kan ta med gjennomslaget mitt når vi leverer rapporten.»")
			elif has(s,"ren_witness") and topic in ["now","fate"]:
				reply = _t(s,"“Mio died here. I don’t know where they took him afterwards. I’m sorry I can’t tell you that.”","«Mio døde her. Jeg vet ikke hvor de tok ham med etterpå. Jeg skulle ønske jeg kunne fortelle deg det.»")
			elif has(s,"ren_witness") and topic == "when":
				reply = _t(s,"“Tuesday night, during my shift. Thursday was when I took the jacket back. Those were two different nights.”","«Tirsdag natt, på skiftet mitt. Torsdag var da jeg leverte jakka. Det var to forskjellige kvelder.»")
			elif has(s,"ren_witness") and sight:
				reply = _t(s,"“I know it was him. I spoke to him that night. I’ve kept a paper from that shift, if you want to ask about it.”","«Jeg vet at det var ham. Vi snakket sammen den natta. Jeg tok vare på et papir fra det skiftet hvis du vil spørre om det.»")
			elif care:
				reply = _t(s,"“Sit with me? I haven’t told anyone yet. I can tell you what I saw when you’re ready.”","«Kan du sitte sammen med meg? Jeg har ikke fortalt det til noen ennå. Jeg kan si hva jeg så når du er klar.»")
		"piff":
			if topic in ["now","fate"] or route:
				reply = _t(s,"“Current location: unknown. A card reader cannot track a person. I can record the last place where a witness saw Mio.”","«Nåværende posisjon: ukjent. En kortleser kan ikke spore en person. Jeg kan registrere siste sted et vitne så Mio.»")
			elif topic in ["gate_inside","gate_location","gate_access"]:
				reply = _t(s,"“That is the laundry’s delivery entrance. I have no camera feed from inside the yard.”","«Det er vareinngangen til vaskeriet. Jeg har ingen kamerabilder fra gården.»")
			elif topic == "culprit":
				reply = _t(s,"“Identity unconfirmed. I can attach signed testimony to the case. A guess will stay a guess.”","«Identitet ubekreftet. Jeg kan legge inn en underskrevet vitneforklaring i saken. En gjetning blir stående som en gjetning.»")
			elif paper or topic == "filing":
				reply = _t(s,"“A witness can choose who sees her name. I can file her statement and a document together, each with its own source.”","«Et vitne kan velge hvem som får se navnet hennes. Jeg kan lagre forklaringen og et dokument sammen, begge med oppgitt kilde.»")
			elif topic in ["feelings","life"]:
				reply = _t(s,"“My job is to keep a record. People often keep talking after I have filled in every field. I have learned to leave the microphone on.”","«Jobben min er å føre protokoll. Folk snakker ofte videre etter at jeg har fylt ut alle feltene. Jeg har lært å la mikrofonen stå på.»")
			elif topic == "when":
				reply = _t(s,"“Friday is the date on the card scan. You reported Mio missing on Thursday. Neither record gives me a time when someone saw his face.”","«Fredag er datoen for kortavlesningen. Dere meldte Mio savnet på torsdag. Ingen av registreringene sier når noen så ansiktet hans.»")
			elif sight or topic == "reader" or _mentions(words,"verify human leser"):
				if times > 0:
					reply = _t(s,"“Try swapping the person holding the card. The screen still displays the same account. Holder identity remains unknown.”","«Prøv å bytte personen som holder kortet. Skjermen viser fortsatt den samme kontoen. Kortbærerens identitet er ukjent.»")
				else:
					reply = _t(s,"“My reader verifies a travel card. It cannot identify the person holding it. I can add a statement from someone who was there.”","«Leseren min registrerer et reisekort. Den kan ikke identifisere personen som holder det. Jeg kan legge inn en forklaring fra en som var der.»")
		"iben":
			if not companion_exchange(s,actor,text).is_empty():
				reply = _t(s,"“I’ve got this one.” Iben sits down with you and turns to Ren. “Can you give us a moment? This is our friend.” Then she takes your hand.","«Denne tar jeg.» Iben setter seg ved siden av deg og snur seg mot Ren. «Kan vi få et øyeblikk? Det er vennen vår vi snakker om.» Så tar hun hånda di.")
			elif topic in ["now","fate"]:
				if has(s,"ren_witness"):
					reply = _t(s,"“Ren was there when he died. That means we won’t find him waiting somewhere. Can you stay beside me a bit?”","«Ren var der da han døde. Da kommer vi ikke til å finne ham et sted der han venter på oss. Kan du bli litt hos meg?»")
				else:
					reply = _t(s,"“I don’t know where he is. I keep looking for his yellow sleeve. Let’s go by what someone actually saw.”","«Jeg vet ikke hvor han er. Jeg ser etter det gule ermet hans hele tida. La oss gå etter det noen faktisk har sett.»")
			elif topic in ["gate_inside","gate_location","gate_access"]:
				reply = _t(s,"“It opens into the laundry yard. Mio and I carried crates in there. He drew little monsters because I always mixed up the delivery code.”","«Den går inn til vaskerigården. Mio og jeg bar kasser dit. Han tegnet små monstre fordi jeg alltid rotet med leveringskoden.»")
			elif topic == "jacket":
				reply = _t(s,"“Your yellow one. He borrowed it on the steps. I held the door while he slipped his blue travel card into the pocket.”","«Den gule jakka di. Han lånte den på trappa. Jeg holdt døra mens han la det blå reisekortet sitt i lomma.»")
			elif topic == "reader":
				reply = _t(s,"“That green light comes on for a card. Did you see Mio standing there? I didn’t. I want someone who looked him in the eye.”","«Det grønne lyset reagerer på et kort. Så du Mio stå der? Jeg gjorde ikke det. Jeg vil snakke med noen som så ham i øynene.»")
			elif topic == "when" or topic == "sighting":
				reply = _t(s,"“Tuesday evening, on our steps. He was going for noodles. Remember how we kept his chair free?”","«Tirsdag kveld, på trappa vår. Han skulle hente nudler. Husker du at vi holdt av stolen hans?»")
			elif topic == "feelings" or (care and topic.is_empty()):
				reply = _t(s,"“I keep thinking he’ll come up behind me and steal my hood. I’d give anything to be annoyed by him right now.”","«Jeg tror hele tiden at han skal komme bakfra og dra hetta over øynene mine. Jeg skulle gitt hva som helst for å bli irritert på ham akkurat nå.»")
			elif s.scene == "home" or _mentions(words,"monster monsters draw patch coat monsters monsteret tegne lapp jakke"):
				reply = _t(s,"“Mine has three teeth. Mio drew it when my braces came off. Says that’s all he could remember me having.”","«Mitt har tre tenner. Mio tegnet det da jeg fikk av reguleringen. Han mener det var så mange tenner han husket at jeg hadde.»")
			elif route or _mentions(words,"next try videre prøve"):
				reply = objective(s)
		"mio":
			reply = _t(s,"“My mum taught me to stitch when I split my trousers. She started me on a tea towel. I like to think you’re a promotion.”","«Mamma lærte meg å sy da buksa mi revnet. Først fikk jeg øve på et kjøkkenhåndkle. Jeg velger å se på deg som et opprykk.»")
	if not clue.is_empty() and bond <= -2 and not (courtesy or back_up or care or past.paused):
		var boundary := _t(s,"“Give me a moment. You spoke harshly earlier. Tell me what you already know, or ask me again. A ‘please’ would go a long way.”","«Gi meg et øyeblikk. Du var ganske hard i sted. Fortell hva du vet fra før, eller spør meg igjen. Et lite ‘vær så snill’ hadde gjort godt.»")
		return _turn(s,boundary,"",1,0,words,text)
	if not reply.is_empty() and clue.is_empty() and topic == "life" and not past["repeat"]:
		delta = 1
	if reply.is_empty():
		if thanks and words.size() <= 4:
			reply = _t(s,"“You’re welcome. I’m glad you came to talk.”","«Bare hyggelig. Jeg er glad for at du kom og snakket med meg.»")
		elif _mentions(words,"hi hello hey hallo hei heisann"):
			reply = greeting(actor,s)
		else:
			reply = _unknown(s,actor,past.reply)
	if clue.is_empty() and not topic.is_empty() and str(past.reply).contains(reply):
		var detail := _brief_followup(s,actor,topic)
		if not detail.is_empty(): reply = detail
	if correction:
		reply = _t(s,"“I misunderstood you.” ","«Jeg misforsto deg.» ") + reply
	if not clue.is_empty():
		delta = 1
	if thanks or care:
		likes = 1
	if past["repeat"] and clue.is_empty():
		delta = 0
		likes = 0
	return _turn(s,reply,clue,delta,likes,words,text)
