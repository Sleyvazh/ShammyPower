local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

test("default_forever", function()
  local ns = stub.load()
  eq(ns.Themes.Current(), "forever")
  eq(ns.Themes.Get().modern, true)
  eq(ns.Themes.Get().perElement, false)
end)

test("list_order_without_ellesmere", function()
  local list = stub.load().Themes.List()
  eq(#list, 3)
  eq(list[1], "forever")
  eq(list[2], "vanilla")
  eq(list[3], "elementaire")
end)

test("list_shows_ellesmere_when_installed", function()
  EllesmereUI = {}
  local ns = stub.load()
  eq(#ns.Themes.List(), 4)
  eq(ns.Themes.List()[4], "ellesmere")
end)

test("ellesmere_chosen_but_absent_falls_back", function()
  ShammyPowerDB = { theme = "ellesmere" }
  local ns = stub.load()
  eq(ns.Themes.Current(), "forever")
  eq(ns.db.theme, "ellesmere", "le choix est garde pour le jour ou EllesmereUI revient")
end)

test("elementaire_colors_per_element", function()
  ShammyPowerDB = { theme = "elementaire" }
  local ns = stub.load()
  eq(ns.Themes.Get().perElement, true)
  eq(ns.Themes.Get().modern, false)
end)

test("change_notifies", function()
  local ns = stub.load()
  local n = 0
  ns.Themes.OnChange(function() n = n + 1 end)
  ns.Themes.Set("theme", "vanilla")
  eq(n, 1)
  eq(ns.db.theme, "vanilla")
  ns.Themes.Set("theme", "vanilla")
  eq(n, 1, "pas de rappel si rien ne change")
end)

test("set_rejects_bad_values", function()
  local ns = stub.load()
  ns.Themes.Set("theme", "epure")
  eq(ns.db.theme, "forever")
  ns.Themes.Set("theme", "natif")
  eq(ns.db.theme, "forever")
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

test("forever_icon_uses_action_bar_frame", function()
  local ns = stub.load()
  local icon = ns.Themes.NewIcon(UIParent)
  ns.Themes.StyleIcon(icon, "fire")
  eq(icon.frameTex.atlas, "UI-HUD-ActionBar-IconFrame")
  eq(icon.frameTex:IsShown(), true)
  eq(icon.elbar:IsShown(), true, "trait de couleur de l'element")
  ns.Themes.Set("theme", "vanilla")
  ns.Themes.StyleIcon(icon, "fire")
  eq(icon.frameTex:IsShown(), false)
  eq(icon.elbar:IsShown(), false)
end)

test("window_uses_portrait_frame_in_forever", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  local f = ShammyPowerOptions
  ok(f.modern, "cadre a portrait du jeu")
  eq(f.modern:IsShown(), true)
  eq(f.modern.titleText, "Shammy Power · Apparence")
  eq(f.modern.PortraitContainer.portrait:GetTexture(), "Interface\\Icons\\ClassIcon_Shaman")
  eq(f.title:IsShown(), false)
  eq(f.close:IsShown(), false)
  eq(f.backdrop, nil)
  ns.Themes.Set("theme", "vanilla")
  eq(f.modern:IsShown(), false)
  eq(f.title:IsShown(), true)
  eq(f.close:IsShown(), true)
  ok(f.backdrop, "cadre dessine par l'addon")
end)

test("portrait_is_round", function()
  ShammyPowerDB = { welcomed = true }
  stub.load()
  stub.slash("/shammy options")
  local portrait = ShammyPowerOptions.modern.PortraitContainer.portrait
  ok(portrait.roundMask, "masque rond sur le portrait")
end)

test("content_moves_below_portrait", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  local _, _, _, _, yModern = ShammyPowerOptions.holder:GetPoint(1)
  ns.Themes.Set("theme", "vanilla")
  local _, _, _, _, yVanilla = ShammyPowerOptions.holder:GetPoint(1)
  ok(yModern < yVanilla, "plus bas sous le portrait : " .. yModern .. " / " .. yVanilla)
end)

test("forever_skin_missing_falls_back", function()
  stub.missingTemplates = { PortraitFrameTemplate = true, UIPanelButtonTemplate = true }
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  eq(ShammyPowerOptions.modern, nil)
  ok(ShammyPowerOptions.backdrop, "repli sur un cadre dessine")
  eq(ShammyPowerOptions.title:IsShown(), true)
  stub.slash("/shammy diag")
  ok(ShammyPowerDB.diag.missing.PortraitFrameTemplate, "piece manquante notee")
  ok(stub.chat("PortraitFrameTemplate"))
end)

test("diag_all_good", function()
  ShammyPowerDB = { welcomed = true }
  stub.load()
  stub.slash("/shammy options")
  stub.slash("/shammy diag")
  eq(next(ShammyPowerDB.diag.missing), nil)
end)

test("action_buttons_use_client_face", function()
  local ns = stub.load()
  local b = ns.Themes.NewButton(UIParent, "Valider", 100, 22)
  eq(b.face:IsShown(), true, "face grise a bord bronze du client")
  eq(b.Left:IsShown(), false, "le bouton rouge du jeu est cache")
  eq(b.bg:IsShown(), false)
  eq(b.label:GetText(), "Valider")
  ns.Themes.Set("theme", "elementaire")
  eq(b.Left:IsShown(), false)
  eq(b.bg:IsShown(), true)
end)

test("action_buttons_without_face_use_game_template", function()
  stub.noAtlas = true
  local ns = stub.load()
  local b = ns.Themes.NewButton(UIParent, "Valider", 100, 22)
  eq(b.Left:IsShown(), true, "bouton rouge du jeu")
  eq(b.bg:IsShown(), false)
end)

test("flat_buttons_never_use_template", function()
  local ns = stub.load()
  local b = ns.Themes.NewButton(UIParent, "Carree", 70, 20, "flat")
  eq(type(b.Left), "function", "pas de texture du modele (le faux client renvoie une fonction vide)")
  eq(b.bg:IsShown(), true)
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

test("welcome_has_choice_buttons", function()
  local ns = stub.load()
  local c = ns.UI.Welcome.settings.controls
  eq(#c.theme.buttons, 3, "EllesmereUI cache")
  eq(c.theme.buttons[1].value, "forever")
  eq(c.theme.buttons[1].selected, true, "Forever preselectionne")
  for _, key in ipairs({ "accentMode", "iconSize", "alphaOOC", "border", "timer", "locked", "labels" }) do
    ok(c[key] and c[key].buttons, "boutons pour " .. key)
  end
end)

test("options_slash_opens_window", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  ok(ShammyPowerOptions:IsShown())
  stub.slash("/shammy options")
  eq(ShammyPowerOptions:IsShown(), false, "la meme commande referme")
end)

test("ellesmere_button_when_installed", function()
  EllesmereUI = {}
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  eq(#ns.UI.Options.settings.controls.theme.buttons, 4)
end)

test("modern_close_button_hides_window", function()
  ShammyPowerDB = { welcomed = true }
  stub.load()
  stub.slash("/shammy options")
  local close = ShammyPowerOptions.modern.CloseButton
  close:GetScript("OnClick")(close)
  eq(ShammyPowerOptions:IsShown(), false)
end)

local function click(ns, key, index)
  local b = ns.UI.Options.settings.controls[key].buttons[index]
  b:GetScript("OnClick")(b)
end

test("choice_buttons_change_settings", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  click(ns, "iconSize", 3)
  eq(ns.Themes.Look("iconSize"), 46, "taille des icones : page Apparence, memorisee par theme")
  click(ns, "iconSize", 1)
  eq(ns.Themes.Look("iconSize"), 30)
  click(ns, "alphaOOC", 2)
  eq(ns.db.alphaOOC, 0.75)
  click(ns, "iconBorder", 3)
  eq(ns.db.border, "ronde")
  click(ns, "timer", 2)
  eq(ns.db.timer, "barre")
  click(ns, "theme", 2)
  eq(ns.db.theme, "vanilla")
  eq(ns.UI.Options.settings.controls.theme.buttons[2].selected, true)
  eq(ns.UI.Options.settings.controls.theme.buttons[1].selected, false)
end)

test("old_icon_size_highlights_nearest", function()
  ShammyPowerDB = { welcomed = true, iconSize = 44 }
  local ns = stub.load()
  stub.slash("/shammy options")
  eq(ns.UI.Options.settings.controls.iconSize.buttons[3].selected, true, "44 -> Grande")
end)

test("rows_aligned_same_width", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  local c = ns.UI.Options.settings.controls
  local function total(key)
    local n, w = 0, 0
    for _, b in ipairs(c[key].buttons) do
      if b.inUse ~= false then n, w = n + 1, w + b:GetWidth() end
    end
    return math.floor(w + (n - 1) * 3 + 0.5)
  end
  eq(total("theme"), total("alphaOOC"), "toutes les rangees ont la meme largeur")
  eq(total("locked"), total("iconBorder"))
  eq(total("theme"), total("iconSize"), "page Apparence aussi")
end)

test("accent_hint_only_with_ellesmere_theme", function()
  EllesmereUI = {}
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  local st = ns.UI.Options.settings
  eq(st.hint:IsShown(), false, "cachee avec Forever")
  local _, _, _, _, yHidden = st.controls.alphaOOC.buttons[1]:GetPoint(1)
  local hHidden = ShammyPowerOptions:GetHeight()
  ns.Themes.Set("theme", "ellesmere")
  eq(st.hint:IsShown(), true, "affichee avec EllesmereUI")
  local _, _, _, _, yShown = st.controls.alphaOOC.buttons[1]:GetPoint(1)
  ok(yShown < yHidden, "les rangees suivantes descendent")
  ok(ShammyPowerOptions:GetHeight() > hHidden, "la fenetre grandit")
  ns.Themes.Set("theme", "vanilla")
  eq(st.hint:IsShown(), false)
  local _, _, _, _, yBack = st.controls.alphaOOC.buttons[1]:GetPoint(1)
  eq(yBack, yHidden, "et remontent")
end)

test("accent_hint_never_overlaps_next_row", function()
  EllesmereUI = {}
  ShammyPowerDB = { welcomed = true, theme = "ellesmere" }
  local ns = stub.load()
  stub.slash("/shammy options")
  local st = ns.UI.Options.settings
  local _, _, _, _, hintY = st.hint:GetPoint(1)
  local _, _, _, _, nextY = st.controls.alphaOOC.buttons[1]:GetPoint(1)
  local bottom = hintY - st.hint:GetStringHeight()
  ok(nextY <= bottom - 2, "la ligne suivante commence sous l'explication : " .. nextY .. " / " .. bottom)
end)

test("labels_never_wrap", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  stub.slash("/shammy options")
  for _, fs in ipairs(ns.UI.Options.settings.labels) do
    eq(fs.noWrap, true, "libelle sur une ligne")
    ok((fs.width or 0) > 0, "largeur bornee")
  end
  for _, c in pairs(ns.UI.Options.settings.controls) do
    for _, b in ipairs(c.buttons) do
      eq(b.label.noWrap, true)
      ok((b.label.width or 0) > 0 and b.label.width <= b:GetWidth(), "texte borne au bouton")
    end
  end
end)

test("button_label_follows_resize", function()
  local ns = stub.load()
  local b = ns.Themes.NewButton(UIParent, "Elements", 56, 16, "flat")
  b:SetWidth(120)
  eq(b.label.width, 112)
  b:SetSize(40, 16)
  eq(b.label.width, 32)
end)

test("accent_auto_class_color", function()
  local ns = stub.load()
  eq(ns.db.accentMode, "auto")
  local c = ns.Themes.Accent()
  eq(math.floor(c[3] * 100 + 0.5), 87, "bleu de classe du chaman")
  eq(ns.Themes.AccentSource(), "class")
end)

test("accent_auto_from_ellesmere", function()
  EllesmereUI = { GetAccentColor = function() return 0.9, 0.1, 0.4 end }
  local ns = stub.load()
  local c = ns.Themes.Accent()
  eq(c[1], 0.9)
  eq(ns.Themes.AccentSource(), "ellesmere")
end)

test("accent_ellesmere_broken_falls_back", function()
  EllesmereUI = { GetAccentColor = function() error("boum") end }
  local ns = stub.load()
  eq(ns.Themes.AccentSource(), "class")
end)

test("accent_custom", function()
  local ns = stub.load()
  ns.Themes.Set("accent", "ff8800")
  ns.Themes.Set("accentMode", "custom")
  eq(ns.Themes.Accent()[1], 1)
  eq(ns.Themes.AccentSource(), "custom")
end)

test("accent_custom_button_opens_picker", function()
  ShammyPowerDB = { welcomed = true }
  local opened
  ColorPickerFrame = { SetupColorPickerAndShow = function(self, info) opened = info end, GetColorRGB = function() return 0, 1, 0 end }
  local ns = stub.load()
  stub.slash("/shammy options")
  click(ns, "accentMode", 2)
  eq(ns.db.accentMode, "custom")
  ok(opened, "selecteur de couleur ouvert")
  opened.swatchFunc()
  eq(ns.db.accent, "00ff00")
end)

test("game_options_entry", function()
  ShammyPowerDB = { welcomed = true }
  local ns = stub.load()
  ok(stub.settingsRegistered, "categorie ajoutee dans Options > AddOns")
  eq(stub.settingsCategory.name, "Shammy Power")
  local open = stub.settingsCategory.frame.open
  ok(open, "bouton Ouvrir les reglages")
  open:GetScript("OnClick")(open)
  ok(ShammyPowerOptions:IsShown())
end)

test("game_options_entry_without_settings_api", function()
  Settings = nil
  ShammyPowerDB = { welcomed = true }
  stub.load()
  stub.slash("/shammy options")
  ok(ShammyPowerOptions:IsShown(), "la commande marche toujours")
end)

return T
