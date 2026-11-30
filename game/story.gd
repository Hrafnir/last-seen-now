extends RefCounted

const NAMES := {
	"home": ["The flat", "Leiligheten"], "locker": ["Lost property", "Hittegodset"],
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
	"jacket": ["object", "The violet patch", "Den lilla lappen", "Mio wore your yellow jacket on Tuesday. You recognise the uneven stitch he put in the elbow.", "Mio lånte den gule jakka di på tirsdag. Du kjenner igjen det skjeve stinget han sydde ved albuen."],
	"scanned": ["account", "Friday · Card scanned", "Fredag · Kort skannet", "You held Mio’s travel card to the reader yourself. His account appeared online. You never saw him there.", "Du holdt selv reisekortet til Mio mot leseren. Kontoen hans dukket opp som pålogget. Du så ham aldri der."],
	"vesper_saw": ["witness", "Tuesday · At the kiosk", "Tirsdag · Ved kiosken", "Vesper handed Mio a second fork and spoke to him face to face. She saw him walk over to Bo.", "Vesper ga Mio en ekstra gaffel og snakket med ham ansikt til ansikt. Hun så at han gikk bort til Bo."],
	"bo_gate": ["witness", "Tuesday · The return gate", "Tirsdag · Returporten", "Bo and Mio fixed a slipped bike chain together. Bo then saw Mio go through the laundry return gate.", "Bo og Mio fikk på plass et sykkelkjede sammen. Etterpå så Bo at Mio gikk inn gjennom returporten til vaskeriet."],
	"card_back": ["object", "Mio’s monster strip", "Monsterstripen til Mio", "The back of the travel card shows three drawings in order: a tooth, a moth, a fish. Iben remembers it as Mio’s gate-code reminder.", "På baksiden av kortet står tre tegninger i rekkefølge: ei tann, en møll, en fisk. Iben husker at Mio tegnet dem for å huske portkoden."],
	"route_map": ["object", "The old route map", "Det gamle rutekartet", "Iben found their drawings beside three stops. Stop 1: moth. Stop 4: tooth. Stop 7: fish.", "Iben fant tegningene deres ved tre stopp. Stopp 1: møll. Stopp 4: tann. Stopp 7: fisk."],
	"ren_witness": ["witness", "Tuesday · Ren’s testimony", "Tirsdag · Rens forklaring", "Ren knew Mio from crate deliveries. She spoke to him, saw him killed and later handed his jacket in at the kiosk.", "Ren kjente Mio fra kasseleveringene. Hun snakket med ham, så at han ble drept og leverte senere jakka hans til kiosken."],
	"ren_sale": ["document", "Ren kept a receipt", "Ren tok vare på et oppgjør", "Ren kept the carbon copy which connects Mio’s death to a sale. Look at the paper together.", "Ren tok vare på gjennomslaget som knytter dødsfallet til et salg. Undersøk papiret sammen."],
	"statement": ["document", "The sale record", "Salgsoppgjøret", "A Tuesday settlement in Mio’s name records payment for parts of his body. Ren’s personal account and the paper can be filed together.", "Et oppgjør i Mios navn fra tirsdag viser betaling for deler av kroppen hans. Rens vitneforklaring og papiret kan leveres sammen."]
}

const NEED := {"vesper_saw": "scanned", "bo_gate": "vesper_saw", "ren_witness": "gate_open", "ren_sale": "ren_witness"}
const STREET := ["locker", "kiosk", "alley", "gate"]
const REN_TESTIMONY := ["“I knew Mio. He used to deliver crates. We spoke at this door on Tuesday. I was there when they killed him. Later I took his jacket to Vesper. I wanted someone who loved him to find it.”","«Jeg kjente Mio. Han pleide å levere kasser. Vi snakket sammen ved døra på tirsdag. Jeg var der da de drepte ham. Etterpå tok jeg jakka med til Vesper. Jeg ville at noen som var glad i ham, skulle finne den.»"]
const MEMORIES := {
	"mio":["The first winter here I split my only coat. Iben sat in the laundry with me for two hours while Mum taught me to mend it. That’s why I always fix yours.","Den første vinteren her revnet den eneste jakka mi. Iben satt to timer med meg på vaskeriet mens mamma lærte meg å lappe den. Derfor fikser jeg alltid din."],
	"iben":["Mio and I used to ride the last bus because the shelter was warmer than our flat. I still put his cup out. Yesterday I got mad at him for letting his tea go cold.","Mio og jeg pleide å ta sistebussen fordi leskuret var varmere enn leiligheten. Jeg setter fortsatt fram koppen hans. I går ble jeg sur på ham for at teen hans ble kald."],
	"vesper":["I’ve worked here since I was sixteen. Mio saved me a seat at his first terrible rooftop gig. Nobody at work even knows I play bass.","Jeg har jobbet her siden jeg var seksten. Mio sparte en plass til meg på den første elendige takkonserten sin. Ingen på jobb vet engang at jeg spiller bass."],
	"bo":["I used to mend radios at the bus depot. When they closed I took one home. Mio used to listen to the matches with me. Didn’t know a single player. He knew I hated listening alone.","Jeg pleide å reparere radioer på bussdepotet. Da de stengte, fikk jeg med en hjem. Mio hørte kampene sammen med meg. Han kunne ikke navnet på én spiller. Han visste at jeg hatet å høre dem alene."],
	"piff":["During the flood people left names in my charging bay. I kept the paper. There is still no field for ‘I miss someone’. I have requested one.","Under flommen la folk igjen navn i ladestasjonen min. Jeg beholdt papiret. Det finnes fortsatt ikke et felt for «jeg savner noen». Jeg har bedt om et."],
	"ren":["My first job was bringing the crates back, same as Mio. When I took the jacket to the kiosk, I knew somebody would come looking as soon as they spotted that patch.","Min første jobb var å levere tomkasser, akkurat som Mio. Da jeg leverte jakka til kiosken, visste jeg at noen ville lete etter ham så snart de så den lappen."]
}

static func new_game(lang: String = "en") -> Dictionary:
	return {"lang": "no" if lang == "no" else "en", "scene":"home", "flags":{}, "opening":"", "ending":"", "final_report":"", "notes":"", "log":[], "trust":{"iben":8,"mio":7}, "liking":{"iben":8,"mio":7}, "xp":0, "kept_evidence":{}}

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
		return _t(s,"Tell Mio what you think of his repair.","Fortell Mio hva du synes om reparasjonen hans.")
	if not has(s,"jacket"):
		return _t(s,"Look for a stitch you recognise in the jacket.","Se etter et sting du kjenner igjen på jakka.")
	if not has(s,"pocket"):
		return _t(s,"Reach inside the jacket. What made the reader beep?","Kjenn etter i jakka. Hva fikk leseren til å pipe?")
	if not has(s,"scanned"):
		return _t(s,"Try Mio’s card on the reader yourself.","Prøv selv å holde Mios kort mot leseren.")
	if not has(s,"vesper_saw"):
		return _t(s,"Ask Vesper at the kiosk when she last saw Mio in person.","Spør Vesper i kiosken når hun sist så Mio med egne øyne.")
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
		return _t(s,"Ask Ren what she kept that could back up her statement.","Spør Ren hva hun tok vare på som kan underbygge forklaringen hennes.")
	if not has(s,"statement"):
		return _t(s,"Inspect the paper Ren kept.","Undersøk papiret som Ren tok vare på.")
	if not has(s,"report"):
		return _t(s,"Tell Piff what happened in your own words.","Fortell Piff hva som skjedde, med dine egne ord.")
	return _t(s,"Agree with Ren on how to file the report.","Bestem sammen med Ren hvordan dere vil levere rapporten.")

static func _action(s: Dictionary,id: String,kind: String,x: float,y: float,en: String,no: String) -> Dictionary:
	var hint := objective(s)
	if id == "keypad":
		hint = _t(s,"CARD   Tooth → Moth → Fish\nMAP   1 Moth    4 Tooth    7 Fish","KORT   Tann → Møll → Fisk\nKART   1 Møll    4 Tann    7 Fisk")
	if id == "final_report":
		hint = _t(s,"What happened to Mio? You can mention what Ren saw, what the paper shows, or why the reader was wrong.","Hva skjedde med Mio? Du kan fortelle hva Ren så, hva papiret viser, eller hvorfor kortleseren tok feil.")
	return {"id":id,"kind":kind,"x":x,"y":y,"label":_t(s,en,no),"detail":hint}

static func _actions(s: Dictionary) -> Array:
	var out := []
	match s.scene:
		"home":
			out.append(_action(s,"opening","write",0.59,0.50,"Say something to Mio","Si noe til Mio"))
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

static func _exits(s: Dictionary) -> Array:
	if not has(s,"scanned") or s.scene == "ending":
		return []
	var result := STREET.duplicate()
	if has(s,"gate_open"):
		result.append("yard")
	result.erase(s.scene)
	return result

static func travel(s: Dictionary,dest: String) -> bool:
	if not _exits(s).has(dest):
		return false
	s.scene = dest
	return true

static func scene_data(s: Dictionary) -> Dictionary:
	var body := ""
	var actors := []
	var kicker := _t(s,"Friday · Before dawn","Fredag · Før daggry")
	match s.scene:
		"home":
			kicker = _t(s,"Tuesday · Three nights ago","Tirsdag · Tre netter tidligere")
			body = _t(s,"Mio knots a thread with his teeth. Your yellow jacket has a violet elbow now. Iben nudges him with her sock. “Turn the sleeve around. Maybe the hole will be embarrassed and close itself.” Mio tosses her the empty spool. “Well? How’d I do?”","Mio biter over tråden. Nå har den gule jakka di en lilla albue. Iben dulter borti ham med sokken. «Snu ermet. Kanskje hullet blir så flaut at det lukker seg selv.» Mio kaster den tomme trådsnella til henne. «Nå? Hva syns du?»")
			actors = ["mio","iben"]
		"locker":
			kicker = _t(s,"Friday · Three days missing","Fredag · Savnet i tre døgn")
			body = _t(s,"Mio borrowed your jacket to get noodles. He never came home. At the kiosk’s lost-property locker, Iben squeezes under the awning to give you the dry side. There’s a familiar yellow sleeve behind the glass.","Mio lånte jakka di for å kjøpe nudler. Han kom aldri hjem. Ved hittegodsskapet utenfor kiosken trekker Iben seg inn under markisen så du får stå tørt. Bak glasset ser du et kjent, gult erme.")
			if has(s,"pocket"):
				body = _t(s,"The screen lit up when the jacket passed the reader. Iben looked over her shoulder for Mio. His travel card was in the pocket. You’re both still standing here with it.","Skjermen lyste opp da jakka passerte leseren. Iben så seg over skulderen etter Mio. Reisekortet hans lå i lomma. Dere står her fremdeles med kortet i hånda.")
			if has(s,"scanned"):
				body = _t(s,"CARD SCANNED · FRIDAY. You lit up Mio’s account with your own hand. Piff calls that a sign of life. “If I put your badge in a washing machine,” Iben asks it, “are you doing laundry?” Then, quieter: “Let’s find someone who saw him.”","KORT SKANNET · FREDAG. Du fikk Mios konto til å lyse med din egen hånd. Piff kaller det et livstegn. «Hvis jeg legger skiltet ditt i vaskemaskinen,» spør Iben, «er det da du som tar klesvasken?» Så senker hun stemmen. «Vi finner noen som så ham.»")
			actors = ["iben","piff"] if has(s,"scanned") else ["iben"]
		"kiosk":
			body = _t(s,"Vesper lifts the hatch. A kettle hisses beside the till. Four different prices are crossed out on the noodle sign; in Vesper’s handwriting the fifth says “ask me”. She turns the radio down when she sees the violet patch.","Vesper løfter salgsluka. Vannkokeren freser ved kassa. Fire priser er strøket over på nudelskiltet. Den femte er skrevet med Vespers håndskrift: «Spør meg». Hun skrur ned radioen da hun får øye på den lilla lappen.")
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
					signs.append(_t(s,"CARD   Tooth → Moth → Fish","KORT   Tann → Møll → Fisk"))
				if has(s,"route_map"):
					signs.append(_t(s,"MAP   1  Moth     4  Tooth     7  Fish","KART   1  Møll     4  Tann     7  Fisk"))
				body = "\n".join(signs)
			if has(s,"unlatched"):
				body = _t(s,"The pad changes from red to amber. A spring clicks. Iben tucks her shoulder under the shutter. “Ready when you are.”","Låsen skifter fra rødt til ravgult. En fjær klikker. Iben presser skulderen under porten. «Si fra når du er klar.»")
			if has(s,"gate_open"):
				body = _t(s,"The shutter stands open. The lavender stripe leads into the laundry yard.","Porten står åpen. Den lilla stripa leder inn i vaskerigården.")
			actors = ["iben"]
		"yard":
			kicker = _t(s,"Friday · First light","Fredag · Første dagslys")
			body = _t(s,"A young laundry worker sets down her thermos when she sees the yellow jacket. Iben slips her hand into yours. “I had this whole speech ready for when we found him. Can you ask first?”","En ung vaskeriarbeider setter fra seg termosen da hun får øye på den gule jakka. Iben tar hånda di. «Jeg hadde planlagt en hel tale til vi fant ham. Kan du spørre først?»")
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
			body += _t(s,"\n\nAt home Iben runs a thumb over the violet patch. “What did you tell him when he finished it?” You remember your exact words.\n“","\n\nHjemme stryker Iben over den lilla lappen. «Hva sa du til ham da han var ferdig?» Du husker ordene nøyaktig.\n«") + str(s.get("opening","")) + _t(s,"”","»")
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
		"opening":
			if typed.is_empty():
				return _result(false,_t(s,"Mio is waiting for your answer. A few words will do.","Mio venter på svaret ditt. Noen få ord holder."))
			s.opening = value
			s.scene = "locker"
			return _result(true,_t(s,"Mio grins and pulls on your jacket. “Back in ten.” Three days later, you find it hanging behind glass.","Mio gliser og tar på seg jakka di. «Tilbake om ti.» Tre dager senere finner du jakka bak glass."))
		"jacket":
			s.flags.jacket = true
			return _result(true,_t(s,"One long stitch, two short. It’s yours. Vesper pops the locker open. The reader beeps as the sleeve passes it. MIO · ONLINE.","Ett langt sting, to korte. Den er din. Vesper åpner skapet. Leseren piper idet ermet svinger forbi. MIO · PÅ NETT."))
		"pocket":
			s.flags.pocket = true
			return _result(true,_t(s,"A hard edge catches on the lining: MIO’S TRAVEL CARD. Iben turns around. The pavement behind you is empty.","En hard kant hekter i fôret: REISEKORTET TIL MIO. Iben snur seg rundt. Fortauet bak dere er tomt."))
		"scan_again":
			s.flags.scanned = true
			return _result(true,_t(s,"Beep. His name appears again. Reader log: CARD DETECTED · FRIDAY. You made it happen. The notebook records this as account activity.","Pip. Navnet hans dukker opp igjen. Leserlogg: KORT REGISTRERT · FREDAG. Du fikk det til å skje. Notatboka merker dette som kontoaktivitet."))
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
			if s.scene == "yard":
				return _t(s,"You can tell her if you don’t know what to say.","Du kan si fra hvis du ikke vet hva du skal si.")
			return _t(s,"Ask how she’s holding up or what she thinks you could try.","Spør hvordan hun har det, eller hva hun tror dere kan prøve.")
		"vesper":
			if has(s,"vesper_saw"):
				return _t(s,"Ask why Mio needed two forks.","Spør hvorfor Mio trengte to gafler.")
			return _t(s,"Did she see Mio himself or his name on the till?","Så hun Mio selv, eller navnet hans på skjermen?")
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
			if s.scene == "yard":
				return _t(s,"“Will you sit here with me a minute?”","«Kan du sitte her litt sammen med meg?»")
			if s.scene == "home":
				return _t(s,"“We’re calling that colour heroic purple. It needed a good name.”","«Vi kaller fargen heltlilla. Den trengte et bra navn.»")
			return _t(s,"“Come here. Your sleeve’s dripping into your shoe.” She makes room under the awning.","«Kom hit. Det drypper fra ermet og rett oppi skoen din.» Hun gir deg plass under taket.")
		"vesper":
			return _t(s,"“You two look wrung out. I can put the kettle back on.”","«Dere ser helt ferdige ut. Jeg kan sette over vannkokeren igjen.»")
		"bo":
			return _t(s,"“Grab that rag? Thanks. You’ve got the look of someone with a question.”","«Rekk meg den filla? Takk. Du ser ut som du går og bærer på et spørsmål.»")
		"piff":
			return _t(s,"“Municipal unit P-4. Please describe the discrepancy in ordinary words.”","«Kommunal enhet P-4. Beskriv avviket med vanlige ord.»")
		"ren":
			if has(s,"ren_witness"):
				return _t(s,"“I’m still here. What else do you need from me?”","«Jeg er her fremdeles. Hva mer trenger dere fra meg?»")
			return _t(s,"“That’s his jacket.” She drops her voice. “Are you from the flat?”","«Det er jakka hans.» Hun senker stemmen. «Er dere fra leiligheten?»")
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

# The witness speaks for herself when the player asks Iben to start.
static func companion_exchange(s: Dictionary,actor: String,text: String) -> Dictionary:
	if actor != "iben" or s.scene != "yard" or not has(s,"gate_open") or has(s,"ren_witness"):
		return {}
	var q := " ".join(_words(text)).replace("’","").replace("'","")
	if q.contains("dont ask") or q.contains("ikke spør") or q.contains("do not ask"):
		return {}
	for phrase in ["dont know what to say","do not know what to say","dont know what to ask","dont know how to ask","idk what to say","idk what to ask","you ask first","you ask her","ask her for me","can you ask","could you ask","cant ask","cannot ask","vet ikke hva jeg skal si","vet ikke hva jeg skal spørre","veit ikke hva jeg skal si","kan du spørre","kan du ta det første","kan du ta første","vil du spørre","spør for meg","tør ikke spørre","klarer ikke å spørre"]:
		if q.contains(phrase):
			return {"asker":"iben","question":_t(s,"“I’ve got you.” Iben pulls a crate close. “Ren, what happened to Mio when he came through that door?”","«Jeg er her.» Iben trekker ei kasse inntil. «Ren, hva skjedde med Mio da han kom inn den døra?»"),"witness":"ren","answer":_pick(REN_TESTIMONY,s.lang),"clue":"ren_witness"}
	return {}

static func _recent(s: Dictionary, actor: String, text: String) -> Dictionary:
	var past := {"repeat":false,"paused":false}
	var current := " ".join(_words(text))
	var log_items: Array = s.get("log",[])
	var found_latest := false
	for i in range(log_items.size()-1,-1,-1):
		if i < log_items.size()-24:
			break
		var turn: Dictionary = log_items[i]
		if turn.get("actor","") != actor or turn.get("kind","") != "dialogue" or turn.get("pending",false):
			continue
		if current == " ".join(_words(str(turn.get("text","")))):
			past["repeat"] = true
		if not found_latest:
			var said := str(turn.get("reply",""))
			past.paused = said.begins_with("“Give me a moment.") or said.begins_with("«Gi meg et øyeblikk.")
			found_latest = true
		if past["repeat"]:
			break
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

static func fallback(s: Dictionary,actor: String,text: String) -> Dictionary:
	var words := _words(text)
	var rude := _mentions(words,"idiot moron stupid useless bitch drittsekk dust dum idiotisk")
	var thanks := _mentions(words,"thanks thank cheers takk takker appreciate")
	var sorry := _mentions(words,"sorry unnskyld beklager")
	var care := _mentions(words,"please afraid scared okay alright help worried care trust ready safe trygg redd greit hjelp hjelpe bekymret")
	var courtesy := _mentions(words,"please pls plz snill vennligst") or thanks or sorry
	var back_up := _mentions(words,"jacket fork forks chain patch receipt paper jakke jakka gaffel gafler kjede sykkelkjede lapp oppgjør oppgjøret papiret kvittering")
	var own_life := _mentions(words,"music job childhood family memories memory mum mother grew grewup radio sleep home bass favorite favourite arbeid jobb oppvekst familie minner husker minne mamma mor vokste musikk favoritt radioen")
	var bond := int(s.get("trust",{}).get(actor,0))
	var past := _recent(s,actor,text)
	var direct := courtesy and _mentions(words,"tell ask share talk fortell spør si snakk")
	var sight := _mentions(words,"see seen saw spot spotted witness whitnes witnessd happen happened face eyes look last here when where who who’s whos find looking missing card till screen scan online fork forks night tuesday him mio miø så sett settet se skjedde sist der hvor hvem når kort kortet skjerm skjermen gaffel gafler tirsdag natta øyne")
	var route := _mentions(words,"where way go goes going went took gate shutter walk walked direction bike fix chain return dit hvilken vei gikk gå retning port porten sykkel kjede")
	var paper := _mentions(words,"keep kept proof paper receipt sale sold paid payment record back statement evidence carbon parts sell body money document kept papir papiret bevis oppgjør oppgjøret salg solgt betaling kropp deler beholdt dokument forklaring")
	var reply := ""
	var clue := ""
	var delta := 0
	var likes := 0
	if rude:
		reply = _t(s,"“That hurt. Ask me again without calling me names.”","«Det der gjorde vondt. Spør meg igjen uten å kalle meg ting.»")
		return _turn(s,reply,"",-2,-2,words,text)
	if sorry:
		reply = _t(s,"“Thanks for saying that. We can start again.”","«Takk for at du sier det. Vi kan prøve igjen.»")
		delta = 1
		likes = 1
	match actor:
		"vesper":
			if (sight or direct) and has(s,"scanned"):
				reply = _t(s,"“His face. Tuesday night. He asked for two forks because Iben always breaks hers. I put both in his hand. Then he went straight across to Bo.”","«Ansiktet hans. Tirsdag kveld. Han ba om to gafler fordi Iben alltid knekker sin. Jeg la begge i hånda hans. Så gikk han rett over til Bo.»")
				if not has(s,"vesper_saw"):
					clue = "vesper_saw"
			elif _mentions(words,"music job shop noodle noodles kettle kiosk jobb musikk kiosk nudler"):
				reply = _t(s,"“I’m saving for speakers that still have both channels. For now I play everything twice. That’s my official excuse, anyway.”","«Jeg sparer til høyttalere som faktisk har lyd i begge kanaler. Enn så lenge spiller jeg alt to ganger. Det er unnskyldningen min, i hvert fall.»")
		"bo":
			if (sight or route or direct) and has(s,"vesper_saw"):
				reply = _t(s,"“Tuesday, right after the final whistle on the radio. He held my rear wheel while I put the chain back on. Then I watched him go through the laundry return gate.”","«Tirsdag, like etter sluttsignalet på radioen. Han holdt bakhjulet mens jeg satte på kjedet. Etterpå så jeg ham gå inn gjennom returporten på vaskeriet.»")
				if not has(s,"bo_gate"):
					clue = "bo_gate"
			elif _mentions(words,"radio game match football home sleep live cold workshop addict drugs kamp fotball bor hjem kald verksted rus"):
				reply = _t(s,"“They boarded up my workshop when the rent doubled. Some days I manage better than others. But bring me a bent wheel and I still know where to start.”","«De stengte verkstedet da leia doblet seg. Noen dager går bedre enn andre. Gi meg et skjevt hjul, så vet jeg fortsatt hvor jeg skal begynne.»")
		"ren":
			if has(s,"gate_open") and not has(s,"ren_witness") and (sight or paper or route or direct):
				clue = "ren_witness"
				reply = _pick(REN_TESTIMONY,s.lang)
			elif has(s,"ren_witness") and (paper or direct or _mentions(words,"what else next why kept something noe mer videre hvorfor")):
				reply = _t(s,"“Here. The settlement names Mio. They were paid for parts of his body. I kept this copy because my word was all I had otherwise. Will you stand with me when I file it?”","«Her. Mios navn står på oppgjøret. De fikk betalt for deler av kroppen hans. Jeg tok vare på dette gjennomslaget, ellers hadde jeg bare ordet mitt. Vil dere stå sammen med meg når jeg leverer det?»")
				if not has(s,"ren_sale"):
					clue = "ren_sale"
			elif has(s,"ren_witness") and sight:
				reply = _t(s,"“I know it was him. I spoke to him that night. I’ve kept a paper from that shift, if you want to ask about it.”","«Jeg vet at det var ham. Vi snakket sammen den natta. Jeg tok vare på et papir fra det skiftet hvis du vil spørre om det.»")
			elif care:
				reply = _t(s,"“Sit with me? I haven’t told anyone yet. I can tell you what I saw when you’re ready.”","«Kan du sitte sammen med meg? Jeg har ikke fortalt det til noen ennå. Jeg kan si hva jeg så når du er klar.»")
		"piff":
			if sight or paper or _mentions(words,"verify status alive human actually reader lever egentlig leser status"):
				reply = _t(s,"“My reader verified a travel card. It did not identify the person holding it. I can add a statement from a person who was there.”","«Leseren min registrerte et reisekort. Den identifiserte ikke personen som holdt det. Jeg kan legge til en forklaring fra en som var der.»")
		"iben":
			if s.scene == "yard" and _mentions(words,"say ask first words know si spør spørre først vet"):
				reply = _t(s,"“I’ve got this one.” Iben sits down with you and turns to Ren. “Can you give us a moment? This is our friend.” Then she takes your hand.","«Denne tar jeg.» Iben setter seg ved siden av deg og snur seg mot Ren. «Kan vi få et øyeblikk? Det er vennen vår vi snakker om.» Så tar hun hånda di.")
			elif care:
				reply = _t(s,"“I keep thinking he’ll come up behind me and steal my hood. I’d give anything to be annoyed by him right now.”","«Jeg tror hele tiden at han skal komme bakfra og dra hetta over øynene mine. Jeg skulle gitt hva som helst for å bli irritert på ham akkurat nå.»")
			elif s.scene == "home" or _mentions(words,"monster monsters draw patch coat monsters monsteret tegne lapp jakke"):
				reply = _t(s,"“Mine has three teeth. Mio drew it when my braces came off. Says that’s all he could remember me having.”","«Mitt har tre tenner. Mio tegnet det da jeg fikk av reguleringen. Han mener det var så mange tenner han husket at jeg hadde.»")
			elif sight or route or _mentions(words,"next now try do videre nå prøve gjør"):
				reply = objective(s)
		"mio":
			reply = _t(s,"“My mum taught me to stitch when I split my trousers. She started me on a tea towel. I like to think you’re a promotion.”","«Mamma lærte meg å sy da buksa mi revnet. Først fikk jeg øve på et kjøkkenhåndkle. Jeg velger å se på deg som et opprykk.»")
	if not clue.is_empty() and bond <= -2 and not (courtesy or back_up or care or past.paused):
		var boundary := _t(s,"“Give me a moment. You spoke harshly earlier. Tell me what you already know, or ask me again. A ‘please’ would go a long way.”","«Gi meg et øyeblikk. Du var ganske hard i sted. Fortell hva du vet fra før, eller spør meg igjen. Et lite ‘vær så snill’ hadde gjort godt.»")
		return _turn(s,boundary,"",1,0,words,text)
	if clue.is_empty() and own_life and not past["repeat"]:
		delta = 1
		if bond >= 3 and MEMORIES.has(actor) and not (actor == "iben" and s.scene == "home"):
			reply = _pick(MEMORIES[actor],s.lang)
	if reply.is_empty():
		if thanks:
			reply = _t(s,"“You’re welcome. I’m glad you came to talk.”","«Bare hyggelig. Jeg er glad for at du kom og snakket med meg.»")
		elif _mentions(words,"hi hello hey hallo hei heisann"):
			reply = greeting(actor,s)
		else:
			reply = _t(s,"“Help me follow. What would you like to know?”","«Hjelp meg å følge tanken din. Hva vil du vite?»")
	if not clue.is_empty():
		delta = 1
	if thanks or care:
		likes = 1
	if past["repeat"] and clue.is_empty():
		delta = 0
		likes = 0
	return _turn(s,reply,clue,delta,likes,words,text)
