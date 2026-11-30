# Last Seen: Now

[Spill mysteriet i nettleseren](https://hrafnir.github.io/last-seen-now/).

Du og Iben leter etter vennen deres Mio. Velg engelsk eller norsk, snakk med vitner og fest spor i saksboka. Fremdrift og elevtekst lagres i nettleserprofilen. Under **Casebook → My writing** kan eleven laste ned teksten som TXT eller med utheving som HTML.

GitHub Pages-utgaven bruker spillets innebygde dialog og språktilbakemelding. Hele mysteriet kan gjennomføres der. Ingen API-nøkkel trengs for å spille på nett.

## Kjør på egen PC

Pakk ut hele arkivet. På Windows med Node.js 22 eller nyere starter du **Spill Last Seen Now.cmd**. Når lokalserveren har tilgang til en OpenAI-nøkkel, bruker den KI i de frie NPC-samtalene. Serveren leser nøkkelen lokalt. Se **LES MEG.md** for kontroller, eksport og lokal oppstart.

## Prosjekt og nettleserbygg

Åpne **game/project.godot** i Godot 4.7.2 for å redigere spillet. **docs/** inneholder det kjørbare nettleserbygget. Filene kan serveres sammen fra en statisk HTTPS-side. Se **docs/Godot-LICENSE.txt** og **game/art/fonts/SourceSans3-OFL.txt** for lisensene til motoren og skrifttypen.
