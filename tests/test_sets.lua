local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

test("slot_mapping", function()
  local ns = stub.load()
  eq(ns.Data.Slot("elements", "fire"), 133)
  eq(ns.Data.Slot("elements", "earth"), 134)
  eq(ns.Data.Slot("ancetres", "air"), 140)
  eq(ns.Data.Slot("esprits", "water"), 143)
end)

test("catalog_matches_probe", function()
  local ns = stub.load()
  local n = 0
  for element, list in pairs(stub.CATALOG) do
    for _, t in ipairs(list) do
      local key = ns.Data.Family(t[1])
      ok(key, "pas de famille pour " .. t[2])
      eq(ns.Data.TOTEMS[key].element, element, t[2])
      n = n + 1
    end
  end
  eq(n, 20)
  eq(ns.Data.Family(10614), "windfury")
  eq(ns.Data.Family(10442), "strength_of_earth")
end)

test("raid_wide_flags_from_spec", function()
  local D = stub.load().Data.TOTEMS
  for _, key in ipairs({ "strength_of_earth", "grace_of_air", "windfury", "flametongue",
    "frost_resistance", "fire_resistance", "nature_resistance" }) do
    eq(D[key].raid, true, key)
  end
  eq(D.mana_spring.raid, false)
  eq(D.healing_stream.raid, false)
end)

test("by_element_sorted_by_priority", function()
  local ns = stub.load()
  local air = ns.Data.ByElement("air")
  eq(air[1], "windfury")
  eq(air[2], "grace_of_air")
  eq(air[3], "nature_resistance")
  eq(ns.Data.ByElement("earth")[1], "strength_of_earth")
  eq(ns.Data.ByElement("earth")[2], "stoneskin")
end)

test("read_three_sets", function()
  stub.actions[134] = { "spell", 10442 }
  stub.actions[144] = { "spell", 8177 }
  local sets = stub.load().Sets.Read()
  eq(sets.elements.earth, 10442)
  eq(sets.elements.fire, 0)
  eq(sets.ancetres.fire, 0)
  eq(sets.esprits.air, 8177)
end)

test("read_ignores_non_spell", function()
  stub.actions[134] = { "item", 13444 }
  eq(stub.load().Sets.Read().elements.earth, 0)
end)

test("family_rank_free", function()
  local ns = stub.load()
  eq(ns.Data.Family(8512), "windfury", "rang 1 reconnu par son icone")
  eq(ns.Data.Family(8512), ns.Data.Family(10614))
end)

test("known_and_best_rank", function()
  stub.learn({ air = { 8512, 8177 }, earth = { 10442 } })
  local ns = stub.load()
  local known = ns.Sets.Known()
  eq(known.air.windfury, true)
  eq(known.air.grounding, true)
  eq(known.air.grace_of_air, nil)
  eq(known.earth.strength_of_earth, true)
  eq(ns.Sets.BestRank("windfury"), 8512, "l'id que le client accepte")
  eq(ns.Sets.BestRank("grace_of_air"), nil)
end)

test("known_list_flat", function()
  stub.learn()
  eq(#stub.load().Sets.KnownList(), 20)
end)

test("known_falls_back_to_element_index", function()
  -- Build 70009 (Forever Totems) : la liste se lit par element 1..4.
  stub.known[4] = { 10614 }
  eq(stub.load().Sets.Known().air.windfury, true)
end)

test("unknown_spell_ignored", function()
  stub.actions[133] = { "spell", 99999 }
  stub.learn({ fire = { 99999, 16387 } })
  local ns = stub.load()
  eq(ns.Data.Family(99999), nil)
  eq(ns.Data.Family(0), nil)
  eq(ns.Data.Family(nil), nil)
  eq(ns.Sets.Read().elements.fire, 99999, "Read le garde")
  eq(ns.Sets.Known().fire.flametongue, true)
end)

test("missing_api_gives_empty", function()
  GetMultiCastTotemSpells = nil
  local ns = stub.load()
  eq(next(ns.Sets.Known().air), nil)
  eq(#ns.Sets.KnownList(), 0)
end)

test("secret_values_keep_last_known", function()
  -- En combat, Forever peut rendre des valeurs « secretes » : toute comparaison dessus est une erreur.
  stub.actions[134] = { "spell", 10442 }
  stub.learn({ earth = { 10442 } })
  local ns = stub.load()
  eq(ns.Sets.Read().elements.earth, 10442)
  local secret = setmetatable({}, { __eq = function() error("comparaison d'une valeur secrete") end })
  issecretvalue = function(v) return v == nil and false or rawequal(v, secret) end
  GetActionInfo = function() return secret, secret end
  GetMultiCastTotemSpells = function() return secret, secret end
  eq(ns.Sets.Read().elements.earth, 10442, "derniere valeur connue")
  eq(ns.Sets.Known().earth.strength_of_earth, true)
  eq(ns.Sets.BestRank("strength_of_earth"), 10442)
end)

test("change_fires", function()
  local ns = stub.load()
  local n = 0
  ns.Sets.OnChange(function() n = n + 1 end)
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
  eq(n, 1)
  stub.fire("SPELLS_CHANGED")
  eq(n, 2)
end)

return T
