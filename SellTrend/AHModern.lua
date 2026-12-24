-- SellTrend - AH för det moderna auktionshuset (C_AuctionHouse), som WoW Forever använder.
-- När du klickar på ett föremål i AH läses alla listade auktioner av och ett "troligt"
-- säljpris räknas ut som inte luras av några få billiga auktioner.

local ADDON, ns = ...
local AH = C_AuctionHouse
if not (AH and AH.GetCommoditySearchResultInfo) then return end
ns.AHLoaded = true
local L = ns.L

local PCT             = 0.20   -- troligt pris = där de billigaste 20 % av exemplaren är passerade
local MIN_QTY_FOR_PCT = 5      -- färre exemplar än så: använd lägsta priset

local panel, pending, current, retried

local function Money(c)
  if not c then return "|cff808080-|r" end
  c = math.floor(c + 0.5)
  if c >= 10000 then c = math.floor(c / 100) * 100 end
  return ns.Coins(c)
end

local function Pct(a, b)
  if not a or not b or b == 0 then return "" end
  local p = (a - b) / b * 100
  local col = (p > 5 and "|cff40ff40") or (p < -5 and "|cffff5050") or "|cffaaaaaa"
  return string.format("  %s(%+d%%)|r", col, math.floor(p + 0.5))
end

-- Länken först: den har med suffixet ("of Spirit"), precis som namnet i AH-breven
local function NameFrom(itemID, link)
  local name = link and link:match("%[(.-)%]")
  if not name and itemID then name = ns.GetItemInfo(itemID) end
  return name
end

-- Läs av sökresultatet för föremålet du klickat på
local function Gather()
  if not current or not ns.db then return nil end
  local list, qty, auctions, ownQty, full, link = {}, 0, 0, 0, true, nil

  if current.kind == "commodity" then
    local id = current.id
    for i = 1, (AH.GetNumCommoditySearchResults(id) or 0) do
      local r = AH.GetCommoditySearchResultInfo(id, i)
      if r and r.unitPrice and r.quantity then
        local own = r.numOwnerItems or 0          -- dina egna räknas inte som konkurrens
        local q = r.quantity - own
        ownQty = ownQty + own
        if q > 0 then
          list[#list + 1] = { qty = q, unit = r.unitPrice }
          qty, auctions = qty + q, auctions + 1
        end
      end
    end
    full = AH.HasFullCommoditySearchResults and AH.HasFullCommoditySearchResults(id)
  else
    local key = current.key
    for i = 1, (AH.GetNumItemSearchResults(key) or 0) do
      local r = AH.GetItemSearchResultInfo(key, i)
      if r and r.quantity and r.quantity > 0 then
        link = link or r.itemLink
        if r.containsOwnerItem then
          ownQty = ownQty + r.quantity
        elseif r.buyoutAmount and r.buyoutAmount > 0 then
          -- En rad är flera likadana auktioner med ett föremål var, och buyoutAmount är redan per styck
          list[#list + 1] = { qty = r.quantity, unit = r.buyoutAmount }
          qty, auctions = qty + r.quantity, auctions + r.quantity
        end
      end
    end
    full = AH.HasFullItemSearchResults and AH.HasFullItemSearchResults(key)
  end

  if #list == 0 then return nil end
  local name = NameFrom(current.id, link)
  if not name then return nil, true end -- föremålsdata inte laddad än

  table.sort(list, function(a, b) return a.unit < b.unit end)
  local g = { name = name, min = list[1].unit, qty = qty, auctions = auctions, ownQty = ownQty, full = full }
  if qty < MIN_QTY_FOR_PCT then
    g.likely = g.min
  else
    local target, acc = qty * PCT, 0
    for _, r in ipairs(list) do
      acc = acc + r.qty
      if acc >= target then g.likely = r.unit; break end
    end
  end
  g.cheapQty = 0
  for _, r in ipairs(list) do
    if r.unit < g.likely then g.cheapQty = g.cheapQty + r.qty end
  end

  ns.db.ah[name] = { t = time(), min = g.min, likely = g.likely, qty = g.qty, auctions = g.auctions }
  if current.id then ns.db.ids[name] = current.id end
  return g
end

local function EnsurePanel()
  if panel or not AuctionHouseFrame then return panel end
  panel = CreateFrame("Frame", nil, AuctionHouseFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
  panel:SetWidth(270)
  panel:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPRIGHT", 4, -56)
  panel:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",   -- helt tät, så att fönster bakom inte syns igenom
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  panel:SetBackdropColor(0.04, 0.04, 0.05, 1)
  panel.text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  panel.text:SetPoint("TOPLEFT", 10, -10)
  panel.text:SetWidth(250)
  panel.text:SetJustifyH("LEFT")
  panel.text:SetSpacing(2)
  -- Små knappar uppe till höger för att ändra storleken direkt i panelen
  local function SizeBtn(label, dx, step)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(20, 18)
    b:SetPoint("TOPRIGHT", dx, -6)
    b:SetText(label)
    b:SetScript("OnClick", function() ns.SetAHScale(ns.AHScale() + step) end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(L["Storlek på AH-panelen"] .. ": " .. math.floor(ns.AHScale() * 100 + 0.5) .. " %")
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  SizeBtn("+", -6, 0.1)
  SizeBtn("-", -28, -0.1)
  panel:SetScale(ns.AHScale())
  panel:Hide()
  return panel
end

-- Storlek på AH-panelen, 80-200 %
ns.AH_SCALE_MIN, ns.AH_SCALE_MAX = 0.8, 2.0
function ns.AHScale()
  local s = ns.db and ns.db.settings.ahScale or 1.2
  return math.max(ns.AH_SCALE_MIN, math.min(ns.AH_SCALE_MAX, s))
end
function ns.SetAHScale(s)
  if not ns.db then return end
  s = math.floor(s * 10 + 0.5) / 10
  ns.db.settings.ahScale = math.max(ns.AH_SCALE_MIN, math.min(ns.AH_SCALE_MAX, s))
  if panel then panel:SetScale(ns.AHScale()) end
  if ns.RefreshOptions then ns.RefreshOptions() end
end

local function Render()
  local p = EnsurePanel()
  if not p then return end
  local g, notCached = Gather()
  if not g then
    if notCached and not retried then      -- vänta på föremålsdata och försök en gång till
      retried = true
      C_Timer.After(0.5, Render)
    else
      p:Hide()
    end
    return
  end

  local s = ns.db.sales[g.name]
  local last = s and s[#s] and s[#s].unit
  local est = ns.Estimate(g.name)
  local out = { "|cff33ff99" .. L["SellTrend - AH-analys"] .. "|r", " ", "|cffffd100" .. g.name .. "|r" }
  out[#out + 1] = string.format(L["Listat: %d st i %d auktioner%s"], g.qty, g.auctions,
    g.ownQty > 0 and string.format(L[" |cffaaaaaa(+%d st dina)|r"], g.ownQty) or "")
  out[#out + 1] = L["Lägst/st: "] .. Money(g.min) ..
    (g.cheapQty > 0 and string.format(L[" |cffaaaaaa(%d st under troligt)|r"], g.cheapQty) or "")
  out[#out + 1] = "|cffffffff" .. L["Troligt/st: "] .. Money(g.likely) .. "|r"
  if last then
    out[#out + 1] = L["Ditt senaste/st: "] .. Money(last) .. Pct(g.likely, last)
    out[#out + 1] = L["Din median/st: "] .. Money(est) .. Pct(g.likely, est)
  else
    out[#out + 1] = "|cffaaaaaa" .. L["Ingen egen försäljning loggad än"] .. "|r"
  end
  local e = ns.db.expired[g.name]
  if e and #e > 0 then
    local pct = ns.SellThrough(g.name)
    local lastExp = e[#e].unit
    out[#out + 1] = "|cffff5050" .. string.format(L["Utgått %d ggr"], #e) .. "|r" ..
      string.format(L[" (%d%% sålda)"], math.floor(pct + 0.5)) ..
      (lastExp and (L[", senast listad för "] .. Money(lastExp)) or "")
    if lastExp and g.likely and lastExp > g.likely then
      out[#out + 1] = "|cffff9933" .. L["Senaste utgångna låg över troligt pris nu."] .. "|r"
    end
  end
  local v = ns.Verdict and ns.Verdict(g.name, current and current.id)
  if v then
    out[#out + 1] = string.format(L["Förväntat på AH (st), säljs %d av %d"], v.sold, v.n) .. ": " .. ns.SignedCoins(v.expected)
    if v.vendorBetter then
      out[#out + 1] = "|cffff9933" .. L["Sälj till handlare"] .. ": " .. Money(v.vendor) .. "|r"
    else
      out[#out + 1] = "|cff40ff40" .. L["AH lönar sig bättre än handlare"] .. "|r |cffaaaaaa(" .. Money(v.vendor) .. ")|r"
    end
  end
  if not g.full then
    out[#out + 1] = " "
    out[#out + 1] = "|cffff9933" .. L["Alla auktioner är inte inladdade - scrolla ner\ni listan för en säkrare analys."] .. "|r"
  end
  out[#out + 1] = " "
  out[#out + 1] = "|cff808080" .. L["Procent = troligt AH-pris jämfört med ditt pris."] .. "|r"

  p.text:SetText(table.concat(out, "\n"))
  p:SetHeight(p.text:GetStringHeight() + 22)
  p:Show()
  if ns.RequestRefresh then ns.RequestRefresh() end
end

local function Schedule()
  if pending then return end
  pending = true
  C_Timer.After(0.3, function()   -- eventen kommer flera gånger medan data laddas
    pending = false
    retried = false
    local ok, err = pcall(Render)
    if not ok then ns.Print("|cffff5050AH:|r " .. tostring(err)) end
  end)
end

-- Dina egna auktioner ger item-ID (ikoner) för allt du har ute
local function ScanOwned()
  if not ns.db or not AH.GetNumOwnedAuctions then return end
  for i = 1, (AH.GetNumOwnedAuctions() or 0) do
    local a = AH.GetOwnedAuctionInfo(i)
    local n = a and a.itemLink and a.itemLink:match("%[(.-)%]")
    if n and a.itemKey and a.itemKey.itemID then ns.db.ids[n] = a.itemKey.itemID end
  end
end

-- Kom ihåg vad du lägger upp, så att utgångna auktioner får ett listpris
local function PostedName(loc)
  local id = C_Item and C_Item.GetItemID and C_Item.GetItemID(loc)
  local name = C_Item and C_Item.GetItemName and C_Item.GetItemName(loc)
  if not name and id then name = ns.GetItemInfo(id) end
  if name and id then ns.db.ids[name] = id end
  return name
end

-- Deposition per styck för upplägget (nil om klienten inte kan räkna ut den)
local function DepositPer(total, quantity)
  if type(total) ~= "number" or total <= 0 then return nil end
  return total / math.max(1, quantity or 1)
end

if AH.PostCommodity then
  hooksecurefunc(AH, "PostCommodity", function(loc, duration, quantity, unitPrice)
    pcall(function()
      local n = PostedName(loc)
      if n and unitPrice and unitPrice > 0 then
        local dep
        if AH.CalculateCommodityDeposit and C_Item and C_Item.GetItemID then
          local ok, d = pcall(AH.CalculateCommodityDeposit, C_Item.GetItemID(loc), duration, quantity or 1)
          dep = ok and DepositPer(d, quantity) or nil
        end
        ns.RecordPost(n, unitPrice, quantity or 1, dep)
      end
    end)
  end)
end
if AH.PostItem then
  hooksecurefunc(AH, "PostItem", function(loc, duration, quantity, _, buyout)
    pcall(function()
      local n = PostedName(loc)
      if n and buyout and buyout > 0 then
        local dep
        if AH.CalculateItemDeposit then
          local ok, d = pcall(AH.CalculateItemDeposit, loc, duration, quantity or 1)
          dep = ok and DepositPer(d, quantity) or nil
        end
        ns.RecordPost(n, buyout, quantity or 1, dep)
      end
    end)
  end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "AUCTION_HOUSE_SHOW", "COMMODITY_SEARCH_RESULTS_UPDATED",
                     "ITEM_SEARCH_RESULTS_UPDATED", "OWNED_AUCTIONS_UPDATED" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, arg1)
  if event == "AUCTION_HOUSE_SHOW" then
    EnsurePanel()
    current = nil
    if panel then panel:Hide() end
  elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
    current = { kind = "commodity", id = arg1 }
    Schedule()
  elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
    if type(arg1) == "table" then current = { kind = "item", key = arg1, id = arg1.itemID } end
    Schedule()
  elseif event == "OWNED_AUCTIONS_UPDATED" then
    pcall(ScanOwned)
  end
end)
