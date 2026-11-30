# KI-dialog for klasserommet

Godot-klienten på GitHub Pages bruker serveradressen i `docs/last-seen-config.js`. Ved første samtale åpner klassekoden en elevøkt. Saksboka, elevtekstene og en kortlivet øktnøkkel lagres på elevens enhet.

Workerens hemmeligheter er `OPENAI_API_KEY` og `CLASS_CODE`. D1-bindingen heter `DB`. Databasen lagrer økter, brukstall og kvitteringer for forespørsler. Spørsmål og svar går til OpenAI for hver samtaletur. Spillet sender med et utdrag fra elevens tidligere samtaler med samme figur.

Kjør `node --test cloud/worker.test.mjs server/dialogue.test.mjs` fra prosjektroten. For å bygge Workers-modulen kan du kjøre `esbuild cloud/worker.mjs --bundle --format=esm --platform=browser --target=es2022 --outfile=dist/server/index.js`. Sites-pakken bruker manifestet fra `cloud/.openai/` og migreringen fra `cloud/drizzle/`. Klassekoden deles av læreren med elevene.
