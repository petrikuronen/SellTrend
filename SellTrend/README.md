# SellTrend

CurseForge: https://www.curseforge.com/wow/addons/selltrend

> **Endast WoW Forever.** Standardspråket är **svenska**. Byt till engelska under
> **Options → AddOns → SellTrend**, eller skriv `/selltrend lang en`.
>
> **WoW Forever only.** The default language is **Swedish**. Switch to English under
> **Options → AddOns → SellTrend**, or type `/selltrend lang en`.

WoW-addon som loggar dina AH-försäljningar och visar:

- **Försäljningshistorik** per föremål: uppskattat pris, senaste pris och trend i procent.
- **Trendgraf** över pris/st för det valda föremålet. Håll musen över en punkt för att se datum och belopp.
- **Gråa föremål** i väskorna: totalt handlarvärde.
- **Bevakade föremål**: dra in föremål i rutan. De värderas efter dina tidigare försäljningar (median av de 5 senaste, efter 5 % AH-avgift).
- **Summor**: gråa + bevakade = totalt.
- **Tooltip**: alla föremål du har sålt visar senaste och uppskattat pris.

## Installation

1. Kopiera mappen `SellTrend` till
   `World of Warcraft\_forever_\Interface\AddOns\`
   (det ska bli `AddOns\SellTrend\SellTrend.toc`).
2. Starta spelet. Kryssa i "Load out of date AddOns" om det behövs.
3. Skriv `/selltrend` eller klicka på SellTrend i addon-menyn vid minikartan.

## Användning

| Kommando / åtgärd | Funktion |
|---|---|
| `/selltrend` | Öppna/stäng fönstret (finns även i addon-menyn vid minikartan och som knapp vid AH/brevlådan) |
| `/sl` | Genväg till `/selltrend`, om inget annat addon redan använder `/sl` |
| Alt-klick på föremål | Bevaka föremålet (i AH, väskan eller en chattlänk) medan SellTrend-fönstret är öppet |
| `/selltrend add [föremål]` | Bevaka (shift-klicka föremålet in i chatten) |
| `/selltrend del [föremål]` | Sluta bevaka |
| `/selltrend auto` | Växla auto-bevakning av sålda föremål |
| `/selltrend reset` | Nollställ räknaren för sålt |
| `/selltrend options` | Öppna inställningarna (även knappen *Inställningar* i fönstret och Options → AddOns → SellTrend): språk, logg i chatten, auto-bevakning, minikartknapp, storlek på fönstret och AH-panelen |
| `/selltrend minimap` | Visa/dölj den runda knappen vid minikartan (av som standard, dra den för att flytta) |
| `/selltrend claim` | Koppla äldre försäljningar utan karaktär till den inloggade karaktären |
| Knappen *Karaktärer* | Välj vilka karaktärer (samma realm och faction) som räknas ihop i väskans tooltip |
| Ctrl+Alt-klick, eller Ctrl + dra in i rutan | Ignorera föremålet i väskvärdet (mana, skinning-kniv, utbytesgear...) |
| `/selltrend ignore [föremål]` / `/selltrend unignore [föremål]` | Ignorera / räkna igen |
| Knappen *Ignorerade (N)* | Visa ignorerade föremål i listan; högerklick tar bort |
| `/selltrend lang en` / `/selltrend lang sv` | Byt språk till engelska/svenska (även under Inställningar) |
| Klick på rad | Visa trendgraf |
| Shift-klick på historikrad | Lägg till i bevakning |
| Högerklick på bevakad rad | Sluta bevaka |
| Ctrl-högerklick på historikrad | Radera föremålets historik |

## Intäkter och värde i väskorna

- **Sålt idag / sedan nollställning**: AH-försäljningar (efter avgift) och allt du säljer till handlare.
  **Depositionen** du betalade när du lade upp auktionen kommer tillbaka i samma brev, men räknas inte
  som förtjänst eftersom det var dina egna pengar. Därför kan WoW:s "You gained" vara högre än SellTrends summa.
  Chattraden för varje försäljning visar depositionen separat, t.ex. `fick 21s 71c (+1s 20c deposition tillbaka)`.
  Visas längst ner i fönstret. Knappen *Nollställ* eller `/selltrend reset` startar om räknaren; "idag" nollas av sig själv vid midnatt.
- **Tooltip på ryggsäcken och pengarna** i väskan: gråa föremål, övriga föremål till handlarpris,
  bevakade föremål till uppskattat AH-pris, totalt värde, och vad du sålt idag.
- Handlarförsäljning räknas som pengar som ökar medan en handlare är öppen. Köper du tillbaka något räknas det inte bort.

## AH eller handlare?

SellTrend räknar ut vad ett föremål **förväntas** ge på AH: priset efter 5 % avgift, gånger hur ofta det faktiskt
säljs för dig (dina senaste 10 upplägg), minus depositionen du förlorar varje gång det går ut. Föremålets tooltip
och AH-panelen visar då **Sälj till handlare** eller **AH lönar sig bättre**. Bevakade föremål som lönar sig bättre hos handlaren
får ett orange **V** i listan och räknas till handlarpris i väskvärdet. Det krävs minst 3 upplägg för en bedömning.

## Farm-session

Tryck **Nollställ** innan du börjar farma. Den nedersta raden i fönstret visar sedan sessionens tid, vad du har sålt,
hur mycket väskvärdet har ökat, summan och **guld per timme**. En kort version visas i väskans tooltip. Tiden räknas
bara medan du är inloggad. Väskvärdet sjunker om du köper saker, lägger något i banken, gör av med förbrukningsvaror
eller lägger upp på AH (tills det säljs), så timvärdet kan bli något för lågt.

## Flera karaktärer

- Varje försäljning sparas med vilken karaktär som sålde den. Historiken och "sålt idag / sedan nollställning"
  visar den karaktär du är inloggad på. Uppskattat pris och trend bygger på alla dina karaktärers försäljningar.
- Nya karaktärer läggs till automatiskt när du loggar in. Under knappen **Karaktärer** bockar du i vilka som
  ska räknas ihop. De ihopslagna summorna visas på en egen rad i väskans tooltip.
- Bockarna är **per karaktär** och inga är valda från början. Din main kan räkna med en alt utan att alten
  räknar med din main.
- Bara karaktärer på **samma realm och faction** räknas ihop, eftersom pengar inte kan flyttas mellan dem.
- Panelen visar också hur mycket **guld** varje karaktär har, och en summa för de ibockade. Andra karaktärer
  visar beloppet från när du senast var inloggad på dem. Väskans tooltip visar pengarna på den inloggade karaktären.
- Försäljningar från innan den här funktionen fanns saknar karaktär. Kör `/selltrend claim` på den karaktär som
  sålde dem, så kopplas de (och de gamla räknarna) dit.

## AH-analys

Sök i auktionshuset och **klicka på föremålet** så att alla auktioner för det listas. Då visas en panel till höger om AH-fönstret med:

- **Lägst/st**: billigaste buyout.
- **Troligt/st**: priset där de billigaste 20 % av alla listade exemplar är passerade.
  Det gör att några få billiga auktioner inte drar ned priset. Är färre än 5 st listade används lägsta priset.
- **Ditt senaste / Din median**: dina egna försäljningar, plus hur mycket det troliga AH-priset skiljer sig från dem.

Dina egna auktioner räknas inte som konkurrens. Panelens storlek ändras med **-** och **+** uppe till höger,
eller under Inställningar. Finns det flera sidor med resultat
blir analysen säkrare om du bläddrar igenom dem. Senaste AH-priset sparas och visas i tooltip.
Bevakade föremål utan egen försäljning värderas med AH-priset (markerat med `*`).

## Utgångna auktioner

"Auction expired"-brev loggas också när du öppnar brevlådan. När du lägger upp en
auktion sparar SellTrend ditt listpris, så att en utgången auktion vet vad den var listad för.

- Historiken visar t.ex. `Linen Cloth (3 utg.)`.
- Grafen visar sålda som gula punkter (sammanbundna) och utgångna som röda.
- Tooltip och AH-panelen visar hur stor andel som såldes och vad den senaste utgångna låg på.

Auktioner som lades upp innan den här versionen installerades saknar listpris.

## Hur det fungerar

Försäljningar läses från "Auction successful"-breven när du **öppnar brevlådan**.
Brev som redan är registrerade räknas inte igen, även om du öppnar brevlådan flera gånger.
Försäljningar från innan addonet installerades kommer bara med om breven
fortfarande ligger kvar i brevlådan (de ligger i 30 dagar).

Data sparas i `WTF\Account\<konto>\SavedVariables\SellTrend.lua`.

## Licens / License

MIT, se filen `LICENSE`. / MIT, see the `LICENSE` file.
