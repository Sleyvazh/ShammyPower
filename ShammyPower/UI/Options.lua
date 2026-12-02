local _, ns = ...

-- Réglages d'apparence : fenêtre « /shammy options » et écran d'accueil du premier lancement.
local Themes, L = ns.Themes, ns.L
local UI = ns.UI

local WIDTH = 400
local LABEL_X, CONTROL_X = 16, 170

local function label(parent, text, y)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, y)
  fs:SetText(text)
  return fs
end

-- Construit les cartes de thème et les réglages dans parent (la zone de contenu d'une fenêtre), à partir de y.
-- Renvoie { cards, controls, bottom, Refresh }.
function UI.BuildSettings(parent, y)
  local settings = { cards = {}, controls = {}, labels = {} }
  local function addLabel(text, at) settings.labels[#settings.labels + 1] = label(parent, text, at) end

  addLabel(L("OPT_THEME"), y)
  y = y - 16
  for _, key in ipairs(Themes.List()) do
    local card = Themes.NewButton(parent, "", WIDTH - 2 * LABEL_X, 34, "flat")
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, y)
    card.label:ClearAllPoints()
    card.label:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -5)
    card.label:SetText(L("THEME_" .. key))
    card.desc = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.desc:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -19)
    card.desc:SetText(L("THEME_" .. key .. "_DESC"))
    card.key = key
    card:SetScript("OnClick", function() Themes.Set("theme", key) end)
    settings.cards[#settings.cards + 1] = card
    y = y - 38
  end
  y = y - 6

  -- Couleur d'accent
  addLabel(L("OPT_ACCENT"), y - 4)
  local accent = Themes.NewButton(parent, L("OPT_ACCENT_PICK"), 80, 20)
  accent:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X, y)
  accent.swatch = accent:CreateTexture(nil, "OVERLAY")
  accent.swatch:SetSize(14, 14)
  accent.swatch:SetPoint("LEFT", accent, "RIGHT", 8, 0)
  accent.swatch:SetTexture("Interface\\Buttons\\WHITE8x8")
  accent:SetScript("OnClick", function()
    if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then return end
    local c = Themes.Accent()
    local function apply()
      local r, g, b = ColorPickerFrame:GetColorRGB()
      Themes.Set("accent", ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5))
    end
    ColorPickerFrame:SetupColorPickerAndShow({ r = c[1], g = c[2], b = c[3], hasOpacity = false,
      swatchFunc = apply, cancelFunc = function(prev)
        if prev then Themes.Set("accent", ("%02x%02x%02x"):format(prev.r * 255 + 0.5, prev.g * 255 + 0.5, prev.b * 255 + 0.5)) end
      end })
  end)
  settings.controls.accent = accent
  y = y - 30

  local function slider(key, text, low, high, step, toSetting, fromSetting, format)
    addLabel(text, y - 2)
    local s = CreateFrame("Slider", nil, parent, "BackdropTemplate")
    s:SetOrientation("HORIZONTAL")
    s:SetSize(150, 14)
    s:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X, y)
    s:SetBackdrop({ bgFile = "Interface\\Buttons\\UI-SliderBar-Background", edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
      tile = true, tileSize = 8, edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 } })
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    s:SetMinMaxValues(low, high)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local value = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    value:SetPoint("LEFT", s, "RIGHT", 8, 0)
    local control = { slider = s, value = value }
    function control.Refresh()
      control.refreshing = true
      s:SetValue(fromSetting(ns.db[key]))
      control.refreshing = false
      value:SetText(format(ns.db[key]))
    end
    s:SetScript("OnValueChanged", function(_, v)
      if control.refreshing then return end
      Themes.Set(key, toSetting(v))
      value:SetText(format(ns.db[key]))
    end)
    settings.controls[key] = control
    y = y - 28
  end
  slider("iconSize", L("OPT_ICON_SIZE"), 24, 56, 1,
    function(v) return v end, function(v) return v end, function(v) return tostring(v) end)
  slider("alphaOOC", L("OPT_ALPHA"), 20, 100, 5,
    function(v) return v / 100 end, function(v) return v * 100 end,
    function(v) return ("%d %%"):format(v * 100 + 0.5) end)

  local function segments(key, text, prefix, values)
    addLabel(text, y - 4)
    local control = { buttons = {} }
    for i, value in ipairs(values) do
      local b = Themes.NewButton(parent, L(prefix .. tostring(value)), 70, 20, "flat")
      b:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X + (i - 1) * 72, y)
      b.value = value
      b:SetScript("OnClick", function() Themes.Set(key, value) end)
      control.buttons[i] = b
    end
    function control.Refresh()
      for _, b in ipairs(control.buttons) do
        b.selected = ns.db[key] == b.value
        Themes.StyleButton(b)
      end
    end
    settings.controls[key] = control
    y = y - 28
  end
  -- Liste déroulante faite par l'addon (pas UIDropDownMenu, qui peut propager la souillure aux cadres du jeu).
  local function dropdown(key, text, prefix, values)
    addLabel(text, y - 4)
    local control = { items = {} }
    local button = Themes.NewButton(parent, "", 150, 20, "flat")
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X, y)
    button.label:ClearAllPoints()
    button.label:SetPoint("LEFT", button, "LEFT", 8, 0)
    button.arrow = button:CreateTexture(nil, "OVERLAY")
    button.arrow:SetSize(12, 12)
    button.arrow:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    button.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
    if button.arrow.SetRotation then button.arrow:SetRotation(-math.pi / 2) end
    control.button = button
    local list = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    list:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
    list:SetSize(150, #values * 20 + 4)
    list:SetFrameStrata("TOOLTIP")
    Themes.Register(list)
    list:Hide()
    control.list = list
    for i, value in ipairs(values) do
      local item = Themes.NewButton(list, L(prefix .. value), 146, 20, "flat")
      item:SetPoint("TOPLEFT", list, "TOPLEFT", 2, -2 - (i - 1) * 20)
      item.label:ClearAllPoints()
      item.label:SetPoint("LEFT", item, "LEFT", 22, 0)
      item.check = item:CreateTexture(nil, "OVERLAY")
      item.check:SetSize(14, 14)
      item.check:SetPoint("LEFT", item, "LEFT", 5, 0)
      item.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
      item.value = value
      item:SetScript("OnClick", function()
        list:Hide()
        Themes.Set(key, value)
      end)
      control.items[i] = item
    end
    button:SetScript("OnClick", function()
      if list:IsShown() then return list:Hide() end
      for _, other in pairs(settings.dropdowns) do other.list:Hide() end
      list:Show()
    end)
    function control.Refresh()
      button.label:SetText(L(prefix .. ns.db[key]))
      for _, item in ipairs(control.items) do item.check:SetShown(item.value == ns.db[key]) end
    end
    settings.dropdowns[key] = control
    settings.controls[key] = control
    y = y - 28
  end
  settings.dropdowns = {}
  dropdown("border", L("OPT_BORDER"), "BORDER_", { "carree", "rognee", "ronde" })
  dropdown("timer", L("OPT_TIMER"), "TIMER_", { "icone", "barre", "masquee" })
  segments("locked", L("OPT_LOCK"), "LOCK_", { false, true })
  segments("labels", L("OPT_LABELS"), "LABELS_", { false, true })

  settings.bottom = y
  function settings.Refresh()
    local current = Themes.Current()
    for _, card in ipairs(settings.cards) do
      card.selected = card.key == current
      Themes.StyleButton(card)
    end
    for _, fs in ipairs(settings.labels) do Themes.Text(fs) end
    accent.swatch:SetVertexColor(unpack(Themes.Accent()))
    settings.controls.iconSize.Refresh()
    settings.controls.alphaOOC.Refresh()
    settings.controls.border.Refresh()
    settings.controls.timer.Refresh()
    settings.controls.locked.Refresh()
    settings.controls.labels.Refresh()
  end
  Themes.OnChange(settings.Refresh)
  settings.Refresh()
  return settings
end

-- Fenêtre des réglages ---------------------------------------------------------------
UI.Options = {}
local function optionsFrame()
  if UI.Options.frame then return UI.Options.frame end
  local frame = Themes.NewWindow("ShammyPowerOptions", L("OPTIONS_TITLE"), WIDTH, 100)
  UI.Options.settings = UI.BuildSettings(frame.holder, -2)
  function frame.Relayout() frame:SetHeight(Themes.Top(frame) - UI.Options.settings.bottom + 12) end
  frame.Relayout()
  UI.Options.frame = frame
  return frame
end

-- Ouvre les réglages à côté du panneau s'il est affiché, au centre sinon : jamais l'un sur l'autre.
local function place(frame)
  local panel = ShammyPowerPanel
  frame:ClearAllPoints()
  if panel and panel:IsShown() then
    frame:SetPoint("TOPLEFT", panel, "TOPRIGHT", 12, 0)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  end
end

function UI.Options.Toggle()
  Themes.WarnEUI()
  local frame = optionsFrame()
  if frame:IsShown() then return frame:Hide() end
  place(frame)
  frame:Show()
end
ns.Slash("options", UI.Options.Toggle)

function UI.Options.Open()
  local frame = optionsFrame()
  place(frame)
  frame:Show()
end

-- Entrée « Shammy Power » dans Options > AddOns du jeu : un texte et un bouton qui ouvre nos réglages.
local function registerGameOptions()
  if not (type(Settings) == "table" and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "Shammy Power"
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  title:SetText("Shammy Power")
  local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
  text:SetText(L("GAME_OPTIONS_TEXT"))
  local open = Themes.NewButton(panel, L("OPEN_SETTINGS"), 180, 24)
  open:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -14)
  open:SetScript("OnClick", function()
    if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
      if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
    end
    UI.Options.Open()
  end)
  panel.open = open
  local good, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "Shammy Power")
  if good and category then pcall(Settings.RegisterAddOnCategory, category) end
end

-- Écran d'accueil ---------------------------------------------------------------
UI.Welcome = {}
function UI.Welcome.Show()
  if not UI.Welcome.frame then
    local frame = Themes.NewWindow("ShammyPowerWelcome", L("WELCOME_TITLE"), WIDTH, 100)
    local holder = frame.holder
    local intro = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    intro:SetPoint("TOPLEFT", holder, "TOPLEFT", LABEL_X, 0)
    intro:SetText(L("WELCOME_INTRO"))
    local hint = holder:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", holder, "TOPLEFT", LABEL_X, -16)
    hint:SetText(L("WELCOME_HINT"))
    UI.Welcome.settings = UI.BuildSettings(holder, -38)
    local validate = Themes.NewButton(holder, L("WELCOME_OK"), 120, 24)
    validate:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -LABEL_X, UI.Welcome.settings.bottom - 4)
    validate:SetScript("OnClick", UI.Welcome.Validate)
    function frame.Relayout() frame:SetHeight(Themes.Top(frame) - UI.Welcome.settings.bottom + 42) end
    frame.Relayout()
    -- Fermer par la croix ou Échap vaut validation : l'accueil ne revient pas.
    frame:SetScript("OnHide", function() ns.db.welcomed = true end)
    UI.Welcome.frame = frame
  end
  UI.Welcome.frame:Show()
end

function UI.Welcome.Validate()
  ns.db.welcomed = true
  if UI.Welcome.frame then UI.Welcome.frame:Hide() end
end

ns.OnReady(function()
  registerGameOptions()
  if not ns.db.welcomed then UI.Welcome.Show() end
end)
