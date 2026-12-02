local _, ns = ...

-- Réglages d'apparence : fenêtre « /shammy options » et écran d'accueil du premier lancement.
local Themes, L = ns.Themes, ns.L
local UI = ns.UI

local WIDTH = 460
local LABEL_X, CONTROL_X = 16, 168

local function label(parent, text, y)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, y)
  fs:SetWidth(CONTROL_X - LABEL_X - 6)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(false)
  fs:SetText(text)
  return fs
end

-- Réglages : une rangée par réglage, chaque rangée en boutons de choix de même largeur totale.
local ROW_W = WIDTH - CONTROL_X - LABEL_X
local GAP_X = 3

-- Construit les réglages dans parent (la zone de contenu d'une fenêtre), à partir de y.
-- Renvoie { controls, bottom, Refresh }.
function UI.BuildSettings(parent, top)
  local settings = { controls = {}, labels = {}, entries = {} }
  local y = top

  local function row(key, text, choices, isSelected, onPick)
    local fs = label(parent, text, 0)
    settings.labels[#settings.labels + 1] = fs
    local control = { buttons = {}, fs = fs, width = (ROW_W - (#choices - 1) * GAP_X) / #choices }
    settings.entries[#settings.entries + 1] = { row = control }
    local width = control.width
    for i, choice in ipairs(choices) do
      local b = Themes.NewButton(parent, choice.text, width, 22, "flat")
      b.value = choice.value
      b:SetScript("OnClick", function() onPick(choice.value, b) end)
      control.buttons[i] = b
    end
    function control.Refresh()
      for _, b in ipairs(control.buttons) do
        b.selected = isSelected(b.value)
        Themes.StyleButton(b)
      end
    end
    settings.controls[key] = control
    return control
  end

  local function simple(key, text, prefix, values)
    local choices = {}
    for i, v in ipairs(values) do choices[i] = { value = v, text = L(prefix .. tostring(v)) } end
    return row(key, text, choices, function(v) return ns.db[key] == v end, function(v) Themes.Set(key, v) end)
  end

  -- Réglage numérique : le bouton le plus proche de la valeur enregistrée est allumé.
  local function numeric(key, text, values, names)
    local choices = {}
    for i, v in ipairs(values) do choices[i] = { value = v, text = names[i] } end
    local function nearest()
      local best, dist = nil, math.huge
      for _, v in ipairs(values) do
        local d = math.abs((ns.db[key] or 0) - v)
        if d < dist then best, dist = v, d end
      end
      return best
    end
    return row(key, text, choices, function(v) return v == nearest() end, function(v) Themes.Set(key, v) end)
  end

  simple("theme", L("OPT_THEME"), "THEME_", Themes.List())

  local function pickColor()
    if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then return end
    local c = Themes.Accent()
    local function hex(r, g, b) return ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5) end
    ColorPickerFrame:SetupColorPickerAndShow({ r = c[1], g = c[2], b = c[3], hasOpacity = false,
      swatchFunc = function()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        Themes.Set("accent", hex(r, g, b))
      end,
      cancelFunc = function(prev)
        if prev then Themes.Set("accent", hex(prev.r, prev.g, prev.b)) end
      end })
  end
  local accent = row("accentMode", L("OPT_ACCENT"),
    { { value = "auto", text = L("ACCENT_auto") }, { value = "custom", text = L("ACCENT_custom") } },
    function(v) return ns.db.accentMode == v end,
    function(v)
      Themes.Set("accentMode", v)
      if v == "custom" then pickColor() end
    end)
  accent.swatch = accent.buttons[1]:CreateTexture(nil, "OVERLAY")
  accent.swatch:SetSize(10, 10)
  accent.swatch:SetPoint("RIGHT", accent.buttons[1].label, "LEFT", -5, 0)
  accent.swatch:SetTexture("Interface\\Buttons\\WHITE8x8")
  -- Explication sur EllesmereUI : seulement quand ce thème est choisi.
  settings.hint = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  settings.hint:SetWidth(ROW_W)
  settings.hint:SetJustifyH("LEFT")
  settings.hint:SetText(L("ACCENT_HINT"))
  settings.entries[#settings.entries + 1] = { hint = settings.hint }

  numeric("iconSize", L("OPT_ICON_SIZE"), { 30, 38, 46 }, { L("SIZE_S"), L("SIZE_M"), L("SIZE_L") })
  numeric("alphaOOC", L("OPT_ALPHA"), { 1, 0.75, 0.5 }, { "100 %", "75 %", "50 %" })
  simple("border", L("OPT_BORDER"), "BORDER_", { "carree", "rognee", "ronde" })
  simple("timer", L("OPT_TIMER"), "TIMER_", { "icone", "barre", "masquee" })
  simple("locked", L("OPT_LOCK"), "LOCK_", { false, true })
  simple("labels", L("OPT_LABELS"), "LABELS_", { false, true })

  -- Place les rangées les unes sous les autres ; une ligne cachée ne laisse pas de trou.
  function settings.Layout()
    local yy = top
    for _, entry in ipairs(settings.entries) do
      if entry.row then
        local c = entry.row
        c.fs:ClearAllPoints()
        c.fs:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, yy - 4)
        for i, b in ipairs(c.buttons) do
          b:ClearAllPoints()
          b:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X + (i - 1) * (c.width + GAP_X), yy)
        end
        yy = yy - 28
      else
        local hint = entry.hint
        local shown = Themes.Current() == "ellesmere"
        hint:SetShown(shown)
        if shown then
          hint:ClearAllPoints()
          hint:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X, yy + 4)
          -- Deux lignes possibles : la rangée suivante part dessous.
          local h = hint.GetStringHeight and hint:GetStringHeight() or 26
          if type(h) ~= "number" or h <= 0 then h = 26 end
          yy = yy - math.ceil(h) - 6
        end
      end
    end
    settings.bottom = yy
    if settings.onLayout then settings.onLayout() end
  end

  function settings.Refresh()
    for _, fs in ipairs(settings.labels) do Themes.Text(fs) end
    Themes.Text(settings.hint, true)
    for _, control in pairs(settings.controls) do control.Refresh() end
    accent.swatch:SetVertexColor(unpack(Themes.Accent()))
    settings.Layout()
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
  UI.Options.settings.onLayout = frame.Relayout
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
    validate:SetScript("OnClick", UI.Welcome.Validate)
    function frame.Relayout()
      validate:ClearAllPoints()
      validate:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -LABEL_X, UI.Welcome.settings.bottom - 4)
      frame:SetHeight(Themes.Top(frame) - UI.Welcome.settings.bottom + 42)
    end
    UI.Welcome.settings.onLayout = frame.Relayout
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
