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
  eq(b:GetAttribute("type"), "multispell")
  eq(b:GetAttribute("action"), 134)
  eq(b:GetAttribute("spell"), 10442, "mon rang, pas celui de l'envoyeur")
  eq(ns.Apply.Status("elements"), "a_appliquer")
  eq(ns.Apply.Remaining("elements"), 1)
end)

test("click_writes_slots", function()
  local ns = setup()
  consigne("16387,10442,10497,10614")
  eq(ns.Apply.Remaining("elements"), 2)
  stub.click(ns.Apply.button)
  eq(stub.actions[134][2], 10442)
  eq(ns.Apply.Status("elements"), "a_appliquer")
  eq(ns.Apply.button:GetAttribute("action"), 136, "pret pour l'element suivant")
  stub.click(ns.Apply.button)
  eq(stub.actions[136][2], 10614)
  eq(ns.Apply.Status("elements"), "appliquee")
  eq(ns.Apply.button:GetAttribute("type"), nil)
  eq(stub.actions[133][2], 16387, "le reste n'a pas bouge")
end)

test("click_advances_even_if_game_is_slow", function()
  local ns = setup()
  consigne("16387,10442,10497,10614")
  -- Le jeu n'a pas encore mis a jour l'emplacement quand le clic se termine.
  local b = ns.Apply.button
  b:GetScript("PreClick")(b, "LeftButton")
  b:GetScript("PostClick")(b, "LeftButton")
  eq(b:GetAttribute("action"), 136, "on passe a l'element suivant")
  stub.tick()
  eq(b:GetAttribute("action"), 134, "non ecrit en fin de compte : on y revient")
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
  eq(ns.Apply.button:GetAttribute("action"), 134)
  eq(ns.Apply.Status("elements"), "a_appliquer")
end)

test("entering_combat_disarms_button", function()
  local ns = setup()
  consigne("16387,10442,10497,10614")
  eq(ns.Apply.button:GetAttribute("type"), "multispell")
  stub.fire("PLAYER_REGEN_DISABLED")
  stub.combat = true
  eq(ns.Apply.button:GetAttribute("type"), nil, "un clic en combat n'ecrit rien")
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
  eq(ns.Apply.button:GetAttribute("action"), 141)
  eq(ns.Apply.button:GetAttribute("spell"), 10479)
  eq(ns.Apply.Remaining("esprits"), 4)
end)

test("set_changed_by_hand_rearms", function()
  local ns = setup()
  consigne("16387,10408,10497,8177")
  stub.actions[134] = { "spell", 8143 }
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
  eq(ns.Apply.Status("elements"), "a_appliquer")
  eq(ns.Apply.button:GetAttribute("spell"), 10408)
end)

test("druid_has_no_button", function()
  stub.class = "DRUID"
  local ns = stub.load()
  eq(ns.Apply.button, nil)
  eq(ns.Apply.Status("elements"), "aucune")
end)

return T
