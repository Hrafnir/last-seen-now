# Last Seen: Now

Dobbeltklikk **Spill Last Seen Now.cmd** i denne mappen. Spillet åpnes i nettleseren på samme PC. Engelsk er valgt første gang. Velg **Norsk** på tittelskjermen eller bytt språk underveis.

## Spille

Bla gjennom de åtte tegneserierutene i ditt eget tempo. På tirsdag låner Mio jakka di for å kjøpe middag. På fredag får Iben en melding om en gul jakke i et hittegodsskap. På trappa utenfor blokka overtar du styringen. Gå sammen med Iben til skapet ved kiosken.

Bruk **WASD**, **piltastene** eller klikk på fortauet for å gå. Gå bort til det du vil undersøke og trykk **E**, eller klikk på målet. Når lupa er framme, kan du bruke mus eller piltaster og Enter. Snakk med folk med egne ord. **Casebook** eller **N** åpner saksboka. Her kan du se sporene du har funnet og lese tegneserien om igjen. **Escape** lukker boka. Fremdriften lagres i nettleserprofilen. Har du en eldre lagring, kan du velge **Read opening comic** på tittelskjermen og deretter fortsette der du var.

## Elevenes tekster

**Language** viser hvordan hver samtalereplikk fikk poeng. Første skriveoppgave i undersøkelsen er å spørre Vesper om jakka eller om dagen Mio kom til kiosken. Tegneserien er en leseoppgave. I **Casebook → My writing** kan eleven skrive egne notater og laste ned hele loggen. Tekstfilen markerer elevens ord med **STUDENT** og dobbel stjerne. HTML-eksporten uthever dem med fet skrift og farge. Eleven kan spille igjen og velge om tidligere spor og notater skal være tilgjengelige.

## Dialog og forbruk

Standardmodellen er GPT-5.4 mini. Åpne GitHub-lenken og bruk klassekoden fra læreren ved den første samtalen. Elevens spørsmål og samtaleutdrag går via klassens server til OpenAI. Saksboka og den samlede elevloggen lagres i nettleseren. En klasseøkt varer i åtte timer. Hvis KI-tjenesten er utilgjengelig, kan eleven prøve igjen med teksten de allerede har skrevet. I språkfanen kan du se hvor hver ny replikk kom fra.

På egen PC kan du prøve en annen modell ved å sette `LAST_SEEN_MODEL` før du starter lokalserveren. I en blind sammenligning fikk begge modellene de samme 20 elevreplikkene, fordelt på fem sammenhengende samtaler på engelsk og norsk. Mini var særlig treffsikker da eleven presset Bo på hva han selv kunne se. Fullmodellen ga Iben og Piff mer særpreg. Median svartid var henholdsvis 1,5 og 3,0 sekunder. Modellforbruket for de 20 replikkene tilsvarte omtrent 0,026 og 0,090 amerikanske dollar. Forsøket kan gjentas med `tools/compare-dialogue.mjs` med fiktive elevtekster.

Lokalserveren leser den godkjente Brookmere-nøkkelen på PC-en. KI-en får elevens replikk, et relevant utdrag av samtalen med samme person og bakgrunn personen kan fortelle om på dette tidspunktet. Når eleven finner et nytt spor, sjekkes svaret mot vitnets opplysninger. En ferdigskrevet replikk brukes hvis modellen hopper over noe eleven trenger å få vite. Eleven får effektbonus første gang et nytt spor blir kjent. Vanskelige formuleringer kan åpne samme spor som korrekt engelsk.

På egen PC kan spillets innebygde dialog ta over ved forbindelsesfeil. For en egen økt med kun lokal dialog kan du kjøre `./start.ps1 -Offline` fra PowerShell i spillmappen. Den økten bruker port 8875 og har egen nettleserlagring. Ved vanlig oppstart viser [forbruksoversikten](http://127.0.0.1:8874/health) antall svar og inn- og utgående tokens siden serveren sist startet.

## Prosjekt

Godot-prosjektet er **game/project.godot**. Nettleserbygget ligger i **docs/**. `build-web.ps1 -GodotPath <sti til Godot 4.7.2>` importerer ressursene og bygger spillpakken på nytt. Startfilen bruker Node.js 22 eller nyere. Dialogtestene kan kjøres med `node --test server/dialogue.test.mjs`.

Åpningen, gåtene og avslutningen er beskrevet i [spillmanuset](MANUS.md). Miljøer, nærbilder og portrettuttrykk ligger i **game/art/**. Illustrasjonene er laget med innebygd bildegenerering. De tre skapbildene følger kortlesingen, og den siste kjøkkenscenen viser plassen etter Mio. De egenkomponerte miljølydene ligger i **game/art/audio/**.
