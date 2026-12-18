# Plan: fra merkede klipp til egen lydmodell

Målet er en lydmodell som kjenner igjen **dine** lyder (din snorking, prating, hoste,
partnerens snorking, støy) bedre enn Apples generelle modell. Planen har fire steg.
Steg 1 og 2 kan du gjøre nå. Steg 3 og 4 gjør vi når du har nok klipp.

> **Personvern:** lydklippene er sensitive. Legg dem **aldri** i dette GitHub-repoet (det er
> offentlig). Hold dem på telefonen og PC-en, eller i din egen iCloud.

---

## Steg 1: Samle og merke klipp (på telefonen, noen netter)

1. **Innstillinger → Lytt etter**: velg hvilke lyder appen skal ta opp klipp av
   (snorking, prating, hoste).
2. **Innstillinger → Lagring**: skru **av** «Slett «Nei»-klipp automatisk» mens du samler.
   «Nei»-klippene (støy, dyner, bil utenfor) er like viktige for treningen som snorkingen,
   fordi modellen må lære hva som *ikke* er snorking.
3. Hver morgen: svar på klippene.
   - **Ja**: det var lyden appen trodde.
   - **Nei**: velg hva det egentlig var (snorking, prating, hoste eller «Støy / annet»).
   - **Noen andre**: riktig lyd, men ikke deg (f.eks. partneren som snorker).

**Hvor mye trengs?** Til en første test holder rundt 30 klipp per lydtype. For en modell
som er bedre enn Apples bør du ha 100 eller flere per lydtype. Med 10–30 klipp per natt
betyr det omtrent 1–3 uker.

---

## Steg 2: Få klippene over til PC-en

Trykk først **Innstillinger → Eksporter merkede klipp**. Appen lager en zip-fil og lagrer
den på telefonen (Filer-appen → På min iPhone → Snorkelytter). Velg så én av måtene under.

### A. Med kabel (anbefalt, ingenting går via nettet)

1. Installer **Apple Devices** fra Microsoft Store (eller bruk iTunes, som du allerede har for Sideloadly).
2. Koble til iPhonen med kabel og åpne Apple Devices (eller iTunes).
3. Velg iPhonen → **Filer** (i iTunes: **Fildeling**) → **Snorkelytter**.
4. Dra zip-filen over til en mappe på PC-en, for eksempel `C:\snorkedata\`.

### B. Med iCloud Drive (enklest hvis du ikke har kabel for hånden)

1. Etter eksporten åpnes delingsarket. Velg **Arkiver i Filer** → **iCloud Drive**.
2. På PC-en: åpne **iCloud Drive** i Filutforsker. iCloud for Windows er allerede installert
   for Sideloadly, men du må slå på iCloud Drive i iCloud-appen.
3. Kopier zip-filen til `C:\snorkedata\`.

Lyden går da via Apples sky. Slå på «Avansert databeskyttelse» i iCloud hvis du vil ha
ende-til-ende-kryptering.

### C. Over Wi-Fi med LocalSend (gratis, ingen sky)

1. Installer [LocalSend](https://localsend.org) på både iPhone og PC.
2. Etter eksporten: velg **LocalSend** i delingsarket og send til PC-en.

### Hva er i zip-filen?

```
Snorkelytter-eksport-2026-12-20/
  labels.csv            én linje per klipp
  labels.json           det samme som JSON
  audio/
    snoring/            dine snorkeklipp
    snoring_other_person/
    talking/
    cough/
    noise/
    not_snoring/        «Nei» uten valgt lydtype
```

Kolonnen `training_label` i `labels.csv` er klassen. Mappene under `audio/` har samme navn,
som er formatet både Create ML og de fleste Python-verktøy forventer.

Eksporter gjerne på nytt med jevne mellomrom. Hver eksport inneholder *alle* merkede klipp
som fortsatt har lyd, så den nyeste zip-filen er alltid komplett.

---

## Steg 3: Trene modellen

Det finnes to veier. Vi velger når du har dataene.

### Vei 1: Python på Windows (ingen Mac)

1. Installer Python 3.11 og kjør `pip install tensorflow tensorflow-hub librosa scikit-learn coremltools`.
2. Et skript (vi lager det i en egen PR) gjør dette:
   - leser `labels.csv` og lydfilene,
   - gjør hvert klipp om til «lydfingeravtrykk» med Googles ferdigtrente modell YAMNet,
   - trener en liten klassifiserer på toppen, med dine klasser,
   - skriver ut hvor treffsikker den er per lydtype, sammenlignet med Apples modell,
   - konverterer resultatet til Core ML (`Snorkemodell.mlmodel`) med Apples `coremltools`.
3. Trening på noen hundre klipp tar bare minutter på en vanlig PC. Du trenger ikke grafikkort.

### Vei 2: Create ML på en Mac (hvis du får låne en)

1. Åpne Create ML → **Sound Classification**.
2. Dra mappen `audio/` inn som treningsdata. Create ML deler selv opp i trening og test.
3. Trykk **Train** og eksporter `.mlmodel`-filen.

Dette er den enkleste veien. En Mac kan også leies per time i skyen.

---

## Steg 4: Bruke modellen i appen

Appen er bygget for dette. Gjenkjenningen ligger bak protokollen `SoundClassifier`
(`Snorkelytter/Detection/`).

1. Ny klasse `CustomModelClassifier` som bruker `SNClassifySoundRequest(mlModel:)` med din modell.
2. Modellfilen kan importeres i appen fra Filer, så den slipper å ligge i det offentlige repoet.
3. En bryter i Innstillinger: «Apples modell» eller «Min modell».
4. Fortsett å svare på klipp hver morgen. Da får du mer treningsdata, og kan trene en ny,
   bedre versjon av og til. Slik blir appen bedre over tid.

---

## Videre ideer

- **Flere lydtyper**: legg til i `SoundCategory.swift` (`Snorkelytter/Models/`). Apples modell
  kjenner over 300 lyder, og egne kategorier kan merkes for hånd med en gang.
- **Garmin**: Garmin Connect kan dele søvn med Apple Helse. Appen kan lese søvnfaser og puls
  derfra og sammenligne med snorkingen.
