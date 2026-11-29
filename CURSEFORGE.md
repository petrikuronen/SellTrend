# CurseForge – checklista

Projektsida: https://www.curseforge.com/wow/addons/selltrend

Allt som ska klistras in ligger i mappen `curseforge\`. **Klistra in hela filen**, inget mer och inget mindre.

## Projektinställningar

| Fält på CurseForge | Värde |
|---|---|
| **Summary** | Hela `curseforge\summary.txt` (en rad, inget "Forever only -" framför) |
| **Description** | Välj format **Markdown**, klistra sedan in hela `curseforge\description.md` |
| **License** | **MIT** (inte "All Rights Reserved") |
| **Logo / Avatar** | `logo\logo-400.png` |
| **Flavor / Game version** | Forever, 1.60.1 |
| **Categories** | Auction & Economy, Bags & Inventory |

## Bilder (Gallery)

Ladda upp i den här ordningen:
1. `screenshots\01-main-window.png`
2. `screenshots\04-ah-analysis.png`
3. `screenshots\03-bag-tooltip.png`
4. `screenshots\05-item-tooltip.png`
5. `screenshots\02-ignored-items.png`

## Ny fil (Files → Upload File)

| Fält | Värde |
|---|---|
| **File** | Den nyaste i `releases\`, t.ex. `SellTrend-0.9.10.zip` |
| **Display name** | `SellTrend 0.9.10` |
| **Release type** | **Beta** (Alpha döljs på sidan och i appen) |
| **Game version** | Forever 1.60.1 |
| **Changelog** | De engelska raderna ("EN:") för versionen ur `ÄNDRINGAR - CHANGELOG.txt` |

## Kontrollera efteråt

Öppna projektsidan i ett privat webbläsarfönster:
- Beskrivningen visar rubriker och fetstil, inga `#` eller `**`.
- Ingen extra rubrik "Description" överst.
- License visar **MIT**.
- Under **Files** syns den nya versionen utan att "Show alpha files" är ikryssat.
