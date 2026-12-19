local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local function setup(custom)
  stub.raid({
    { name = "Thrall", class = "SHAMAN", subgroup = 1, rank = 0 },
    { name = "Rehgar", class = "SHAMAN", subgroup = 2, rank = 0 },
  })
  stub.learn(custom)
  stub.actions[133] = { "spell", 16387 }
  stub.actions[134] = { "spell", 10408 }
  stub.actions[135] = { "spell", 10497 }
  stub.actions[136] = { "spell", 8177 }
  return stub.load()
end
local function consigne(row, set, seq)
  stub.receive("Rehgar", ("1|C|%d|1/1|%s|Thrall|%s"):format(seq or 500, set or "elements", row))
end

test("no_consigne", function()
  local ns = setup()
  eq(ns.Apply.Status("elements"), "aucune")
  eq(ns.Apply.button:GetAttribute("type"), nil)
  eq(ns.Apply.Remaining("elements"), 0)
end)

test("consigne_for_others_only", function()
  local ns = setup()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Rehgar|16387,10442,10497,10614")
  eq(ns.Apply.Status("elements"), "aucune")
end)

test("prepare_sets_attributes", function()
  local ns = setup()
  consigne("16387,8075,10497,8177") -- Force de la terre au rang 1 de l'envoyeur
  local b = ns.Apply.button
  eq(b:GetAttribute("type"), "macro", "un clic lance une macro cachee")
  ok(b:GetAttribute("macrotext"):find("/click ShPwA1", 1, true))
  local s1 = ShPwA1
  eq(s1:GetAttribute("type"), "multispell")
  eq(s1:GetAttribute("action"), 134)
  eq(s1:GetAttribute("spell"), 10442, "mon rang, pas celui de l'envoyeur")
  eq(ShPwA2:GetAttribute("type"), nil, "un seul emplacement a ecrire")
  eq(ns.Apply.Status("elements"), "a_appliquer")
  eq(ns.Apply.Remaining("elements"), 1)
end)

test("one_click_writes_all_slots", function()
  local ns = setup()
  consigne("16387,10442,10497,10614")
  eq(ns.Apply.Remaining("elements"), 2)
  stub.click(ns.Apply.button)
  eq(stub.actions[134][2], 10442)
  eq(stub.actions[136][2], 10614, "un seul clic : les deux emplacements")
  eq(ns.Apply.Status("elements"), "appliquee")
  stub.tick()
  eq(ns.Apply.button:GetAttribute("type"), nil, "plus rien a ecrire : bouton desarme")
  eq(stub.actions[133][2], 16387, "le reste n'a pas bouge")
end)

test("four_slots_in_one_click", function()
  local ns = setup()
  consigne("10587,10442,10463,10614")
  eq(ns.Apply.Remaining("elements"), 4)
  local text = ns.Apply.button:GetAttribute("macrotext")
  ok(#text <= 255, "une macro tient en 255 caracteres")
  stub.click(ns.Apply.button)
  eq(stub.actions[133][2], 10587)
  eq(stub.actions[134][2], 10442)
  eq(stub.actions[135][2], 10463)
  eq(stub.actions[136][2], 10614)
  eq(ns.Apply.Status("elements"), "appliquee")
end)

test("slow_game_rearms_after_a_moment", function()
  local ns = setup()
  consigne("16387,10442,10497,10614")
  -- Le jeu n'a pas encore ecrit quand le clic se termine : on garde le bouton pret.
  local b = ns.Apply.button
  b:GetScript("PreClick")(b, "LeftButton")
  b:GetScript("PostClick")(b, "LeftButton")
  stub.tick()
  eq(b:GetAttribute("type"), "macro", "toujours a appliquer : bouton toujours pret")
  eq(ShPwA1:GetAttribute("action"), 134)
end)

test("unknown_skipped", function()
  local ns = setup({ fire = { 16387 }, earth = { 10408, 10442 }, water = { 10497 }, air = { 8177, 10614 } })
  consigne("16387,10408,10497,10627") -- Grace aerienne non apprise
  eq(ns.Apply.Missing("elements").air, true)
  eq(ns.Apply.Missing("elements").earth, nil)
  eq(ns.Apply.button:GetAttribute("type"), nil, "rien a ecrire")
  eq(ns.Apply.Status("elements"), "appliquee")
  eq(stub.actions[136][2], 8177)
end)

test("combat_no_write", function()
  local ns = setup()
  stub.fire("PLAYER_REGEN_DISABLED")
  stub.combat = true
  consigne("16387,10442,10497,10614")
  eq(ns.Apply.button:GetAttribute("type"), nil)
  eq(ns.Apply.Status("elements"), "combat")
  eq(#stub.protectedCalls, 0)
  stub.combat = false
  stub.fire("PLAYER_REGEN_ENABLED")
  eq(ShPwA1:GetAttribute("action"), 134)
  eq(ns.Apply.Status("elements"), "a_appliquer")
end)

test("entering_combat_disarms_button", function()
  local ns = setup()
  consigne("16387,10442,10497,10614")
  eq(ns.Apply.button:GetAttribute("type"), "macro")
  stub.fire("PLAYER_REGEN_DISABLED")
  stub.combat = true
  eq(ns.Apply.button:GetAttribute("type"), nil, "un clic en combat n'ecrit rien")
  eq(ShPwA1:GetAttribute("type"), nil)
  stub.click(ns.Apply.button)
  eq(stub.actions[134][2], 10408)
end)

test("already_applied_nothing", function()
  local ns = setup()
  consigne("16387,10408,10497,8177")
  eq(ns.Apply.Status("elements"), "appliquee")
  eq(ns.Apply.button:GetAttribute("type"), nil)
end)

test("other_set_uses_its_slots", function()
  local ns = setup()
  consigne("10479,8143,10538,10601", "esprits")
  eq(ns.Apply.Status("elements"), "aucune")
  ns.Apply.Prepare("esprits")
  eq(ShPwA1:GetAttribute("action"), 141)
  eq(ShPwA1:GetAttribute("spell"), 10479)
  eq(ShPwA4:GetAttribute("action"), 144)
  eq(ns.Apply.Remaining("esprits"), 4)
end)

test("set_changed_by_hand_rearms", function()
  local ns = setup()
  consigne("16387,10408,10497,8177")
  stub.actions[134] = { "spell", 8143 }
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
  eq(ns.Apply.Status("elements"), "a_appliquer")
  eq(ShPwA1:GetAttribute("spell"), 10408)
end)

test("apply_keybinding", function()
  local ns = setup()
  ok(BINDING_HEADER_SHAMMYPOWER, "section Shammy Power dans les raccourcis")
  ok(_G["BINDING_NAME_CLICK ShammyPowerApplyButton:LeftButton"], "touche Appliquer la consigne")
end)

test("druid_has_no_button", function()
  stub.class = "DRUID"
  local ns = stub.load()
  eq(ns.Apply.button, nil)
  eq(ns.Apply.Status("elements"), "aucune")
end)

return T
