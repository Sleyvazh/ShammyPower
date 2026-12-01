local _, ns = ...

-- Thèmes et réglages d'apparence. Trois thèmes : « natif » (textures du jeu, par défaut),
-- « elementaire » (une couleur par élément) et « ellesmere » (si EllesmereUI est installé).
local Themes = {}
ns.Themes = Themes
ns.UI = ns.UI or {}

local WHITE = "Interface\\Buttons\\WHITE8x8"

local function rgb(hex, a)
  return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, a or 1 }
end
Themes.RGB = rgb

Themes.ELEMENT_COLORS = { earth = rgb("a07a3e"), fire = rgb("d85a30"), water = rgb("378add"), air = rgb("3aa8a0") }

local THEMES = {
  natif = {
    key = "natif", native = true, perElement = false,
    backdrop = { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } },
    bg = { 1, 1, 1, 1 }, edge = { 1, 1, 1, 1 }, text = { 1, 0.82, 0, 1 }, sub = { 0.8, 0.8, 0.8, 1 },
    iconEdge = { 0.72, 0.57, 0.18, 1 }, iconEdgeSize = 1,
  },
  elementaire = {
    key = "elementaire", native = false, perElement = true,
    backdrop = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 },
    bg = rgb("101418", 0.95), edge = rgb("2a3038"), text = rgb("eef2f5"), sub = rgb("a6b0ba"),
    iconEdge = rgb("2a3038"), iconEdgeSize = 2,
  },
  ellesmere = {
    key = "ellesmere", native = false, perElement = false,
    backdrop = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 },
    bg = rgb("0d0f12", 0.95), edge = { 0, 0, 0, 1 }, text = { 1, 1, 1, 1 }, sub = rgb("9aa0aa"),
    iconEdge = { 0, 0, 0, 1 }, iconEdgeSize = 1,
  },
}

local function hasEllesmere() return type(EllesmereUI) == "table" end

function Themes.List()
  local list = { "natif", "elementaire" }
  if hasEllesmere() then list[3] = "ellesmere" end
  return list
end

function Themes.Current()
  local key = ns.db and ns.db.theme or "natif"
  if not THEMES[key] or (key == "ellesmere" and not hasEllesmere()) then return "natif" end
  return key
end

function Themes.Get() return THEMES[Themes.Current()] end

function Themes.Accent()
  local hex = ns.db and ns.db.accent
  if type(hex) == "string" and hex:match("^%x%x%x%x%x%x$") then return rgb(hex) end
  return rgb("c9a227")
end

-- Réglages ---------------------------------------------------------------
local callbacks = {}
function Themes.OnChange(fn) callbacks[#callbacks + 1] = fn end

local CHOICES = {
  theme = { natif = true, elementaire = true, ellesmere = true },
  border = { carree = true, rognee = true, ronde = true },
  timer = { icone = true, barre = true, masquee = true },
}

local function clamp(v, low, high) return math.max(low, math.min(high, v)) end

function Themes.Set(key, value)
  if CHOICES[key] then
    if not CHOICES[key][value] then return end
  elseif key == "iconSize" then
    if type(value) ~= "number" then return end
    value = clamp(math.floor(value + 0.5), 24, 56)
  elseif key == "alphaOOC" then
    if type(value) ~= "number" then return end
    value = clamp(math.floor(value * 20 + 0.5) / 20, 0.2, 1)
  elseif key == "locked" then
    value = value and true or false
  elseif key == "accent" then
    if type(value) ~= "string" or not value:match("^%x%x%x%x%x%x$") then return end
    value = value:lower()
  else
    return
  end
  if ns.db[key] == value then return end
  ns.db[key] = value
  Themes.Restyle()
  for i = 1, #callbacks do callbacks[i]() end
end

-- Habillage ---------------------------------------------------------------
local frames, buttons = {}, {}
local skin -- primitives d'habillage d'EllesmereUI, si elles nous sont données

function Themes.StyleFrame(frame)
  local t = Themes.Get()
  if frame.SetBackdrop then
    frame:SetBackdrop(t.backdrop)
    frame:SetBackdropColor(unpack(t.bg))
    frame:SetBackdropBorderColor(unpack(t.edge))
  end
  if frame.title then
    frame.title:SetTextColor(unpack(t.native and t.text or Themes.Accent()))
  end
  if t.key == "ellesmere" and skin and skin.Panel then pcall(skin.Panel, frame) end
end

function Themes.StyleButton(button)
  local t = Themes.Get()
  if t.native then
    button.bg:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
    button.bg:SetTexCoord(0, 0.625, 0, 0.6875)
    button.bg:SetVertexColor(1, 1, 1, 1)
    if button.SetBackdrop then button:SetBackdrop(nil) end
    button.label:SetTextColor(1, 0.82, 0, 1)
  else
    button.bg:SetTexture(WHITE)
    button.bg:SetTexCoord(0, 1, 0, 1)
    button.bg:SetVertexColor(0.16, 0.18, 0.22, 1)
    if button.SetBackdrop then
      button:SetBackdrop({ edgeFile = WHITE, edgeSize = 1 })
      button:SetBackdropBorderColor(unpack(button.selected and Themes.Accent() or t.edge))
    end
    button.label:SetTextColor(unpack(t.text))
  end
  if button.selected and t.native then button.label:SetTextColor(1, 1, 1, 1) end
end

function Themes.NewButton(parent, text, width, height)
  local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
  button:SetSize(width or 120, height or 22)
  button.bg = button:CreateTexture(nil, "BACKGROUND")
  button.bg:SetAllPoints(button)
  button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  button.label:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.label:SetText(text or "")
  local highlight = button:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints(button)
  highlight:SetTexture(WHITE)
  highlight:SetVertexColor(1, 1, 1, 0.12)
  buttons[#buttons + 1] = button
  Themes.StyleButton(button)
  return button
end

local STATE_COLORS = { dup = { 0.89, 0.29, 0.29, 1 }, sel = { 1, 1, 1, 1 }, diff = { 0.94, 0.62, 0.15, 1 } }

function Themes.NewIcon(parent)
  local icon = CreateFrame("Button", nil, parent, "BackdropTemplate")
  icon.tex = icon:CreateTexture(nil, "ARTWORK")
  icon.tex:SetPoint("TOPLEFT", icon, "TOPLEFT", 2, -2)
  icon.tex:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -2, 2)
  icon.cross = icon:CreateTexture(nil, "OVERLAY")
  icon.cross:SetAllPoints(icon.tex)
  icon.cross:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
  icon.cross:Hide()
  icon.time = icon:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  icon.time:SetPoint("BOTTOM", icon, "BOTTOM", 0, 3)
  icon.mark = icon:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  icon.mark:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -2, -2)
  return icon
end

-- element : pour la couleur du thème élémentaire. size : taille imposée (sinon le réglage du joueur).
function Themes.StyleIcon(icon, element, size)
  local t = Themes.Get()
  size = size or (ns.db and ns.db.iconSize) or 38
  icon:SetSize(size, size)
  local shape = ns.db and ns.db.border or "carree"
  if shape == "rognee" then icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) else icon.tex:SetTexCoord(0, 1, 0, 1) end
  if icon.tex.AddMaskTexture and icon.CreateMaskTexture then
    if shape == "ronde" and not icon.mask then
      local good, mask = pcall(icon.CreateMaskTexture, icon)
      if good and mask then
        mask:SetAllPoints(icon.tex)
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        icon.mask = mask
      end
    end
    if icon.mask then
      if shape == "ronde" and not icon.masked then
        icon.tex:AddMaskTexture(icon.mask)
        icon.masked = true
      elseif shape ~= "ronde" and icon.masked then
        icon.tex:RemoveMaskTexture(icon.mask)
        icon.masked = false
      end
    end
  end
  local color = STATE_COLORS[icon.state or ""]
    or (t.perElement and element and Themes.ELEMENT_COLORS[element]) or t.iconEdge
  if icon.SetBackdrop then
    icon:SetBackdrop({ edgeFile = WHITE, edgeSize = icon.state and 2 or t.iconEdgeSize })
    icon:SetBackdropBorderColor(unpack(color))
  end
end

-- Fenêtre déplaçable avec titre et croix de fermeture, fermée par Échap.
function Themes.NewWindow(name, title, width, height)
  local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
  frame:SetSize(width, height)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  frame:SetFrameStrata("DIALOG")
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
  frame.title:SetText(title)
  frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
  frame:Hide()
  if name and UISpecialFrames then table.insert(UISpecialFrames, name) end
  frames[#frames + 1] = frame
  Themes.StyleFrame(frame)
  return frame
end

function Themes.Register(frame)
  frames[#frames + 1] = frame
  Themes.StyleFrame(frame)
end

function Themes.Restyle()
  for i = 1, #frames do Themes.StyleFrame(frames[i]) end
  for i = 1, #buttons do Themes.StyleButton(buttons[i]) end
end

function Themes.Text(fontString, sub)
  local t = Themes.Get()
  fontString:SetTextColor(unpack(sub and t.sub or t.text))
end

ns.OnReady(function()
  if hasEllesmere() and type(EllesmereUI.RegisterSkin) == "function" then
    pcall(EllesmereUI.RegisterSkin, "ShammyPower", function(S)
      skin = S
      Themes.Restyle()
    end)
  end
  Themes.Restyle()
end)
