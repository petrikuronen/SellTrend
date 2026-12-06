-- SellTrend - Core
-- Loggar sålda auktioner (via "Auction successful"-fakturorna i brevlådan),
-- räknar värdet av gråa föremål och bevakade föremål i väskorna.

local ADDON, ns = ...
local L = ns.L

local GetItemInfo        = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
ns.GetItemInfo        = GetItemInfo
ns.GetItemInfoInstant = GetItemInfoInstant

ns.AH_CUT           = 0.05   -- AH tar 5 %
ns.ESTIMATE_SAMPLES = 5      -- uppskattat pris = median av de N senaste försäljningarna

local MAIL_LIFETIME = 30 * 86400  -- AH-brev ligger kvar 30 dagar

local defaults = {
  sales    = {},   -- [itemName] = { {t=, unit=, count=, gross=, net=}, ... }
  -- inbox   [nyckel] = antal brev med den nyckeln som redan är registrerade (skapas vid första skanning)
  notices  = { sold = {}, exp = {} },  -- [itemName] = { tid, ... } från chattnotiser, väntar på sitt brev
  watch    = {},   -- [itemID] = true
  ignore   = {},   -- [itemID] = true, räknas inte i väskvärdet (mana, kniv, utbytesgear...)
  ids      = {},   -- [itemName] = itemID (när det går att få fram)
  expired  = {},   -- [itemName] = { {t=, count=, unit=listpris/st eller nil}, ... }
  posted   = {},   -- [itemName] = { {t=, unit=, count=}, ... } dina senaste upplägg
  ah       = {},   -- [itemName] = { t=, min=, likely=, qty=, auctions= } senaste AH-sökningen
  settings = { autoWatch = true, lang = "sv", chat = true, minimap = false, minimapAngle = 225, ahScale = 1.2, uiScale = 1.0 },
  chars     = {},  -- ["Namn-Realm"] = { name=, realm=, faction=, seen=, merge = { ["Annan-Realm"] = true } }
                   -- merge = vilka andra karaktärer DEN HÄR karaktären räknar ihop med (egna val per karaktär)
  charStats = {},  -- ["Namn-Realm"] = { resetAt=, ah=, vendor=, day=, dayAh=, dayVendor= }
  -- stats (gammal, gemensam för alla karaktärer) finns kvar tills /selltrend claim flyttar den
}

-- Egen myntformatering (GetCoinTextureString finns inte i alla klienter)
local GOLD   = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
function ns.Coins(c)
  c = math.floor((tonumber(c) or 0) + 0.5)
  local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = g .. GOLD end
  if s > 0 then parts[#parts + 1] = s .. SILVER end
  if k > 0 or #parts == 0 then parts[#parts + 1] = k .. COPPER end
  return table.concat(parts, " ")
end

-- Som Coins men med minustecken för negativa belopp
function ns.SignedCoins(c)
  c = math.floor((tonumber(c) or 0) + 0.5)
  if c < 0 then return "-" .. ns.Coins(-c) end
  return ns.Coins(c)
end

-- 1h 12m / 12m
function ns.Duration(secs)
  local m = math.floor((secs or 0) / 60)
  if m >= 60 then return string.format("%dh %dm", math.floor(m / 60), m % 60) end
  return m .. "m"
end

-- Kortare form för stora belopp: under 10g allt, under 1000g guld+silver, annars bara guld
local function Thousands(n)
  local s = tostring(n)
  local out = s:reverse():gsub("(%d%d%d)", "%1 "):reverse()
  return (out:gsub("^ ", ""))
end
function ns.ShortCoins(c)
  c = math.floor((tonumber(c) or 0) + 0.5)
  local g, s = math.floor(c / 10000), math.floor(c / 100) % 100
  if g < 10 then return ns.Coins(c) end
  if g < 1000 then
    return g .. GOLD .. (s > 0 and (" " .. s .. SILVER) or "")
  end
  return Thousands(g) .. GOLD
end

---------------------------------------------------------------------------
-- Intäkter: idag och sedan senaste nollställning
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Karaktärer
-- Allt sparas per konto, men varje försäljning får veta vilken karaktär som
-- sålde den (x.c). Räknarna för sålt idag/sedan nollställning är per karaktär.
-- Karaktärer slås bara ihop inom samma realm och faction, eftersom pengar
-- inte kan flyttas till andra realms eller den andra factionen.
---------------------------------------------------------------------------
function ns.CharKey()
  if ns.charKey then return ns.charKey end
  local name = UnitName("player")
  local realm = GetRealmName and GetRealmName()
  if not name or name == "" or name == UNKNOWNOBJECT then return nil end
  return name .. "-" .. (realm or "?")
end

function ns.GroupId(c) return (c.realm or "?") .. "|" .. (c.faction or "?") end

function ns.GroupLabel(c)
  local f = (c.faction == "Alliance" and L["Alliansen"]) or (c.faction == "Horde" and L["Horden"]) or (c.faction or "?")
  if c.realm and c.realm ~= "" and c.realm ~= "?" then return c.realm .. " - " .. f end
  return f   -- Forever ger ibland inget realm-namn
end

local function RealmName()
  local r = GetRealmName and GetRealmName()
  if not r or r == "" then r = GetNormalizedRealmName and GetNormalizedRealmName() end
  return (r and r ~= "") and r or nil
end

-- Gamla försäljningar som sparades innan karaktärer fanns (x.c saknas)
function ns.CountUnclaimed()
  local n = 0
  for _, tbl in ipairs({ ns.db.sales, ns.db.expired }) do
    for _, list in pairs(tbl) do
      for _, x in ipairs(list) do if x.c == nil then n = n + 1 end end
    end
  end
  return n
end

function ns.RegisterChar()
  local key = ns.CharKey()
  if not key then return end
  ns.charKey = key
  local c = ns.db.chars[key]
  if not c then
    c = { name = UnitName("player") }
    ns.db.chars[key] = c
  end
  c.realm = RealmName() or c.realm or ""
  c.merge = c.merge or {}   -- inga andra karaktärer valda från början
  c.include = nil           -- gammal gemensam bock (0.9.11), ersatt av merge
  c.faction = (UnitFactionGroup and UnitFactionGroup("player")) or c.faction
  c.seen = time()
  ns.SaveMoney()
  local n = ns.CountUnclaimed()
  if n > 0 then
    ns.Print(string.format(L["%d äldre försäljningar saknar karaktär och visas på alla karaktärer. Kör /selltrend claim på den karaktär som sålde dem."], n))
  end
end

-- Den inloggade karaktärens pengar sparas, så att de syns i karaktärspanelen
-- även när du är inloggad på en annan karaktär.
function ns.SaveMoney()
  local c = ns.charKey and ns.db and ns.db.chars[ns.charKey]
  if not c or not GetMoney then return end
  c.money, c.moneyAt = GetMoney(), time()
end

-- /selltrend claim: koppla allt utan karaktär till den inloggade karaktären
function ns.Claim()
  local key = ns.CharKey()
  if not key then return end
  local n = 0
  for _, tbl in ipairs({ ns.db.sales, ns.db.expired }) do
    for _, list in pairs(tbl) do
      for _, x in ipairs(list) do
        if x.c == nil then x.c = key; n = n + 1 end
      end
    end
  end
  local old = ns.db.stats
  if old then
    local s = ns.Stats(key)
    s.ah, s.vendor = s.ah + (old.ah or 0), s.vendor + (old.vendor or 0)
    if old.resetAt and old.resetAt > 0 and old.resetAt < s.resetAt then s.resetAt = old.resetAt end
    if old.day == s.day then
      s.dayAh, s.dayVendor = s.dayAh + (old.dayAh or 0), s.dayVendor + (old.dayVendor or 0)
    end
    ns.db.stats = nil
  end
  if n == 0 and not old then
    ns.Print(L["Inget att koppla - allt har redan en karaktär."])
  else
    ns.Print(string.format(L["%d försäljningar och utgångna auktioner kopplade till %s."], n, key))
  end
  if ns.RequestRefresh then ns.RequestRefresh() end
end

local function RollDay(s)
  local today = date("%Y-%m-%d")
  if s.day ~= today then s.day, s.dayAh, s.dayVendor = today, 0, 0 end
  if not s.resetAt or s.resetAt == 0 then s.resetAt = time() end
  return s
end

-- Räknarna för en karaktär (standard: den inloggade)
function ns.Stats(key)
  key = key or ns.CharKey() or "?"
  local s = ns.db.charStats[key]
  if not s then
    s = { resetAt = time(), ah = 0, vendor = 0, day = "", dayAh = 0, dayVendor = 0 }
    ns.db.charStats[key] = s
  end
  return RollDay(s)
end

-- Summa för de karaktärer som den inloggade karaktären har bockat i (samma realm/faction)
function ns.GroupTotals()
  local cur = ns.CharKey()
  local me = cur and ns.db.chars[cur]
  if not me then return 0 end
  local gid, sel = ns.GroupId(me), me.merge or {}
  local n, day, since = 0, 0, 0
  for key, c in pairs(ns.db.chars) do
    if ns.GroupId(c) == gid and (key == cur or sel[key]) then
      local s = ns.Stats(key)
      n, day, since = n + 1, day + s.dayAh + s.dayVendor, since + s.ah + s.vendor
    end
  end
  return n, day, since, ns.GroupLabel(me)
end

function ns.AddEarning(kind, amount)
  if not ns.db or not amount or amount <= 0 then return end
  local s = ns.Stats()
  if kind == "ah" then
    s.ah, s.dayAh = s.ah + amount, s.dayAh + amount
  else
    s.vendor, s.dayVendor = s.vendor + amount, s.dayVendor + amount
  end
  if ns.RequestRefresh then ns.RequestRefresh() end
end

---------------------------------------------------------------------------
-- Farm-session: Nollställ startar en session. Väskvärdet sparas, och tiden
-- räknas bara medan du är inloggad (s.online + tiden sedan inloggning).
---------------------------------------------------------------------------
local sessionMark   -- GetTime() när tiden senast lades till i s.online

local function AddOnlineTime()
  if not sessionMark or not ns.db then return end
  local s = ns.Stats()
  local now = GetTime()
  if s.resetBag then s.online = (s.online or 0) + (now - sessionMark) end
  sessionMark = now
end
ns.AddOnlineTime = AddOnlineTime

function ns.StartSessionClock() sessionMark = GetTime() end

-- bag = ns.BagValue() om den redan är uträknad
function ns.Session(bag)
  if not ns.db then return nil end
  local s = ns.Stats()
  if not s.resetBag then return nil end
  local secs = (s.online or 0) + (sessionMark and (GetTime() - sessionMark) or 0)
  bag = bag or ns.BagValue()
  local delta = bag.total - s.resetBag
  local sold = s.ah + s.vendor
  local sum = sold + delta
  return {
    secs = secs, sold = sold, delta = delta, sum = sum,
    perHour = (secs >= 300) and (sum / secs * 3600) or nil,   -- först efter 5 minuter
  }
end

function ns.ResetStats()
  local s = ns.Stats()
  s.ah, s.vendor, s.resetAt = 0, 0, time()
  local bag = ns.BagValue()
  s.resetBag = bag.total
  s.online = 0
  sessionMark = GetTime()
  ns.Print(L["Räknaren är nollställd. En ny farm-session har startat."])
  if ns.RequestRefresh then ns.RequestRefresh() end
end

function ns.Print(msg)
  print("|cff33ff99SellTrend:|r " .. tostring(msg))
end

-- Loggmeddelanden (sålt, bevakar...) som kan stängas av; fel och kommandosvar visas alltid
function ns.Info(msg)
  if ns.db and ns.db.settings.chat == false then return end
  ns.Print(msg)
end

-- quiet = anropad från inställningssidan, där bocken redan visar läget
function ns.SetChat(on, quiet)
  ns.db.settings.chat = on and true or false
  if not quiet then ns.Print(L["Meddelanden i chatten: "] .. (on and L["PÅ"] or L["AV"])) end
  if ns.RefreshOptions then ns.RefreshOptions() end
  if ns.RequestRefresh then ns.RequestRefresh() end
end

local function InitDB()
  SellTrendDB = SellTrendDB or {}
  for k, v in pairs(defaults) do
    if SellTrendDB[k] == nil then SellTrendDB[k] = CopyTable(v) end
  end
  for k, v in pairs(defaults.settings) do
    if SellTrendDB.settings[k] == nil then SellTrendDB.settings[k] = v end
  end
  ns.db = SellTrendDB
end

---------------------------------------------------------------------------
-- Statistik
---------------------------------------------------------------------------
local function Median(t)
  local n = #t
  if n == 0 then return nil end
  table.sort(t)
  if n % 2 == 1 then return t[(n + 1) / 2] end
  return (t[n / 2] + t[n / 2 + 1]) / 2
end
ns.Median = Median

-- Uppskattat pris per styck (brutto, innan AH-avgift)
function ns.Estimate(name)
  local s = name and ns.db.sales[name]
  if not s or #s == 0 then return nil end
  local tmp = {}
  for i = math.max(1, #s - ns.ESTIMATE_SAMPLES + 1), #s do tmp[#tmp + 1] = s[i].unit end
  return math.floor(Median(tmp) + 0.5)
end

-- Senaste försäljningen jämfört med medianen av de föregående, i procent
function ns.TrendPct(name)
  local s = name and ns.db.sales[name]
  if not s or #s < 2 then return nil end
  local prev = {}
  for i = math.max(1, #s - ns.ESTIMATE_SAMPLES), #s - 1 do prev[#prev + 1] = s[i].unit end
  local m = Median(prev)
  if not m or m == 0 then return nil end
  return (s[#s].unit - m) / m * 100
end

function ns.ItemIDFromName(name)
  if not name then return nil end
  if ns.db.ids[name] then return ns.db.ids[name] end
  local id = GetItemInfoInstant(name)
  if not id then
    local link = select(2, GetItemInfo(name))
    id = link and tonumber(link:match("item:(%d+)"))
  end
  if id then ns.db.ids[name] = id end
  return id
end

---------------------------------------------------------------------------
-- Bevakning
---------------------------------------------------------------------------
function ns.Watch(id)
  id = tonumber(id)
  if not id then return end
  ns.db.watch[id] = true
  local name, link = GetItemInfo(id)
  if name then ns.db.ids[name] = id end
  ns.Info(L["Bevakar "] .. (link or name or ("item:" .. id)))
  if ns.RequestRefresh then ns.RequestRefresh() end
end

function ns.Unwatch(id)
  ns.db.watch[tonumber(id) or id] = nil
  if ns.RequestRefresh then ns.RequestRefresh() end
end

-- Ignorerade föremål räknas inte i väskvärdet
function ns.Ignore(id)
  id = tonumber(id)
  if not id then return end
  ns.db.ignore[id] = true
  ns.db.watch[id] = nil
  local name, link = GetItemInfo(id)
  if name then ns.db.ids[name] = id end
  ns.Info(L["Ignorerar "] .. (link or name or ("item:" .. id)))
  if ns.RequestRefresh then ns.RequestRefresh() end
end

function ns.Unignore(id)
  id = tonumber(id) or id
  if not ns.db.ignore[id] then return end
  ns.db.ignore[id] = nil
  local name, link = GetItemInfo(id)
  ns.Info(L["Slutade ignorera "] .. (link or name or ("item:" .. tostring(id))))
  if ns.RequestRefresh then ns.RequestRefresh() end
end

---------------------------------------------------------------------------
-- Brevlådan: läs fakturor för sålda auktioner
---------------------------------------------------------------------------
-- Spelets textmall ("Auction expired: %s") -> Lua-mönster som fångar namnet (fungerar på alla språk)
local function MakePattern(fmt)
  if type(fmt) ~= "string" then return false end
  local p = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  p = p:gsub("%%s", "(.+)")
  return "^" .. p .. "$"
end

local patterns = {}
local function Match(which, s)
  if type(s) ~= "string" then return nil end
  if patterns[which] == nil then
    if which == "expMail" then patterns[which] = MakePattern(AUCTION_EXPIRED_MAIL_SUBJECT)
    elseif which == "soldMail" then patterns[which] = MakePattern(AUCTION_SOLD_MAIL_SUBJECT)
    elseif which == "soldMsg" then
      patterns[which] = MakePattern(ERR_AUCTION_SOLD_S or "A buyer has been found for your auction of %s.")
    elseif which == "expMsg" then
      patterns[which] = MakePattern(ERR_AUCTION_EXPIRED_S or "Your auction of %s has expired.")
    end
  end
  local n = patterns[which] and s:match(patterns[which])
  return n and (n:match("%[(.-)%]") or n)   -- en länk i texten -> bara namnet
end

local function ExpiredName(subject) return Match("expMail", subject) end

---------------------------------------------------------------------------
-- Försäljningstid
-- WoW Forever anger brevens livslängd i hela dagar, så tiden kan inte räknas ut
-- från brevet. Är du inloggad när något säljs kommer en chattnotis med exakt tid;
-- den sparas och kopplas till brevet när det dyker upp. Annars blir tiden när
-- brevet först sågs, markerad som ungefärlig.
---------------------------------------------------------------------------
function ns.OnSystemMessage(msg)
  if not ns.db then return end
  local kind, name = "sold", Match("soldMsg", msg)
  if not name then kind, name = "exp", Match("expMsg", msg) end
  if not name then return end
  local list = ns.db.notices[kind][name] or {}
  ns.db.notices[kind][name] = list
  list[#list + 1] = time()
end

local function TakeNotice(kind, name)
  local list = ns.db.notices[kind][name]
  if not list or #list == 0 then return nil end
  local t = table.remove(list, 1)            -- äldsta notisen hör till äldsta brevet
  if #list == 0 then ns.db.notices[kind][name] = nil end
  return t
end

local function PruneNotices(now)
  for _, byName in pairs(ns.db.notices) do
    for name, list in pairs(byName) do
      while list[1] and list[1] < now - 35 * 86400 do table.remove(list, 1) end
      if #list == 0 then byName[name] = nil end
    end
  end
end

-- returnerar tid, ungefärlig?
local function EventTime(kind, name, daysLeft, now)
  local t = TakeNotice(kind, name)
  if t then return t, false end
  if daysLeft and daysLeft % 1 ~= 0 then     -- klienter som ger bråkdelar av dagar
    return math.floor(now - (MAIL_LIFETIME - daysLeft * 86400)), false
  end
  return now, true
end

-- Sparas när du lägger upp en auktion (se AH.lua)
-- dep = deposition per styck (om AH:t kunde räkna ut den när du lade upp)
function ns.RecordPost(name, unit, count, dep)
  if not ns.db or not name or not unit or unit <= 0 then return end
  local list = ns.db.posted[name] or {}
  ns.db.posted[name] = list
  list[#list + 1] = { t = time(), unit = unit, count = count, dep = dep }
  while #list > 30 do table.remove(list, 1) end
end

-- Listpris och deposition för det senaste upplägget före tiden t
local function PostedBefore(name, t)
  local list = ns.db.posted[name]
  if not list or #list == 0 then return nil end
  for i = #list, 1, -1 do
    if list[i].t <= t + 300 then return list[i].unit, list[i].dep end
  end
  return nil
end

-- Deposition per styck: median av de senast kända (från brev och upplägg).
-- Saknas det helt gissas 30 % av handlarpriset (ungefär 24 timmar), och guess = true.
function ns.DepositEstimate(name, id)
  local vals = {}
  local srcs = { ns.db.sales[name] or {}, ns.db.expired[name] or {}, ns.db.posted[name] or {} }
  for _, tbl in ipairs(srcs) do
    for i = #tbl, math.max(1, #tbl - 9), -1 do
      if tbl[i].dep and tbl[i].dep > 0 then vals[#vals + 1] = tbl[i].dep end
    end
  end
  if #vals > 0 then return Median(vals), false end
  local sell = id and select(11, GetItemInfo(id))
  return (sell or 0) * 0.30, true
end

-- Lönar det sig att lägga upp på AH, eller att sälja till handlaren?
-- Förväntat på AH/st = andel sålda × pris efter avgift − andel utgångna × förlorad deposition.
-- Bygger på dina senaste 10 upplägg (sålda + utgångna); färre än 3 = ingen bedömning.
ns.VERDICT_SAMPLES, ns.VERDICT_MIN = 10, 3
function ns.Verdict(name, id)
  if not name or not ns.db then return nil end
  local ev = {}
  for _, x in ipairs(ns.db.sales[name] or {}) do ev[#ev + 1] = { t = x.t, sold = true } end
  for _, x in ipairs(ns.db.expired[name] or {}) do ev[#ev + 1] = { t = x.t } end
  if #ev < ns.VERDICT_MIN then return nil end
  table.sort(ev, function(a, b) return a.t < b.t end)
  local n, sold = 0, 0
  for i = #ev, math.max(1, #ev - ns.VERDICT_SAMPLES + 1), -1 do
    n = n + 1
    if ev[i].sold then sold = sold + 1 end
  end
  local est = ns.Estimate(name)
  if not est and ns.db.ah[name] and ns.db.ah[name].likely then est = ns.db.ah[name].likely end
  if not est then return nil end
  id = id or ns.ItemIDFromName(name)
  local sell = (id and select(11, GetItemInfo(id))) or 0
  local dep, guess = ns.DepositEstimate(name, id)
  local p = sold / n
  local expected = p * est * (1 - ns.AH_CUT) - (1 - p) * dep
  return {
    expected = expected, vendor = sell, sold = sold, n = n, dep = dep, depGuess = guess,
    vendorBetter = sell > 0 and expected < sell,
  }
end

function ns.SellThrough(name)
  local s = #(ns.db.sales[name] or {})
  local e = #(ns.db.expired[name] or {})
  if s + e == 0 then return nil, s, e end
  return s / (s + e) * 100, s, e
end

-- Brev känns igen på föremål + belopp + antal (utan tid, den går inte att lita på).
-- db.inbox[nyckel] = hur många sådana brev som redan är registrerade och ligger kvar.
-- Fler brev än så = nya. Färre = du har tagit ut några, räknaren följer med ner.
function ns.ScanInbox()
  local db = ns.db
  if not db then return 0 end
  local now = time()
  local present, complete = {}, true

  for i = 1, GetInboxNumItems() do
    local _, _, _, subject, _, _, daysLeft = GetInboxHeaderInfo(i)
    if not subject then complete = false end
    local invoiceType, itemName, _, bid, _, deposit, consignment, _, _, _, count = GetInboxInvoiceInfo(i)

    if invoiceType == "seller" and itemName and bid and bid > 0 then
      count = (count and count > 0) and count or 1
      local key = itemName .. "|" .. bid .. "|" .. count
      local g = present[key]
      if not g then
        local cut = (consignment and consignment > 0) and consignment or math.floor(bid * ns.AH_CUT)
        -- deposit = din egen deposition som kommer tillbaka i brevet; räknas inte som förtjänst
        g = { n = 0, kind = "sale", name = itemName, gross = bid, net = bid - cut, count = count, days = {},
              deposit = (deposit and deposit > 0) and deposit or 0 }
        present[key] = g
      end
      g.n = g.n + 1
      g.days[#g.days + 1] = daysLeft or 0

    elseif Match("soldMail", subject) then
      complete = false   -- försäljningsbrev vars faktura inte har laddats än

    elseif ExpiredName(subject) then
      -- föremålet ligger kvar i brevet tills du tar ut det; tomma brev försvinner av sig själva
      local iname, iid, _, icount = GetInboxItem(i, 1)
      if iname then
        if iid then db.ids[iname] = iid end
        icount = (icount and icount > 0) and icount or 1
        local key = "EXP|" .. iname .. "|" .. icount
        local g = present[key]
        if not g then
          g = { n = 0, kind = "exp", name = iname, count = icount, days = {} }
          present[key] = g
        end
        g.n = g.n + 1
        g.days[#g.days + 1] = daysLeft or 0
      elseif subject then
        complete = false
      end
    end
  end

  -- Första gången med det här sättet: brev som redan registrerades förut räknas inte igen
  if not db.inbox then
    db.inbox = {}
    for key, g in pairs(present) do
      local known = 0
      for old, n in pairs(db.seen or {}) do
        if old:sub(1, #key + 1) == key .. "|" then known = known + n end
      end
      db.inbox[key] = math.min(known, g.n)
    end
    db.seen = nil
    -- allt som loggats innan dess fick tiden då brevet hämtades
    for _, tbl in ipairs({ db.sales, db.expired }) do
      for _, list in pairs(tbl) do
        for _, x in ipairs(list) do x.approx = true end
      end
    end
  end

  local sold, expired = 0, 0
  for key, g in pairs(present) do
    local known = db.inbox[key] or 0
    if g.n > known then
      local new = g.n - known
      table.sort(g.days, function(a, b) return a > b end)   -- nyaste breven har flest dagar kvar
      if g.kind == "sale" then
        local list = db.sales[g.name] or {}
        db.sales[g.name] = list
        for j = 1, new do
          local t, approx = EventTime("sold", g.name, g.days[j], now)
          list[#list + 1] = { t = t, approx = approx or nil, unit = g.gross / g.count, c = ns.CharKey(),
                              count = g.count, gross = g.gross, net = g.net,
                              dep = (g.deposit > 0) and (g.deposit / g.count) or nil }
        end
        table.sort(list, function(a, b) return a.t < b.t end)
        sold = sold + new
        ns.AddEarning("ah", g.net * new)
        ns.Info(string.format(L["Såld: %s%dx %s, fick %s"], new > 1 and (new .. " x ") or "", g.count, g.name, ns.Coins(g.net)) ..
          (g.deposit > 0 and string.format(L[" (+%s deposition tillbaka)"], ns.Coins(g.deposit)) or ""))
        if db.settings.autoWatch then
          local id = ns.ItemIDFromName(g.name)
          if id and not db.ignore[id] then db.watch[id] = true end
        end
      else
        local list = db.expired[g.name] or {}
        db.expired[g.name] = list
        for j = 1, new do
          local t, approx = EventTime("exp", g.name, g.days[j], now)
          local unit, dep = PostedBefore(g.name, t)
          list[#list + 1] = { t = t, approx = approx or nil, count = g.count, unit = unit, dep = dep,
                              c = ns.CharKey() }
        end
        table.sort(list, function(a, b) return a.t < b.t end)
        expired = expired + new
      end
      db.inbox[key] = g.n
    end
  end

  -- Följ med ner när brev tas ut, men bara om hela brevlådan är inläst
  -- (annars kan ett brev som inte laddats färdigt räknas som nytt nästa gång)
  if complete then
    for key, n in pairs(db.inbox) do
      local p = present[key] and present[key].n or 0
      if p < n then db.inbox[key] = (p > 0) and p or nil end
    end
  end

  if sold > 0 then
    ns.Info(string.format(sold == 1 and L["%d ny försäljning registrerad."] or L["%d nya försäljningar registrerade."], sold))
    ns.Info(L["Sålt idag: "] .. ns.Coins(ns.Stats().dayAh + ns.Stats().dayVendor) ..
      L["  |  sedan nollställning: "] .. ns.Coins(ns.Stats().ah + ns.Stats().vendor))
  end
  if expired > 0 then
    ns.Info("|cffff5050" .. string.format(expired == 1 and L["%d utgången auktion registrerad."]
      or L["%d utgångna auktioner registrerade."], expired) .. "|r")
  end
  PruneNotices(now)
  return sold + expired
end

---------------------------------------------------------------------------
-- Väskor
---------------------------------------------------------------------------
-- Antal räknas i föremål (en stack med 20 = 20 st), inte i stackar.
-- Summerar per itemID över alla väskplatser, så samma föremål i flera stackar
-- hamnar på en rad och i en kategori.
function ns.ScanBags()
  local res = { counts = {}, ignored = {}, all = {} }
  local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
  for bag = 0, lastBag do
    for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info and info.itemID then
        local id, n = info.itemID, info.stackCount or 1
        local lname = info.hyperlink and info.hyperlink:match("%[(.-)%]")
        if lname and ns.db then ns.db.ids[lname] = id end
        local a = res.all[id]
        if not a then
          a = { n = 0, quality = info.quality, noValue = info.hasNoValue, link = info.hyperlink }
          res.all[id] = a
        end
        a.n = a.n + n
        if ns.db and ns.db.ignore[id] then
          res.ignored[id] = (res.ignored[id] or 0) + n
        else
          res.counts[id] = (res.counts[id] or 0) + n   -- används av bevakningslistan
        end
      end
    end
  end
  return res
end

-- Uppskattat AH-pris/st för ett bevakat föremål (egen historik, annars senaste AH-sökning)
function ns.WatchEstimate(id, name)
  if not ns.db.watch[id] or not name then return nil, false end
  local est = ns.Estimate(name)
  if est then return est, false end
  local ah = ns.db.ah[name]
  if ah and ah.likely then return math.floor(ah.likely + 0.5), true end
  return nil, false
end

-- Värdet av allt i väskorna. Varje föremål hamnar i exakt EN kategori, i den här ordningen:
--   1. ignorerade  - räknas inte i totalen
--   2. laddas      - föremålsdata inte cachad än (räknas när den kommer)
--   3. gråa        - handlarpris
--   4. bevakade    - uppskattat AH-pris efter avgift (bara om det finns prisdata)
--   5. övriga      - handlarpris (även bevakade utan prisdata, och föremål utan handlarvärde = 0)
function ns.Classify(id, a)
  if ns.db.ignore[id] then return "ignored", 0 end
  local name, _, quality, _, _, _, _, _, _, _, sell = GetItemInfo(id)
  if not name then return "pending", 0 end
  quality = a.quality or quality
  sell = (a.noValue and 0) or sell or 0
  if quality == 0 then return "junk", sell * a.n, name end
  local est = ns.WatchEstimate(id, name)
  if est then
    -- bevakat, men handlaren lönar sig bättre (för ofta utgånget): räkna handlarpris
    local v = ns.Verdict(name, id)
    if v and v.vendorBetter then return "vendor", sell * a.n, name end
    return "ah", math.floor(est * a.n * (1 - ns.AH_CUT)), name
  end
  return "vendor", sell * a.n, name
end

function ns.BagValue()
  local bag = ns.ScanBags()
  local v = {
    junk = 0, junkCount = 0, vendor = 0, vendorCount = 0, ah = 0, ahCount = 0,
    ignoredCount = 0, pendingCount = 0, itemCount = 0,
    counts = bag.counts, ignored = bag.ignored,
  }
  for id, a in pairs(bag.all) do
    local cat, value = ns.Classify(id, a)
    v.itemCount = v.itemCount + a.n
    if cat == "ignored" then
      v.ignoredCount = v.ignoredCount + a.n
    elseif cat == "pending" then
      v.pendingCount = v.pendingCount + a.n
    else
      v[cat] = v[cat] + value
      v[cat .. "Count"] = v[cat .. "Count"] + a.n
    end
  end
  v.pending = v.pendingCount > 0
  v.total = v.junk + v.vendor + v.ah   -- ignorerade och ej laddade ingår inte
  return v
end

-- /selltrend bags: lista varje föremål i väskorna med kategori, antal och värde
function ns.PrintBags()
  local bag = ns.ScanBags()
  local names = { junk = L["Grå"], vendor = L["Övriga"], ah = L["Bevakad"], ignored = L["Ignorerad"], pending = L["Laddas"] }
  local rows = {}
  for id, a in pairs(bag.all) do
    local cat, value = ns.Classify(id, a)
    rows[#rows + 1] = { cat = cat, value = value, n = a.n, link = a.link or ("item:" .. id) }
  end
  table.sort(rows, function(x, y)
    if x.cat ~= y.cat then return x.cat < y.cat end
    return x.value > y.value
  end)
  ns.Print(L["Föremål i väskorna (antal = st, inte stackar):"])
  for _, r in ipairs(rows) do
    print(string.format("  %s  %dx %s  %s", names[r.cat] or r.cat, r.n, r.link,
      (r.cat == "ignored" or r.cat == "pending") and "-" or ns.Coins(r.value)))
  end
  local v = ns.BagValue()
  ns.Print(string.format(L["Summa: %d st = %d grå + %d övriga + %d bevakade + %d ignorerade + %d laddas"],
    v.itemCount, v.junkCount, v.vendorCount, v.ahCount, v.ignoredCount, v.pendingCount))
end

function ns.BuildWatchRows(counts)
  local rows, total = {}, 0
  for id in pairs(ns.db.watch) do
    local name, _, _, _, _, _, _, _, _, icon, sell = GetItemInfo(id)
    if name then ns.db.ids[name] = id end
    local cnt = counts[id] or 0
    local est = name and ns.Estimate(name)
    local fromAH = false
    if not est and name and ns.db.ah[name] then   -- ingen egen försäljning: använd AH-priset
      est = math.floor(ns.db.ah[name].likely + 0.5)
      fromAH = true
    end
    local value = est and math.floor(est * cnt * (1 - ns.AH_CUT)) or 0
    local v = est and ns.Verdict(name, id)
    local vendorBetter = v and v.vendorBetter or false
    if vendorBetter then value = (sell or 0) * cnt end   -- samma som i väskvärdet
    total = total + value
    rows[#rows + 1] = {
      id = id, name = name or ("item:" .. id), count = cnt, est = est, value = value, fromAH = fromAH,
      vendorBetter = vendorBetter,
      icon = icon or select(5, GetItemInfoInstant(id)),
    }
  end
  table.sort(rows, function(a, b)
    if a.value ~= b.value then return a.value > b.value end
    return a.name < b.name
  end)
  return rows, total
end

function ns.BuildIgnoreRows(ignored)
  local rows = {}
  for id in pairs(ns.db.ignore) do
    local name, _, _, _, _, _, _, _, _, icon, sell = GetItemInfo(id)
    local cnt = ignored[id] or 0
    rows[#rows + 1] = {
      id = id, name = name or ("item:" .. id), count = cnt, est = sell, value = (sell or 0) * cnt,
      icon = icon or select(5, GetItemInfoInstant(id)),
    }
  end
  table.sort(rows, function(a, b) return a.name < b.name end)
  return rows
end

-- Historiken visar den inloggade karaktärens försäljningar (och gamla utan karaktär).
-- Uppskattat pris och trend bygger på alla karaktärers försäljningar.
local function Mine(list, cur)
  local out = {}
  for _, x in ipairs(list or {}) do
    if x.c == nil or x.c == cur then out[#out + 1] = x end
  end
  return out
end

function ns.BuildHistoryRows()
  local cur = ns.CharKey()
  local mine = {}
  for name, s in pairs(ns.db.sales) do
    local m = Mine(s, cur)
    if #m > 0 then mine[name] = mine[name] or {}; mine[name].s = m end
  end
  for name, e in pairs(ns.db.expired) do
    local m = Mine(e, cur)
    if #m > 0 then mine[name] = mine[name] or {}; mine[name].e = m end
  end

  local rows = {}
  for name, m in pairs(mine) do
    local s = m.s or {}
    local e = m.e or {}
    local id = ns.ItemIDFromName(name)
    local lastT = math.max(s[#s] and s[#s].t or 0, e[#e] and e[#e].t or 0)
    rows[#rows + 1] = {
      name = name, id = id, last = s[#s], n = #s, expN = #e, lastT = lastT,
      est = ns.Estimate(name), trend = ns.TrendPct(name),
      icon = (id and select(5, GetItemInfoInstant(id))) or select(10, GetItemInfo(name)),
    }
  end
  table.sort(rows, function(a, b) return a.lastT > b.lastT end)
  return rows
end

---------------------------------------------------------------------------
-- Tooltip: visa senaste/uppskattat pris på alla föremål
---------------------------------------------------------------------------
local function AddSaleLines(tt)
  if not ns.db or not tt or not tt.GetItem then return end
  local name, link = tt:GetItem()
  if not name then return end
  local lid = link and tonumber(link:match("item:(%d+)"))
  if lid and not ns.db.ids[name] then ns.db.ids[name] = lid end -- ger ikon i listan
  local s = ns.db.sales[name]
  local ah = ns.db.ah[name]
  local e = ns.db.expired[name]
  local hasSales = s and #s > 0
  local hasExp = e and #e > 0
  local ign = lid and ns.db.ignore[lid]
  if not hasSales and not hasExp and not ah then
    if ign then tt:AddLine("|cff808080" .. L["Ignoreras i väskvärdet (SellTrend)"] .. "|r"); tt:Show() end
    return
  end
  tt:AddLine(" ")
  tt:AddLine("|cff33ff99SellTrend|r")
  if hasSales then
    tt:AddDoubleLine(L["Senast såld (st)"], ns.Coins(math.floor(s[#s].unit + 0.5)), 1, 1, 1, 1, 1, 1)
    tt:AddDoubleLine(L["Uppskattat pris (st)"], ns.Coins(ns.Estimate(name)), 1, 1, 1, 1, 1, 1)
  end
  if hasSales or hasExp then
    local pct, ns_, ne = ns.SellThrough(name)
    tt:AddDoubleLine(L["Sålda / utgångna"], string.format(L["%d / |cffff5050%d|r  (%d%% sålda)"], ns_, ne, math.floor(pct + 0.5)),
      0.7, 0.7, 0.7, 1, 1, 1)
  end
  if hasExp and e[#e].unit then
    tt:AddDoubleLine(L["Senast utgången, listad för (st)"], ns.Coins(math.floor(e[#e].unit + 0.5)), 1, 0.5, 0.5, 1, 1, 1)
  end
  -- AH eller handlare? (räknar med risken att det går ut och depositionen du då förlorar)
  local v = ns.Verdict(name, lid)
  if v and v.vendor > 0 then
    tt:AddLine(" ")
    tt:AddDoubleLine(string.format(L["Förväntat på AH (st), säljs %d av %d"], v.sold, v.n),
      ns.SignedCoins(v.expected), 0.7, 0.7, 0.7, 1, 1, 1)
    if v.vendorBetter then
      tt:AddDoubleLine("|cffff9933" .. L["Sälj till handlare"] .. "|r", ns.Coins(v.vendor), 1, 0.6, 0.2, 1, 0.6, 0.2)
    else
      tt:AddDoubleLine("|cff40ff40" .. L["AH lönar sig bättre än handlare"] .. "|r", ns.Coins(v.vendor), 0.25, 1, 0.25, 0.7, 0.7, 0.7)
    end
  end
  if ah then
    tt:AddDoubleLine(L["AH troligt (st), "] .. date("%d/%m %H:%M", ah.t),
      ns.Coins(math.floor(ah.likely + 0.5)), 1, 1, 1, 1, 1, 1)
  end
  if ign then tt:AddLine("|cff808080" .. L["Ignoreras i väskvärdet (SellTrend)"] .. "|r") end
  tt:Show()
end

local function SetupTooltip()
  local safe = function(tt) pcall(AddSaleLines, tt) end
  if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt)
      if tt == GameTooltip or tt == ItemRefTooltip then safe(tt) end
    end)
  else
    GameTooltip:HookScript("OnTooltipSetItem", safe)
    ItemRefTooltip:HookScript("OnTooltipSetItem", safe)
  end
end

---------------------------------------------------------------------------
-- Knapp på AH- och brevlådefönstret
---------------------------------------------------------------------------
local hostButtons = {}
local function AttachButton(host)
  if not host or hostButtons[host] then return end
  local b = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
  b:SetSize(90, 22)
  b:SetText("SellTrend")
  b:SetPoint("TOPLEFT", host, "TOPRIGHT", 4, -30)
  b:SetScript("OnClick", function() ns.ToggleUI() end)
  hostButtons[host] = b
end

---------------------------------------------------------------------------
-- Tooltip på ryggsäcken och pengarna: värde i väskorna + sålt idag
---------------------------------------------------------------------------
local function AddBagValueLines(tt)
  local v = ns.BagValue()
  local s = ns.Stats()
  tt:AddLine(" ")
  tt:AddLine("|cff33ff99" .. L["SellTrend - värde i väskorna"] .. "|r")
  tt:AddDoubleLine(string.format(L["Gråa föremål (%d st)"], v.junkCount), ns.Coins(v.junk), 0.62, 0.62, 0.62, 1, 1, 1)
  tt:AddDoubleLine(string.format(L["Övriga, handlarpris (%d st)"], v.vendorCount), ns.Coins(v.vendor), 1, 1, 1, 1, 1, 1)
  tt:AddDoubleLine(string.format(L["Bevakade, uppskattat AH (%d st)"], v.ahCount), ns.Coins(v.ah), 0.4, 0.8, 1, 1, 1, 1)
  if v.ignoredCount > 0 then  -- bara information, ingår inte i totalen
    tt:AddDoubleLine(string.format(L["Ignorerade (%d st)"], v.ignoredCount), L["räknas inte"], 0.5, 0.5, 0.5, 0.5, 0.5, 0.5)
  end
  tt:AddDoubleLine(L["Totalt"], ns.Coins(v.total), 1, 0.82, 0, 1, 0.82, 0)
  tt:AddLine(" ")
  tt:AddDoubleLine(L["Sålt idag (AH + handlare)"], ns.Coins(s.dayAh + s.dayVendor), 0.7, 0.7, 0.7, 1, 1, 1)
  tt:AddDoubleLine(L["Sålt sedan "] .. date("%d/%m %H:%M", s.resetAt), ns.Coins(s.ah + s.vendor), 0.7, 0.7, 0.7, 1, 1, 1)
  if GetMoney then
    tt:AddDoubleLine(L["Pengar på karaktären"], ns.Coins(GetMoney()), 1, 0.82, 0, 1, 1, 1)
  end
  local ses = ns.Session(v)
  if ses then
    tt:AddLine(" ")
    tt:AddDoubleLine(string.format(L["Session %s"], ns.Duration(ses.secs)),
      ns.SignedCoins(ses.sum) .. (ses.perHour and ("  (" .. ns.SignedCoins(ses.perHour) .. L["/h"] .. ")") or ""),
      0.4, 0.8, 1, 1, 1, 1)
  end
  -- Bockade karaktärer på samma realm och faction (bara om det är fler än du)
  local n, day, since, label = ns.GroupTotals()
  if n and n > 1 then
    tt:AddLine(" ")
    tt:AddLine(string.format(L["Valda karaktärer, %s (%d st)"], label, n), 0.4, 0.8, 1)
    tt:AddDoubleLine(L["  Sålt idag"], ns.Coins(day), 0.7, 0.7, 0.7, 1, 1, 1)
    tt:AddDoubleLine(L["  Sålt sedan nollställning"], ns.Coins(since), 0.7, 0.7, 0.7, 1, 1, 1)
  end
  if v.pending then tt:AddLine(L["Laddar föremålsdata... håll musen här igen."], 0.6, 0.6, 0.6) end
  tt:Show()
end

local function HookBagValue(frame, label)
  if not frame or frame.sellTrendHooked or not frame.HookScript then return end
  frame.sellTrendHooked = true
  frame:HookScript("OnEnter", function(self)
    if not GameTooltip:IsOwned(self) then
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText(L[label or "Pengar"])
      self.sellTrendOwnTip = true
    end
    pcall(AddBagValueLines, GameTooltip)
  end)
  frame:HookScript("OnLeave", function(self)
    if self.sellTrendOwnTip then self.sellTrendOwnTip = nil; GameTooltip:Hide() end
  end)
end

local function HookMoneyFrame(mf)
  if not mf then return end
  mf:EnableMouse(true)
  HookBagValue(mf)
  local n = mf.GetName and mf:GetName()
  for _, k in ipairs({ "GoldButton", "SilverButton", "CopperButton" }) do
    HookBagValue(mf[k] or (n and _G[n .. k]))
  end
end

---------------------------------------------------------------------------
-- Rund knapp vid minikartan (av som standard). Dra den längs kanten för att
-- flytta den; vinkeln sparas i settings.minimapAngle.
---------------------------------------------------------------------------
local mmButton
local function PlaceMinimapButton()
  if not mmButton or not Minimap then return end
  local a = math.rad(ns.db.settings.minimapAngle or 225)
  local r = (Minimap:GetWidth() / 2) + 5
  mmButton:ClearAllPoints()
  mmButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function CreateMinimapButton()
  if mmButton or not Minimap then return mmButton end
  local b = CreateFrame("Button", "SellTrendMinimapButton", Minimap)
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = b:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -6)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  b:SetScript("OnClick", function() ns.ToggleUI() end)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local s = Minimap:GetEffectiveScale()
      ns.db.settings.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx)) % 360
      PlaceMinimapButton()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("|cff33ff99SellTrend|r")
    GameTooltip:AddLine(L["Klicka för att öppna. Dra för att flytta."], 0.7, 0.7, 0.7)
    pcall(AddBagValueLines, GameTooltip)
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  mmButton = b
  return b
end

function ns.UpdateMinimapButton()
  if not ns.db then return end
  if ns.db.settings.minimap then
    if CreateMinimapButton() then PlaceMinimapButton(); mmButton:Show() end
  elseif mmButton then
    mmButton:Hide()
  end
end

function ns.SetMinimap(on, quiet)
  ns.db.settings.minimap = on and true or false
  ns.UpdateMinimapButton()
  if not quiet then ns.Print(L["Knapp vid minikartan: "] .. (on and L["PÅ"] or L["AV"])) end
  if ns.RefreshOptions then ns.RefreshOptions() end
  if ns.RequestRefresh then ns.RequestRefresh() end
end

local function SetupBagHooks()
  HookBagValue(MainMenuBarBackpackButton, "Ryggsäck")
  HookMoneyFrame(ContainerFrame1MoneyFrame)
  if ContainerFrameCombinedBags then HookMoneyFrame(ContainerFrameCombinedBags.MoneyFrame) end
  if ContainerFrame1 then HookMoneyFrame(ContainerFrame1.MoneyFrame) end
end

---------------------------------------------------------------------------
-- Handlarförsäljning: pengar som ökar medan en handlare är öppen
---------------------------------------------------------------------------
local merchantOpen, lastMoney = false, 0

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    InitDB()
    SetupTooltip()
    -- Alt-klick på ett föremål (AH, väska, chattlänk...) medan fönstret är öppet = bevaka
    if HandleModifiedItemClick then
      hooksecurefunc("HandleModifiedItemClick", function(link)
        if not IsAltKeyDown() or not (SellTrendFrame and SellTrendFrame:IsShown()) then return end
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if id then
          -- Ctrl+Alt, eller Alt medan ignoreringslistan visas = ignorera
          if IsControlKeyDown() or (ns.IgnoreMode and ns.IgnoreMode()) then ns.Ignore(id) else ns.Watch(id) end
        end
      end)
    end
    local ver = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "?"
    ns.Info(string.format(L["version %s laddad"], ver) ..
      (ns.AHLoaded and L[" (med AH-analys)"] or (" |cffff5050" .. L["(AH-analys saknas - starta om spelet)"] .. "|r")) ..
      L[". /selltrend öppnar."])
    self:RegisterEvent("MAIL_SHOW")
    self:RegisterEvent("MAIL_INBOX_UPDATE")
    self:RegisterEvent("AUCTION_HOUSE_SHOW")
    self:RegisterEvent("BAG_UPDATE_DELAYED")
    self:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    self:RegisterEvent("PLAYER_LOGIN")
    self:RegisterEvent("MERCHANT_SHOW")
    self:RegisterEvent("MERCHANT_CLOSED")
    self:RegisterEvent("PLAYER_MONEY")
    self:RegisterEvent("PLAYER_LOGOUT")     -- spara sessionstiden (även vid /reload)
    self:RegisterEvent("CHAT_MSG_SYSTEM")   -- "A buyer has been found..." = exakt försäljningstid
    self:UnregisterEvent("ADDON_LOADED")
  elseif event == "CHAT_MSG_SYSTEM" then
    pcall(ns.OnSystemMessage, arg1)
  elseif event == "PLAYER_LOGIN" then
    pcall(ns.RegisterChar)
    ns.StartSessionClock()
    pcall(SetupBagHooks)
    pcall(ns.RegisterShortSlash)
    pcall(ns.UpdateMinimapButton)
  elseif event == "PLAYER_LOGOUT" then
    pcall(ns.AddOnlineTime)
  elseif event == "MERCHANT_SHOW" then
    merchantOpen, lastMoney = true, GetMoney()
  elseif event == "MERCHANT_CLOSED" then
    merchantOpen = false
  elseif event == "PLAYER_MONEY" then
    local m = GetMoney()
    if merchantOpen and m > lastMoney then ns.AddEarning("vendor", m - lastMoney) end
    lastMoney = m
    ns.SaveMoney()
    if ns.RefreshCharPanel then ns.RefreshCharPanel() end
  elseif event == "MAIL_INBOX_UPDATE" then
    if ns.ScanInbox() > 0 then ns.RequestRefresh() end
  elseif event == "MAIL_SHOW" then
    AttachButton(MailFrame)
  elseif event == "AUCTION_HOUSE_SHOW" then
    AttachButton(AuctionHouseFrame or AuctionFrame)
  else
    ns.RequestRefresh()
  end
end)

---------------------------------------------------------------------------
-- Addon-menyn vid minikartan (se AddonCompartmentFunc i .toc)
---------------------------------------------------------------------------
function SellTrend_OnCompartmentClick()
  ns.ToggleUI()
end

function SellTrend_OnCompartmentEnter(_, button)
  GameTooltip:SetOwner(type(button) == "table" and button or UIParent, "ANCHOR_LEFT")
  GameTooltip:SetText("|cff33ff99SellTrend|r")
  GameTooltip:AddLine(L["Klicka för att öppna/stänga"], 1, 1, 1)
  GameTooltip:Show()
end

function SellTrend_OnCompartmentLeave()
  GameTooltip:Hide()
end

---------------------------------------------------------------------------
-- Slash-kommandon
---------------------------------------------------------------------------
SLASH_SELLTREND1 = "/selltrend"

-- /sl som genväg, men bara om inget annat addon redan har det.
-- Körs vid PLAYER_LOGIN när alla addons har laddats.
function ns.RegisterShortSlash()
  for k, v in pairs(_G) do
    if type(k) == "string" and type(v) == "string" and k:find("^SLASH_")
       and not k:find("^SLASH_SELLTREND") and v:lower() == "/sl" then
      return false
    end
  end
  SLASH_SELLTREND2 = "/sl"
  if hash_SlashCmdList then hash_SlashCmdList["/SL"] = nil end -- låt WoW läsa in kommandona igen
  return true
end
SlashCmdList.SELLTREND = function(msg)
  local cmd, rest = (msg or ""):match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  local id = tonumber(rest and rest:match("item:(%d+)") or rest)
  if cmd == "add" or cmd == "bevaka" then
    if id then ns.Watch(id) else ns.Print(L["Använd: /selltrend add [shift-klicka föremål]"]) end
  elseif cmd == "del" or cmd == "ta" then
    if id then ns.Unwatch(id); ns.Print(L["Slutade bevaka "] .. rest) end
  elseif cmd == "ignore" or cmd == "ignorera" then
    if id then ns.Ignore(id) else ns.Print(L["Använd: /selltrend ignore [shift-klicka föremål]"]) end
  elseif cmd == "unignore" or cmd == "avignorera" then
    if id then ns.Unignore(id) end
  elseif cmd == "reset" or cmd == "nollställ" then
    ns.ResetStats()
  elseif cmd == "lang" or cmd == "språk" then
    local a = (rest or ""):lower()
    if a:find("^en") then ns.SetLang("en")
    elseif a:find("^sv") then ns.SetLang("sv")
    else ns.SetLang(ns.Lang() == "en" and "sv" or "en") end
  elseif cmd == "claim" then
    ns.Claim()
  elseif cmd == "bags" or cmd == "väskor" then
    ns.PrintBags()
  elseif cmd == "chat" or cmd == "chatt" then
    ns.SetChat(not (ns.db.settings.chat ~= false))
  elseif cmd == "options" or cmd == "config" or cmd == "inställningar" then
    ns.OpenOptions()
  elseif cmd == "minimap" or cmd == "minikarta" then
    ns.SetMinimap(not ns.db.settings.minimap)
  elseif cmd == "auto" then
    ns.db.settings.autoWatch = not ns.db.settings.autoWatch
    ns.Print(L["Auto-bevakning av sålda föremål: "] .. (ns.db.settings.autoWatch and L["PÅ"] or L["AV"]))
    if ns.RefreshOptions then ns.RefreshOptions() end
    ns.RequestRefresh()
  elseif cmd == "diag" then
    local function has(v) return v and ("|cff40ff40" .. L["ja"] .. "|r") or ("|cffff5050" .. L["nej"] .. "|r") end
    local fr = CreateFrame("Frame")
    ns.Print(L["Diagnostik"] .. "  (build " .. tostring((select(4, GetBuildInfo()))) .. ", projekt " .. tostring(WOW_PROJECT_ID) .. ")")
    print("  C_AuctionHouse: " .. has(C_AuctionHouse) .. "   AuctionHouseFrame: " .. has(AuctionHouseFrame) .. "   AuctionFrame: " .. has(AuctionFrame))
    print("  GetAuctionItemInfo: " .. has(GetAuctionItemInfo) .. "   QueryAuctionItems: " .. has(QueryAuctionItems) .. "   PostAuction: " .. has(PostAuction))
    print("  GetInboxInvoiceInfo: " .. has(GetInboxInvoiceInfo) .. "   GetInboxItem: " .. has(GetInboxItem) .. "   C_Container: " .. has(C_Container))
    print("  GetCoinTextureString: " .. has(GetCoinTextureString) .. "   CreateLine: " .. has(fr.CreateLine) .. "   SetColorTexture: " .. has(fr:CreateTexture().SetColorTexture))
    print("  TooltipDataProcessor: " .. has(TooltipDataProcessor) .. "   C_Item.GetItemInfo: " .. has(C_Item and C_Item.GetItemInfo) .. "   GetItemInfoInstant: " .. has(GetItemInfoInstant))
    print("  " .. L["AH-analys laddad: "] .. has(ns.AHLoaded) .. "   unpack: " .. has(unpack) .. "   debugstack: " .. has(debugstack))
  elseif cmd == "help" or cmd == "hjälp" then
    ns.Print(L["/selltrend - öppna/stäng fönstret"])
    ns.Print(L["/selltrend options - inställningar (språk, chatt, minikarta...)"])
    ns.Print(L["/selltrend add [föremål] - bevaka, /selltrend del [föremål] - sluta bevaka"])
    ns.Print(L["/selltrend auto - växla auto-bevakning av sålda föremål"])
    ns.Print(L["/selltrend ignore [föremål] - räkna inte i väskvärdet, /selltrend unignore [föremål] - räkna igen"])
    ns.Print(L["/selltrend reset - nollställ räknaren för sålt"])
    ns.Print(L["/selltrend claim - koppla äldre försäljningar till den här karaktären"])
    ns.Print(L["/selltrend chat - växla meddelanden i chatten"])
    ns.Print(L["/selltrend minimap - visa/dölj knappen vid minikartan"])
    ns.Print(L["/selltrend bags - lista föremålen i väskorna och vilken kategori de räknas i"])
    ns.Print(L["/selltrend lang en|sv - byt språk"])
    if SLASH_SELLTREND2 == "/sl" then ns.Print(L["/sl fungerar som genväg till /selltrend."]) end
  else
    ns.ToggleUI()
  end
end
