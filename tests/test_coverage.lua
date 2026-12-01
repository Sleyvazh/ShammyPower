local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local ALL = {}
for element, list in pairs(stub.CATALOG) do
  ALL[element] = {}
  for _, t in ipairs(list) do ALL[element][#ALL[element] + 1] = t[1] end
end

-- Membre de test : set = { fire, earth, water, air } en ids pour l'ensemble « elements ».
local function member(ns, name, subgroup, set, knownIds)
  local known, ids = {}, {}
  for element, list in pairs(knownIds or ALL) do
    known[element] = {}
    for _, id in ipairs(list) do
      local key = ns.Data.Family(id)
      known[element][key] = true
      ids[key] = id
    end
  end
  for _, e in ipairs(ns.Data.ELEMENTS) do known[e] = known[e] or {} end
  local empty = { fire = 0, earth = 0, water = 0, air = 0 }
  return { name = name, subgroup = subgroup, addon = true, known = known, knownIds = ids,
    sets = { elements = { fire = set[1] or 0, earth = set[2] or 0, water = set[3] or 0, air = set[4] or 0 },
      ancetres = empty, esprits = empty } }
end

test("raid_wide_duplicate_across_groups", function()
  local ns = stub.load()
  local roster = { member(ns, "Thrall", 1, { 0, 0, 0, 10614 }), member(ns, "Rehgar", 3, { 0, 0, 0, 8512 }) }
  local d = ns.Coverage.Duplicates(roster, "elements")
  eq(#d, 1)
  eq(d[1].key, "windfury")
  eq(d[1].names[1], "Rehgar")
  eq(d[1].names[2], "Thrall")
end)

test("party_totem_other_group_not_duplicate", function()
  local ns = stub.load()
  local roster = { member(ns, "Thrall", 1, { 0, 0, 10497, 0 }), member(ns, "Rehgar", 3, { 0, 0, 10497, 0 }) }
  eq(#ns.Coverage.Duplicates(roster, "elements"), 0)
  roster[2].subgroup = 1
  local d = ns.Coverage.Duplicates(roster, "elements")
  eq(#d, 1)
  eq(d[1].key, "mana_spring")
end)

test("duplicates_per_set", function()
  local ns = stub.load()
  local roster = { member(ns, "Thrall", 1, { 0, 0, 0, 10614 }), member(ns, "Rehgar", 1, { 0, 0, 0, 10614 }) }
  eq(#ns.Coverage.Duplicates(roster, "ancetres"), 0, "l'autre ensemble est vide")
end)

test("line_lit_and_grey", function()
  local ns = stub.load()
  local line = ns.Coverage.Line({ member(ns, "Thrall", 1, { 0, 10442, 0, 0 }) }, "elements")
  local by = {}
  for _, item in ipairs(line) do by[item.key] = item end
  eq(by.strength_of_earth.covered, true)
  eq(by.strength_of_earth.by[1], "Thrall")
  eq(by.grace_of_air.covered, false)
  eq(#by.grace_of_air.by, 0)
  eq(by.tremor, nil, "hors ligne de couverture")
  eq(line[1].key, "strength_of_earth", "ordre d'affichage : Terre d'abord")
  eq(#line, 9)
end)

test("auto_fixes_duplicate", function()
  local ns = stub.load()
  local roster = { member(ns, "Thrall", 1, { 16387, 10442, 10497, 10614 }), member(ns, "Rehgar", 2, { 10587, 10442, 10463, 10627 }) }
  local c = ns.Coverage.AutoAssign(roster, "elements")
  eq(c.Rehgar.earth, 10442, "le premier dans l'ordre alphabetique garde")
  eq(c.Thrall.earth, 10408, "Peau de pierre pour le second")
  eq(c.Rehgar.fire, 10587, "le reste ne change pas")
  eq(c.Rehgar.air, 10627)
  eq(c.Thrall.air, 10614)
end)

test("auto_three_shamans_same_air", function()
  local ns = stub.load()
  local roster = { member(ns, "A", 1, { 0, 0, 0, 10614 }), member(ns, "B", 1, { 0, 0, 0, 10614 }), member(ns, "C", 1, { 0, 0, 0, 10614 }) }
  local c = ns.Coverage.AutoAssign(roster, "elements")
  eq(c.A.air, 10614)
  eq(c.B.air, 10627, "Grace aerienne")
  eq(c.C.air, 10601, "Resistance a la nature")
end)

test("auto_uses_target_rank", function()
  local ns = stub.load()
  local low = { air = { 8512, 8177 }, earth = { 8075, 10408 } }
  local roster = { member(ns, "Thrall", 1, { 0, 10442, 0, 0 }), member(ns, "Zed", 1, { 0, 8075, 0, 0 }, low) }
  local c = ns.Coverage.AutoAssign(roster, "elements")
  eq(c.Zed.earth, 10408)
  eq(c.Thrall.earth, 10442)
end)

test("auto_never_unknown_totem", function()
  local ns = stub.load()
  local only = { earth = { 10442 } }
  local roster = { member(ns, "Thrall", 1, { 0, 10442, 0, 0 }), member(ns, "Zed", 1, { 0, 10442, 0, 0 }, only) }
  local c = ns.Coverage.AutoAssign(roster, "elements")
  eq(c.Zed.earth, 10442, "il garde le sien")
  eq(#ns.Coverage.Duplicates(roster, "elements"), 1, "le doublon reste signale")
end)

test("member_left_recomputed", function()
  local ns = stub.load()
  local roster = { member(ns, "Thrall", 1, { 0, 10442, 0, 0 }), member(ns, "Rehgar", 1, { 0, 10442, 0, 0 }) }
  eq(#ns.Coverage.Duplicates(roster, "elements"), 1)
  table.remove(roster, 2)
  eq(#ns.Coverage.Duplicates(roster, "elements"), 0)
end)

test("no_addon_member", function()
  local ns = stub.load()
  local roster = { member(ns, "Thrall", 1, { 0, 10442, 0, 0 }), { name = "Drektar", subgroup = 1, addon = false } }
  eq(#ns.Coverage.Duplicates(roster, "elements"), 0)
  local c = ns.Coverage.AutoAssign(roster, "elements")
  eq(c.Drektar, nil)
  eq(c.Thrall.earth, 10442)
  eq(#ns.Coverage.Line(roster, "elements"), 9)
end)

test("empty_roster", function()
  local ns = stub.load()
  eq(#ns.Coverage.Duplicates({}, "elements"), 0)
  eq(next(ns.Coverage.AutoAssign({}, "elements")), nil)
end)

test("differs_from_consigne_by_family", function()
  local ns = stub.load()
  local m = member(ns, "Zed", 1, { 0, 8075, 0, 8177 })
  local diff = ns.Coverage.Differs(m.sets.elements, { fire = 0, earth = 10442, water = 0, air = 10614 })
  eq(diff.earth, nil, "meme famille, rang different : conforme")
  eq(diff.air, true)
  eq(diff.fire, nil, "consigne vide : rien a comparer")
end)

return T
