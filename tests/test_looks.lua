local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local function withFlare(face)
  FlareUI2_DB = {
    profileKeys = { ["Thrall - Forever"] = "Default" },
    profiles = { Default = { fonts = { global = { face = face or "Roboto Condensed" } } } },
  }
end

-- Thème Flare ---------------------------------------------------------------
test("flare_hidden_without_flareui", function()
  local ns = stub.load()
  for _, key in ipairs(ns.Themes.List()) do ok(key ~= "flare", "pas de Flare sans FlareUI") end
end)

test("flare_listed_with_flareui", function()
  withFlare()
  local ns = stub.load()
  local list = ns.Themes.List()
  eq(list[#list], "flare")
end)

test("flare_default_on_first_install", function()
  withFlare()
  local ns = stub.load()
  eq(ns.db.theme, "flare")
  eq(ns.Themes.Current(), "flare")
end)

test("flare_not_forced_on_existing_install", function()
  withFlare()
  ShammyPowerDB = { theme = "vanilla", welcomed = true }
  local ns = stub.load()
  eq(ns.Themes.Current(), "vanilla")
end)

test("flare_chosen_but_absent_falls_back", function()
  ShammyPowerDB = { theme = "flare" }
  local ns = stub.load()
  eq(ns.Themes.Current(), "forever")
  eq(ns.db.theme, "flare", "le choix est garde pour le jour ou FlareUI revient")
end)

test("flare_font_follows_flareui", function()
  withFlare("Roboto Condensed")
  stub.lsm.font["Roboto Condensed"] = "Interface\\AddOns\\FlareUI\\Media\\Fonts\\RobotoCondensed-Regular.ttf"
  local ns = stub.load()
  eq(ns.Themes.FontPath(), "Interface\\AddOns\\FlareUI\\Media\\Fonts\\RobotoCondensed-Regular.ttf")
end)

test("flare_font_unknown_falls_back_to_friz", function()
  withFlare("Nope")
  local ns = stub.load()
  eq(ns.Themes.FontPath(), "Fonts\\FRIZQT__.TTF")
end)

-- Réglages d'apparence par thème ---------------------------------------------------------------
test("look_defaults_per_theme", function()
  withFlare()
  local ns = stub.load()
  eq(ns.Themes.Look("bgAlpha"), 0.75)
  eq(ns.Themes.Look("border"), "normal")
  eq(ns.Themes.Look("scale"), 1)
  eq(ns.Themes.Look("iconSize"), 38)
  ns.Themes.Set("theme", "vanilla")
  eq(ns.Themes.Look("bgAlpha"), 1)
end)

test("look_remembered_per_theme", function()
  local ns = stub.load()
  ns.Themes.SetLook("bgAlpha", 0.5)
  eq(ns.Themes.Look("bgAlpha"), 0.5)
  ns.Themes.Set("theme", "vanilla")
  eq(ns.Themes.Look("bgAlpha"), 1, "vanilla garde sa valeur")
  ns.Themes.Set("theme", "forever")
  eq(ns.Themes.Look("bgAlpha"), 0.5, "forever retrouve la sienne")
end)

test("look_only_stores_differences", function()
  local ns = stub.load()
  ns.Themes.SetLook("scale", 1.15)
  ns.Themes.SetLook("scale", 1)
  eq((ns.db.looks.forever or {}).scale, nil)
end)

test("look_rejects_bad_values", function()
  local ns = stub.load()
  ns.Themes.SetLook("bgAlpha", 7)
  ns.Themes.SetLook("border", "thin")   -- Forever : avec ou sans seulement
  ns.Themes.SetLook("iconGap", "huge")
  ns.Themes.SetLook("nope", 1)
  eq(ns.Themes.Look("bgAlpha"), 0.96)
  eq(ns.Themes.Look("border"), "normal")
  eq(ns.Themes.Look("iconGap"), "normal")
  ns.Themes.SetLook("border", "none")
  eq(ns.Themes.Look("border"), "none")
end)

test("look_reset", function()
  local ns = stub.load()
  ns.Themes.SetLook("margins", "wide")
  ns.Themes.SetLook("fontSize", "large")
  ns.Themes.ResetLook()
  eq(ns.Themes.Look("margins"), "normal")
  eq(ns.Themes.Look("fontSize"), "normal")
end)

test("look_change_notifies", function()
  local ns = stub.load()
  local n = 0
  ns.Themes.OnChange(function() n = n + 1 end)
  ns.Themes.SetLook("iconGap", "wide")
  eq(n, 1)
  ns.Themes.SetLook("iconGap", "wide")
  eq(n, 1)
end)

test("legacy_icon_size_becomes_default", function()
  ShammyPowerDB = { iconSize = 46, welcomed = true }
  local ns = stub.load()
  eq(ns.Themes.Look("iconSize"), 46)
end)

test("forever_has_no_border_color", function()
  local ns = stub.load()
  eq(ns.Themes.LookChoices("borderColor"), nil)
  eq(#ns.Themes.LookChoices("border"), 2)
  ns.Themes.Set("theme", "vanilla")
  eq(#ns.Themes.LookChoices("border"), 4)
  ok(ns.Themes.LookChoices("borderColor"))
end)

test("ellesmere_defaults_follow_eui", function()
  EllesmereUI = {}
  ShammyPowerDB = { theme = "ellesmere", welcomed = true }
  local ns = stub.load()
  eq(ns.Themes.Look("bgAlpha"), "auto")
  eq(ns.Themes.Look("border"), "auto")
  eq(ns.Themes.LookChoices("bgAlpha")[1], "auto")
  ns.Themes.SetLook("bgAlpha", 0.5)
  eq(ns.Themes.Look("bgAlpha"), 0.5)
end)

test("custom_border_color", function()
  ShammyPowerDB = { theme = "vanilla", welcomed = true }
  local ns = stub.load()
  ns.Themes.SetLook("borderHex", "ZZZ")
  eq(ns.Themes.Look("borderHex"), nil)
  ns.Themes.SetLook("borderHex", "A67D45")
  ns.Themes.SetLook("borderColor", "custom")
  local c = ns.Themes.BorderColor()
  eq(math.floor(c[1] * 255 + 0.5), 166)
end)

test("font_choice_and_size", function()
  stub.lsm.font["Arial Narrow"] = "Fonts\\ARIALN.TTF"
  local ns = stub.load()
  eq(ns.Themes.FontPath(), nil, "Forever garde les polices du jeu")
  ns.Themes.SetLook("font", "Arial Narrow")
  eq(ns.Themes.FontPath(), "Fonts\\ARIALN.TTF")
  ns.Themes.SetLook("font", "Inconnue")
  eq(ns.Themes.Look("font"), "Arial Narrow", "une police inconnue est refusee")
  eq(ns.Themes.FontDelta(), 0)
  ns.Themes.SetLook("fontSize", "large")
  eq(ns.Themes.FontDelta(), 2)
end)

test("text_gets_chosen_font", function()
  stub.lsm.font["Arial Narrow"] = "Fonts\\ARIALN.TTF"
  local ns = stub.load()
  local fs = UIParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ns.Themes.Text(fs)
  eq(fs.fontPath, "Fonts\\FRIZQT__.TTF", "sans choix : police d'origine")
  ns.Themes.SetLook("font", "Arial Narrow")
  ns.Themes.SetLook("fontSize", "large")
  ns.Themes.Text(fs)
  eq(fs.fontPath, "Fonts\\ARIALN.TTF")
  eq(fs.fontSize, 12)
  ns.Themes.ResetLook()
  ns.Themes.Text(fs)
  eq(fs.fontPath, "Fonts\\FRIZQT__.TTF", "retour a la police d'origine")
  eq(fs.fontSize, 10)
end)

test("font_list_has_theme_font_first", function()
  stub.lsm.font["Arial Narrow"] = "Fonts\\ARIALN.TTF"
  stub.lsm.font["Zed"] = "Fonts\\Z.TTF"
  local ns = stub.load()
  local list = ns.Themes.FontList()
  eq(list[1], "")
  eq(list[2], "Arial Narrow")
end)

test("font_list_without_lsm", function()
  stub.lsm = nil
  LibStub = nil
  local ns = stub.load()
  local list = ns.Themes.FontList()
  eq(list[1], "")
  ok(#list >= 3, "les polices du jeu")
end)

return T
