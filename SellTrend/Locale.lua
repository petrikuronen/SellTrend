-- SellTrend - språk. Svenska är grundspråket (nycklarna nedan), engelska översätts här.
-- Byt med /selltrend lang en|sv eller knappen uppe till höger i fönstret.

local ADDON, ns = ...

local EN = {
  -- Core: chatt
  ["Räknaren är nollställd."] = "Counter reset.",
  ["Bevakar "] = "Watching ",
  ["Såld: %s%dx %s, fick %s"] = "Sold: %s%dx %s, received %s",
  ["%d ny försäljning registrerad."] = "%d new sale recorded.",
  ["%d nya försäljningar registrerade."] = "%d new sales recorded.",
  ["Sålt idag: "] = "Sold today: ",
  ["  |  sedan nollställning: "] = "  |  since reset: ",
  ["%d utgången auktion registrerad."] = "%d expired auction recorded.",
  ["%d utgångna auktioner registrerade."] = "%d expired auctions recorded.",
  ["version %s laddad"] = "version %s loaded",
  [" (med AH-analys)"] = " (with AH analysis)",
  ["(AH-analys saknas - starta om spelet)"] = "(AH analysis missing - restart the game)",
  [". /selltrend öppnar."] = ". /selltrend opens it.",
  ["Klicka för att öppna/stänga"] = "Click to open/close",
  ["Använd: /selltrend add [shift-klicka föremål]"] = "Usage: /selltrend add [shift-click item]",
  ["Slutade bevaka "] = "Stopped watching ",
  ["Auto-bevakning av sålda föremål: "] = "Auto-watch sold items: ",
  ["PÅ"] = "ON",
  ["AV"] = "OFF",
  ["ja"] = "yes",
  ["nej"] = "no",
  ["Diagnostik"] = "Diagnostics",
  ["AH-analys laddad: "] = "AH analysis loaded: ",
  ["/selltrend - öppna/stäng fönstret"] = "/selltrend - open/close the window",
  ["/selltrend add [föremål] - bevaka, /selltrend del [föremål] - sluta bevaka"] = "/selltrend add [item] - watch, /selltrend del [item] - stop watching",
  ["/selltrend auto - växla auto-bevakning av sålda föremål"] = "/selltrend auto - toggle auto-watch of sold items",
  ["/selltrend reset - nollställ räknaren för sålt"] = "/selltrend reset - reset the sold counter",
  ["/selltrend lang en|sv - byt språk"] = "/selltrend lang en|sv - change language",

  -- Core: tooltips
  ["Senast såld (st)"] = "Last sold (each)",
  ["Uppskattat pris (st)"] = "Estimated price (each)",
  ["Sålda / utgångna"] = "Sold / expired",
  ["%d / |cffff5050%d|r  (%d%% sålda)"] = "%d / |cffff5050%d|r  (%d%% sold)",
  ["Senast utgången, listad för (st)"] = "Last expired, listed at (each)",
  ["AH troligt (st), "] = "AH likely (each), ",
  ["SellTrend - värde i väskorna"] = "SellTrend - bag value",
  ["Gråa föremål (%d st)"] = "Gray items (%d)",
  ["Övriga, handlarpris (%d st)"] = "Other, vendor price (%d)",
  ["Bevakade, uppskattat AH (%d st)"] = "Watched, estimated AH (%d)",
  ["Totalt"] = "Total",
  ["Sålt idag (AH + handlare)"] = "Sold today (AH + vendor)",
  ["Sålt sedan "] = "Sold since ",
  ["Laddar föremålsdata... håll musen här igen."] = "Loading item data... hover again.",
  ["Pengar"] = "Money",
  ["Ryggsäck"] = "Backpack",

  -- UI
  ["Klick: visa trend  ·  Shift-klick: bevaka  ·  Ctrl-högerklick: radera historik"] =
    "Click: show trend  ·  Shift-click: watch  ·  Ctrl-right-click: delete history",
  ["Klick: visa trend  ·  Högerklick: sluta bevaka"] = "Click: show trend  ·  Right-click: stop watching",
  ["Hittar inte föremålet - dra in det i rutan istället."] = "Item not found - drag it into the slot instead.",
  ["Fel:"] = "Error:",
  ["Fel vid uppdatering:"] = "Error while updating:",
  ["Fel när fönstret byggdes:"] = "Error while building the window:",
  ["Såld"] = "Sold",
  ["Pris/st"] = "Price/each",
  ["Utgången - såldes inte"] = "Expired - did not sell",
  ["Listad för/st"] = "Listed at/each",
  ["Antal"] = "Count",
  ["Fick (efter avgift)"] = "Received (after cut)",
  ["Klicka på ett föremål för att se pristrenden"] = "Click an item to see its price trend",
  ["%s - %d utgångna, listpris okänt"] = "%s - %d expired, list price unknown",
  ["%s - ingen försäljning loggad än"] = "%s - no sales logged yet",
  ["%s  |cffaaaaaa(%d sålda, |cffff5050%d utgångna|cffaaaaaa)|r  %s"] = "%s  |cffaaaaaa(%d sold, |cffff5050%d expired|cffaaaaaa)|r  %s",
  ["försäljningar & värde"] = "sales & value",
  ["Försäljningshistorik"] = "Sales history",
  ["Föremål"] = "Item",
  ["Uppskattat/st"] = "Estimate/ea",
  ["Senast/st"] = "Last/ea",
  ["Trend"] = "Trend",
  ["Bevakade föremål"] = "Watched items",
  ["Dra hit ett föremål"] = "Drop an item here",
  ["Föremålet läggs till i bevakningen och värderas efter dina tidigare försäljningar."] =
    "The item is added to your watchlist and valued from your past sales.",
  ["Dra hit ett föremål eller Alt-klicka det i AH/väskan.\nHåll även Ctrl för att ignorera det i väskvärdet."] =
    "Drop an item here or Alt-click it in the AH/bags.\nAlso hold Ctrl to ignore it in the bag value.",
  ["Håll Ctrl när du släpper för att ignorera föremålet i väskvärdet istället."] =
    "Hold Ctrl when dropping to ignore the item in the bag value instead.",
  ["Dra hit ett föremål eller Alt-klicka det i AH/väskan\nför att ignorera det i väskvärdet."] =
    "Drop an item here or Alt-click it in the AH/bags\nto ignore it in the bag value.",
  ["Föremålet ignoreras i väskvärdet."] = "The item is ignored in the bag value.",
  ["Ignorerade (%d st)"] = "Ignored (%d)",
  ["räknas inte"] = "not counted",
  ["Grå"] = "Gray",
  ["Övriga"] = "Other",
  ["Bevakad"] = "Watched",
  ["Ignorerad"] = "Ignored",
  ["Laddas"] = "Loading",
  ["Föremål i väskorna (antal = st, inte stackar):"] = "Items in your bags (count = items, not stacks):",
  ["Summa: %d st = %d grå + %d övriga + %d bevakade + %d ignorerade + %d laddas"] =
    "Total: %d = %d gray + %d other + %d watched + %d ignored + %d loading",
  ["/selltrend bags - lista föremålen i väskorna och vilken kategori de räknas i"] =
    "/selltrend bags - list the items in your bags and which category they count in",
  ["Ungefärlig tid: när brevet hämtades (du var inte inloggad när det hände)."] =
    "Approximate time: when the mail was collected (you were not online when it happened).",
  ["/sl fungerar som genväg till /selltrend."] = "/sl works as a shortcut for /selltrend.",
  [" (+%s deposition tillbaka)"] = " (+%s deposit back)",
  ["Alliansen"] = "Alliance",
  ["Horden"] = "Horde",
  ["%d äldre försäljningar saknar karaktär och visas på alla karaktärer. Kör /selltrend claim på den karaktär som sålde dem."] =
    "%d older sales have no character and show on all characters. Run /selltrend claim on the character that sold them.",
  ["Inget att koppla - allt har redan en karaktär."] = "Nothing to claim - everything already has a character.",
  ["%d försäljningar och utgångna auktioner kopplade till %s."] = "%d sales and expired auctions assigned to %s.",
  ["/selltrend claim - koppla äldre försäljningar till den här karaktären"] =
    "/selltrend claim - assign older sales to this character",
  ["Valda karaktärer, %s (%d st)"] = "Selected characters, %s (%d)",
  ["  Sålt idag"] = "  Sold today",
  ["  Sålt sedan nollställning"] = "  Sold since reset",
  ["Karaktärer"] = "Characters",
  ["(du)"] = "(you)",
  ["Pengar på karaktären"] = "Money on this character",
  ["Totalt ibockade"] = "Total checked",
  ["Knapp vid minikartan"] = "Minimap button",
  ["Storlek på AH-panelen"] = "Size of the AH panel",
  ["Storlek"] = "Size",
  ["Huvudfönstret"] = "Main window",
  ["AH-panelen"] = "AH panel",
  ["Texter och allt annat i SellTrend-fönstret."] = "Text and everything else in the SellTrend window.",
  ["Panelen till höger om auktionshuset. Går också att ändra med - och + i panelen."] =
    "The panel to the right of the auction house. Can also be changed with - and + in the panel.",
  ["Knapp vid minikartan: "] = "Minimap button: ",
  ["Klicka för att öppna. Dra för att flytta."] = "Click to open. Drag to move.",
  ["Inställningar"] = "Settings",
  ["Förväntat på AH (st), säljs %d av %d"] = "Expected on AH (ea), sells %d of %d",
  ["Sälj till handlare"] = "Sell to vendor",
  ["AH lönar sig bättre än handlare"] = "AH pays better than vendor",
  ["  |cffff9933V|r = går ut för ofta, lönar sig bättre hos handlaren och räknas till handlarpris."] =
    "  |cffff9933V|r = expires too often, pays better at a vendor and counts at vendor price.",
  ["Räknaren är nollställd. En ny farm-session har startat."] = "Counter reset. A new farm session has started.",
  ["Session %s"] = "Session %s",
  ["/h"] = "/h",
  ["Farm-session"] = "Farm session",
  ["Session %s:  |cffffffffsålt %s  +  väskvärde %s|r  =  %s   %s"] =
    "Session %s:  |cffffffffsold %s  +  bag value %s|r  =  %s   %s",
  ["(timvärde efter 5 min)"] = "(per hour after 5 min)",
  ["Tryck Nollställ för att starta en farm-session med guld per timme."] =
    "Press Reset to start a farm session with gold per hour.",
  ["Startar när du trycker Nollställ. Räknar det du har sålt plus hur mycket väskvärdet har ökat, och delar med tiden du har varit inloggad."] =
    "Starts when you press Reset. Adds up what you have sold plus how much your bag value has grown, and divides by the time you have been logged in.",
  ["Väskvärdet sjunker om du köper saker, lägger något i banken, gör av med mana o.d. eller lägger upp på AH (tills det säljs). Då blir timvärdet för lågt."] =
    "The bag value drops if you buy things, put something in the bank, use up mana and the like, or post on the AH (until it sells). The hourly rate will then be too low.",
  ["Språk"] = "Language",
  ["Allmänt"] = "General",
  ["Version "] = "Version ",
  ["Öppna SellTrend"] = "Open SellTrend",
  ["Gäller alla texter i SellTrend, även meddelanden i chatten."] =
    "Applies to all SellTrend texts, including chat messages.",
  ["Meddelanden om sålda och utgångna auktioner, bevakningar m.m. Fel och svar på kommandon visas alltid."] =
    "Messages about sold and expired auctions, watching etc. Errors and command replies always show.",
  ["Föremål du säljer på AH läggs till i bevakningslistan och värderas till uppskattat AH-pris i väskorna."] =
    "Items you sell on the AH are added to the watchlist and valued at estimated AH price in your bags.",
  ["Rund knapp vid minikartan. Klicka för att öppna SellTrend, dra för att flytta den längs kanten."] =
    "Round button by the minimap. Click to open SellTrend, drag to move it along the edge.",
  ["Inställningarna finns under Options -> AddOns -> SellTrend."] = "Settings are under Options -> AddOns -> SellTrend.",
  ["/selltrend options - inställningar (språk, chatt, minikarta...)"] = "/selltrend options - settings (language, chat, minimap...)",
  ["/selltrend minimap - visa/dölj knappen vid minikartan"] = "/selltrend minimap - show/hide the minimap button",
  ["Inloggad nu"] = "Logged in now",
  ["Pengar från senast inloggad: %s"] = "Money as of last login: %s",
  ["Inte inloggad sedan uppdateringen, pengar saknas."] = "Not logged in since the update, money unknown.",
  ["Bockarna gäller bara den karaktär du är inloggad på. Bockade karaktärer på samma realm och faction räknas ihop i väskans tooltip. Pengar kan inte flyttas till andra realms eller den andra factionen, så de räknas aldrig ihop."] =
    "The checkboxes only apply to the character you are logged in on. Checked characters on the same realm and faction are added up in the bag tooltip. Money cannot be moved to other realms or the other faction, so those are never added up.",
  ["Logg i chatten"] = "Log in chat",
  ["Meddelanden i chatten: "] = "Chat messages: ",
  ["/selltrend chat - växla meddelanden i chatten"] = "/selltrend chat - toggle chat messages",
  ["Ignorerar "] = "Ignoring ",
  ["Slutade ignorera "] = "Stopped ignoring ",
  ["Ignorerade föremål"] = "Ignored items",
  ["Ignorerade (%d)"] = "Ignored (%d)",
  ["Visa bevakade"] = "Show watched",
  ["Handlare/st"] = "Vendor/ea",
  ["Högerklick: sluta ignorera"] = "Right-click: stop ignoring",
  ["Inga ignorerade föremål.\nHåll Ctrl och dra in något i rutan,\neller Ctrl+Alt-klicka ett föremål."] =
    "No ignored items.\nHold Ctrl and drop something in the slot,\nor Ctrl+Alt-click an item.",
  ["Ignoreras i väskvärdet (SellTrend)"] = "Ignored in bag value (SellTrend)",
  ["%d st ignorerade räknas inte."] = "%d ignored not counted.",
  ["Använd: /selltrend ignore [shift-klicka föremål]"] = "Usage: /selltrend ignore [shift-click item]",
  ["/selltrend ignore [föremål] - räkna inte i väskvärdet, /selltrend unignore [föremål] - räkna igen"] =
    "/selltrend ignore [item] - exclude from bag value, /selltrend unignore [item] - include again",
  ["Bevaka sålda föremål automatiskt"] = "Watch sold items automatically",
  ["Värde"] = "Value",
  ["Värde i väskorna"] = "Bag value",
  ["Nollställ"] = "Reset",
  ["Radera all försäljningshistorik för %s?"] = "Delete all sales history for %s?",
  [" |cffff5050(%d utg.)|r"] = " |cffff5050(%d exp.)|r",
  ["Inga försäljningar än.\nÖppna brevlådan när du har sålt något på AH."] =
    "No sales yet.\nOpen your mailbox after selling something on the AH.",
  ["Inga bevakade föremål.\nDra in något i rutan ovanför."] = "No watched items.\nDrag something into the slot above.",
  ["|cff9d9d9dGråa föremål|r (%d st)"] = "|cff9d9d9dGray items|r (%d)",
  ["|cff66ccffBevakade|r, uppskattat AH (%d st)"] = "|cff66ccffWatched|r, estimated AH (%d)",
  ["AH-värde efter 5%% avgift = median av de %d senaste försäljningarna. * = AH-pris (ingen egen försäljning än). Bevakade utan prisdata räknas som handlarpris."] =
    "AH value after 5%% cut = median of the last %d sales. * = AH price (no own sale yet). Watched items without price data count at vendor price.",
  ["  (Laddar föremålsdata...)"] = "  (Loading item data...)",
  ["Sålt sedan %s:  |cffffffffAH %s   Handlare %s|r   =  %s"] = "Sold since %s:  |cffffffffAH %s   Vendor %s|r   =  %s",
  ["Sålt idag:  |cffffffffAH %s   Handlare %s|r   =  %s"] = "Sold today:  |cffffffffAH %s   Vendor %s|r   =  %s",
  ["Byt språk"] = "Change language",

  -- AH-panelen
  ["SellTrend - AH-analys"] = "SellTrend - AH analysis",
  ["Listat: %d st i %d auktioner%s"] = "Listed: %d in %d auctions%s",
  [" |cffaaaaaa(+%d st dina)|r"] = " |cffaaaaaa(+%d yours)|r",
  ["Lägst/st: "] = "Lowest/ea: ",
  [" |cffaaaaaa(%d st under troligt)|r"] = " |cffaaaaaa(%d below likely)|r",
  ["Troligt/st: "] = "Likely/ea: ",
  ["Ditt senaste/st: "] = "Your last/ea: ",
  ["Din median/st: "] = "Your median/ea: ",
  ["Ingen egen försäljning loggad än"] = "No own sale logged yet",
  ["Utgått %d ggr"] = "Expired %d times",
  [" (%d%% sålda)"] = " (%d%% sold)",
  [", senast listad för "] = ", last listed at ",
  ["Senaste utgångna låg över troligt pris nu."] = "Last expired listing is above the likely price now.",
  ["Har sett %d av %d auktioner - bläddra\ngenom sidorna för en säkrare analys."] =
    "Seen %d of %d auctions - page through\nthe results for a better analysis.",
  ["Alla auktioner är inte inladdade - scrolla ner\ni listan för en säkrare analys."] =
    "Not all auctions are loaded - scroll down\nthe list for a better analysis.",
  ["Procent = troligt AH-pris jämfört med ditt pris."] = "Percent = likely AH price compared with your price.",
}

function ns.Lang()
  local l = ns.db and ns.db.settings and ns.db.settings.lang
  return (l == "en") and "en" or "sv"
end

-- L["svensk text"] ger texten på valt språk (slås upp varje gång, så bytet syns direkt)
ns.L = setmetatable({}, { __index = function(_, k)
  if ns.Lang() == "en" then return EN[k] or k end
  return k
end })

-- Språken som går att välja under Inställningar (namnet på sitt eget språk)
ns.LANGS = {
  { code = "sv", name = "Svenska" },
  { code = "en", name = "English" },
}

function ns.SetLang(l, quiet)
  if not ns.db then return end
  ns.db.settings.lang = (l == "en") and "en" or "sv"
  if not quiet then ns.Print(ns.db.settings.lang == "en" and "Language: English" or "Språk: svenska") end
  if ns.ApplyLang then ns.ApplyLang() end
end
