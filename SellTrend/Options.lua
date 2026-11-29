-- SellTrend - inställningar under Options -> AddOns -> SellTrend
-- Använder spelets eget inställnings-API (Settings) och faller tillbaka på det
-- äldre InterfaceOptions om det saknas. Inga bibliotek.
local ADDON, ns = ...
local L = ns.L

local panel, category
local texts, checks, langs = {}, {}, {}

-- Text som byts när språket ändras
local function T(parent, font, key)
  local fs = parent:CreateFontString(nil, "ARTWORK", font)
  fs.lkey = key
  texts[#texts + 1] = fs
  return fs
end

local function Check(y, key, tipKey, get, set)
  local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  cb:SetSize(26, 26)
  cb:SetPoint("TOPLEFT", 20, y)
  cb.label = T(panel, "GameFontHighlight", key)
  cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 1)
  cb.tip = T(panel, "GameFontDisableSmall", tipKey)
  cb.tip:SetPoint("TOPLEFT", cb.label, "BOTTOMLEFT", 0, -3)
  cb.tip:SetWidth(480)
  cb.tip:SetJustifyH("LEFT")
  cb.get = get
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false); ns.RefreshOptions() end)
  checks[#checks + 1] = cb
  return cb
end

function ns.RefreshOptions()
  if not panel or not ns.db then return end
  for _, fs in ipairs(texts) do fs:SetText(L[fs.lkey]) end
  for _, cb in ipairs(checks) do cb:SetChecked(cb.get() and true or false) end
  for _, rb in ipairs(langs) do rb:SetChecked(ns.Lang() == rb.code) end
  local ver = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "?"
  panel.ver:SetText(L["Version "] .. ver)
end

local function Build()
  if panel then return end
  panel = CreateFrame("Frame")
  panel.name = "SellTrend"

  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText("|cff33ff99SellTrend|r")
  panel.ver = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  panel.ver:SetPoint("LEFT", title, "RIGHT", 10, -1)

  -- Språk: en rad per språk, så fler kan läggas till senare (ns.LANGS i Locale.lua)
  local h1 = T(panel, "GameFontNormal", "Språk")
  h1:SetPoint("TOPLEFT", 16, -56)
  local y = -76
  for _, lg in ipairs(ns.LANGS) do
    local rb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    rb:SetSize(26, 26)
    rb:SetPoint("TOPLEFT", 20, y)
    rb.code = lg.code
    rb.label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    rb.label:SetPoint("LEFT", rb, "RIGHT", 4, 1)
    rb.label:SetText(lg.name)   -- språknamnet skrivs alltid på sitt eget språk
    rb:SetScript("OnClick", function(self)
      ns.SetLang(self.code, true)
      ns.RefreshOptions()
    end)
    langs[#langs + 1] = rb
    y = y - 26
  end
  local ltip = T(panel, "GameFontDisableSmall", "Gäller alla texter i SellTrend, även meddelanden i chatten.")
  ltip:SetPoint("TOPLEFT", 24, y - 2)

  local h2 = T(panel, "GameFontNormal", "Allmänt")
  h2:SetPoint("TOPLEFT", 16, y - 32)
  y = y - 54
  Check(y, "Logg i chatten",
    "Meddelanden om sålda och utgångna auktioner, bevakningar m.m. Fel och svar på kommandon visas alltid.",
    function() return ns.db.settings.chat ~= false end,
    function(on) ns.SetChat(on, true) end)
  Check(y - 48, "Bevaka sålda föremål automatiskt",
    "Föremål du säljer på AH läggs till i bevakningslistan och värderas till uppskattat AH-pris i väskorna.",
    function() return ns.db.settings.autoWatch end,
    function(on) ns.db.settings.autoWatch = on; if ns.RequestRefresh then ns.RequestRefresh() end end)
  Check(y - 96, "Knapp vid minikartan",
    "Rund knapp vid minikartan. Klicka för att öppna SellTrend, dra för att flytta den längs kanten.",
    function() return ns.db.settings.minimap end,
    function(on) ns.SetMinimap(on, true) end)

  local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  open:SetSize(160, 22)
  open:SetPoint("TOPLEFT", 20, y - 150)
  open.lkey = "Öppna SellTrend"
  texts[#texts + 1] = open
  open:SetScript("OnClick", function()
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() and HideUIPanel then HideUIPanel(InterfaceOptionsFrame) end
    if not (SellTrendFrame and SellTrendFrame:IsShown()) then ns.ToggleUI() end
  end)

  panel:SetScript("OnShow", ns.RefreshOptions)

  if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, "SellTrend")
    Settings.RegisterAddOnCategory(category)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
  end
end

function ns.OpenOptions()
  if not panel then pcall(Build) end
  if SellTrendFrame and SellTrendFrame:IsShown() then SellTrendFrame:Hide() end
  local ok = false
  if category and Settings and Settings.OpenToCategory then
    local id = (category.GetID and category:GetID()) or category.ID
    ok = pcall(Settings.OpenToCategory, id)
  elseif InterfaceOptionsFrame_OpenToCategory then
    ok = pcall(InterfaceOptionsFrame_OpenToCategory, panel)
    pcall(InterfaceOptionsFrame_OpenToCategory, panel)   -- två gånger: känd bugg i gamla klienter
  end
  if not ok then ns.Print(L["Inställningarna finns under Options -> AddOns -> SellTrend."]) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
  local ok, err = pcall(Build)
  if not ok then ns.Print("|cffff5050" .. L["Fel:"] .. "|r " .. tostring(err)) end
end)
