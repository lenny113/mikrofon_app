# Snorkelytter

En liten iPhone-app som lytter etter snorking om natten og tar opp korte klipp.
Om morgenen hører du gjennom klippene og svarer **«Er dette snorking?» – Ja / Nei / Noen andre**.

Laget for eget bruk: den legges ikke ut på App Store, men installeres rett på telefonen
fra en Windows-PC. Ingen Mac og ingen jailbreak trengs.

## Hva appen gjør

- **Start søvn**: mikrofonen slås på og appen lytter i bakgrunnen, også med låst skjerm.
- **Gjenkjenning på telefonen**: Apples innebygde lydgjenkjenning (SoundAnalysis) har en egen
  «snorking»-kategori. Alt skjer lokalt, ingenting sendes på nett.
- **Bare klipp lagres**: de siste 5 sekundene ligger hele tiden i minnet. Når snorking oppdages,
  lagres et klipp fra 5 sekunder før til 8 sekunder etter siste snork (maks 60 sek per klipp).
  Resten av natten blir aldri lagret.
- **Morgengjennomgang**: under «Netter» spiller du av hvert klipp og merker det.
  Svarene lagres og kan brukes senere (statistikk, eller å trene en egen modell).
- **Snarvei**: «Start søvn» og «Stopp søvn» finnes i Snarveier-appen og kan brukes i automasjoner.
- **Fortsetter etter avbrudd**: blir lyttingen avbrutt (samtale, alarm), prøver den å starte igjen av seg selv.

## Installere på iPhone fra Windows

Appen bygges automatisk på GitHub (de har Mac-maskiner vi får låne gratis). Du laster ned
den ferdige filen og legger den på telefonen med programmet **Sideloadly**.

### Engangsoppsett

1. **På PC-en**
   - Installer [iTunes](https://www.apple.com/itunes/) og [iCloud](https://support.apple.com/en-us/103232)
     **fra Apples nettside**, ikke fra Microsoft Store (Sideloadly krever det).
   - Installer [Sideloadly](https://sideloadly.io).
2. **På iPhonen**
   - Koble telefonen til PC-en med kabel og trykk «Stol på denne datamaskinen».
   - Slå på **Utviklermodus**: Innstillinger → Personvern og sikkerhet → Utviklermodus → på.
     Telefonen starter på nytt. (Valget dukker først opp etter at du har prøvd å installere en app,
     så gjør trinnet under først hvis du ikke ser det.)

### Hver gang du vil installere eller oppdatere

1. Gå til **Actions**-fanen i dette repoet på GitHub, velg siste grønne kjøring av
   «Bygg iPhone-app (.ipa)», og last ned **Snorkelytter-ipa** nederst på siden.
   Pakk ut zip-filen, så har du `Snorkelytter.ipa`.
2. Åpne Sideloadly, dra `Snorkelytter.ipa` inn i vinduet, skriv inn din Apple-ID og trykk **Start**.
   (Lag gjerne en egen gratis Apple-ID til dette.)
3. Første gang på telefonen: Innstillinger → Generelt → VPN og enhetsadministrasjon →
   trykk på Apple-ID-en din → **Stol på**.

### Viktig om gratis Apple-ID

- Appen **slutter å virke etter 7 dager** og må installeres på nytt (samme fremgangsmåte, dataene dine blir liggende).
  Sideloadly har en «auto-refresh»-funksjon som fornyer automatisk når PC og telefon er på samme Wi-Fi.
- Maks 3 slike apper samtidig.
- Vil du slippe dette senere: et betalt Apple Developer-medlemskap (ca. 1000 kr/år) gir 1 år
  per installasjon og TestFlight. Bygget er allerede satt opp slik at det er lett å bytte til.

## Bruke appen

1. Åpne appen og trykk **Start søvn**. Godta mikrofontilgang første gang.
2. Legg telefonen på nattbordet, gjerne på lading, og lås skjermen.
3. Om morgenen: trykk **Stopp**, gå til **Netter** og gå gjennom klippene.

### Starte automatisk om kvelden

Snarveier-appen har ikke en utløser for lydløs-bryteren, men disse fungerer fint:

- **Når Søvn-fokus slås på** (Snarveier → Automasjon → Ny → Fokus → Søvn → «Når den slås på»)
- **Når laderen kobles til** (gjerne kombinert med et tidsrom, f.eks. etter kl. 22)

Velg handlingen **Start søvn** fra Snorkelytter, og slå på «Kjør umiddelbart».
Lag gjerne en tilsvarende automasjon med **Stopp søvn** når fokuset slås av eller når
vekkerklokken stoppes.

iOS krever at appen åpnes et øyeblikk når mikrofonen slås på, så den vil dukke opp på
skjermen når automasjonen kjører. Deretter kan du låse telefonen.

## Strøm og personvern

- Mikrofonen er på hele natten, men lyden analyseres kun i minnet. Kun klipp rundt snorking havner på disk.
- Analysen kjøres uten overlapp mellom vinduene og med store lydbuffere, slik at prosessoren
  vekkes sjeldnere. Skjermen kan være av.
- Regn med noen prosent batteri i løpet av natten. Lading anbefales.
- Klippene ligger i appens egen mappe og slettes når du sletter en natt (sveip til venstre i «Netter»).
- iOS viser en oransje prikk når mikrofonen er i bruk, så du ser alltid når appen lytter.

## For utvikling

Prosjektet beskrives i `project.yml` og Xcode-prosjektet lages med [XcodeGen](https://github.com/yonaskolb/XcodeGen).
Har du en Mac en dag: `brew install xcodegen && xcodegen generate && open Snorkelytter.xcodeproj`.

```
Snorkelytter/
  App/         Oppstart
  Audio/       Mikrofon, klipp-opptak, avspilling, SleepController (styrer en natt)
  Detection/   Gjenkjenning: SnoreClassifier (protokoll), Apples klassifisering, SnoreSegmenter (når klipp starter/stopper)
  Models/      SwiftData-modeller: SleepSession (en natt), SnoreEvent (et klipp + ditt svar)
  Intents/     Snarveiene «Start søvn» / «Stopp søvn»
  Views/       Skjermene
```

Ideer som passer rett inn i denne strukturen:

- **Egen modell**: under Innstillinger → «Eksporter merkede klipp» får du en zip med lyden og
  `labels.csv`/`labels.json` (kolonnen `training_label` er klassen, f.eks. `snoring`, `not_snoring`,
  `snoring_other_person`). Den kan brukes til å trene en lydmodell (Create ML på Mac, eller i Python
  med coremltools uten Mac), som så kobles inn som en ny `SnoreClassifier`. Nye lydtyper legges til i
  `SoundCategory`.
- **Statistikk og grafer** over flere netter (Swift Charts), bygget på `SleepSession` og `SnoreEvent`.
- **Apple Health**: skriv søvnøkter til Helse.
- **Andre lyder** (prating i søvne, hosting): Apples klassifisering kjenner over 300 lyder.

GitHub Actions-filen ligger i `.github/workflows/build-ipa.yml`.
