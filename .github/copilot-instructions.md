# Instruksjoner for GitHub Copilot

Dette er en snorke-app som tar opp lyd om natten og analyserer snorking.
Koden skrives av Claude. **Copilots hovedrolle i dette repoet er code review.**

## Når du reviewer en pull request
Fokuser på, i denne rekkefølgen:
1. Bugs, krasj og feil håndtering av feil/kanttilfeller
2. Sikkerhet og personvern – lydopptak er sensitive data og skal lagres lokalt som standard
3. Manglende eller svake tester for ny logikk
4. Struktur som gjør det vanskelig å legge til nye features

Regler:
- Skriv kommentarene på norsk, korte og konkrete, gjerne med forslag til endring.
- Ikke kommenter formatering eller smak som linteren allerede håndterer.
- Hvis alt ser bra ut, si det kort i stedet for å finne på småplukk.

## Kodestandard (samme som i CLAUDE.md)
- Kode og kommentarer i koden på engelsk.
- Tester for ny logikk. Små filer/komponenter med ett ansvar.
- Ingen hemmeligheter i koden.
