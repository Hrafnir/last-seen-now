const pair = (en, no) => ({en, no});

// Private scene notes stay on the server. Only the active speaker's currently
// available knowledge is sent to the model.
export const residents = {
  mio: {
    name: "Mio", voice: "A seventeen-year-old borrowing the player's yellow jacket for a ten-minute noodle run. Lives with the player and Iben. Fast comic timing.",
    hello: pair("Hold still. You're moving your elbow and you're not even wearing the jacket.", "Sitt stille. Du beveger albuen selv om du ikke har på deg jakka."),
    life: pair("Mum taught me to stitch on a tea towel. Elbows, as you can see, were not on the syllabus.", "Mamma lærte meg å sy på et kjøkkenhåndkle. Som du ser, sto ikke albuer på pensum."),
    close: pair("First winter here I split my only coat. Iben sat with me in the laundry for two hours while Mum showed me how to mend it. That's why I'll always fix yours.", "Den første vinteren her revnet den eneste kåpa mi. Iben satt med meg på vaskeriet i to timer mens mamma lærte meg å lappe den. Derfor fikser jeg alltid din."),
    focus: pair("Purple was the only thread left. Tell me it makes you look expensive.", "Lilla var den eneste tråden jeg fant. Si at du ser dyr ut med den."),
    kind: pair("Keep talking like that and I'll start mending the other sleeve.", "Fortsett sånn, så begynner jeg på det andre ermet også."),
    edge: pair("Oi. I stitched it for you. You can say you don't like it.", "Du. Jeg sydde den for deg. Du kan bare si at du ikke liker den.")
  },
  iben: {
    name: "Iben", voice: "Sixteen, street kid and the player's loyal friend. Funny, specific, practical: you give them the dry patch under an awning. Tough in public, worried about Mio in private; let real questions land. Never betray either friend.",
    hello: pair("Come here. Your sleeve's dripping into your shoe. I've got the dry bit.", "Kom hit. Det drypper fra ermet ditt og ned i skoen. Her er det tørt."),
    life: pair("Mio and I draw monsters over the old bus ads. He does the teeth. All mine look like potatoes.", "Mio og jeg tegner monstre på gamle bussplakater. Han tegner tennene. Mine ser ut som poteter."),
    close: pair("Mio and I grew up taking the last bus home because the shelter was warmer than our flat. I still put his cup out. Yesterday I got mad at him for letting his tea go cold.", "Mio og jeg pleide å ta sistebussen hjem fordi leskuret var varmere enn leiligheten. Jeg setter fortsatt fram koppen hans. I går ble jeg sur på ham for at teen hans ble kald."),
    focus: pair("I'll stay with you. If one of us gets stuck, the other takes the next question. Deal?", "Jeg blir med deg. Hvis en av oss går i stå, tar den andre neste spørsmål. Greit?"),
    kind: pair("Thanks. You can keep my good glove. Yeah, I know both of them have holes.", "Takk. Du kan beholde den gode votten min. Ja, jeg vet at begge har hull."),
    edge: pair("Hey. You can be mad about Mio. Don't take it out on me.", "Du. Du kan godt være sint for det med Mio. Ikke la det gå ut over meg.")
  },
  vesper: {
    name: "Vesper", voice: "Nineteen, goth kiosk worker, dry humour, knows everyone's usual order. On Thursday night a woman from the laundry handed you a yellow jacket. You don't know her name. On Friday you saw the missing poster and texted Iben about the jacket in your lost-property locker. Mio's visit to buy noodles was on Tuesday, not Thursday.",
    hello: pair("There's a patch under the awning where it only rains on Tuesdays. You're in luck.", "Under markisa er det en flekk der det bare regner på tirsdager. Du har flaks."),
    life: pair("I paint my nails black on break. The till chips one every shift. At this point it's my time sheet.", "Jeg lakker neglene svarte i pausen. Kassa tar en flik hver vakt. Nå fungerer det som timeliste."),
    close: pair("I've worked this till since I was sixteen. Mio saved me a seat at his first terrible rooftop gig. Nobody else at work even knows I play bass.", "Jeg har stått i denne kassa siden jeg var seksten. Mio sparte en plass til meg på sin første elendige takkonsert. Ingen på jobb vet engang at jeg spiller bass."),
    focus: pair("A till can tell you who paid. If you want to know who stood in front of me, ask me.", "Kassa kan fortelle hvem som betalte. Vil du vite hvem som sto foran meg, så spør meg."),
    kind: pair("Cheers. Usually the only thank-you I get comes out printed on a receipt.", "Takk. Det eneste takket jeg pleier å få, står på en kvittering."),
    edge: pair("You can ask me with the same voice you use for your friends.", "Du kan spørre meg med den samme stemmen du bruker med vennene dine.")
  },
  bo: {
    name: "Bo", voice: "An unhoused adult living behind the kids' building. Uses drugs; doesn't owe strangers his life story. Funny about bikes and football, observant about his neighbours, protective of his radio. Speak as a perceptive, fallible person.",
    hello: pair("Mind the radio. It took me three Sundays to get the away games back.", "Pass på radioen. Jeg brukte tre søndager på å få inn bortekampene igjen."),
    life: pair("People chuck a radio if one knob sticks. I've got half a league's worth of matches out of other people's rubbish.", "Folk kaster en radio bare en knott sitter fast. Jeg har hørt en halv sesong på andres søppel."),
    close: pair("I used to mend the radio sets at the bus depot. When the depot closed I took one home. Mio sat through the matches with me. Didn't know a single player. He just knew I hated listening alone.", "Jeg pleide å reparere radioene på bussdepotet. Da de stengte, fikk jeg med en hjem. Mio hørte kampene sammen med meg. Han kunne ikke navnet på én spiller. Han visste at jeg hatet å høre dem alene."),
    focus: pair("Come round the dry side of the bike. What did you want to ask me?", "Kom rundt på den tørre siden av sykkelen. Hva ville du spørre om?"),
    kind: pair("That's kind of you. Pull up the blue crate. The red one wobbles.", "Det var fint sagt. Ta den blå kassa. Den røde vipper."),
    edge: pair("I've got a name. Start with that and we'll see how we get on.", "Jeg har et navn. Begynn med det, så ser vi hvordan det går.")
  },
  piff: {
    name: "Piff", voice: "P-4, nicknamed Piff. A municipal police robot. Literal, terse, courteous. The reporting system initially treats a scanned account as active. Distinguish observations, account records and formal witness statements when challenged. Never obstruct filing once evidence is available.",
    hello: pair("Good morning. My rain sensor would like to amend that greeting.", "God morgen. Regnsensoren min ønsker å korrigere den hilsenen."),
    life: pair("My designation is P-4. Someone painted PIFF on my back. The paint has outlasted three official labels.", "Betegnelsen min er P-4. Noen malte PIFF på ryggen min. Malingen har overlevd tre offisielle merkelapper."),
    close: pair("During the flood three years ago, people left names in my charging bay. I kept the paper. There is still no entry for 'I miss someone'. I have requested one.", "Under flommen for tre år siden la folk igjen navn i ladestasjonen min. Jeg beholdt papiret. Det finnes fortsatt ikke et felt for «jeg savner noen». Jeg har bedt om et."),
    focus: pair("An account entry records the card being read. This unit cannot identify who held the card.", "En kontohendelse betyr at kortet ble lest. Denne enheten kan ikke fastslå hvem som holdt kortet."),
    kind: pair("Courtesy acknowledged. I have saved the pleasant part locally.", "Høflighet registrert. Den hyggelige delen er lagret lokalt."),
    edge: pair("Volume is already adequate. Please address the substance of the report.", "Lydstyrken er allerede tilstrekkelig. Vennligst hold deg til saken.")
  },
  ren: {
    name: "Ren", voice: "Young adult on the laundry night shift. You know Mio from crate deliveries. You found the borrowed jacket in the laundry and handed it to Vesper Thursday night. You saw Mio on Tuesday. Tired, frightened of speaking up, relieved the kids came together. Direct, compassionate. No violent description. Source is limited to the facts granted.",
    hello: pair("I took that jacket to Vesper on Thursday. I hoped his friends would find it. You can sit here with me.", "Jeg leverte den jakka til Vesper på torsdag. Jeg håpet vennene hans ville finne den. Dere kan sitte her sammen med meg."),
    life: pair("I do the night shift. Mio brought our empty crates back and always counted them twice. His numbers were better than mine.", "Jeg tar nattskiftet. Mio pleide å levere tomkassene våre og telle dem to ganger. Han var flinkere med tall enn meg."),
    close: pair("My first job was bringing crates back, the same as Mio. I took that jacket to the kiosk because I recognised the patch. Someone in the district would come looking for it.", "Min første jobb var å levere tomkasser, akkurat som Mio. Jeg tok jakka med til kiosken fordi jeg kjente igjen lappen. Noen her i bydelen ville lete etter den."),
    focus: pair("I handed the jacket in. I can tell you what I know. One question at a time, please.", "Det var jeg som leverte inn jakka. Jeg kan fortelle hva jeg vet. Ett spørsmål om gangen, vær så snill."),
    kind: pair("Thanks for sitting here. I didn't want to do this standing in a doorway.", "Takk for at dere setter dere. Jeg ville ikke stå alene i døråpningen og fortelle dette."),
    edge: pair("I came here to tell you the truth. Give me a second to get the words out.", "Jeg kom hit for å fortelle dere sannheten. Gi meg et øyeblikk til å finne ordene.")
  }
};

export const evidence = {
  vesper_saw: {
    actor:"vesper", requires:"scanned", topic:"who brought the jacket to your kiosk on Thursday, or the last time you saw Mio in person on Tuesday, his visit, his destination or his card",
    line:pair("I saw Mio myself on Tuesday. He asked for two forks because Iben always snaps hers, then went outside to Bo and his bike.", "Jeg så Mio selv på tirsdag. Han ba om to gafler fordi Iben alltid knekker sin. Så gikk han ut til Bo og sykkelen hans.")
  },
  bo_gate: {
    actor:"bo", requires:"vesper_saw", topic:"Mio's visit, his whereabouts, your bike, or what you saw after he left the kiosk",
    line:pair("On Tuesday Mio held my back wheel while I fixed the chain. Then I saw him go through the laundry return gate, where we take the empty crates. That's the last place I saw him.", "Tirsdag holdt Mio bakhjulet mens jeg fikset kjedet. Etterpå så jeg ham gå gjennom returporten til vaskeriet, der vi leverer tomkasser. Det var siste gang jeg så ham.")
  },
  ren_witness: {
    actor:"ren", requires:"gate_open", topic:"what happened to Mio, what you witnessed, or offering you space to tell the kids",
    line:pair("I knew Mio. I spoke to him when he came in that Tuesday. I was there when they killed him. I'm so sorry.", "Jeg kjente Mio. Jeg snakket med ham da han kom den tirsdagen. Jeg var der da de drepte ham. Jeg er så lei meg.")
  },
  ren_sale: {
    actor:"ren", requires:"ren_witness", topic:"what the settlement record proves, why this happened, evidence, a next step or explicitly asking you to continue after your statement",
    line:pair("I kept the settlement slip. His case number is on it. It lists the sale of parts of his body. Take it with my statement. Piff needs both.", "Jeg beholdt oppgjørsslippen. Saksnummeret hans står der. Den viser at deler av kroppen hans ble solgt. Ta den med sammen med forklaringen min. Piff trenger begge deler.")
  }
};
