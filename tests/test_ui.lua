local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local REHGAR = "1|S|10479,10442,10497,10601|0,0,0,0|0,0,0,0|16387,10587,10479,10438,10442,10408,8143,10497,10463,10538,10614,10627,10601,8177"
local function setup()
  ShammyPowerDB = { welcomed = true }
  stub.raid({
    { name = "Thrall", class = "SHAMAN", subgroup = 1, rank = 0 },
    { name = "Rehgar", class = "SHAMAN", subgroup = 2, rank = 0 },
    { name = "Drektar", class = "SHAMAN", subgroup = 2, rank = 0 },
    { name = "Flo", class = "DRUID", subgroup = 1, rank = 2 },
  })
  stub.learn()
  stub.actions[133] = { "spell", 16387 }
  stub.actions[134] = { "spell", 10442 }
  stub.actions[135] = { "spell", 10497 }
  stub.actions[136] = { "spell", 10614 }
  local ns = stub.load()
  stub.receive("Rehgar", REHGAR)
  return ns
end
local function row(model, name)
  for _, r in ipairs(model.rows) do
    if r.name == name then return r end
  end
end

test("druid_panel_only", function()
  ShammyPowerDB = { welcomed = true }
  stub.raid({ { name = "Thrall", class = "SHAMAN", subgroup = 1 }, { name = "Flo", class = "DRUID", subgroup = 1, rank = 2 } })
  stub.class, stub.name, stub.leader = "DRUID", "Flo", true
  local ns = stub.load()
  eq(ns.UI.Bandeau.frame, nil, "pas de bandeau pour un non-chaman")
  stub.slash("/shammy")
  ok(ShammyPowerPanel:IsShown())
  eq(ns.UI.Panneau.Model().canSend, true)
  eq(#ns.UI.Panneau.Model().rows, 1)
  stub.slash("/shammy")
  eq(ShammyPowerPanel:IsShown(), false)
end)

test("shaman_bandeau_shows_current_set", function()
  local ns = setup()
  ok(ns.UI.Bandeau.frame, "bandeau cree")
  local st = ns.UI.Bandeau.State()
  eq(st.set, "elements")
  eq(st.icons.air.id, 10614)
  eq(st.status, "aucune")
  eq(st.icons.air.missing, false)
  eq(st.icons.air.diff, false)
end)

test("bandeau_shows_current_set_and_flags_consigne", function()
  local ns = setup()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|16387,10408,10497,10614")
  local st = ns.UI.Bandeau.State()
  eq(st.icons.earth.id, 10442, "l'ensemble actuel, choix de Flo")
  eq(st.icons.earth.want, 10408)
  eq(st.icons.earth.diff, true)
  eq(st.icons.air.diff, false)
  eq(st.status, "a_appliquer")
  eq(st.from, "Rehgar")
  eq(st.remaining, 1)
  eq(ns.UI.Bandeau.icons.earth.state, "diff", "cadre orange")
  ok(ns.UI.Bandeau.icons.earth.tip:find("Stoneskin", 1, true), "consigne dans l'infobulle")
end)

test("bandeau_tab_switches_set", function()
  local ns = setup()
  stub.actions[144] = { "spell", 8177 }
  ns.UI.Bandeau.SetSet("esprits")
  eq(ns.UI.Bandeau.State().set, "esprits")
  eq(ns.UI.Bandeau.State().icons.air.id, 8177)
  eq(ns.Apply.set, "esprits")
end)

test("struck_unknown", function()
  ShammyPowerDB = { welcomed = true }
  stub.raid({ { name = "Thrall", class = "SHAMAN", subgroup = 1 }, { name = "Rehgar", class = "SHAMAN", subgroup = 2 } })
  stub.learn({ air = { 10614 } })
  local ns = stub.load()
  stub.actions[136] = { "spell", 10614 }
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|0,0,0,10627")
  local icon = ns.UI.Bandeau.State().icons.air
  eq(icon.missing, true)
  eq(icon.id, 10614)
  ok(ns.UI.Bandeau.icons.air.tip:find("Grace of Air", 1, true))
end)

test("bandeau_timer_reads_totem", function()
  local ns = setup()
  stub.now = 100
  stub.totems[4] = { name = "Windfury Totem", start = 40, duration = 300, icon = 136114 }
  eq(ns.UI.Bandeau.TimeLeft("air"), 240)
  eq(ns.UI.Bandeau.TimeLeft("earth"), nil)
end)

test("bandeau_timer_ignores_secret_values", function()
  local ns = setup()
  local secret = {}
  issecretvalue = function(v) return v == secret end
  GetTotemInfo = function() return true, secret, secret, secret, secret end
  eq(ns.UI.Bandeau.TimeLeft("air"), nil)
end)

test("bandeau_drag_moves_and_saves", function()
  local ns = setup()
  local B = ns.UI.Bandeau
  eq(ns.db.locked, false, "deplacable par defaut")
  ok(B.frame:GetScript("OnDragStart"), "le fond se glisse")
  B.frame:GetScript("OnDragStart")(B.frame)
  eq(B.moving, true)
  B.frame:ClearAllPoints()
  B.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 120, -300)
  B.frame:GetScript("OnDragStop")(B.frame)
  eq(B.moving, false)
  eq(ns.db.bandeau.point, "TOPLEFT")
  eq(ns.db.bandeau.x, 120)
  eq(ns.db.bandeau.y, -300)
end)

test("bandeau_drag_from_icons_tabs_and_apply", function()
  local ns = setup()
  local B = ns.UI.Bandeau
  for _, widget in ipairs({ B.icons.earth, B.icons.air, B.tabs.elements, ns.Apply.button }) do
    ok(widget:GetScript("OnDragStart"), "glisser depuis un element du bandeau")
    widget:GetScript("OnDragStart")(widget)
    eq(B.moving, true)
    widget:GetScript("OnDragStop")(widget)
    eq(B.moving, false)
  end
end)

test("bandeau_locked_does_not_move", function()
  local ns = setup()
  ns.Themes.Set("locked", true)
  local B = ns.UI.Bandeau
  B.frame:GetScript("OnDragStart")(B.frame)
  eq(B.moving, false)
end)

test("bandeau_does_not_move_in_combat", function()
  local ns = setup()
  stub.combat = true
  local B = ns.UI.Bandeau
  B.icons.earth:GetScript("OnDragStart")(B.icons.earth)
  eq(B.moving, false)
  eq(#stub.protectedCalls, 0)
end)

test("lock_setting_in_options", function()
  local ns = setup()
  stub.slash("/shammy options")
  local seg = ns.UI.Options.settings.controls.locked
  ok(seg, "reglage de verrou present")
  seg.buttons[2]:GetScript("OnClick")(seg.buttons[2])
  eq(ns.db.locked, true)
  seg.buttons[1]:GetScript("OnClick")(seg.buttons[1])
  eq(ns.db.locked, false)
end)

test("bandeau_flyout_lists_known_icons", function()
  local ns = setup()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|16387,10408,10497,10614")
  local B = ns.UI.Bandeau
  B.icons.earth:GetScript("OnClick")(B.icons.earth)
  ok(B.flyout:IsShown(), "le menu s'ouvre")
  eq(#B.flyout.entries, 5, "les 5 totems de terre connus")
  local first = B.flyout.entries[1]
  eq(first:GetAttribute("type"), "multispell")
  eq(first:GetAttribute("action"), 134)
  eq(first:GetAttribute("spell"), 10442)
  eq(first.state, "sel", "totem actuel")
  eq(B.flyout.entries[2]:GetAttribute("spell"), 10408)
  eq(B.flyout.entries[2].want:IsShown(), true, "pastille de la consigne")
  eq(first.want:IsShown(), false)
  eq(first.label, nil, "icones seules, pas de texte")
  B.icons.earth:GetScript("OnClick")(B.icons.earth)
  eq(B.flyout:IsShown(), false, "deuxieme clic : referme")
end)

test("bandeau_flyout_click_writes_slot", function()
  local ns = setup()
  local B = ns.UI.Bandeau
  B.icons.air:GetScript("OnClick")(B.icons.air)
  local grace
  for _, e in ipairs(B.flyout.entries) do
    if e:GetAttribute("spell") == 10627 then grace = e end
  end
  ok(grace)
  stub.click(grace)
  eq(stub.actions[136][2], 10627)
  eq(B.flyout:IsShown(), false)
  eq(ns.UI.Bandeau.State().icons.air.id, 10627)
end)

test("bandeau_flyout_other_set_slots", function()
  local ns = setup()
  local B = ns.UI.Bandeau
  B.SetSet("esprits")
  B.icons.fire:GetScript("OnClick")(B.icons.fire)
  eq(B.flyout.entries[1]:GetAttribute("action"), 141)
end)

test("bandeau_flyout_in_combat_prints", function()
  local ns = setup()
  local B = ns.UI.Bandeau
  stub.fire("PLAYER_REGEN_DISABLED")
  stub.combat = true
  B.icons.earth:GetScript("OnClick")(B.icons.earth)
  eq(B.flyout:IsShown(), false)
  ok(stub.chat("hors combat"), "message dans le chat")
  eq(#stub.protectedCalls, 0)
end)

test("bandeau_flyout_closes_entering_combat", function()
  local ns = setup()
  local B = ns.UI.Bandeau
  B.icons.earth:GetScript("OnClick")(B.icons.earth)
  ok(B.flyout:IsShown())
  stub.fire("PLAYER_REGEN_DISABLED")
  eq(B.flyout:IsShown(), false)
end)

test("bandeau_apply_is_game_button", function()
  local ns = setup()
  ok(ns.Apply.button.Left, "bouton rouge du jeu")
  eq(ns.Apply.button.Left:IsShown(), true)
  ok(ns.UI.Bandeau.frame.modern, "bordure metallique")
end)

test("panel_tabs_bottom_in_forever", function()
  local ns = setup()
  stub.slash("/shammy")
  local P = ns.UI.Panneau
  eq(P.bottomTabs[1]:IsShown(), true)
  eq(P.tabs.elements:IsShown(), false)
  eq(P.bottomTabs[1].tabSelected, true)
  P.bottomTabs[3]:GetScript("OnClick")(P.bottomTabs[3])
  eq(P.Model().set, "esprits")
  eq(P.bottomTabs[3].tabSelected, true)
  eq(P.bottomTabs[1].tabSelected, false)
  ns.Themes.Set("theme", "vanilla")
  eq(P.bottomTabs[1]:IsShown(), false)
  eq(P.tabs.elements:IsShown(), true)
end)

test("everything_works_without_modern_pieces", function()
  stub.missingTemplates = { PortraitFrameTemplate = true, UIPanelButtonTemplate = true,
    PanelTabButtonTemplate = true, NineSlicePanelTemplate = true }
  stub.noAtlas = true
  local ns = setup()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|16387,10408,10497,10614")
  local B = ns.UI.Bandeau
  eq(B.frame.modern, nil)
  B.icons.earth:GetScript("OnClick")(B.icons.earth)
  eq(#B.flyout.entries, 5)
  stub.click(B.flyout.entries[2])
  eq(stub.actions[134][2], 10408)
  stub.slash("/shammy")
  local P = ns.UI.Panneau
  eq(#P.bottomTabs, 0)
  eq(P.tabs.elements:IsShown(), true, "onglets du haut en repli")
  P.Auto()
  eq(P.Send(), true)
  stub.slash("/shammy diag")
  ok(ShammyPowerDB.diag.missing.PortraitFrameTemplate)
  ok(ShammyPowerDB.diag.missing["UI-HUD-ActionBar-IconFrame"])
end)

test("theme_switch_with_everything_open", function()
  local ns = setup()
  stub.slash("/shammy")
  stub.slash("/shammy options")
  for _, theme in ipairs({ "vanilla", "elementaire", "forever" }) do
    ns.Themes.Set("theme", theme)
    ns.Themes.Set("border", theme == "elementaire" and "ronde" or "rognee")
  end
  ns.Themes.Set("labels", true)
  ns.Themes.Set("iconSize", 50)
  eq(ns.UI.Bandeau.icons.air:GetWidth(), 50)
  eq(ns.UI.Panneau.rows[1].cells, ns.UI.Panneau.rows[1].cells)
end)

test("duplicate_cell_warned", function()
  local ns = setup()
  local m = ns.UI.Panneau.Model()
  eq(row(m, "Thrall").cells.earth.dup, true)
  eq(row(m, "Rehgar").cells.earth.dup, true)
  eq(row(m, "Thrall").cells.air.dup, false)
  eq(m.duplicates, 1)
  eq(row(m, "Thrall").me, true)
end)

test("coverage_icons", function()
  local ns = setup()
  local by = {}
  for _, item in ipairs(ns.UI.Panneau.Model().line) do by[item.key] = item end
  eq(by.grace_of_air.covered, false)
  eq(by.windfury.covered, true)
  eq(by.strength_of_earth.by[1], "Rehgar")
  eq(by.strength_of_earth.by[2], "Thrall")
end)

test("no_addon_row", function()
  local ns = setup()
  local r = row(ns.UI.Panneau.Model(), "Drektar")
  eq(r.addon, false)
  eq(r.cells, nil)
end)

test("differs_from_consigne", function()
  local ns = setup()
  stub.receive("Thrall-X", "")
  stub.receive("Drektar", "1|C|500|2/2|elements|Thrall|16387,10442,10497,10614")
  stub.receive("Drektar", "1|C|500|1/2|elements|Rehgar|10479,10408,10497,10601")
  local m = ns.UI.Panneau.Model()
  eq(row(m, "Rehgar").cells.earth.differs, true, "il a Force de la terre, la consigne dit Peau de pierre")
  eq(row(m, "Rehgar").cells.fire.differs, false)
  eq(row(m, "Thrall").cells.earth.differs, false)
  eq(m.from, "Drektar")
end)

test("choices_sorted_known_and_taken", function()
  local ns = setup()
  local c = ns.UI.Panneau.Choices("Rehgar", "earth")
  eq(#c, 3, "Rehgar connait 3 totems de terre")
  eq(c[1].key, "strength_of_earth")
  eq(c[1].taken, true, "Thrall le pose deja")
  eq(c[1].current, true)
  eq(c[2].key, "stoneskin")
  eq(c[2].taken, false)
  eq(c[2].id, 10408)
  eq(#ns.UI.Panneau.Choices("Drektar", "earth"), 0, "sans addon : rien a choisir")
end)

test("pick_changes_draft", function()
  local ns = setup()
  ns.UI.Panneau.Pick("Rehgar", "earth", 10408)
  local m = ns.UI.Panneau.Model()
  eq(row(m, "Rehgar").cells.earth.id, 10408)
  eq(m.duplicates, 0)
  eq(m.dirty, true)
  eq(stub.countSent("C"), 0, "rien n'est envoye avant le bouton")
end)

test("auto_fixes_duplicates", function()
  local ns = setup()
  ns.UI.Panneau.Auto()
  local m = ns.UI.Panneau.Model()
  eq(m.duplicates, 0)
  eq(row(m, "Rehgar").cells.earth.id, 10442, "le premier garde")
  eq(row(m, "Thrall").cells.earth.id, 10408)
end)

test("send_sends_displayed_state", function()
  local ns = setup()
  ns.UI.Panneau.Pick("Rehgar", "earth", 10408)
  eq(ns.UI.Panneau.Send(), true)
  eq(stub.countSent("C"), 2, "une ligne par chaman qui a l'addon")
  eq(ns.Comm.consignes.elements.data.Rehgar.earth, 10408)
  eq(ns.Comm.consignes.elements.data.Thrall.air, 10614)
  eq(ns.Comm.consignes.elements.data.Drektar, nil)
  eq(ns.UI.Panneau.Model().dirty, false)
end)

test("plain_member_cannot_send", function()
  ShammyPowerDB = { welcomed = true }
  stub.raid({ { name = "Thrall", class = "SHAMAN", subgroup = 1 }, { name = "Garrosh", class = "WARRIOR", subgroup = 1 } })
  stub.class, stub.name = "WARRIOR", "Garrosh"
  local ns = stub.load()
  eq(ns.UI.Panneau.Model().canSend, false)
  eq(ns.UI.Panneau.Send(), false)
end)

test("set_tab_resets_draft", function()
  local ns = setup()
  ns.UI.Panneau.Pick("Rehgar", "earth", 10408)
  ns.UI.Panneau.SetSet("esprits")
  eq(ns.UI.Panneau.Model().set, "esprits")
  eq(ns.UI.Panneau.Model().dirty, false)
  eq(ns.UI.Panneau.Model().duplicates, 0)
end)

test("panel_renders_rows_and_flyout", function()
  local ns = setup()
  stub.slash("/shammy")
  local P = ns.UI.Panneau
  eq(#P.rows, 3)
  eq(P.rows[1].name:GetText(), "Drektar")
  ok(P.rows[1].noAddon:IsShown())
  local cell = P.rows[2].cells.earth
  eq(cell.icon.state, "dup")
  cell.icon:GetScript("OnClick")(cell.icon)
  ok(P.flyout:IsShown(), "le menu s'ouvre sous l'icone")
  eq(#P.flyout.entries, 3)
  eq(P.flyout.entries[1].label, nil, "icones seules")
  eq(P.flyout.entries[1].want:IsShown(), true, "point rouge : deja pris par Thrall")
  eq(P.flyout.entries[1].state, "sel", "totem actuel")
  eq(P.flyout.entries[2].want:IsShown(), false)
  P.flyout.entries[2]:GetScript("OnClick")(P.flyout.entries[2])
  eq(P.flyout:IsShown(), false)
  eq(P.Model().duplicates, 0)
  eq(P.rows[2].cells.earth.icon.state, nil)
end)

test("panel_rows_fixed_height", function()
  local ns = setup()
  stub.slash("/shammy")
  local P = ns.UI.Panneau
  local _, _, _, _, y1 = P.rows[1].frame:GetPoint(1)
  local _, _, _, _, y2 = P.rows[2].frame:GetPoint(1)
  local _, _, _, _, y3 = P.rows[3].frame:GetPoint(1)
  eq(y1 - y2, y2 - y3, "meme hauteur pour chaque ligne")
  eq(P.rows[2].cells.earth.label:IsShown(), false, "noms masques par defaut")
end)

test("panel_labels_setting", function()
  local ns = setup()
  stub.slash("/shammy")
  local P = ns.UI.Panneau
  local h1 = P.rows[1].frame:GetHeight()
  ns.Themes.Set("labels", true)
  eq(P.rows[2].cells.earth.label:IsShown(), true)
  ok(P.rows[1].frame:GetHeight() > h1, "lignes un peu plus hautes avec les noms")
  eq(P.rows[2].cells.earth.label:GetText(), "Strength of Earth")
end)

test("windows_never_mix", function()
  local ns = setup()
  stub.slash("/shammy")
  stub.slash("/shammy options")
  local order = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7 }
  ok(order[ShammyPowerOptions:GetFrameStrata()] > order[ShammyPowerPanel:GetFrameStrata()], "reglages au-dessus du panneau")
  eq(ShammyPowerPanel.toplevel, true)
  local point, rel, relPoint = ShammyPowerOptions:GetPoint(1)
  eq(rel, ShammyPowerPanel, "reglages ouverts a cote du panneau")
  eq(point, "TOPLEFT")
  eq(relPoint, "TOPRIGHT")
end)

test("options_centered_without_panel", function()
  local ns = setup()
  stub.slash("/shammy options")
  local point, rel = ShammyPowerOptions:GetPoint(1)
  eq(point, "CENTER")
  eq(rel, UIParent)
end)

test("panel_coverage_labels_one_line", function()
  local ns = setup()
  stub.slash("/shammy")
  local by = {}
  for i, item in ipairs(ns.UI.Panneau.Model().line) do by[item.key] = ns.UI.Panneau.cover[i] end
  eq(by.strength_of_earth.label:GetText(), "2 chamans")
  eq(by.windfury.label:GetText(), "Thrall")
  eq(by.grace_of_air.label:GetText(), "—", "tiret quand personne ne le pose")
  ok(by.strength_of_earth.icon.tip:find("Rehgar", 1, true) and by.strength_of_earth.icon.tip:find("Thrall", 1, true))
end)

test("roster_change_refreshes_open_panel", function()
  local ns = setup()
  stub.slash("/shammy")
  table.remove(stub.roster, 2)
  stub.fire("GROUP_ROSTER_UPDATE")
  eq(ns.UI.Panneau.Model().duplicates, 0)
  ok(not ns.UI.Panneau.rows[3] or not ns.UI.Panneau.rows[3].frame:IsShown(), "la ligne de Rehgar disparait")
end)

test("one_click_trial_writes_everything", function()
  local ns = setup()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|10587,10408,10463,10627")
  stub.slash("/shammy essai")
  stub.tick()
  eq(stub.actions[133][2], 10587)
  eq(stub.actions[136][2], 10627)
  eq(ShammyPowerDB.essai.tried, 4)
  eq(ShammyPowerDB.essai.remaining, 0)
  eq(ShammyPowerDB.essai.blocked, false)
end)

test("one_click_trial_blocked_is_recorded", function()
  local ns = setup()
  stub.directBlocked = true
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|10587,10408,10463,10627")
  stub.slash("/shammy essai")
  stub.tick()
  eq(ShammyPowerDB.essai.blocked, true)
  eq(ShammyPowerDB.essai.remaining, 4)
  eq(stub.actions[133][2], 16387, "rien n'a change")
end)

test("one_click_trial_refused_in_combat", function()
  local ns = setup()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|10587,10408,10463,10627")
  stub.combat = true
  stub.slash("/shammy essai")
  eq(ShammyPowerDB.essai, nil)
  eq(stub.actions[133][2], 16387)
end)

return T
