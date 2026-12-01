local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

test("default_native", function()
  local ns = stub.load()
  eq(ns.Themes.Current(), "natif")
  eq(ns.Themes.Get().native, true)
  eq(ns.Themes.Get().perElement, false)
end)

test("list_hides_ellesmere_when_absent", function()
  local ns = stub.load()
  local list = ns.Themes.List()
  eq(#list, 2)
  eq(list[1], "natif")
  eq(list[2], "elementaire")
end)

test("list_shows_ellesmere_when_installed", function()
  EllesmereUI = {}
  local ns = stub.load()
  eq(#ns.Themes.List(), 3)
  eq(ns.Themes.List()[3], "ellesmere")
end)

test("ellesmere_chosen_but_absent_falls_back", function()
  ShammyPowerDB = { theme = "ellesmere" }
  local ns = stub.load()
  eq(ns.Themes.Current(), "natif")
  eq(ns.db.theme, "ellesmere", "le choix est garde pour le jour ou EllesmereUI revient")
end)

test("elementaire_colors_per_element", function()
  ShammyPowerDB = { theme = "elementaire" }
  local ns = stub.load()
  eq(ns.Themes.Get().perElement, true)
  eq(ns.Themes.Get().native, false)
end)

test("change_notifies", function()
  local ns = stub.load()
  local n = 0
  ns.Themes.OnChange(function() n = n + 1 end)
  ns.Themes.Set("theme", "elementaire")
  eq(n, 1)
  eq(ns.db.theme, "elementaire")
  ns.Themes.Set("theme", "elementaire")
  eq(n, 1, "pas de rappel si rien ne change")
end)

test("set_rejects_bad_values", function()
  local ns = stub.load()
  ns.Themes.Set("theme", "epure")
  eq(ns.db.theme, "natif")
  ns.Themes.Set("iconSize", 500)
  eq(ns.db.iconSize, 56)
  ns.Themes.Set("iconSize", 3)
  eq(ns.db.iconSize, 24)
  ns.Themes.Set("alphaOOC", 0.05)
  eq(ns.db.alphaOOC, 0.2)
  ns.Themes.Set("border", "triangle")
  eq(ns.db.border, "carree")
  ns.Themes.Set("timer", "barre")
  eq(ns.db.timer, "barre")
end)

test("icon_size_applied", function()
  local ns = stub.load()
  local icon = ns.Themes.NewIcon(UIParent)
  ns.Themes.StyleIcon(icon, "air")
  eq(icon:GetWidth(), 38)
  ns.Themes.Set("iconSize", 44)
  ns.Themes.StyleIcon(icon, "air")
  eq(icon:GetWidth(), 44)
  ns.Themes.StyleIcon(icon, "air", 30)
  eq(icon:GetWidth(), 30, "taille imposee par le panneau")
end)

test("welcome_shown_once", function()
  local ns = stub.load()
  ok(ShammyPowerWelcome and ShammyPowerWelcome:IsShown(), "accueil affiche au premier lancement")
  ns.Themes.Set("theme", "elementaire")
  ns.UI.Welcome.Validate()
  eq(ShammyPowerWelcome:IsShown(), false)
  eq(ShammyPowerDB.welcomed, true)
  eq(ShammyPowerDB.theme, "elementaire")
end)

test("welcome_not_shown_again", function()
  ShammyPowerDB = { welcomed = true }
  stub.load()
  ok(not (ShammyPowerWelcome and ShammyPowerWelcome:IsShown()), "pas d'accueil la deuxieme fois")
end)

test("welcome_has_theme_cards_and_settings", function()
  local ns = stub.load()
  local s = ns.UI.Welcome.settings
  eq(#s.cards, 2, "EllesmereUI cachee")
  ok(s.controls.iconSize and s.controls.alphaOOC and s.controls.border and s.controls.timer and s.controls.accent)
end)

test("options_slash_opens_window", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  ok(ShammyPowerOptions:IsShown())
  eq(#ns.UI.Options.settings.cards, 2)
  stub.slash("/shammy options")
  eq(ShammyPowerOptions:IsShown(), false, "la meme commande referme")
end)

test("slider_changes_setting", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  local slider = ns.UI.Options.settings.controls.iconSize.slider
  slider:GetScript("OnValueChanged")(slider, 47.4)
  eq(ns.db.iconSize, 47)
end)

test("segment_changes_setting", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  local seg = ns.UI.Options.settings.controls.border
  seg.buttons[3]:GetScript("OnClick")(seg.buttons[3])
  eq(ns.db.border, "ronde")
end)

return T
