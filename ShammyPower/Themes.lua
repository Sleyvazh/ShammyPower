local _, ns = ...

-- Thèmes et réglages d'apparence.
--   forever     : cadres modernes du client (portrait, bordure métallique, boutons rouges, icônes de barre d'action). Défaut.
--   vanilla     : anciennes fenêtres de dialogue.
--   elementaire : sombre, une couleur par élément.
--   ellesmere   : si EllesmereUI est installé.
--   flare       : si FlareUI est installé ; reprend son art (licence MIT, Malkkav) et sa police globale.
-- Chaque pièce du thème Forever est vérifiée : si le client ne l'a pas, on retombe sur un cadre dessiné
-- et la pièce manquante est notée pour /shammy diag.
local Themes = {}
ns.Themes = Themes
ns.UI = ns.UI or {}

local WHITE = "Interface\\Buttons\\WHITE8x8"
local skin            -- table S reçue d'EllesmereUI, si l'habillage de Shammy Power y est activé
local skinUsed = false -- une primitive d'EllesmereUI a été appliquée pendant cette session
local SHAMAN_ICON = "Interface\\Icons\\ClassIcon_Shaman"
local ICON_FRAME_ATLAS = "UI-HUD-ActionBar-IconFrame"

local function rgb(hex, a)
  return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, a or 1 }
end
Themes.RGB = rgb

Themes.ELEMENT_COLORS = { earth = rgb("b08a4a"), fire = rgb("e0652d"), water = rgb("3d8fe0"), air = rgb("43b8ae") }
local GOLD = { 1, 0.82, 0, 1 }

-- Pièces absentes du client (pour /shammy diag).
Themes.missing = {}
local function note(what) Themes.missing[what] = true end

local function create(kind, name, parent, template)
  local good, frame = pcall(CreateFrame, kind, name, parent, template)
  if good and frame then return frame end
  note(template)
  return nil
end

local function hasAtlas(name)
  if not (C_Texture and C_Texture.GetAtlasInfo) then
    note("C_Texture.GetAtlasInfo")
    return false
  end
  local good, info = pcall(C_Texture.GetAtlasInfo, name)
  if good and info then return true end
  note(name)
  return false
end

local FLAT_BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }

local THEMES = {
  forever = {
    key = "forever", modern = true, perElement = false,
    backdrop = FLAT_BACKDROP, bg = rgb("141518", 0.96), edge = rgb("6e5f3c"),
    text = GOLD, sub = rgb("b8ae95"), iconEdge = rgb("4a4740"), iconEdgeSize = 2,
    flat = { bg = rgb("0b0c0e"), edge = rgb("3a3730"), selBg = rgb("3b2a12"), selEdge = rgb("8c6d2a"),
      text = rgb("a59c86"), selText = GOLD },
  },
  vanilla = {
    key = "vanilla", modern = false, perElement = false, oldButtons = true,
    backdrop = { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 32, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } },
    bg = { 1, 1, 1, 1 }, edge = { 1, 1, 1, 1 }, text = GOLD, sub = { 0.8, 0.8, 0.8, 1 },
    iconEdge = { 0.72, 0.57, 0.18, 1 }, iconEdgeSize = 1,
  },
  elementaire = {
    key = "elementaire", modern = false, perElement = true,
    backdrop = FLAT_BACKDROP, bg = rgb("101418", 0.95), edge = rgb("2a3038"), text = rgb("eef2f5"), sub = rgb("a6b0ba"),
    iconEdge = rgb("2a3038"), iconEdgeSize = 2,
    flat = { bg = rgb("1a2028"), edge = rgb("2a3038"), selBg = rgb("1f3a38"), selEdge = rgb("43b8ae"),
      text = rgb("a6b0ba"), selText = rgb("eef2f5") },
  },
  ellesmere = {
    key = "ellesmere", modern = false, perElement = false,
    backdrop = FLAT_BACKDROP, bg = rgb("0d0f12", 0.95), edge = { 0, 0, 0, 1 }, text = { 1, 1, 1, 1 }, sub = rgb("9aa0aa"),
    iconEdge = { 0, 0, 0, 1 }, iconEdgeSize = 1,
    flat = { bg = rgb("16191e"), edge = { 0, 0, 0, 1 }, selBg = rgb("2a2f38"), selEdge = rgb("9aa0aa"),
      text = rgb("9aa0aa"), selText = { 1, 1, 1, 1 } },
  },
}

-- FlareUI : son art est lu dans son dossier, présent puisque l'addon est installé.
local FLARE_MEDIA = "Interface\\AddOns\\FlareUI\\Media\\"
Themes.FLARE = {
  frames = FLARE_MEDIA .. "Borders\\FlareUI-Frames.tga",
  thin = FLARE_MEDIA .. "Borders\\FlareUI-Thin.tga",
  thick = FLARE_MEDIA .. "Borders\\FlareUI-Thick.tga",
  close = FLARE_MEDIA .. "Icons\\Close.tga",
  settings = FLARE_MEDIA .. "Icons\\DMSettings.tga",
  background = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
  divider = "Interface\\Common\\UI-TooltipDivider-Transparent",
  bronze = { 0.65, 0.49, 0.27, 1 },      -- bordures (#A67D45)
  bronzeHi = { 0.98, 0.74, 0.36, 1 },    -- survol, onglet actif
  title = { 0.80, 0.60, 0.34, 1 },       -- titre, onglet actif du compteur (#CC9957)
  inactive = { 0.56, 0.51, 0.46, 1 },    -- onglet inactif (#8F8275)
  icon = { 0.61, 0.48, 0.29, 1 },        -- icônes d'en-tête (#9C7A4A)
  gold = { 1, 0.84, 0.50, 1 },           -- texte des boutons
  fillTop = { 0.24, 0.17, 0.10, 1 }, fillBottom = { 0.09, 0.065, 0.04, 1 },
}
THEMES.flare = {
  key = "flare", modern = false, perElement = false, flare = true,
  bg = { 1, 1, 1, 1 }, edge = Themes.FLARE.bronze, text = rgb("e3d6bb"), sub = Themes.FLARE.inactive,
  iconEdge = Themes.FLARE.bronze, iconEdgeSize = 1,
  flat = { bg = rgb("0f0d0a"), edge = rgb("4a3f2c"), selBg = rgb("3b2a12"), selEdge = rgb("cc9957"),
    text = rgb("a59c86"), selText = GOLD },
}

local function hasEllesmere() return type(EllesmereUI) == "table" end
local function hasFlare() return ns.HasFlare and ns.HasFlare() end

function Themes.List()
  local list = { "forever", "vanilla", "elementaire" }
  if hasEllesmere() then list[#list + 1] = "ellesmere" end
  if hasFlare() then list[#list + 1] = "flare" end
  return list
end

function Themes.Current()
  local key = ns.db and ns.db.theme or "forever"
  if not THEMES[key] or (key == "ellesmere" and not hasEllesmere()) or (key == "flare" and not hasFlare()) then
    return "forever"
  end
  return key
end

function Themes.Get() return THEMES[Themes.Current()] end

-- Couleur d'accent : personnalisée, sinon celle d'EllesmereUI s'il en donne une, sinon la couleur de classe du chaman.
local SHAMAN_BLUE = { 0, 0.44, 0.87, 1 }

local function euiAccent()
  if type(EllesmereUI) ~= "table" then return nil end
  local function pack(a, b, c)
    if type(a) == "table" then
      local r, g, bl = a.r or a[1], a.g or a[2], a.b or a[3]
      if type(r) == "number" and type(g) == "number" and type(bl) == "number" then return { r, g, bl, 1 } end
    elseif type(a) == "number" and type(b) == "number" and type(c) == "number" then
      return { a, b, c, 1 }
    end
  end
  for _, name in ipairs({ "GetAccentColor", "GetAccent", "GetThemeColor" }) do
    local fn = EllesmereUI[name]
    if type(fn) == "function" then
      local good, a, b, c = pcall(fn, EllesmereUI)
      local color = good and pack(a, b, c)
      if not color then
        good, a, b, c = pcall(fn)
        color = good and pack(a, b, c)
      end
      if color then return color end
    end
  end
  for _, name in ipairs({ "accentColor", "AccentColor", "ACCENT_COLOR" }) do
    local color = pack(EllesmereUI[name])
    if color then return color end
  end
end

local function classColor()
  local c = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS.SHAMAN
  if c and type(c.r) == "number" then return { c.r, c.g, c.b, 1 } end
  return SHAMAN_BLUE
end

function Themes.AccentSource()
  if ns.db and ns.db.accentMode == "custom" then return "custom" end
  if euiAccent() then return "ellesmere" end
  return "class"
end

function Themes.Accent()
  local source = Themes.AccentSource()
  if source == "custom" then
    local hex = ns.db.accent
    if type(hex) == "string" and hex:match("^%x%x%x%x%x%x$") then return rgb(hex) end
    return classColor()
  end
  return euiAccent() or classColor()
end

-- Distance entre le haut d'une fenêtre et son contenu (le portrait du thème Forever prend de la place).
-- frame.topExtra : place réservée sous la barre de titre dans les thèmes dessinés (onglets du panneau).
function Themes.Top(frame)
  if Themes.Get().modern and frame and frame.modern and not Themes.EUIActive() then return 64 end
  return 36 + (frame and frame.topExtra or 0)
end

-- Réglages ---------------------------------------------------------------
local callbacks = {}
function Themes.OnChange(fn) callbacks[#callbacks + 1] = fn end

local CHOICES = {
  theme = { forever = true, vanilla = true, elementaire = true, ellesmere = true, flare = true },
  border = { carree = true, rognee = true, ronde = true },
  timer = { icone = true, barre = true, masquee = true },
  accentMode = { auto = true, custom = true },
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
  elseif key == "locked" or key == "labels" then
    value = value and true or false
  elseif key == "accent" then
    if type(value) ~= "string" or not value:match("^%x%x%x%x%x%x$") then return end
    value = value:lower()
  else
    return
  end
  if ns.db[key] == value then return end
  local leavingEUI = key == "theme" and skinUsed and Themes.Current() == "ellesmere"
  ns.db[key] = value
  if leavingEUI then ns.Print(ns.L("EUI_RELOAD")) end
  Themes.Restyle()
  for i = 1, #callbacks do callbacks[i]() end
end

-- Apparence réglable, mémorisée pour chaque thème -------------------------------------------
-- ns.db.looks[thème][réglage] : seulement ce qui diffère des valeurs du thème.
local LOOK_CHOICES = {
  bgAlpha = { 1, 0.85, 0.75, 0.5, 0.3 },
  border = { "none", "thin", "normal", "thick" },
  borderColor = { "theme", "accent", "custom" },
  fontSize = { "small", "normal", "large" },
  scale = { 0.8, 0.9, 1, 1.15, 1.3 },
  iconSize = { 30, 38, 46 },
  iconGap = { "tight", "normal", "wide" },
  margins = { "compact", "normal", "wide" },
}
Themes.LOOK_KEYS = { "bgAlpha", "border", "borderColor", "font", "fontSize", "scale", "iconSize", "iconGap", "margins" }
local LOOK_DEFAULTS = {
  border = "normal", borderColor = "theme", font = "", fontSize = "normal",
  scale = 1, iconGap = "normal", margins = "normal",
}
local THEME_LOOK = {
  forever = { bgAlpha = 0.96 },
  vanilla = { bgAlpha = 1 },
  elementaire = { bgAlpha = 0.95, border = "thin" },
  ellesmere = { bgAlpha = "auto", border = "auto" },
  flare = { bgAlpha = 0.75 },
}
local GAPS = { tight = 3, normal = 6, wide = 10 }
local MARGINS = { compact = -4, normal = 0, wide = 6 }
local FONT_DELTA = { small = -1, normal = 0, large = 2 }
local FRIZ = "Fonts\\FRIZQT__.TTF"
local GAME_FONTS = {
  ["Friz Quadrata TT"] = FRIZ, ["Arial Narrow"] = "Fonts\\ARIALN.TTF",
  ["Skurri"] = "Fonts\\SKURRI.TTF", ["Morpheus"] = "Fonts\\MORPHEUS.TTF",
}

local function lookDefault(key)
  local theme = THEME_LOOK[Themes.Current()] or {}
  if theme[key] ~= nil then return theme[key] end
  if key == "iconSize" then return ns.db and ns.db.iconSize or 38 end
  return LOOK_DEFAULTS[key]
end

function Themes.Look(key)
  local cur = Themes.Current()
  local saved = ns.db and ns.db.looks and ns.db.looks[cur]
  if saved and saved[key] ~= nil then return saved[key] end
  return lookDefault(key)
end

local function lsm()
  if type(LibStub) ~= "function" then return nil end
  local good, lib = pcall(LibStub, "LibSharedMedia-3.0", true)
  if good then return lib end
end

local function fontFile(name)
  local lib = lsm()
  if lib then
    local good, path = pcall(lib.Fetch, lib, "font", name, true)
    if good and type(path) == "string" and path ~= "" then return path end
  end
  return GAME_FONTS[name]
end

-- Polices proposées : la police du thème (""), puis celles de LibSharedMedia (ou du jeu).
Themes.FontFile = function(name) return fontFile(name) end

function Themes.FontList()
  local list, lib = { "" }, lsm()
  local names = {}
  if lib then
    local good, got = pcall(lib.List, lib, "font")
    if good and type(got) == "table" then names = got end
  end
  if #names == 0 then
    for name in pairs(GAME_FONTS) do names[#names + 1] = name end
    table.sort(names)
  end
  for _, name in ipairs(names) do list[#list + 1] = name end
  return list
end

-- Choix possibles pour un réglage avec le thème en cours (nil : réglage sans objet).
function Themes.LookChoices(key)
  local cur = Themes.Current()
  if key == "font" then return Themes.FontList() end
  local base = LOOK_CHOICES[key]
  if not base then return nil end
  if cur == "forever" then
    if key == "borderColor" then return nil end
    if key == "border" then return { "none", "normal" } end
  end
  local list = {}
  if cur == "ellesmere" and (key == "bgAlpha" or key == "border") then list[1] = "auto" end
  for _, v in ipairs(base) do list[#list + 1] = v end
  return list
end

local function notify()
  Themes.Restyle()
  for i = 1, #callbacks do callbacks[i]() end
end

function Themes.SetLook(key, value)
  if not ns.db then return end
  if key == "borderHex" then
    if type(value) ~= "string" or not value:match("^%x%x%x%x%x%x$") then return end
    value = value:lower()
  elseif key == "font" then
    if type(value) ~= "string" or (value ~= "" and not fontFile(value)) then return end
  else
    local allowed, found = Themes.LookChoices(key), false
    for _, v in ipairs(allowed or {}) do
      if v == value then found = true end
    end
    if not found then return end
  end
  if Themes.Look(key) == value then return end
  local cur = Themes.Current()
  ns.db.looks = ns.db.looks or {}
  ns.db.looks[cur] = ns.db.looks[cur] or {}
  if value == lookDefault(key) then value = nil end
  ns.db.looks[cur][key] = value
  if next(ns.db.looks[cur]) == nil then ns.db.looks[cur] = nil end
  notify()
end

function Themes.ResetLook()
  if not (ns.db and ns.db.looks and ns.db.looks[Themes.Current()]) then return end
  ns.db.looks[Themes.Current()] = nil
  notify()
end

function Themes.Gap() return GAPS[Themes.Look("iconGap")] or 6 end
function Themes.Pad(base) return math.max(2, base + (MARGINS[Themes.Look("margins")] or 0)) end
function Themes.FontDelta() return FONT_DELTA[Themes.Look("fontSize")] or 0 end

-- Police globale du joueur dans FlareUI (profil de ce personnage).
local function flareFont()
  local db = type(FlareUI2_DB) == "table" and FlareUI2_DB
  if not db then return nil end
  local key = (UnitName("player") or "") .. " - " .. (GetRealmName and GetRealmName() or "")
  local profile = type(db.profileKeys) == "table" and db.profileKeys[key] or "Default"
  local p = type(db.profiles) == "table" and db.profiles[profile]
  local face = p and type(p.fonts) == "table" and type(p.fonts.global) == "table" and p.fonts.global.face
  if type(face) == "string" and face ~= "" then return fontFile(face) end
end

-- Police à utiliser : celle choisie, sinon celle du thème ; nil = ne pas toucher aux polices du jeu.
function Themes.FontPath()
  local name = Themes.Look("font")
  if name ~= "" then return fontFile(name) end
  if Themes.Current() == "flare" then return flareFont() or FRIZ end
end

function Themes.BorderColor()
  local t, mode = Themes.Get(), Themes.Look("borderColor")
  if mode == "accent" then return Themes.Accent() end
  if mode == "custom" then
    local hex = Themes.Look("borderHex")
    if type(hex) == "string" then return rgb(hex) end
  end
  return t.edge
end

-- EllesmereUI ---------------------------------------------------------------
-- Le thème « ellesmere » passe par les primitives d'habillage d'EllesmereUI (API d'habillage v4) :
-- l'apparence suit exactement les réglages d'habillage choisis par le joueur dans EllesmereUI.
-- Une primitive ne s'applique qu'une fois par objet ; revenir à un autre thème demande un /reload.
local skinned = {}    -- skinned[objet] = true quand une primitive a été appliquée
local registered = false

function Themes.EUIActive() return Themes.Current() == "ellesmere" and skin ~= nil end

local function euiApply(name, target, ...)
  if not target or skinned[target] then return end
  skinned[target] = true
  skinUsed = true
  local fn = skin and skin[name]
  if type(fn) == "function" then pcall(fn, target, ...) end
end

-- Fenêtres et cadres ---------------------------------------------------------------
local frames, buttons = {}, {}

-- Le contenu va dans frame.body, au-dessus de l'habillage (frame.modern).
local function addBody(frame)
  local body = CreateFrame("Frame", nil, frame)
  body:SetAllPoints(frame)
  body:SetFrameLevel(frame:GetFrameLevel() + 10)
  frame.body = body
  return body
end

function Themes.SetTitle(frame, text)
  if frame.modern and frame.modern.SetTitle then pcall(frame.modern.SetTitle, frame.modern, text) end
  if frame.title then frame.title:SetText(text) end
end

-- Fond et bordure d'un cadre dessiné, d'après le thème et les réglages d'apparence.
local VANILLA_EDGE = { thin = 12, normal = 16, thick = 20 }
local FLAT_EDGE = { thin = 1, normal = 2, thick = 3, auto = 1 }
function Themes.Backdrop()
  local t, border = Themes.Get(), Themes.Look("border")
  local F = Themes.FLARE
  if t.flare then
    local file, size = F.frames, 16
    if border == "thin" then file, size = F.thin, 8 elseif border == "thick" then file = F.thick end
    return { bgFile = F.background, edgeFile = border ~= "none" and file or nil, edgeSize = size,
      insets = { left = 3, right = 3, top = 3, bottom = 3 } }
  elseif t.key == "vanilla" then
    return { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = border ~= "none" and "Interface\\Tooltips\\UI-Tooltip-Border" or nil,
      tile = true, tileSize = 32, edgeSize = VANILLA_EDGE[border] or 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } }
  end
  return { bgFile = WHITE, edgeFile = border ~= "none" and WHITE or nil, edgeSize = FLAT_EDGE[border] or 1 }
end

function Themes.BgAlpha()
  local a = Themes.Look("bgAlpha")
  if type(a) ~= "number" then return Themes.Get().bg[4] or 1 end
  return a
end

local function paintBackdrop(frame)
  local t = Themes.Get()
  frame:SetBackdrop(Themes.Backdrop())
  if frame.SetBackdropColor then
    local bg = t.bg
    frame:SetBackdropColor(bg[1], bg[2], bg[3], Themes.BgAlpha())
    frame:SetBackdropBorderColor(unpack(Themes.BorderColor()))
  end
end

-- Échelle : le bandeau et le panneau (frame.scalable), jamais en combat. Les réglages gardent leur taille.
local function applyScale(frame)
  if not (frame.scalable and frame.SetScale) then return end
  local scale = Themes.Look("scale")
  ns.OutOfCombat("scale:" .. tostring(frame), function()
    if frame:GetScale() ~= scale then frame:SetScale(scale) end
  end)
end

-- En-tête façon FlareUI : sa croix et la ligne sous le titre.
local function flareHeader(frame, on)
  if frame.flareClose then frame.flareClose:SetShown(on) end
  if frame.divider then frame.divider:SetShown(on) end
end

function Themes.StyleFrame(frame)
  local t = Themes.Get()
  applyScale(frame)
  if Themes.EUIActive() then
    if frame.modern then frame.modern:Hide() end
    if frame.modernBg then frame.modernBg:Hide() end
    flareHeader(frame, false)
    if frame.SetBackdrop then frame:SetBackdrop(nil) end
    euiApply(frame.isWindow and "Shell" or "Panel", frame)
    -- Réglages de fond ou de bordure choisis : ils passent par-dessus l'habillage d'EllesmereUI.
    if frame.SetBackdrop and (Themes.Look("bgAlpha") ~= "auto" or Themes.Look("border") ~= "auto") then
      paintBackdrop(frame)
    end
    if frame.title then
      frame.title:Show()
      euiApply("Font", frame.title)
      Themes.Font(frame.title)
    end
    if frame.close then
      frame.close:Show()
      euiApply("CloseButton", frame.close)
    end
    if frame.holder then
      frame.holder:ClearAllPoints()
      frame.holder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -Themes.Top(frame))
      if frame.Relayout then frame.Relayout() end
    end
    return
  end
  local modern = t.modern and frame.modern ~= nil
  local border = Themes.Look("border")
  if frame.modern then frame.modern:SetShown(modern) end
  if modern then
    -- Cadre du jeu : bordure avec ou sans, opacité du fond.
    local nine, bg = frame.modern.NineSlice, frame.modern.Bg
    if type(nine) == "table" then nine:SetShown(border ~= "none") end
    if type(bg) == "table" and bg.SetAlpha then bg:SetAlpha(Themes.BgAlpha()) end
    if frame.modernBg then
      frame.modernBg:Show()
      frame.modernBg:SetVertexColor(0.06, 0.065, 0.075, Themes.BgAlpha())
      frame.modern:SetShown(border ~= "none")
    end
  elseif frame.modernBg then
    frame.modernBg:Hide()
  end
  if frame.SetBackdrop then
    if modern then frame:SetBackdrop(nil) else paintBackdrop(frame) end
  end
  flareHeader(frame, t.flare and true or false)
  if frame.title then
    frame.title:SetShown(not modern)
    local color = t.key == "vanilla" and GOLD or (t.flare and Themes.FLARE.title) or Themes.Accent()
    Themes.Font(frame.title)
    frame.title:SetTextColor(unpack(color))
  end
  if frame.close then frame.close:SetShown(not modern and not t.flare) end
  if frame.holder then
    frame.holder:ClearAllPoints()
    frame.holder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -Themes.Top(frame))
    if frame.Relayout then frame.Relayout() end
  end
end

-- Fenêtre déplaçable : portrait et cadre du jeu (Forever), ou cadre dessiné. Fermée par Échap.
-- frame.holder : zone de contenu, placée sous la barre de titre (ou sous le portrait).
-- strata : « HIGH » pour le panneau, « DIALOG » (défaut) pour les réglages et l'accueil, qui passent devant.
function Themes.NewWindow(name, title, width, height, strata)
  local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
  frame:SetSize(width, height)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  frame:SetFrameStrata(strata or "DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame.isWindow = true
  local function startMove() frame:StartMoving() end
  local function stopMove() frame:StopMovingOrSizing() end
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", startMove)
  frame:SetScript("OnDragStop", stopMove)

  local modern = create("Frame", nil, frame, "PortraitFrameTemplate")
  if modern then
    modern:SetAllPoints(frame)
    modern:SetFrameLevel(frame:GetFrameLevel() + 1)
    modern:RegisterForDrag("LeftButton")
    modern:SetScript("OnDragStart", startMove)
    modern:SetScript("OnDragStop", stopMove)
    if type(modern.CloseButton) == "table" then
      modern.CloseButton:SetScript("OnClick", function() frame:Hide() end)
    end
    -- Portrait : l'icône de classe, découpée en rond (sinon les coins carrés dépassent de l'anneau).
    local portrait = type(modern.PortraitContainer) == "table" and modern.PortraitContainer.portrait
    if type(portrait) == "table" then
      portrait:SetTexture(SHAMAN_ICON)
      portrait:SetTexCoord(0.06, 0.94, 0.06, 0.94)
      if modern.CreateMaskTexture and portrait.AddMaskTexture then
        local good, mask = pcall(modern.CreateMaskTexture, modern)
        if good and mask then
          mask:SetAllPoints(portrait)
          mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
          portrait:AddMaskTexture(mask)
          portrait.roundMask = mask
        end
      end
    elseif modern.SetPortraitToAsset then
      pcall(modern.SetPortraitToAsset, modern, SHAMAN_ICON)
    end
    frame.modern = modern
  end

  local body = addBody(frame)
  frame.title = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
  frame.title:SetWidth(width - 50)
  frame.title:SetJustifyH("LEFT")
  frame.title:SetWordWrap(false)
  frame.close = CreateFrame("Button", nil, body, "UIPanelCloseButton")
  frame.close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -2)
  frame.close:SetScript("OnClick", function() frame:Hide() end)
  -- Thème Flare : la croix et la ligne de séparation de FlareUI.
  frame.flareClose = CreateFrame("Button", nil, body)
  frame.flareClose:SetSize(12, 12)
  frame.flareClose:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -11)
  frame.flareClose.tex = frame.flareClose:CreateTexture(nil, "ARTWORK")
  frame.flareClose.tex:SetAllPoints(frame.flareClose)
  frame.flareClose.tex:SetTexture(Themes.FLARE.close)
  frame.flareClose.tex:SetVertexColor(unpack(Themes.FLARE.icon))
  frame.flareClose:SetScript("OnClick", function() frame:Hide() end)
  frame.flareClose:SetScript("OnEnter", function(self) self.tex:SetVertexColor(unpack(Themes.FLARE.bronzeHi)) end)
  frame.flareClose:SetScript("OnLeave", function(self) self.tex:SetVertexColor(unpack(Themes.FLARE.icon)) end)
  frame.divider = body:CreateTexture(nil, "ARTWORK")
  frame.divider:SetTexture(Themes.FLARE.divider)
  frame.divider:SetHeight(8)
  frame.divider:SetPoint("TOPLEFT", frame, "TOPLEFT", 3, -30)
  frame.divider:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -30)
  frame.holder = CreateFrame("Frame", nil, body)
  frame.holder:SetSize(width, 1)
  Themes.SetTitle(frame, title)
  frame:Hide()
  if name and UISpecialFrames then table.insert(UISpecialFrames, name) end
  frames[#frames + 1] = frame
  Themes.StyleFrame(frame)
  return frame
end

-- Petit cadre (bandeau) : bordure métallique du jeu en Forever, cadre dessiné sinon.
function Themes.NewPanel(frame)
  local modern = create("Frame", nil, frame, "NineSlicePanelTemplate")
  if modern then
    local good = NineSliceUtil and NineSliceUtil.ApplyLayoutByName
      and pcall(NineSliceUtil.ApplyLayoutByName, modern, "ButtonFrameTemplateNoPortrait")
    if good then
      modern:SetAllPoints(frame)
      modern:SetFrameLevel(frame:GetFrameLevel() + 1)
      -- Le fond est sur le cadre : la bordure du jeu peut être cachée seule.
      local bg = frame:CreateTexture(nil, "BACKGROUND")
      bg:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
      bg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
      bg:SetTexture(WHITE)
      bg:SetVertexColor(0.06, 0.065, 0.075, 0.96)
      frame.modern, frame.modernBg = modern, bg
    else
      note("NineSliceUtil:ButtonFrameTemplateNoPortrait")
      modern:Hide()
    end
  end
  addBody(frame)
  frame.scalable = true
  frames[#frames + 1] = frame
  Themes.StyleFrame(frame)
end

function Themes.Register(frame)
  frames[#frames + 1] = frame
  Themes.StyleFrame(frame)
end

-- Boutons ---------------------------------------------------------------
-- Textures du bouton du jeu (UIPanelButtonTemplate), si le bouton en a.
local function piece(button, key)
  local r = button[key]
  if type(r) == "table" then return r end
end
-- Face grise à bord bronze des listes du client WoW Forever (aussi celle des onglets de FlareUI).
local FACE = "common-dropdown-c-button"
local WHITE_TEXT = { 1, 1, 1, 1 }

-- Style « plaque » des onglets et boutons d'action : "face" (Forever), "pill" (Flare) ou nil.
local function plateStyle(button, t)
  if button.kind ~= "tab" and button.kind ~= "action" then return nil end
  if t.flare then return "pill" end
  if t.modern and hasAtlas(FACE) then return "face" end
end

local function paintFace(button)
  local atlas = FACE
  if button.spDown and button.spOver then atlas = FACE .. "-pressedhover-1"
  elseif button.spDown then atlas = FACE .. "-pressed-1"
  elseif button.spOver then atlas = FACE .. "-hover-1"
  elseif button.selected then atlas = FACE .. "-open" end
  button.face:SetAtlas(atlas)
end

local function ensureFace(button)
  if button.face then return end
  -- L'art dépasse de 7 pixels autour du bouton, comme sur les listes du jeu.
  button.face = button:CreateTexture(nil, "BACKGROUND", nil, 2)
  button.face:SetPoint("TOPLEFT", button, "TOPLEFT", -7, 7)
  button.face:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 7, -7)
end

local function ensurePill(button)
  if button.pill then return end
  local F = Themes.FLARE
  button.fill = button:CreateTexture(nil, "BACKGROUND", nil, 2)
  button.fill:SetPoint("TOPLEFT", button, "TOPLEFT", 3, -3)
  button.fill:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -3, 3)
  button.fill:SetTexture(WHITE)
  if button.fill.SetGradient and CreateColor then
    button.fill:SetGradient("VERTICAL", CreateColor(unpack(F.fillBottom)), CreateColor(unpack(F.fillTop)))
  else
    button.fill:SetVertexColor(unpack(F.fillTop))
  end
  button.pill = CreateFrame("Frame", nil, button, "BackdropTemplate")
  button.pill:SetAllPoints(button)
  button.pill:SetFrameLevel((button:GetFrameLevel() or 1) + 1)
  button.pill:EnableMouse(false)
  button.pill:SetBackdrop({ edgeFile = F.thick, edgeSize = 12 })
end

local function lit(button) return button.selected or button.spOver end

function Themes.StyleButton(button)
  local t = Themes.Get()
  if button.label then Themes.Font(button.label) end
  local style = not Themes.EUIActive() and plateStyle(button, t) or nil
  if button.face then button.face:SetShown(style == "face") end
  if button.pill then
    button.pill:SetShown(style == "pill")
    button.fill:SetShown(style == "pill")
  end
  if Themes.EUIActive() then
    for _, key in ipairs({ "Left", "Middle", "Right" }) do
      local r = piece(button, key)
      if r then r:Hide() end
    end
    button.bg:Hide()
    if button.SetBackdrop then button:SetBackdrop(nil) end
    euiApply("Button", button)
    if button.selected then button.label:SetTextColor(unpack(Themes.Accent())) else button.label:SetTextColor(1, 1, 1, 1) end
    return
  end
  if style then
    for _, key in ipairs({ "Left", "Middle", "Right" }) do
      local r = piece(button, key)
      if r then r:Hide() end
    end
    button.bg:Hide()
    if button.SetBackdrop then button:SetBackdrop(nil) end
    if button.UnlockHighlight then button:UnlockHighlight() end
    if style == "face" then
      ensureFace(button)
      button.face:Show()
      paintFace(button)
      button.label:SetTextColor(unpack(lit(button) and WHITE_TEXT or GOLD))
    else
      ensurePill(button)
      button.pill:Show()
      button.fill:Show()
      button.pill:SetBackdropBorderColor(unpack(lit(button) and Themes.FLARE.bronzeHi or Themes.FLARE.bronze))
      button.label:SetTextColor(unpack(lit(button) and WHITE_TEXT or Themes.FLARE.gold))
    end
    return
  end
  local useTemplate = t.modern and button.kind == "action" and piece(button, "Left") ~= nil
  for _, key in ipairs({ "Left", "Middle", "Right" }) do
    local r = piece(button, key)
    if r then r:SetShown(useTemplate) end
  end
  button.bg:SetShown(not useTemplate)
  local label = button.label
  if useTemplate then
    if button.SetBackdrop then button:SetBackdrop(nil) end
    label:SetTextColor(unpack(GOLD))
    if button.selected then button:LockHighlight() else button:UnlockHighlight() end
    return
  end
  if t.oldButtons then
    button.bg:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
    button.bg:SetTexCoord(0, 0.625, 0, 0.6875)
    button.bg:SetVertexColor(1, 1, 1, 1)
    if button.SetBackdrop then button:SetBackdrop(nil) end
    label:SetTextColor(unpack(button.selected and { 1, 1, 1, 1 } or GOLD))
    return
  end
  local flat = t.flat
  button.bg:SetTexture(WHITE)
  button.bg:SetTexCoord(0, 1, 0, 1)
  button.bg:SetVertexColor(unpack(button.selected and flat.selBg or flat.bg))
  if button.SetBackdrop then
    button:SetBackdrop(FLAT_BACKDROP)
    button:SetBackdropColor(0, 0, 0, 0)
    button:SetBackdropBorderColor(unpack(button.selected and Themes.Accent() or flat.edge))
  end
  label:SetTextColor(unpack(button.selected and flat.selText or flat.text))
end

-- Prend en charge un bouton déjà créé (le bouton sécurisé « Appliquer », par exemple).
function Themes.AdoptButton(button, text, kind)
  button.kind = kind or "action"
  if not button.bg then
    button.bg = button:CreateTexture(nil, "BACKGROUND")
    button.bg:SetAllPoints(button)
  end
  if not button.label then
    local fs = button.GetFontString and button:GetFontString()
    if not fs then
      fs = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      fs:SetPoint("CENTER", button, "CENTER", 0, 0)
    end
    button.label = fs
  end
  if text then button.label:SetText(text) end
  -- Texte borné au bouton, sur une ligne : jamais de débordement.
  if button.label.SetWordWrap then
    button.label:SetWordWrap(false)
    button.label:SetWidth(math.max(10, (button:GetWidth() or 0) - 8))
    local label = button.label
    button:HookScript("OnSizeChanged", function(_, w) label:SetWidth(math.max(10, (w or 0) - 8)) end)
  end
  if not button.hl and not piece(button, "Left") then
    button.hl = button:CreateTexture(nil, "HIGHLIGHT")
    button.hl:SetAllPoints(button)
    button.hl:SetTexture(WHITE)
    button.hl:SetVertexColor(1, 1, 1, 0.1)
  end
  -- Survol et appui : les plaques s'éclairent (Forever, Flare).
  if button.HookScript then
    button:HookScript("OnEnter", function(self) self.spOver = true; Themes.StyleButton(self) end)
    button:HookScript("OnLeave", function(self) self.spOver = nil; self.spDown = nil; Themes.StyleButton(self) end)
    button:HookScript("OnMouseDown", function(self) self.spDown = true; Themes.StyleButton(self) end)
    button:HookScript("OnMouseUp", function(self) self.spDown = nil; Themes.StyleButton(self) end)
  end
  buttons[#buttons + 1] = button
  Themes.StyleButton(button)
  return button
end

function Themes.NewButton(parent, text, width, height, kind)
  kind = kind or "action"
  local button
  if kind == "action" then button = create("Button", nil, parent, "UIPanelButtonTemplate, BackdropTemplate") end
  button = button or CreateFrame("Button", nil, parent, "BackdropTemplate")
  button:SetSize(width or 120, height or 22)
  return Themes.AdoptButton(button, text, kind)
end

-- Icônes ---------------------------------------------------------------
local STATE_COLORS = { dup = { 0.88, 0.23, 0.2, 1 }, sel = GOLD, diff = { 0.94, 0.63, 0.13, 1 },
  pending = { 0.94, 0.63, 0.13, 1 } }

-- template : par exemple « SecureActionButtonTemplate » pour une icône qui écrit dans un ensemble.
function Themes.NewIcon(parent, name, template)
  local icon = CreateFrame("Button", name, parent, template and (template .. ", BackdropTemplate") or "BackdropTemplate")
  icon.tex = icon:CreateTexture(nil, "ARTWORK")
  icon.tex:SetPoint("TOPLEFT", icon, "TOPLEFT", 2, -2)
  icon.tex:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -2, 2)
  icon.frameTex = icon:CreateTexture(nil, "OVERLAY")
  icon.frameTex:SetAllPoints(icon)
  icon.frameTex:Hide()
  icon.elbar = icon:CreateTexture(nil, "OVERLAY")
  icon.elbar:SetTexture(WHITE)
  icon.elbar:SetHeight(3)
  icon.elbar:SetPoint("BOTTOMLEFT", icon.tex, "BOTTOMLEFT", 0, 0)
  icon.elbar:SetPoint("BOTTOMRIGHT", icon.tex, "BOTTOMRIGHT", 0, 0)
  icon.elbar:Hide()
  icon.cross = icon:CreateTexture(nil, "OVERLAY")
  icon.cross:SetAllPoints(icon.tex)
  icon.cross:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
  icon.cross:Hide()
  icon.time = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  icon.time:SetPoint("BOTTOM", icon, "BOTTOM", 0, 5)
  icon.want = icon:CreateTexture(nil, "OVERLAY")
  icon.want:SetTexture(WHITE)
  icon.want:SetVertexColor(0.37, 0.82, 0.41, 1)
  icon.want:SetSize(7, 7)
  icon.want:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -3, -3)
  icon.want:Hide()
  return icon
end

-- element : pour les couleurs. size : taille imposée (sinon le réglage du joueur).
function Themes.StyleIcon(icon, element, size)
  local t = Themes.Get()
  size = size or (ns.db and Themes.Look("iconSize")) or 38
  -- Jamais de redimensionnement en combat (une icône peut être liée à un cadre sécurisé) ;
  -- le bandeau et le panneau se remettent à jour à la fin du combat.
  if not InCombatLockdown() and (icon:GetWidth() ~= size or icon:GetHeight() ~= size) then icon:SetSize(size, size) end
  local shape = ns.db and ns.db.border or "carree"
  if shape == "rognee" or t.modern then icon.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) else icon.tex:SetTexCoord(0, 1, 0, 1) end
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

  local color = element and Themes.ELEMENT_COLORS[element]
  if Themes.EUIActive() then
    euiApply("SquareIcon", icon.tex, icon)
    icon.frameTex:Hide()
    icon.elbar:Hide()
    local edge = STATE_COLORS[icon.state or ""]
    if icon.SetBackdrop then
      if edge then
        icon:SetBackdrop({ edgeFile = WHITE, edgeSize = 2 })
        icon:SetBackdropBorderColor(unpack(edge))
      else
        icon:SetBackdrop(nil)
      end
    end
    return
  end
  local atlasFrame = t.modern and shape ~= "ronde" and hasAtlas(ICON_FRAME_ATLAS)
  if atlasFrame then icon.frameTex:SetAtlas(ICON_FRAME_ATLAS) end
  icon.frameTex:SetShown(atlasFrame and true or false)
  icon.elbar:SetShown(t.modern and color ~= nil)
  if color then icon.elbar:SetVertexColor(unpack(color)) end

  local edge = STATE_COLORS[icon.state or ""]
  if not edge then
    if atlasFrame then
      edge = nil
    else
      edge = (t.perElement and color) or t.iconEdge
    end
  end
  if icon.SetBackdrop then
    if edge then
      icon:SetBackdrop({ edgeFile = WHITE, edgeSize = icon.state and 2 or t.iconEdgeSize })
      icon:SetBackdropBorderColor(unpack(edge))
    else
      icon:SetBackdrop(nil)
    end
  end
end

-- Textes ---------------------------------------------------------------
-- Police et taille choisies ; la police d'origine du texte est gardée pour y revenir.
function Themes.Font(fontString)
  if not (fontString and fontString.GetFont and fontString.SetFont) then return end
  if not fontString.spBase then
    local path, size, flags = fontString:GetFont()
    if not path then return end
    fontString.spBase = { path, size or 12, flags or "" }
  end
  local base = fontString.spBase
  local path, delta = Themes.FontPath(), Themes.FontDelta()
  -- EllesmereUI sans choix de police ni de taille : sa police reste.
  if Themes.EUIActive() and not path and delta == 0 then return end
  path = path or base[1]
  local size = math.max(6, base[2] + delta)
  local curPath, curSize = fontString:GetFont()
  if curPath ~= path or curSize ~= size then fontString:SetFont(path, size, base[3]) end
end

function Themes.Text(fontString, sub)
  local t = Themes.Get()
  if Themes.EUIActive() then euiApply("Font", fontString) end
  Themes.Font(fontString)
  fontString:SetTextColor(unpack(sub and t.sub or t.text))
end

function Themes.Restyle()
  for i = 1, #frames do Themes.StyleFrame(frames[i]) end
  for i = 1, #buttons do Themes.StyleButton(buttons[i]) end
end

-- Diagnostic : ce que le client n'a pas fourni pour le thème Forever.
ns.Slash("diag", function()
  hasAtlas(ICON_FRAME_ATLAS)
  local list = {}
  for what in pairs(Themes.missing) do list[#list + 1] = what end
  table.sort(list)
  ns.db.diag = { at = time(), theme = Themes.Current(), missing = Themes.missing, accent = Themes.AccentSource() }
  if #list == 0 then
    ns.Print(ns.L("DIAG_OK"))
  else
    ns.Print(ns.L("DIAG_MISSING", table.concat(list, ", ")))
  end
end)

local function registerSkin()
  if registered or not hasEllesmere() or type(EllesmereUI.RegisterSkin) ~= "function" then return end
  registered = true
  pcall(EllesmereUI.RegisterSkin, "ShammyPower", function(S)
    skin = S
    if ns.db then Themes.Restyle() end
  end)
end
registerSkin()

-- Thème EllesmereUI choisi, mais habillage de Shammy Power coupé dans EllesmereUI : on le dit une fois.
local warned = false
function Themes.WarnEUI()
  if warned or Themes.Current() ~= "ellesmere" or skin then return end
  warned = true
  ns.Print(ns.L("EUI_OFF"))
end

ns.OnReady(function()
  registerSkin()
  Themes.Restyle()
end)
