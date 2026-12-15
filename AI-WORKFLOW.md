# AI-arbeidsflyt: Claude skriver, Copilot reviewer

## Engangsoppsett (må gjøres av deg)
1. **Claude GitHub App:** installer https://github.com/apps/claude på repoet `mikrofon_app`.
2. **Token:** kjør `claude setup-token` i terminalen på PC-en din. Kopier tokenet.
3. **Secret:** GitHub → repoet → Settings → Secrets and variables → Actions → New repository secret.
   Navn: `CLAUDE_CODE_OAUTH_TOKEN`, verdi: tokenet fra steg 2.
4. **Label:** Issues → Labels → New label → `claude-review`.
5. **Beskytt main:** Settings → Rules → New branch ruleset → target `main` →
   huk av "Require a pull request before merging".

## Hver gang du vil ha en ny feature
1. **Nytt issue** → velg malen "Ny feature" → beskriv med vanlige ord.
   Linjen `@claude implementer dette ...` gjør at Claude starter automatisk.
2. **Claude** bygger og lager en PR (eller jobb lokalt: `claude` i terminalen → "implementer issue #12 og lag en PR").
3. **Copilot reviewer:** i PR-en → Reviewers → velg Copilot.
   (Koster av de 200 AI-kredittene – gjør det på de viktige PR-ene.)
4. **Claude fikser:** kommenter i PR-en: `@claude fiks kommentarene fra Copilot`.
5. **Valgfritt – ekstra Claude-review:** sett label `claude-review` på PR-en.
6. **Du** tester appen, leser PR-beskrivelsen, og trykker Merge.

## Nyttige kommandoer i en PR/issue
- `@claude forklar hva denne PR-en gjør, enkelt`
- `@claude fiks kommentarene fra Copilot`
- `@claude testene feiler, finn ut hvorfor og fiks`

## Kvoter
- Claude Pro: alt Claude gjør (lokalt og i GitHub) bruker samme kvote. Når den er brukt opp, vent til den fornyes.
- Copilot Student: 200 AI-kreditter/mnd (≈ 2 USD). Bruk dem på review, ikke på å skrive kode.
- GitHub Actions-minutter: gratis for offentlige repoer.
