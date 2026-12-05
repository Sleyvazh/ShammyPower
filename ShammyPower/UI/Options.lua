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
-- Deux pages : « Général » et « Apparence » (mémorisée pour le thème en cours).
local ROW_W = WIDTH - CONTROL_X - LABEL_X
local GAP_X = 3
local PAGE_TAB_H = 22
local MAX_CHOICES = 6
local FONT_ROWS = 12

local function hex(r, g, b) return ("%02x%02x%02x"):format(r * 255 + 0.5, g * 255 + 0.5, b * 255 + 0.5) end

-- Sélecteur de couleur du jeu, ouvert sur color ; onPick(hex) à chaque changement.
local function pickColor(color, onPick)
  if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then return end
  ColorPickerFrame:SetupColorPickerAndShow({ r = color[1], g = color[2], b = color[3], hasOpacity = false,
    swatchFunc = function()
      local r, g, b = ColorPickerFrame:GetColorRGB()
      onPick(hex(r, g, b))
    end,
    cancelFunc = function(prev)
      if prev then onPick(hex(prev.r, prev.g, prev.b)) end
    end })
end

-- Nom affiché d'une police (« » : celle du thème).
local function fontName(name)
  if name ~= "" then return name end
  local cur = Themes.Current()
  if cur == "flare" then return L("FONT_FLARE") end
  if cur == "ellesmere" then return L("LOOK_AUTO") end
  return L("FONT_GAME")
end

-- Texte d'un choix d'apparence.
local function lookText(key, v)
  if v == "auto" then return L("LOOK_AUTO") end
  if key == "bgAlpha" or key == "scale" then return ("%d %%"):format(v * 100 + 0.5) end
  if key == "iconSize" then return L(v <= 30 and "SIZE_S" or (v >= 46 and "SIZE_L" or "SIZE_M")) end
  if key == "border" and Themes.Current() == "forever" then return L("BORDER_FOREVER_" .. v) end
  return L("LOOK_" .. key .. "_" .. tostring(v))
end

-- Construit les réglages dans parent (la zone de contenu d'une fenêtre), à partir de y.
-- Renvoie { controls, bottom, Refresh, page, pageTabs, font, reset, memo }.
function UI.BuildSettings(parent, top)
  local settings = { controls = {}, labels = {}, entries = {}, page = "general", pageTabs = {} }

  -- Onglets des deux pages, sur toute la largeur.
  local tabW = (WIDTH - 2 * LABEL_X - 4) / 2
  for i, page in ipairs({ "general", "look" }) do
    local tab = Themes.NewButton(parent, L(page == "general" and "TAB_GENERAL" or "TAB_LOOK"), tabW, PAGE_TAB_H, "tab")
    tab:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X + (i - 1) * (tabW + 4), top)
    tab:SetScript("OnClick", function()
      settings.page = page
      if settings.fontList then settings.fontList:Hide() end
      settings.Refresh()
    end)
    settings.pageTabs[page] = tab
  end

  -- Rangée de choix. choices : liste fixe, ou fonction (choix selon le thème ; nil = rangée cachée).
  local function row(key, page, text, choices, isSelected, onPick)
    local fs = label(parent, text, 0)
    settings.labels[#settings.labels + 1] = fs
    local control = { buttons = {}, fs = fs, page = page }
    settings.entries[#settings.entries + 1] = { row = control }
    local fixed = type(choices) == "table" and choices
    local count = fixed and #fixed or MAX_CHOICES
    for i = 1, count do
      local b = Themes.NewButton(parent, "", 10, 22, "flat")
      b:SetScript("OnClick", function() onPick(b.value, b) end)
      control.buttons[i] = b
    end
    function control.Choices()
      if fixed then return fixed end
      return choices()
    end
    function control.Refresh()
      local list = control.Choices()
      control.hidden = list == nil
      local n = list and #list or 0
      control.width = n > 0 and (ROW_W - (n - 1) * GAP_X) / n or 0
      for i, b in ipairs(control.buttons) do
        local choice = list and list[i]
        b.inUse = choice ~= nil
        if choice then
          b.value = choice.value
          b.label:SetText(choice.text)
          b:SetWidth(control.width)
          b.selected = isSelected(b.value)
          Themes.StyleButton(b)
        end
      end
    end
    settings.controls[key] = control
    return control
  end

  -- controlKey : nom de la rangée quand il diffère du réglage (« iconBorder » pour la bordure des icônes).
  local function simple(key, text, prefix, values, controlKey)
    local choices = {}
    for i, v in ipairs(values) do choices[i] = { value = v, text = L(prefix .. tostring(v)) } end
    return row(controlKey or key, "general", text, choices, function(v) return ns.db[key] == v end, function(v) Themes.Set(key, v) end)
  end

  -- Valeur la plus proche (une valeur enregistrée hors de la liste allume le bouton le plus proche).
  local function nearest(list, value)
    if type(value) ~= "number" then return value end
    local best, dist = nil, math.huge
    for _, v in ipairs(list) do
      if type(v) == "number" then
        local d = math.abs(value - v)
        if d < dist then best, dist = v, d end
      end
    end
    return best
  end

  local function numeric(key, text, values, names)
    local choices = {}
    for i, v in ipairs(values) do choices[i] = { value = v, text = names[i] } end
    return row(key, "general", text, choices, function(v) return v == nearest(values, ns.db[key] or 0) end,
      function(v) Themes.Set(key, v) end)
  end

  -- Réglage d'apparence : choix selon le thème, mémorisé pour ce thème.
  local function look(key, onPick)
    return row(key, "look", L("LOOK_" .. key), function()
      local values = Themes.LookChoices(key)
      if not values then return nil end
      local list = {}
      for i, v in ipairs(values) do list[i] = { value = v, text = lookText(key, v) } end
      return list
    end, function(v)
      local values = Themes.LookChoices(key) or {}
      return v == nearest(values, Themes.Look(key))
    end, onPick or function(v) Themes.SetLook(key, v) end)
  end

  -- Page « Général » ---------------------------------------------------------------
  simple("theme", L("OPT_THEME"), "THEME_", Themes.List())

  local accent = row("accentMode", "general", L("OPT_ACCENT"),
    { { value = "auto", text = L("ACCENT_auto") }, { value = "custom", text = L("ACCENT_custom") } },
    function(v) return ns.db.accentMode == v end,
    function(v)
      Themes.Set("accentMode", v)
      if v == "custom" then pickColor(Themes.Accent(), function(h) Themes.Set("accent", h) end) end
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
  settings.entries[#settings.entries + 1] = { hint = settings.hint, page = "general" }

  numeric("alphaOOC", L("OPT_ALPHA"), { 1, 0.75, 0.5 }, { "100 %", "75 %", "50 %" })
  simple("border", L("OPT_BORDER"), "BORDER_", { "carree", "rognee", "ronde" }, "iconBorder")
  simple("timer", L("OPT_TIMER"), "TIMER_", { "icone", "barre", "masquee" })
  simple("locked", L("OPT_LOCK"), "LOCK_", { false, true })
  simple("labels", L("OPT_LABELS"), "LABELS_", { false, true })

  -- Page « Apparence » ---------------------------------------------------------------
  look("bgAlpha")
  look("border")
  look("borderColor", function(v)
    if v == "custom" then
      pickColor(Themes.BorderColor(), function(h)
        Themes.SetLook("borderHex", h)
        Themes.SetLook("borderColor", "custom")
      end)
    else
      Themes.SetLook("borderColor", v)
    end
  end)

  -- Police : une liste déroulante (il peut y en avoir beaucoup).
  local fontLabel = label(parent, L("LOOK_font"), 0)
  settings.labels[#settings.labels + 1] = fontLabel
  settings.font = Themes.NewButton(parent, "", ROW_W, 22, "flat")
  settings.font.label:SetJustifyH("LEFT")
  settings.font:SetScript("OnClick", function() settings.ToggleFonts() end)
  settings.entries[#settings.entries + 1] = { font = settings.font, fs = fontLabel, page = "look" }

  look("fontSize")
  look("scale")
  look("iconSize")
  look("iconGap")
  look("margins")

  settings.memo = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  settings.memo:SetJustifyH("LEFT")
  settings.memo:SetWordWrap(false)
  settings.memo:SetWidth(ROW_W - 8)
  settings.reset = Themes.NewButton(parent, L("LOOK_RESET"), CONTROL_X - LABEL_X - 8, 22, "action")
  settings.reset:SetScript("OnClick", function() Themes.ResetLook() end)
  settings.entries[#settings.entries + 1] = { footer = true, page = "look" }

  -- Liste des polices : douze lignes, la molette fait défiler ; chaque police s'affiche dans sa police.
  function settings.ToggleFonts()
    local list = settings.fontList
    if not list then
      list = CreateFrame("Frame", "ShammyPowerFontList", UIParent, "BackdropTemplate")
      list:SetFrameStrata("TOOLTIP")
      list:SetClampedToScreen(true)
      list:EnableMouse(true)
      list:EnableMouseWheel(true)
      list.offset, list.entries = 0, {}
      for i = 1, FONT_ROWS do
        local b = Themes.NewButton(list, "", ROW_W - 8, 20, "flat")
        b.label:SetJustifyH("LEFT")
        b:SetPoint("TOPLEFT", list, "TOPLEFT", 4, -4 - (i - 1) * 21)
        b:SetScript("OnClick", function()
          Themes.SetLook("font", b.value)
          list:Hide()
        end)
        list.entries[i] = b
      end
      list:SetScript("OnMouseWheel", function(self, delta)
        local names = Themes.FontList()
        local maxOffset = math.max(0, #names - FONT_ROWS)
        self.offset = math.max(0, math.min(maxOffset, self.offset - delta * 3))
        settings.FillFonts()
      end)
      Themes.Register(list)
      list:Hide()
      settings.fontList = list
    end
    if list:IsShown() then return list:Hide() end
    list.offset = 0
    settings.FillFonts()
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", settings.font, "BOTTOMLEFT", 0, -2)
    list:Show()
  end

  function settings.FillFonts()
    local list = settings.fontList
    if not list then return end
    local names, chosen = Themes.FontList(), Themes.Look("font")
    local shownRows = 0
    for i, b in ipairs(list.entries) do
      local name = names[list.offset + i]
      b:SetShown(name ~= nil)
      if name then
        shownRows = i
        b.value = name
        b.label:SetText(fontName(name))
        b.selected = name == chosen
        Themes.StyleButton(b)
        -- Aperçu : le nom écrit dans sa propre police (la police du thème pour la première ligne).
        local path = name ~= "" and Themes.FontFile(name) or nil
        if path and b.label.SetFont then
          local _, size, flags = b.label:GetFont()
          b.label:SetFont(path, size or 12, flags)
        end
      end
    end
    list:SetSize(ROW_W, 8 + shownRows * 21 - 1)
  end

  -- Place les rangées de la page affichée ; une rangée cachée ne laisse pas de trou.
  function settings.Layout()
    local yy = top - PAGE_TAB_H - 10
    for _, entry in ipairs(settings.entries) do
      if entry.row then
        local c = entry.row
        local visible = c.page == settings.page and not c.hidden
        c.fs:SetShown(visible)
        for i, b in ipairs(c.buttons) do
          b:SetShown(visible and b.inUse ~= false)
        end
        if visible then
          c.fs:ClearAllPoints()
          c.fs:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, yy - 4)
          for i, b in ipairs(c.buttons) do
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X + (i - 1) * (c.width + GAP_X), yy)
          end
          yy = yy - 28
        end
      elseif entry.font then
        local visible = entry.page == settings.page
        entry.font:SetShown(visible)
        entry.fs:SetShown(visible)
        if visible then
          entry.fs:ClearAllPoints()
          entry.fs:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, yy - 4)
          entry.font:ClearAllPoints()
          entry.font:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X, yy)
          yy = yy - 28
        elseif settings.fontList then
          settings.fontList:Hide()
        end
      elseif entry.footer then
        local visible = entry.page == settings.page
        settings.memo:SetShown(visible)
        settings.reset:SetShown(visible)
        if visible then
          yy = yy - 4
          settings.reset:ClearAllPoints()
          settings.reset:SetPoint("TOPLEFT", parent, "TOPLEFT", LABEL_X, yy)
          settings.memo:ClearAllPoints()
          settings.memo:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTROL_X, yy - 5)
          yy = yy - 28
        end
      else
        local hint = entry.hint
        local visible = settings.page == "general" and Themes.Current() == "ellesmere"
        hint:SetShown(visible)
        if visible then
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
    for page, tab in pairs(settings.pageTabs) do
      tab.selected = page == settings.page
      Themes.StyleButton(tab)
    end
    for _, fs in ipairs(settings.labels) do Themes.Text(fs) end
    Themes.Text(settings.hint, true)
    Themes.Text(settings.memo, true)
    settings.memo:SetText(L("LOOK_MEMO", L("THEME_" .. Themes.Current())))
    for _, control in pairs(settings.controls) do control.Refresh() end
    accent.swatch:SetVertexColor(unpack(Themes.Accent()))
    settings.font.label:SetText(fontName(Themes.Look("font")))
    Themes.StyleButton(settings.font)
    if settings.fontList and settings.fontList:IsShown() then settings.FillFonts() end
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
