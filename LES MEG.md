# Last Seen: Now

Dobbeltklikk **Spill Last Seen Now.cmd** i denne mappen. Spillet åpnes i nettleseren på samme PC. Engelsk er valgt første gang. Velg **Norsk** på tittelskjermen eller bytt språk underveis.

## Spille

Skriv til Mio på kjøkkengulvet for å begynne. Du og Iben kan snakke med folk, undersøke illustrasjonene og bruke gjenstander. Klikk på et nummer i bildet eller på tilsvarende handling i sidefeltet. Når lupa er framme, kan du bruke mus eller piltaster og Enter. **Casebook** eller **N** åpner saksboka. **Escape** lukker den. Fremdriften lagres i nettleserprofilen.

## Elevenes tekster

**Language** viser hvordan hver samtalereplikk fikk poeng. I **Casebook → My writing** kan eleven skrive egne notater og laste ned hele loggen. Tekstfilen markerer elevens ord med **STUDENT** og dobbel stjerne. HTML-eksporten uthever dem med fet skrift og farge. Eleven kan spille igjen og velge om tidligere spor og notater skal være tilgjengelige.

## Dialog og forbruk

Lokalserveren leser den godkjente Brookmere-nøkkelen på PC-en. KI-en får elevens replikk, et relevant utdrag av samtalen med samme person og fakta personen kjenner til. Kritiske vitneopplysninger er skrevet på forhånd. Vanskelige formuleringer kan åpne samme spor som korrekt engelsk.

Når en KI-forespørsel feiler, tar spillets lokale dialog over. For en egen økt med kun lokal dialog kan du kjøre `./start.ps1 -Offline` fra PowerShell i spillmappen. Den økten bruker port 8875 og har egen nettleserlagring. Ved vanlig oppstart viser [forbruksoversikten](http://127.0.0.1:8874/health) antall svar og inn- og utgående tokens siden serveren sist startet.

## Prosjekt

Godot-prosjektet er **game/project.godot**. Nettleserbygget ligger i **docs/**. `build-web.ps1 -GodotPath <sti til Godot 4.7.2>` importerer ressursene og bygger spillpakken på nytt. Startfilen bruker Node.js 22 eller nyere. Dialogtestene kan kjøres med `node --test server/dialogue.test.mjs`.

Miljøer, nærbilder og tre portrettuttrykk per person ligger i **game/art/**. Illustrasjonene er laget med innebygd bildegenerering. Åpningen viser Mio som reparerer den gule jakka, de tre skapbildene følger kortlesingen, og skumring blir til dagslys idet porten åpner seg. Den siste kjøkkenscenen viser plassen etter Mio. De egenkomponerte miljølydene ligger i **game/art/audio/**.
