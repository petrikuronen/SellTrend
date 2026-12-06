-- SellTrend - fönster: historik, trendgraf, bevakade föremål och summor

local ADDON, ns = ...

local W, H      = 820, 592
local PANEL_W   = 390
local LIST_W    = PANEL_W - 26   -- plats för scrollbaren
local ROW_H     = 20
local LEFT_X    = 16
local RIGHT_X   = 16 + PANEL_W + 14
local QMARK     = 134400         -- frågetecken-ikon

local f
local selectedName
local L = ns.L

-- Fasta texter som byts när språket ändras
local statics = {}
local function Static(obj, key, prefix)
  obj.lkey, obj.lpre = key, prefix or ""
  statics[#statics + 1] = obj
  obj:SetText(obj.lpre .. L[key])
  return obj
end

---------------------------------------------------------------------------
-- Hjälpfunktioner
---------------------------------------------------------------------------
local function Money(c)
  if not c then return "|cff808080-|r" end
  c = math.floor(c + 0.5)
  if c >= 10000 then c = math.floor(c / 100) * 100 end -- skippa koppar när det är guld
  return ns.Coins(c)
end

local function TrendText(p)
  if not p then return "" end
  local col = (p > 5 and "|cff40ff40") or (p < -5 and "|cffff5050") or "|cffaaaaaa"
  return string.format("%s%+d%%|r", col, math.floor(p + 0.5))
end

-- Kör fn och skriv ut fel + var det hände i chatten
local function Safe(fn, ...)
  local args = { ... }
  local ok, err = xpcall(function() return fn(unpack(args)) end, function(e)
    return tostring(e) .. "\n" .. (debugstack and debugstack(2, 8, 0) or "")
  end)
  if not ok then
    ns.Print("|cffff5050" .. L["Fel:"] .. "|r")
    for line in tostring(err):gmatch("[^\n]+") do print("  " .. line) end
  end
end

local function Text(parent, template, text)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  if text then fs:SetText(text) end
  return fs
end

---------------------------------------------------------------------------
-- Scroll-listor
---------------------------------------------------------------------------
local function CreateList(kind, x, y, h)
  local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  sf:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
  sf:SetSize(LIST_W, h)
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(LIST_W, h)
  sf:SetScrollChild(child)
  local bg = sf:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.3)
  sf.empty = Text(sf, "GameFontDisableSmall")
  sf.empty:SetPoint("CENTER")
  sf.empty:SetWidth(LIST_W - 30)
  sf.child, sf.rows, sf.kind = child, {}, kind
  return sf
end

local function Col(row, width, fromRight)
  local fs = Text(row)
  fs:SetWidth(width)
  fs:SetJustifyH("RIGHT")
  fs:SetWordWrap(false)
  fs:SetPoint("RIGHT", row, "RIGHT", -fromRight, 0)
  return fs
end

-- kolumner (avstånd från högerkanten): c1 = 145, c2 = 45, c3 = 2
local COLS = { { 95, 145 }, { 95, 45 }, { 42, 2 } }

local function Headers(list, name, c1, c2, c3)
  local out = {}
  local function H(text, width, fromRight)
    local fs = Static(Text(f, "GameFontNormalSmall"), text)
    fs:SetWidth(width)
    fs:SetJustifyH("RIGHT")
    fs:SetPoint("BOTTOMRIGHT", list, "TOPRIGHT", -fromRight, 3)
    out[#out + 1] = fs
  end
  local n = Static(Text(f, "GameFontNormalSmall"), name)
  n:SetPoint("BOTTOMLEFT", list, "TOPLEFT", 22, 3)
  H(c1, COLS[1][1], COLS[1][2]); H(c2, COLS[2][1], COLS[2][2]); H(c3, COLS[3][1], COLS[3][2])
  return out
end

local function Ignoring()
  return f and f.mode == "ignore"
end
ns.IgnoreMode = Ignoring  -- när ignoreringslistan visas lägger rutan och Alt-klick till där

local function RowOnEnter(self)
  local d = self.data
  if not d then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local link = d.id and select(2, ns.GetItemInfo(d.id))
  if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetText(d.name) end
  if self.list.kind == "hist" then
    GameTooltip:AddLine(L["Klick: visa trend  ·  Shift-klick: bevaka  ·  Ctrl-högerklick: radera historik"], 0.6, 0.6, 0.6, true)
  elseif Ignoring() then
    GameTooltip:AddLine(L["Högerklick: sluta ignorera"], 0.6, 0.6, 0.6, true)
  else
    GameTooltip:AddLine(L["Klick: visa trend  ·  Högerklick: sluta bevaka"], 0.6, 0.6, 0.6, true)
  end
  GameTooltip:Show()
end

local function RowOnClick(self, button)
  local d = self.data
  if not d then return end
  if self.list.kind == "hist" then
    if button == "LeftButton" and IsShiftKeyDown() then
      local id = ns.ItemIDFromName(d.name)
      if id then ns.Watch(id) else ns.Print(L["Hittar inte föremålet - dra in det i rutan istället."]) end
      return
    elseif button == "RightButton" and IsControlKeyDown() then
      StaticPopup_Show("SELLTREND_DELETE", d.name, nil, d.name)
      return
    end
  elseif button == "RightButton" then
    if Ignoring() then ns.Unignore(d.id) else ns.Unwatch(d.id) end
    return
  end
  if button == "LeftButton" then
    selectedName = d.name
    ns.Refresh()
  end
end

local function GetRow(list, i)
  local row = list.rows[i]
  if row then return row end
  row = CreateFrame("Button", nil, list.child)
  row.list = list
  row:SetHeight(ROW_H)
  row:SetPoint("TOPLEFT", list.child, "TOPLEFT", 0, -(i - 1) * ROW_H)
  row:SetPoint("TOPRIGHT", list.child, "TOPRIGHT", 0, -(i - 1) * ROW_H)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  if i % 2 == 0 then
    local s = row:CreateTexture(nil, "BACKGROUND")
    s:SetAllPoints(); s:SetColorTexture(1, 1, 1, 0.04)
  end
  row.sel = row:CreateTexture(nil, "BORDER")
  row.sel:SetAllPoints(); row.sel:SetColorTexture(0.2, 0.6, 1, 0.2); row.sel:Hide()
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.1)

  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(16, 16)
  row.icon:SetPoint("LEFT", 3, 0)
  row.c1 = Col(row, COLS[1][1], COLS[1][2])
  row.c2 = Col(row, COLS[2][1], COLS[2][2])
  row.c3 = Col(row, COLS[3][1], COLS[3][2])
  row.name = Text(row)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
  row.name:SetPoint("RIGHT", row.c1, "LEFT", -4, 0)

  row:SetScript("OnEnter", RowOnEnter)
  row:SetScript("OnLeave", GameTooltip_Hide)
  row:SetScript("OnClick", function(self, button) Safe(RowOnClick, self, button) end)
  list.rows[i] = row
  return row
end

local function FillList(list, data, fill, emptyText)
  for i, d in ipairs(data) do
    local row = GetRow(list, i)
    row.data = d
    row.icon:SetTexture(d.icon or QMARK)
    row.name:SetText(d.name)
    fill(row, d)
    row.sel:SetShown(d.name == selectedName)
    row:Show()
  end
  for i = #data + 1, #list.rows do list.rows[i]:Hide(); list.rows[i].data = nil end
  list.child:SetHeight(math.max(1, #data * ROW_H))
  list.empty:SetText(#data == 0 and emptyText or "")
end

---------------------------------------------------------------------------
-- Trendgraf
---------------------------------------------------------------------------
local PADL, PADR, PADT, PADB = 12, 58, 30, 20   -- högermarginalen har plats för prisetiketterna
local MIN_SPAN = 0.20   -- skalan visar minst ±10 % runt priset, så små ändringar ser små ut
local MAX_POINTS = 50

local function DotOnEnter(self)
  local s = self.sale
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:SetText((s.approx and "~ " or "") .. date("%Y-%m-%d %H:%M", s.t))
  if s.approx then
    GameTooltip:AddLine(L["Ungefärlig tid: när brevet hämtades (du var inte inloggad när det hände)."], 0.6, 0.6, 0.6, true)
  end
  if s.sold then
    GameTooltip:AddLine("|cff40ff40" .. L["Såld"] .. "|r")
    GameTooltip:AddDoubleLine(L["Pris/st"], Money(s.unit), 1, 1, 1, 1, 1, 1)
  else
    GameTooltip:AddLine("|cffff5050" .. L["Utgången - såldes inte"] .. "|r")
    GameTooltip:AddDoubleLine(L["Listad för/st"], Money(s.unit), 1, 1, 1, 1, 1, 1)
  end
  if s.count and s.count > 1 then GameTooltip:AddDoubleLine(L["Antal"], s.count, 1, 1, 1, 1, 1, 1) end
  if s.net then GameTooltip:AddDoubleLine(L["Fick (efter avgift)"], Money(s.net), 1, 1, 1, 1, 1, 1) end
  GameTooltip:Show()
end

local function GetLine(g, i)
  local l = g.lines[i]
  if not l then
    l = g:CreateLine(nil, "ARTWORK")
    l:SetThickness(2)
    l:SetColorTexture(0.25, 0.75, 1, 1)
    g.lines[i] = l
  end
  return l
end

local function GetDot(g, i)
  local d = g.dots[i]
  if not d then
    d = CreateFrame("Frame", nil, g)
    d:SetSize(10, 10)
    d.tex = d:CreateTexture(nil, "OVERLAY")
    d.tex:SetSize(6, 6); d.tex:SetPoint("CENTER")
    d:SetScript("OnEnter", DotOnEnter)
    d:SetScript("OnLeave", GameTooltip_Hide)
    g.dots[i] = d
  end
  return d
end

local function DrawGraph(name)
  local g = f.graph
  for _, l in ipairs(g.lines) do l:Hide() end
  for _, d in ipairs(g.dots) do d:Hide() end
  g.estLine:Hide()
  g.maxL:SetText(""); g.minL:SetText(""); g.d1:SetText(""); g.d2:SetText("")

  if not name then
    g.title:SetText(L["Klicka på ett föremål för att se pristrenden"])
    return
  end
  local s = ns.db.sales[name] or {}
  local e = ns.db.expired[name] or {}

  -- sålda (gula, sammanbundna) och utgångna (röda) i tidsordning
  local evs = {}
  for _, x in ipairs(s) do evs[#evs + 1] = { t = x.t, approx = x.approx, unit = x.unit, count = x.count, net = x.net, sold = true } end
  for _, x in ipairs(e) do
    if x.unit then evs[#evs + 1] = { t = x.t, approx = x.approx, unit = x.unit, count = x.count, sold = false } end
  end
  if #evs == 0 then
    g.title:SetText(#e > 0 and string.format(L["%s - %d utgångna, listpris okänt"], name, #e)
      or string.format(L["%s - ingen försäljning loggad än"], name))
    return
  end
  table.sort(evs, function(a, b) return a.t < b.t end)

  local n = #evs
  local first = math.max(1, n - MAX_POINTS + 1)
  local dataLo, dataHi = math.huge, 0
  for i = first, n do
    dataLo = math.min(dataLo, evs[i].unit); dataHi = math.max(dataHi, evs[i].unit)
  end
  -- Skalan: minst MIN_SPAN av mittpriset, plus 10 % luft över och under
  local mid = (dataLo + dataHi) / 2
  local span = math.max(dataHi - dataLo, mid * MIN_SPAN, 2)
  local lo = math.max(0, mid - span / 2 - span * 0.1)
  local hi = mid + span / 2 + span * 0.1

  local gw = g:GetWidth() - PADL - PADR
  local gh = g:GetHeight() - PADT - PADB
  local count = n - first + 1
  local function Y(v) return PADB + (v - lo) / (hi - lo) * gh end

  local px, py, li = nil, nil, 0
  for i = first, n do
    local k = i - first
    local x = PADL + (count == 1 and gw / 2 or k / (count - 1) * gw)
    local y = Y(evs[i].unit)
    local dot = GetDot(g, k + 1)
    dot.sale = evs[i]
    if evs[i].sold then dot.tex:SetColorTexture(1, 0.85, 0.3, 1) else dot.tex:SetColorTexture(1, 0.3, 0.3, 1) end
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", g, "BOTTOMLEFT", x, y)
    dot:Show()
    if evs[i].sold then
      if px then
        li = li + 1
        local l = GetLine(g, li)
        l:SetStartPoint("BOTTOMLEFT", g, px, py)
        l:SetEndPoint("BOTTOMLEFT", g, x, y)
        l:Show()
      end
      px, py = x, y
    end
  end

  local est = ns.Estimate(name)
  if est then
    local ey = Y(est)
    g.estLine:SetStartPoint("BOTTOMLEFT", g, PADL, ey)
    g.estLine:SetEndPoint("BOTTOMLEFT", g, PADL + gw, ey)
    g.estLine:Show()
  end

  g.title:SetText(string.format(L["%s  |cffaaaaaa(%d sålda, |cffff5050%d utgångna|cffaaaaaa)|r  %s"],
    name, #s, #e, TrendText(ns.TrendPct(name))))
  -- Etiketterna i högermarginalen, i höjd med högsta och lägsta priset
  g.maxL:ClearAllPoints()
  g.maxL:SetPoint("RIGHT", g, "BOTTOMRIGHT", -6, Y(dataHi))
  g.maxL:SetText(Money(dataHi))
  g.minL:ClearAllPoints()
  g.minL:SetPoint("RIGHT", g, "BOTTOMRIGHT", -6, Y(dataLo))
  g.minL:SetText((Y(dataHi) - Y(dataLo) >= 12) and Money(dataLo) or "")   -- dölj om de skulle krocka
  g.d1:SetText(date("%d/%m", evs[first].t))
  g.d2:SetText(date("%d/%m", evs[n].t))
end

---------------------------------------------------------------------------
-- Bygg fönstret
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Karaktärspanelen: välj vilka karaktärer som räknas ihop i väskans tooltip
---------------------------------------------------------------------------
local function BuildCharPanel()
  local p = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
  p:SetWidth(270)
  p:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, 0)
  p:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
  })
  p:SetBackdropColor(0, 0, 0, 0.9)
  p:EnableMouse(true)
  p.title = Static(Text(p, "GameFontNormal"), "Karaktärer")
  p.title:SetPoint("TOPLEFT", 12, -12)
  p.note = Text(p, "GameFontDisableSmall")
  p.note:SetWidth(246)
  p.note:SetJustifyH("LEFT")
  p.note:SetPoint("BOTTOMLEFT", 12, 10)

  -- Listan rullar om den inte får plats (panelen blir aldrig högre än huvudfönstret)
  local sf = CreateFrame("ScrollFrame", nil, p)
  sf:SetPoint("TOPLEFT", 4, -32)
  sf:EnableMouseWheel(true)
  local content = CreateFrame("Frame", nil, sf)
  content:SetSize(250, 10)
  sf:SetScrollChild(content)

  local bar = CreateFrame("Slider", nil, p)
  bar:SetOrientation("VERTICAL")
  bar:SetWidth(10)
  bar:SetPoint("TOPRIGHT", p, "TOPRIGHT", -6, -34)
  local track = bar:CreateTexture(nil, "BACKGROUND")
  track:SetAllPoints()
  track:SetColorTexture(1, 1, 1, 0.08)
  local thumb = bar:CreateTexture(nil, "OVERLAY")
  thumb:SetColorTexture(0.6, 0.6, 0.6, 0.8)
  thumb:SetSize(10, 30)
  bar:SetThumbTexture(thumb)
  bar:SetMinMaxValues(0, 0)
  bar:SetValueStep(1)
  bar:SetValue(0)
  bar:SetScript("OnValueChanged", function(_, v) sf:SetVerticalScroll(v) end)
  sf:SetScript("OnMouseWheel", function(_, d)
    local lo, hi = bar:GetMinMaxValues()
    bar:SetValue(math.max(lo, math.min(hi, bar:GetValue() - d * 44)))
  end)
  bar:Hide()

  p.sf, p.content, p.bar = sf, content, bar
  p.heads, p.boxes = {}, {}
  p.total = Text(content, "GameFontNormalSmall")
  p.totalV = Text(content, "GameFontHighlightSmall")
  p:Hide()
  f.charPanel = p
end

local function RefreshCharPanel()
  local p = f and f.charPanel
  if not p or not p:IsShown() then return end
  local c0 = p.content
  for _, h in ipairs(p.heads) do h:Hide() end
  for _, b in ipairs(p.boxes) do b:Hide(); b.label:Hide(); b.money:Hide() end
  p.total:Hide(); p.totalV:Hide()
  ns.SaveMoney()

  local cur = ns.CharKey()
  local me = cur and ns.db.chars[cur]
  local myGroup = me and ns.GroupId(me)
  local groups, order = {}, {}
  for key, c in pairs(ns.db.chars) do
    local gid = ns.GroupId(c)
    if not groups[gid] then groups[gid] = { label = ns.GroupLabel(c), list = {} }; order[#order + 1] = gid end
    table.insert(groups[gid].list, { key = key, c = c })
  end
  table.sort(order, function(a, b)
    if a == myGroup then return true elseif b == myGroup then return false end
    return a < b
  end)

  local y, hi, bi = -4, 0, 0
  for _, gid in ipairs(order) do
    local grp, active = groups[gid], gid == myGroup
    hi = hi + 1
    local h = p.heads[hi] or Text(c0, "GameFontNormalSmall")
    p.heads[hi] = h
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 8, y)
    h:SetText(grp.label)
    if active then h:SetTextColor(1, 0.82, 0) else h:SetTextColor(0.5, 0.5, 0.5) end
    h:Show()
    y = y - 18
    table.sort(grp.list, function(a, b) return (a.c.name or "") < (b.c.name or "") end)
    local sum, counted = 0, 0
    for _, e in ipairs(grp.list) do
      bi = bi + 1
      local b = p.boxes[bi]
      if not b then
        b = CreateFrame("CheckButton", nil, c0, "UICheckButtonTemplate")
        b:SetSize(20, 20)
        b.label = Text(c0, "GameFontHighlightSmall")
        b.label:SetPoint("LEFT", b, "RIGHT", 2, 0)
        b.money = Text(c0, "GameFontHighlightSmall")
        b.money:SetPoint("RIGHT", b, "LEFT", 232, 0)   -- högerkant 244 px in i listan
        b:SetScript("OnEnter", function(self)
          local c = ns.db.chars[self.key]
          if not c then return end
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          GameTooltip:SetText(c.name or self.key)
          if self.key == ns.CharKey() then
            GameTooltip:AddLine(L["Inloggad nu"], 0.7, 0.7, 0.7)
          elseif c.moneyAt then
            GameTooltip:AddLine(string.format(L["Pengar från senast inloggad: %s"], date("%d/%m %H:%M", c.moneyAt)), 0.7, 0.7, 0.7)
          else
            GameTooltip:AddLine(L["Inte inloggad sedan uppdateringen, pengar saknas."], 0.7, 0.7, 0.7)
          end
          if c.money then GameTooltip:AddLine(ns.Coins(c.money), 1, 1, 1) end
          GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self)
          local me = ns.db.chars[ns.CharKey() or ""]
          if me then
            me.merge = me.merge or {}
            me.merge[self.key] = self:GetChecked() and true or nil   -- gäller bara den inloggade karaktären
          end
          ns.RequestRefresh()
        end)
        p.boxes[bi] = b
      end
      local isMe = e.key == cur
      b.key = e.key
      b:ClearAllPoints(); b:SetPoint("TOPLEFT", 12, y)
      local checked = isMe or (me and me.merge and me.merge[e.key]) or false
      b:SetChecked(checked)
      if isMe then b:Disable() else b:Enable() end      -- du själv räknas alltid
      b.label:SetText((e.c.name or e.key) .. (isMe and (" |cff808080" .. L["(du)"] .. "|r") or ""))
      b.money:SetText(e.c.money and ns.ShortCoins(e.c.money) or "-")
      if active then
        b.label:SetTextColor(1, 1, 1); b.money:SetTextColor(1, 1, 1)
      else
        b.label:SetTextColor(0.5, 0.5, 0.5); b.money:SetTextColor(0.5, 0.5, 0.5)
      end
      if active and checked and e.c.money then sum, counted = sum + e.c.money, counted + 1 end
      b:Show(); b.label:Show(); b.money:Show()
      y = y - 22
    end
    -- Summan av de ibockade (bara i din egen grupp, där bockarna gäller)
    if active and counted > 1 then
      p.total:ClearAllPoints(); p.total:SetPoint("TOPLEFT", 16, y - 2)
      p.total:SetText(L["Totalt ibockade"])
      p.totalV:ClearAllPoints(); p.totalV:SetPoint("RIGHT", p.total, "LEFT", 228, 0)
      p.totalV:SetText(ns.ShortCoins(sum))
      p.total:SetTextColor(1, 0.82, 0); p.totalV:SetTextColor(1, 0.82, 0)
      p.total:Show(); p.totalV:Show()
      y = y - 18
    end
    y = y - 6
  end

  p.note:SetText(L["Bockarna gäller bara den karaktär du är inloggad på. Bockade karaktärer på samma realm och faction räknas ihop i väskans tooltip. Pengar kan inte flyttas till andra realms eller den andra factionen, så de räknas aldrig ihop."])
  local listH, noteH = -y, p.note:GetStringHeight()
  local maxH = f:GetHeight()
  local h = math.min(maxH, 32 + listH + 8 + noteH + 14)
  p:SetHeight(h)
  local viewH = h - 32 - noteH - 22
  p.content:SetHeight(listH)
  p.sf:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -18, noteH + 22)
  local over = math.max(0, listH - viewH)
  p.bar:SetMinMaxValues(0, over)
  p.bar:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -6, noteH + 22)
  if over > 0 then
    p.bar:Show()
    if p.bar:GetValue() > over then p.bar:SetValue(over) end
  else
    p.bar:SetValue(0); p.bar:Hide()
  end
  p.sf:SetVerticalScroll(p.bar:GetValue())
end
ns.RefreshCharPanel = function() pcall(RefreshCharPanel) end

local function Build()
  f = CreateFrame("Frame", "SellTrendFrame", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(W, H)
  f:SetPoint("CENTER")
  f:SetFrameStrata("HIGH")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:SetClampedToScreen(true)
  f:SetScale(ns.UIScale())
  f:Hide()
  tinsert(UISpecialFrames, "SellTrendFrame") -- stäng med Esc

  local title = Static(Text(f, "GameFontHighlight"), "försäljningar & värde", "|cff33ff99SellTrend|r - ")
  title:SetPoint("TOP", 0, -5)

  -- Inställningar (språk, chatt, minikarta...) ligger under Options -> AddOns -> SellTrend
  local ob = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  ob:SetSize(110, 18)
  ob:SetPoint("TOPRIGHT", f, "TOPRIGHT", -28, -3)
  Static(ob, "Inställningar")
  ob:SetScript("OnClick", function() ns.OpenOptions() end)
  f.optBtn = ob

  -- Vänster: historik
  local h1 = Static(Text(f, "GameFontNormal"), "Försäljningshistorik")
  h1:SetPoint("TOPLEFT", LEFT_X, -32)
  f.hist = CreateList("hist", LEFT_X, -68, 200)
  Headers(f.hist, "Föremål", "Uppskattat/st", "Senast/st", "Trend")

  -- Vänster: graf
  local g = CreateFrame("Frame", nil, f)
  g:SetPoint("TOPLEFT", LEFT_X, -282)
  g:SetSize(PANEL_W, 190)
  local gbg = g:CreateTexture(nil, "BACKGROUND")
  gbg:SetAllPoints(); gbg:SetColorTexture(0, 0, 0, 0.35)
  g.lines, g.dots = {}, {}
  g.title = Text(g, "GameFontNormalSmall"); g.title:SetPoint("TOPLEFT", 8, -7); g.title:SetPoint("TOPRIGHT", -8, -7); g.title:SetJustifyH("LEFT")
  g.maxL = Text(g, "GameFontDisableSmall"); g.maxL:SetJustifyH("RIGHT")
  g.minL = Text(g, "GameFontDisableSmall"); g.minL:SetJustifyH("RIGHT")
  g.d1   = Text(g, "GameFontDisableSmall"); g.d1:SetPoint("BOTTOMLEFT", 8, 4)
  g.d2   = Text(g, "GameFontDisableSmall"); g.d2:SetPoint("BOTTOMRIGHT", -8, 4)
  g.estLine = g:CreateLine(nil, "BORDER")
  g.estLine:SetThickness(1)
  g.estLine:SetColorTexture(1, 0.85, 0.3, 0.35)
  f.graph = g

  -- Höger: bevakade
  local h2 = Static(Text(f, "GameFontNormal"), "Bevakade föremål")
  h2:SetPoint("TOPLEFT", RIGHT_X, -32)
  f.h2 = h2

  -- Växla listan mellan bevakade och ignorerade föremål
  local mb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  mb:SetSize(130, 20)
  mb:SetPoint("TOPRIGHT", f, "TOPLEFT", RIGHT_X + LIST_W, -28)
  mb:SetScript("OnClick", function()
    f.mode = Ignoring() and "watch" or "ignore"
    f.h2.lkey = Ignoring() and "Ignorerade föremål" or "Bevakade föremål"
    f.watchHdr[1].lkey = Ignoring() and "Handlare/st" or "Uppskattat/st"
    f.hint.lkey = Ignoring() and "Dra hit ett föremål eller Alt-klicka det i AH/väskan\nför att ignorera det i väskvärdet."
      or "Dra hit ett föremål eller Alt-klicka det i AH/väskan.\nHåll även Ctrl för att ignorera det i väskvärdet."
    ns.ApplyLang()
  end)
  f.modeBtn = mb

  local slot = CreateFrame("Button", nil, f)
  slot:SetSize(36, 36)
  slot:SetPoint("TOPLEFT", RIGHT_X, -52)
  local st = slot:CreateTexture(nil, "BACKGROUND")
  st:SetAllPoints(); st:SetTexture("Interface\\PaperDoll\\UI-Backpack-EmptySlot")
  slot:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  local function TakeCursor()
    local kind, id = GetCursorInfo()
    if kind == "item" and id then
      if IsControlKeyDown() or Ignoring() then ns.Ignore(id) else ns.Watch(id) end
      ClearCursor()
    end
  end
  slot:SetScript("OnReceiveDrag", function() Safe(TakeCursor) end)
  slot:SetScript("OnClick", function() Safe(TakeCursor) end)
  slot:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L["Dra hit ett föremål"])
    if Ignoring() then
      GameTooltip:AddLine(L["Föremålet ignoreras i väskvärdet."], 1, 1, 1, true)
    else
      GameTooltip:AddLine(L["Föremålet läggs till i bevakningen och värderas efter dina tidigare försäljningar."], 1, 1, 1, true)
      GameTooltip:AddLine(L["Håll Ctrl när du släpper för att ignorera föremålet i väskvärdet istället."], 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
  end)
  slot:SetScript("OnLeave", GameTooltip_Hide)

  local hint = Static(Text(f, "GameFontHighlightSmall"), "Dra hit ett föremål eller Alt-klicka det i AH/väskan.\nHåll även Ctrl för att ignorera det i väskvärdet.")
  hint:SetPoint("LEFT", slot, "RIGHT", 8, 0)
  hint:SetJustifyH("LEFT")
  f.hint = hint

  f.watch = CreateList("watch", RIGHT_X, -134, 200)
  f.watchHdr = Headers(f.watch, "Föremål", "Uppskattat/st", "Värde", "Antal")

  -- Summor
  local function SumRow(y, big)
    local l = Text(f, big and "GameFontNormalLarge" or "GameFontHighlight")
    l:SetPoint("TOPLEFT", RIGHT_X, y)
    local v = Text(f, big and "GameFontHighlightLarge" or "GameFontHighlight")
    v:SetPoint("TOPRIGHT", f, "TOPLEFT", RIGHT_X + LIST_W, y)
    return l, v
  end
  f.junkL,  f.junkV  = SumRow(-346)
  f.vendL,  f.vendV  = SumRow(-366)
  f.watchL, f.watchV = SumRow(-386)
  local div = f:CreateTexture(nil, "ARTWORK")
  div:SetColorTexture(1, 1, 1, 0.25)
  div:SetHeight(1)
  div:SetPoint("TOPLEFT", RIGHT_X, -408)
  div:SetWidth(LIST_W)
  f.totL,   f.totV   = SumRow(-416, true)
  Static(f.totL, "Värde i väskorna")
  f.note = Text(f, "GameFontDisableSmall")
  f.note:SetPoint("TOPLEFT", RIGHT_X, -442)
  f.note:SetWidth(LIST_W)
  f.note:SetJustifyH("LEFT")

  -- Intäkter (hela bredden, längst ner)
  local div2 = f:CreateTexture(nil, "ARTWORK")
  div2:SetColorTexture(1, 1, 1, 0.25)
  div2:SetHeight(1)
  div2:SetPoint("TOPLEFT", LEFT_X, -506)
  div2:SetPoint("TOPRIGHT", -16, -506)
  f.sinceL = Text(f, "GameFontNormal")
  f.sinceL:SetPoint("TOPLEFT", LEFT_X, -516)
  f.todayL = Text(f, "GameFontNormal")
  f.todayL:SetPoint("TOPLEFT", LEFT_X, -538)
  -- Farm-session (startar när du trycker Nollställ)
  f.sessL = Text(f, "GameFontNormal")
  f.sessL:SetPoint("TOPLEFT", LEFT_X, -560)
  local sh = CreateFrame("Frame", nil, f)
  sh:SetPoint("TOPLEFT", f.sessL, "TOPLEFT", 0, 2)
  sh:SetPoint("BOTTOMRIGHT", f.sessL, "BOTTOMRIGHT", 0, -2)
  sh:EnableMouse(true)
  sh:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["Farm-session"])
    GameTooltip:AddLine(L["Startar när du trycker Nollställ. Räknar det du har sålt plus hur mycket väskvärdet har ökat, och delar med tiden du har varit inloggad."], 1, 1, 1, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Väskvärdet sjunker om du köper saker, lägger något i banken, gör av med mana o.d. eller lägger upp på AH (tills det säljs). Då blir timvärdet för lågt."], 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
  end)
  sh:SetScript("OnLeave", GameTooltip_Hide)
  f.sessHit = sh
  local rb = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  rb:SetSize(100, 22)
  rb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -518)
  Static(rb, "Nollställ")
  rb:SetScript("OnClick", function() ns.ResetStats() end)

  local cbtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  cbtn:SetSize(110, 22)
  cbtn:SetPoint("RIGHT", rb, "LEFT", -6, 0)
  Static(cbtn, "Karaktärer")
  BuildCharPanel()
  cbtn:SetScript("OnClick", function()
    f.charPanel:SetShown(not f.charPanel:IsShown())
    RefreshCharPanel()
  end)

  f:SetScript("OnShow", function() ns.Refresh() end)
  -- Sessionstiden tickar: uppdatera var 30:e sekund medan fönstret är öppet
  if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(30, function() if f and f:IsShown() then ns.Refresh() end end)
  end

  StaticPopupDialogs["SELLTREND_DELETE"] = {
    text = L["Radera all försäljningshistorik för %s?"],
    button1 = YES, button2 = NO,
    OnAccept = function(_, data)
      ns.db.sales[data] = nil
      ns.db.expired[data] = nil
      if selectedName == data then selectedName = nil end
      ns.Refresh()
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
  }
end

-- Byt alla texter till valt språk utan /reload
function ns.ApplyLang()
  for _, o in ipairs(statics) do o:SetText(o.lpre .. L[o.lkey]) end
  if StaticPopupDialogs.SELLTREND_DELETE then
    StaticPopupDialogs.SELLTREND_DELETE.text = L["Radera all försäljningshistorik för %s?"]
  end
  if ns.RefreshOptions then ns.RefreshOptions() end
  if f then ns.Refresh() end
end

---------------------------------------------------------------------------
-- Uppdatering
---------------------------------------------------------------------------
local DoRefresh
local function Trace(e)
  return tostring(e) .. "\n" .. (debugstack and debugstack(2, 8, 0) or "")
end

function ns.Refresh()
  if type(DoRefresh) ~= "function" then ns.Print("|cffff5050DoRefresh saknas|r"); return end
  local ok, err = xpcall(DoRefresh, Trace)
  if not ok then
    ns.Print("|cffff5050" .. L["Fel vid uppdatering:"] .. "|r")
    for line in tostring(err):gmatch("[^\n]+") do print("  " .. line) end
  end
end

DoRefresh = function()
  if not f or not f:IsShown() or not ns.db then return end
  local bag = ns.BagValue()

  local hrows = ns.BuildHistoryRows()
  if not selectedName and hrows[1] then selectedName = hrows[1].name end
  FillList(f.hist, hrows, function(row, d)
    if d.expN > 0 then row.name:SetText(d.name .. string.format(L[" |cffff5050(%d utg.)|r"], d.expN)) end
    row.c1:SetText(Money(d.est))
    row.c2:SetText(Money(d.last and d.last.unit))
    row.c3:SetText(TrendText(d.trend))
  end, L["Inga försäljningar än.\nÖppna brevlådan när du har sålt något på AH."])

  local nIgnored = 0
  for _ in pairs(ns.db.ignore) do nIgnored = nIgnored + 1 end
  if Ignoring() then
    f.modeBtn:SetText(L["Visa bevakade"])
    FillList(f.watch, ns.BuildIgnoreRows(bag.ignored), function(row, d)
      row.name:SetText("|cff808080" .. d.name .. "|r")
      row.c1:SetText(Money(d.est))
      row.c2:SetText(d.count > 0 and ("|cff808080" .. Money(d.value) .. "|r") or "|cff808080-|r")
      row.c3:SetText(d.count > 0 and d.count or "|cff8080800|r")
    end, L["Inga ignorerade föremål.\nHåll Ctrl och dra in något i rutan,\neller Ctrl+Alt-klicka ett föremål."])
  else
    f.modeBtn:SetText(string.format(L["Ignorerade (%d)"], nIgnored))
    local wrows = ns.BuildWatchRows(bag.counts)
    FillList(f.watch, wrows, function(row, d)
      if d.vendorBetter then row.name:SetText(d.name .. " |cffff9933V|r") end
      row.c1:SetText(d.fromAH and ("|cffaaaaaa*|r" .. Money(d.est)) or Money(d.est))
      row.c2:SetText(d.count > 0 and Money(d.value) or "|cff808080-|r")
      row.c3:SetText(d.count > 0 and d.count or "|cff8080800|r")
    end, L["Inga bevakade föremål.\nDra in något i rutan ovanför."])
  end


  f.junkL:SetText(string.format(L["|cff9d9d9dGråa föremål|r (%d st)"], bag.junkCount))
  f.junkV:SetText(Money(bag.junk))
  f.vendL:SetText(string.format(L["Övriga, handlarpris (%d st)"], bag.vendorCount))
  f.vendV:SetText(Money(bag.vendor))
  f.watchL:SetText(string.format(L["|cff66ccffBevakade|r, uppskattat AH (%d st)"], bag.ahCount))
  f.watchV:SetText(Money(bag.ah))
  f.totV:SetText(Money(bag.total))
  f.note:SetText(string.format(L["AH-värde efter 5%% avgift = median av de %d senaste försäljningarna. * = AH-pris (ingen egen försäljning än). Bevakade utan prisdata räknas som handlarpris."],
    ns.ESTIMATE_SAMPLES) ..
    L["  |cffff9933V|r = går ut för ofta, lönar sig bättre hos handlaren och räknas till handlarpris."] ..
    (bag.ignoredCount > 0 and ("  " .. string.format(L["%d st ignorerade räknas inte."], bag.ignoredCount)) or "") ..
    (bag.pending and L["  (Laddar föremålsdata...)"] or ""))

  local s = ns.Stats()
  f.sinceL:SetText(string.format(L["Sålt sedan %s:  |cffffffffAH %s   Handlare %s|r   =  %s"],
    date("%d/%m %H:%M", s.resetAt), Money(s.ah), Money(s.vendor), Money(s.ah + s.vendor)))
  f.todayL:SetText(string.format(L["Sålt idag:  |cffffffffAH %s   Handlare %s|r   =  %s"],
    Money(s.dayAh), Money(s.dayVendor), Money(s.dayAh + s.dayVendor)))
  local ses = ns.Session(bag)
  if ses then
    f.sessL:SetText(string.format(L["Session %s:  |cffffffffsålt %s  +  väskvärde %s|r  =  %s   %s"],
      ns.Duration(ses.secs), Money(ses.sold), (ses.delta >= 0 and "+" or "") .. ns.SignedCoins(ses.delta),
      ns.SignedCoins(ses.sum),
      ses.perHour and ("|cff66ccff(" .. ns.SignedCoins(ses.perHour) .. L["/h"] .. ")|r") or ("|cff808080" .. L["(timvärde efter 5 min)"] .. "|r")))
  else
    f.sessL:SetText("|cff808080" .. L["Tryck Nollställ för att starta en farm-session med guld per timme."] .. "|r")
  end

  DrawGraph(selectedName)
  RefreshCharPanel()
end

local pending
function ns.RequestRefresh()
  if pending or not (f and f:IsShown()) then return end
  pending = true
  C_Timer.After(0.25, function()
    pending = false
    ns.Refresh()
  end)
end

-- Storlek på huvudfönstret, 80-150 % (allt i fönstret skalas, även karaktärspanelen)
ns.UI_SCALE_MIN, ns.UI_SCALE_MAX = 0.8, 1.5
function ns.UIScale()
  local s = ns.db and ns.db.settings.uiScale or 1.0
  return math.max(ns.UI_SCALE_MIN, math.min(ns.UI_SCALE_MAX, s))
end
function ns.SetUIScale(s)
  if not ns.db then return end
  s = math.floor(s * 10 + 0.5) / 10
  ns.db.settings.uiScale = math.max(ns.UI_SCALE_MIN, math.min(ns.UI_SCALE_MAX, s))
  if f then f:SetScale(ns.UIScale()) end
  if ns.RefreshOptions then ns.RefreshOptions() end
end

function ns.ToggleUI()
  if not f then
    local ok, err = pcall(Build)
    if not ok then ns.Print("|cffff5050" .. L["Fel när fönstret byggdes:"] .. "|r " .. tostring(err)); f = nil; return end
  end
  f:SetShown(not f:IsShown())
end
