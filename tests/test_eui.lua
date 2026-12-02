local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local function shamanRaid()
  ShammyPowerDB = { welcomed = true, theme = "ellesmere" }
  stub.raid({ { name = "Thrall", class = "SHAMAN", subgroup = 1 }, { name = "Rehgar", class = "SHAMAN", subgroup = 2 } })
  stub.learn()
  stub.actions[134] = { "spell", 10442 }
end

test("registers_skin_with_addon_id", function()
  stub.fakeEUI()
  stub.load()
  eq(stub.euiSkinId, "ShammyPower")
end)

test("ellesmere_uses_eui_primitives", function()
  shamanRaid()
  stub.fakeEUI()
  local ns = stub.load()
  stub.slash("/shammy")
  local P, B = ns.UI.Panneau, ns.UI.Bandeau
  eq(stub.euiCount("Shell", ShammyPowerPanel), 1, "fenetre habillee par EllesmereUI")
  eq(stub.euiCount("Panel", B.frame), 1, "bandeau")
  eq(stub.euiCount("Button", P.fix), 1)
  eq(stub.euiCount("Button", ns.Apply.button), 1)
  eq(stub.euiCount("SquareIcon", B.icons.earth.tex), 1, "icones carrees d'EllesmereUI")
  eq(stub.euiCount("CloseButton", ShammyPowerPanel.close), 1)
  ok(stub.euiCount("Font") > 0, "polices d'EllesmereUI")
  eq(B.icons.earth.frameTex:IsShown(), false, "pas de cadre de barre d'action")
end)

test("eui_primitives_applied_once", function()
  shamanRaid()
  stub.fakeEUI()
  local ns = stub.load()
  stub.slash("/shammy")
  ns.Themes.Set("iconSize", 44)
  ns.Themes.Set("labels", true)
  stub.slash("/shammy")
  stub.slash("/shammy")
  eq(stub.euiCount("Shell", ShammyPowerPanel), 1)
  eq(stub.euiCount("SquareIcon", ns.UI.Bandeau.icons.earth.tex), 1)
  eq(ns.UI.Bandeau.icons.earth:GetWidth(), 44, "la taille suit toujours le reglage")
end)

test("new_widgets_get_eui_skin", function()
  shamanRaid()
  stub.fakeEUI()
  local ns = stub.load()
  local B = ns.UI.Bandeau
  B.icons.earth:GetScript("OnClick")(B.icons.earth)
  eq(stub.euiCount("SquareIcon", B.flyout.entries[1].tex), 1, "icones du menu")
  eq(stub.euiCount("Panel", B.flyout), 1)
end)

test("forever_theme_never_calls_eui", function()
  shamanRaid()
  ShammyPowerDB.theme = "forever"
  stub.fakeEUI()
  stub.load()
  stub.slash("/shammy")
  eq(stub.euiCount("Shell"), 0)
  eq(stub.euiCount("SquareIcon"), 0)
  eq(stub.euiCount("Button"), 0)
end)

test("switch_to_ellesmere_skins_existing_frames", function()
  shamanRaid()
  ShammyPowerDB.theme = "forever"
  stub.fakeEUI()
  local ns = stub.load()
  stub.slash("/shammy")
  ns.Themes.Set("theme", "ellesmere")
  eq(stub.euiCount("Shell", ShammyPowerPanel), 1)
  eq(stub.euiCount("SquareIcon", ns.UI.Bandeau.icons.air.tex), 1)
end)

test("leaving_ellesmere_asks_reload", function()
  shamanRaid()
  stub.fakeEUI()
  local ns = stub.load()
  stub.slash("/shammy")
  ns.Themes.Set("theme", "forever")
  ok(stub.chat("/reload"), "message : /reload pour retirer l'habillage")
  eq(ns.Themes.Current(), "forever")
end)

test("eui_skinning_disabled_falls_back", function()
  shamanRaid()
  stub.fakeEUI({ skinning = false })
  local ns = stub.load()
  stub.slash("/shammy")
  eq(ns.Themes.Current(), "ellesmere")
  eq(stub.euiCount("Shell"), 0)
  ok(ShammyPowerPanel.backdrop, "cadre dessine aux couleurs sombres")
  stub.slash("/shammy options")
  ok(stub.chat("EllesmereUI"), "explique que l'habillage est coupe dans EllesmereUI")
end)

test("eui_primitive_error_does_not_break", function()
  shamanRaid()
  local calls = stub.fakeEUI()
  local real = EllesmereUI.RegisterSkin
  EllesmereUI.RegisterSkin = function(id, fn)
    real(id, function(S)
      S.Shell = function() error("boum") end
      fn(S)
    end)
  end
  local ns = stub.load()
  stub.slash("/shammy")
  ok(ShammyPowerPanel:IsShown(), "le panneau s'ouvre quand meme")
end)

return T
