local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local BLUE = "1|S|10438,10408,8166,10627|0,0,0,0|0,0,0,0|16387,10587,10479,10438,10442,10408,8143,10497,10463,10538,8166,10614,10627,10601,8177"

local function party()
  ShammyPowerDB = { welcomed = true }
  stub.name, stub.surname = "Pah", "Pool"
  stub.inGroup, stub.leader = true, true
  stub.units.party1 = { name = "Blue", surname = "Berline", class = "SHAMAN" }
  stub.learn()
  stub.actions[133] = { "spell", 16387 }
  stub.actions[134] = { "spell", 10442 }
  stub.actions[135] = { "spell", 10463 }
  stub.actions[136] = { "spell", 10614 }
  local ns = stub.load()
  stub.receive("Blue Berline", BLUE, "PARTY")
  return ns
end

local function has(list, pattern)
  for _, line in ipairs(list) do
    if tostring(line):find(pattern, 1, true) then return true end
  end
  return false
end

test("journal_records_send_and_sets", function()
  local ns = party()
  stub.slash("/shammy")
  ns.UI.Panneau.Send()
  local j = ShammyPowerCharDB.journal
  ok(type(j) == "table" and #j > 0)
  ok(has(j, "S de Blue Berline"), "ensembles recus, avec l'expediteur")
  ok(has(j, "envoi elements"), "envoi journalise")
  ok(has(j, "Blue Berline=10438,10408,8166,10627"), "ce qui est parti pour l'autre chaman")
  ok(has(j, "Pah Pool=16387,10442,10463,10614"), "ce qui est parti pour soi")
end)

test("journal_keeps_last_entries", function()
  local ns = party()
  for _ = 1, 200 do stub.receive("Blue Berline", BLUE, "PARTY") end
  ok(#ShammyPowerCharDB.journal <= 80, "journal borne")
end)

test("etat_prints_what_the_addon_sees", function()
  local ns = party()
  stub.slash("/shammy etat")
  local m = stub.messages()
  ok(has(m, "Pah Pool"), "mon nom complet")
  ok(has(m, "Blue Berline"), "les chamans du groupe")
  ok(has(m, "8166"), "leurs totems")
end)

return T
