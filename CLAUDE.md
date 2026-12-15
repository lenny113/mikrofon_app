# CLAUDE.md – Snorke-app (mikrofon_app)

App som tar opp lyd om natten og registrerer/analyserer snorking.

## Hvordan vi jobber
- Eieren skriver ikke kode selv. **Claude skriver all kode**, GitHub Copilot brukes som reviewer.
- All endring går via egen branch + pull request. Aldri push direkte til `main`.
- Én PR per feature eller fiks. Hold PR-er små (helst under ~400 linjer endret).
- PR-beskrivelsen skal forklare *hva* og *hvorfor* på enkel norsk, slik at eieren forstår endringen uten å lese koden.
- Når Copilot eller Claude har lagt igjen review-kommentarer: fiks dem, eller svar kort hvorfor ikke.

## Kodestandard
- Kode, variabelnavn og kommentarer i koden på engelsk. PR-tekst og issues på norsk.
- Skriv tester for ny logikk. Bygget (og testene når de finnes) skal være grønne før PR-en merges.
- Foretrekk enkle, lesbare løsninger fremfor smarte. Små filer og komponenter med ett ansvar.
- Nye features legges i egen mappe/modul, slik at det er lett å legge til flere senere.
- Ingen hemmeligheter (API-nøkler, tokens) i koden. Bruk miljøvariabler og `.env` (som er i `.gitignore`).

## Personvern (viktig for denne appen)
- Lydopptak er sensitive data. Lagre lokalt på enheten som standard.
- Ikke last opp lyd til noen server uten at det er en eksplisitt, godkjent feature.
- Be alltid om mikrofontillatelse på en tydelig måte, og forklar hvorfor.

## Teknologi
- **iPhone-app «Snorkelytter»** i Swift + SwiftUI, iOS 17+. SwiftData for lagring, Apples SoundAnalysis for snorkegjenkjenning (alt lokalt på telefonen).
- Xcode-prosjektet genereres fra `project.yml` med XcodeGen (`xcodegen generate`). `.xcodeproj` sjekkes ikke inn – endre `project.yml` i stedet.
- **Eieren har ingen Mac.** Appen bygges bare i GitHub Actions (`.github/workflows/build-ipa.yml`, macOS-runner), som lager en usignert `.ipa` som installeres med Sideloadly (se README).
- **En PR er ikke ferdig før «Bygg iPhone-app (.ipa)» er grønn.** Claude i GitHub Actions kjører på Linux og kan ikke bygge selv – les resultatet av build-jobben og fiks feil derfra.
- Struktur: `App/`, `Audio/` (opptak og lytting), `Detection/` (gjenkjenning bak `SoundClassifier`-protokollen – ny modell = ny implementasjon av protokollen), `Intents/` (Snarveier), `Models/`, `Views/`. Ny feature = ny fil/mappe der den hører hjemme.
- Tester: testmålet `SnorkelytterTests` (XCTest) kjøres på iPhone-simulator i build-jobben. Ren logikk (f.eks. `SnoreSegmenter`, `NightStats`, `ClipCleanupPolicy`, `LabelExport`) holdes fri for SwiftUI/SwiftData slik at den kan testes.
- Brukerteksten i appen er på norsk (bokmål).

## Review-kriterier (brukes når Claude reviewer)
Fokuser på, i denne rekkefølgen:
1. Bugs og ting som kan krasje appen
2. Sikkerhet og personvern (lydopptak!)
3. Manglende tester for ny logikk
4. Struktur som gjør det vanskelig å legge til features senere
Ikke kommenter ren smak/formatering som lint allerede tar.
