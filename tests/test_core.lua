local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

test("defaults_filled", function()
  ShammyPowerDB = { foo = 1 }
  local ns = stub.load()
  eq(ns.db.theme, "forever")
  eq(ns.db.iconSize, 38)
  eq(ns.db.border, "carree")
  eq(ns.db.timer, "icone")
  eq(ns.db.accent, "c9a227")
  eq(ns.db.alphaOOC, 1)
  eq(ns.db.foo, 1, "une cle inconnue reste")
  eq(ns.db, ShammyPowerDB)
  eq(ns.chardb, ShammyPowerCharDB)
end)

test("defaults_keep_user_choice", function()
  ShammyPowerDB = { theme = "elementaire", iconSize = 44 }
  local ns = stub.load()
  eq(ns.db.theme, "elementaire")
  eq(ns.db.iconSize, 44)
end)

test("removed_themes_fall_back_to_native", function()
  ShammyPowerDB = { theme = "epure" }
  eq(stub.load().db.theme, "forever")
  ShammyPowerDB = { theme = "natif" }
  eq(stub.load().db.theme, "forever", "l'ancien defaut devient le nouveau defaut")
  ShammyPowerDB = { theme = "vanilla" }
  eq(stub.load().db.theme, "vanilla")
end)

test("shaman_flag", function()
  stub.class = "DRUID"
  eq(stub.load().isShaman, false)
end)

test("shaman_flag_true", function()
  eq(stub.load().isShaman, true)
end)

test("out_of_combat_queue", function()
  local ns = stub.load()
  local log = {}
  stub.combat = true
  ns.OutOfCombat("a", function() log[#log + 1] = 1 end)
  ns.OutOfCombat("a", function() log[#log + 1] = 2 end)
  eq(#log, 0, "rien ne tourne en combat")
  stub.combat = false
  stub.fire("PLAYER_REGEN_ENABLED")
  eq(#log, 1)
  eq(log[1], 2, "la derniere gagne")
  stub.fire("PLAYER_REGEN_ENABLED")
  eq(#log, 1, "une seule fois")
end)

test("out_of_combat_immediate", function()
  local ns = stub.load()
  local n = 0
  ns.OutOfCombat("a", function() n = n + 1 end)
  eq(n, 1)
end)

test("on_ready_and_events", function()
  local ns = stub.load({ nologin = true })
  local ready, seen = 0, nil
  ns.OnReady(function() ready = ready + 1 end)
  ns.On("GROUP_ROSTER_UPDATE", function(a) seen = a end)
  eq(ready, 0)
  stub.fire("PLAYER_LOGIN")
  eq(ready, 1)
  stub.fire("GROUP_ROSTER_UPDATE", "x")
  eq(seen, "x")
end)

test("locale_fallback_english", function()
  stub.locale = "deDE"
  local ns = stub.load()
  ok(ns.L("PROBE_DONE"):find("saved"), "repli en anglais")
end)

test("probe_records", function()
  stub.spells[8075] = { name = "Totem de force de la terre", icon = 136023 }
  stub.spells[8071] = { name = "Totem de peau de pierre", icon = 136098 }
  stub.actions[134] = { "spell", 8075 }
  stub.known[134] = { 8075, 8071 }
  stub.totems[2] = { name = "Totem de force de la terre", start = 10, duration = 300, icon = 136023 }
  stub.load()
  stub.slash("/shammy sonde")
  local s = ShammyPowerDB.sonde
  eq(s.slots[134].id, 8075)
  eq(s.slots[134].name, "Totem de force de la terre")
  eq(s.slots[134].icon, 136023)
  eq(#s.known[134], 2)
  eq(s.known[134][2].id, 8071)
  eq(s.totems[2].duration, 300)
  eq(s.api.GetMultiCastTotemSpells, true)
  eq(s.api.SetMultiCastSpell, true)
  eq(s.interface, 16001)
end)

test("probe_records_other_action_slots", function()
  stub.actions[150] = { "spell", 8071 }
  stub.load()
  stub.slash("/shammy sonde")
  eq(ShammyPowerDB.sonde.autres[150].id, 8071)
  eq(ShammyPowerDB.sonde.autres[134], nil, "les emplacements 133-144 restent dans slots")
end)

test("probe_write_accented_argument", function()
  stub.known[134] = { 8075, 8071 }
  stub.load()
  stub.slash("/shammy sonde écrire")
  ok(ShammyPowerProbeButton, "« écrire » avec accent est compris")
end)

test("probe_talents_records_nodes", function()
  stub.load()
  stub.slash("/shammy sonde talents")
  local t = ShammyPowerDB.sonde.talents
  eq(t.api["C_ClassTalents.GetActiveConfigID"], true)
  eq(t.configID, 77)
  eq(#t.nodes, 3)
  local rest
  for _, n in ipairs(t.nodes) do
    if n.spell == 16187 then rest = n end
  end
  ok(rest, "Restorative Totems releve")
  eq(rest.name, "Restorative Totems")
  eq(rest.rank, 5)
  eq(rest.max, 5)
  eq(rest.x, 10800)
  eq(rest.known, true)
  ok(stub.chat("3"), "message avec le nombre de talents")
end)

test("probe_talents_without_api", function()
  C_ClassTalents, C_Traits = nil, nil
  stub.load()
  stub.slash("/shammy sonde talents")
  local t = ShammyPowerDB.sonde.talents
  eq(t.api["C_ClassTalents.GetActiveConfigID"], false)
  eq(#t.nodes, 0)
end)

test("probe_talents_keeps_totem_probe", function()
  stub.load()
  stub.slash("/shammy sonde")
  stub.slash("/shammy sonde talents")
  ok(ShammyPowerDB.sonde.slots, "la sonde des totems reste")
  ok(ShammyPowerDB.sonde.talents)
end)

test("probe_survives_missing_api", function()
  GetMultiCastTotemSpells = nil
  GetActionInfo = function() error("boum") end
  C_Spell = nil
  stub.load()
  stub.slash("/shammy sonde")
  eq(ShammyPowerDB.sonde.api.GetMultiCastTotemSpells, false)
  ok(#ShammyPowerDB.sonde.errors > 0, "les erreurs sont notees")
end)

test("probe_write_button", function()
  stub.spells[8071] = { name = "Totem de peau de pierre", icon = 136098 }
  stub.actions[134] = { "spell", 8075 }
  stub.known[134] = { 8075, 8071 }
  stub.load()
  stub.slash("/shammy sonde ecrire")
  local b = ShammyPowerProbeButton
  ok(b, "bouton cree")
  eq(b:GetAttribute("type"), "multispell")
  eq(b:GetAttribute("action"), 134)
  eq(b:GetAttribute("spell"), 8071)
  stub.click(b)
  stub.tick()
  local e = ShammyPowerDB.sonde.ecriture
  eq(e.avant, 8075)
  eq(e.voulu, 8071)
  eq(e.apres, 8071)
end)

test("probe_write_button_refused_in_combat", function()
  stub.known[134] = { 8075, 8071 }
  stub.load()
  stub.combat = true
  stub.slash("/shammy sonde ecrire")
  eq(ShammyPowerProbeButton, nil, "pas de bouton cree en combat")
end)

return T
