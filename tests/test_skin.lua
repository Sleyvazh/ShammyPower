local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local function flare()
  FlareUI2_DB = { profileKeys = {}, profiles = {} }
end

local function options(ns)
  stub.slash("/shammy options")
  return ShammyPowerOptions
end

local function near(a, b) return math.abs(a - b) < 0.001 end

-- Fenêtres ---------------------------------------------------------------
test("flare_window_uses_flareui_art", function()
  flare()
  local ns = stub.load()
  local w = options(ns)
  eq(w.backdrop.edgeFile, ns.Themes.FLARE.frames)
  eq(w.backdrop.edgeSize, 16)
  eq(w.backdrop.bgFile, ns.Themes.FLARE.background)
  ok(near(w.backdropColor[4], 0.75), "fond a 75 %")
  ok(near(w.backdropBorderColor[1], 0.65), "bordure bronze")
end)

test("flare_window_header", function()
  flare()
  local ns = stub.load()
  local w = options(ns)
  eq(w.flareClose:IsShown(), true, "croix de FlareUI")
  eq(w.close:IsShown(), false)
  eq(w.divider:IsShown(), true, "ligne sous l'en-tete")
  ok(near(w.title.textColor[1], 0.80), "titre dore de FlareUI")
  ns.Themes.Set("theme", "vanilla")
  eq(w.flareClose:IsShown(), false)
  eq(w.close:IsShown(), true)
  eq(w.divider:IsShown(), false)
end)

test("flare_close_hides_window", function()
  flare()
  local ns = stub.load()
  local w = options(ns)
  w.flareClose:GetScript("OnClick")(w.flareClose)
  eq(w:IsShown(), false)
end)

test("border_sizes", function()
  flare()
  local ns = stub.load()
  local w = options(ns)
  ns.Themes.SetLook("border", "thin")
  eq(w.backdrop.edgeFile, ns.Themes.FLARE.thin)
  eq(w.backdrop.edgeSize, 8)
  ns.Themes.SetLook("border", "thick")
  eq(w.backdrop.edgeFile, ns.Themes.FLARE.thick)
  ns.Themes.SetLook("border", "none")
  eq(w.backdrop.edgeFile, nil)
  ns.Themes.Set("theme", "vanilla")
  ns.Themes.SetLook("border", "thick")
  eq(w.backdrop.edgeSize, 20)
  ns.Themes.Set("theme", "elementaire")
  eq(w.backdrop.edgeSize, 1, "elementaire : bordure fine par defaut")
  ns.Themes.SetLook("border", "thick")
  eq(w.backdrop.edgeSize, 3)
end)

test("background_opacity", function()
  ShammyPowerDB = { theme = "vanilla", welcomed = true }
  local ns = stub.load()
  local w = options(ns)
  ns.Themes.SetLook("bgAlpha", 0.5)
  ok(near(w.backdropColor[4], 0.5))
end)

test("custom_border_color_applied", function()
  ShammyPowerDB = { theme = "elementaire", welcomed = true }
  local ns = stub.load()
  local w = options(ns)
  ns.Themes.SetLook("borderHex", "ff0000")
  ns.Themes.SetLook("borderColor", "custom")
  eq(w.backdropBorderColor[1], 1)
  eq(w.backdropBorderColor[2], 0)
end)

test("forever_border_off_and_opacity", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local w = options(ns)
  eq(w.modern.NineSlice:IsShown(), true)
  ns.Themes.SetLook("border", "none")
  eq(w.modern.NineSlice:IsShown(), false, "cadre du jeu sans bordure")
  ns.Themes.SetLook("bgAlpha", 0.5)
  eq(w.modern.Bg.alpha, 0.5)
end)

test("scale_applied_out_of_combat", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local w = options(ns)
  stub.slash("/shammy")
  ns.Themes.SetLook("scale", 1.15)
  eq(ShammyPowerPanel:GetScale(), 1.15)
  eq(ShammyPowerBandeau:GetScale(), 1.15)
  eq(w:GetScale(), 1, "la fenetre des reglages garde sa taille")
  stub.combat = true
  ns.Themes.SetLook("scale", 0.8)
  eq(ShammyPowerBandeau:GetScale(), 1.15, "jamais en combat")
  stub.combat = false
  stub.fire("PLAYER_REGEN_ENABLED")
  eq(ShammyPowerBandeau:GetScale(), 0.8)
end)

-- Onglets et boutons ---------------------------------------------------------------
local function tabs(ns)
  local list = {}
  for _, set in ipairs(ns.Data.SETS) do list[#list + 1] = ns.UI.Bandeau.tabs[set] end
  return list
end

test("banner_tabs_fill_width", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local t = tabs(ns)
  local w = t[1]:GetWidth()
  eq(t[2]:GetWidth(), w)
  eq(t[3]:GetWidth(), w)
  local frameW = ShammyPowerBandeau:GetWidth()
  local pad = ns.Themes.Pad(9)
  ok(near(3 * w + 2 * 4, frameW - 2 * pad), "les trois onglets remplissent la largeur")
  local _, _, _, x1 = t[1]:GetPoint(1)
  local _, _, _, x3 = t[3]:GetPoint(1)
  ok(near(x1, pad), "premier onglet au bord gauche")
  ok(near(x3 + w, frameW - pad), "dernier onglet au bord droit")
end)

test("forever_tabs_use_client_face", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local t = tabs(ns)
  eq(t[1].face:IsShown(), true)
  eq(t[1].face.atlas, "common-dropdown-c-button-open", "onglet actif")
  eq(t[2].face.atlas, "common-dropdown-c-button")
  eq(t[1].label.textColor[1], 1)
  eq(t[2].label.textColor[3], 0, "jaune du jeu")
end)

test("forever_apply_uses_same_face", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local apply = ns.Apply.button
  eq(apply.face:IsShown(), true)
  eq(apply.Left:IsShown(), false, "le bouton rouge du jeu est cache")
end)

test("forever_face_missing_falls_back", function()
  stub.noAtlas = true
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local t = tabs(ns)
  ok(not (t[1].face and t[1].face:IsShown()), "pas d'atlas : bouton plat")
  eq(ns.Apply.button.Left:IsShown(), true, "pas d'atlas : bouton du jeu")
end)

test("flare_tabs_are_flareui_pills", function()
  flare()
  local ns = stub.load()
  local t = tabs(ns)
  eq(t[1].pill:IsShown(), true)
  eq(t[1].pill.backdrop.edgeFile, ns.Themes.FLARE.thick)
  eq(t[1].pill.backdrop.edgeSize, 12)
  ok(near(t[1].pill.backdropBorderColor[1], 0.98), "onglet actif : bord clair")
  ok(near(t[2].pill.backdropBorderColor[1], 0.65), "onglet inactif : bronze")
  ok(t[1].fill.gradient, "degrade brun")
  ns.Themes.Set("theme", "vanilla")
  eq(t[1].pill:IsShown(), false)
end)

test("tab_hover_lights_face", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local t = tabs(ns)[2]
  t:GetScript("OnEnter")(t)
  eq(t.face.atlas, "common-dropdown-c-button-hover-1")
  eq(t.label.textColor[3], 1, "blanc au survol")
  t:GetScript("OnLeave")(t)
  eq(t.face.atlas, "common-dropdown-c-button")
end)

-- Taille et espacement ---------------------------------------------------------------
test("icon_gap_and_margins", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local B = ns.UI.Bandeau
  local function xs()
    local list = {}
    for _, e in ipairs(ns.Data.DISPLAY) do
      local _, _, _, x = B.icons[e]:GetPoint(1)
      list[#list + 1] = x
    end
    return list
  end
  local before = xs()
  eq(before[2] - before[1], 38 + 6)
  ns.Themes.SetLook("iconGap", "wide")
  local after = xs()
  eq(after[2] - after[1], 38 + 10)
  local w = ShammyPowerBandeau:GetWidth()
  ns.Themes.SetLook("margins", "wide")
  ok(ShammyPowerBandeau:GetWidth() > w, "marges larges : bandeau plus large")
  ns.Themes.SetLook("iconSize", 46)
  eq(B.icons.fire:GetWidth(), 46)
end)

test("texts_follow_font_size", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  local status = ns.UI.Bandeau.status
  local _, before = status:GetFont()
  ns.Themes.SetLook("fontSize", "large")
  local _, after = status:GetFont()
  eq(after, before + 2)
end)

test("panel_tabs_fill_width_in_drawn_themes", function()
  flare()
  local ns = stub.load()
  stub.slash("/shammy")
  local P = ns.UI.Panneau
  local a, b, c = P.tabs.elements, P.tabs.ancetres, P.tabs.esprits
  eq(a:GetWidth(), b:GetWidth())
  eq(b:GetWidth(), c:GetWidth())
  local _, _, _, x1 = a:GetPoint(1)
  local _, _, _, x3 = c:GetPoint(1)
  ok(near(x3 + c:GetWidth(), ShammyPowerPanel:GetWidth() - x1), "symetrique : bord droit comme le gauche")
  eq(a.kind, "tab")
  eq(a.pill:IsShown(), true, "pastilles FlareUI dans le panneau aussi")
end)

return T
