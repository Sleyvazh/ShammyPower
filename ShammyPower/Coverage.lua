local _, ns = ...

-- Doublons, ligne de couverture et répartition automatique. Fonctions pures : aucune API du jeu.
-- roster = liste de { name, subgroup, addon, sets, known = { élément = { famille = true } }, knownIds = { famille = id } }
local Coverage = {}
ns.Coverage = Coverage
local Data = ns.Data

-- Deux chamans se gênent s'ils ont la même famille : sur tout le raid pour un totem de raid,
-- dans le même sous-groupe sinon.
local function scope(key, member)
  if Data.TOTEMS[key].raid then return key end
  return key .. "#" .. tostring(member.subgroup or 1)
end

-- plan[name] = { élément = famille | nil } pour les membres dont on connaît les ensembles.
local function families(roster, set)
  local plan = {}
  for _, m in ipairs(roster) do
    local row = m.sets and m.sets[set]
    if row then
      local f = {}
      for _, element in ipairs(Data.ELEMENTS) do f[element] = Data.Family(row[element]) end
      plan[m.name] = f
    end
  end
  return plan
end

local function groups(roster, plan, element)
  local map, order = {}, {}
  for _, m in ipairs(roster) do
    local key = plan[m.name] and plan[m.name][element]
    if key then
      local s = scope(key, m)
      if not map[s] then
        map[s] = { key = key, names = {}, members = {} }
        order[#order + 1] = s
      end
      table.insert(map[s].names, m.name)
      map[s].members[m.name] = m
    end
  end
  table.sort(order)
  local list = {}
  for _, s in ipairs(order) do
    table.sort(map[s].names)
    list[#list + 1] = map[s]
  end
  return list
end

function Coverage.Duplicates(roster, set)
  local plan, out = families(roster, set), {}
  for _, element in ipairs(Data.DISPLAY) do
    for _, g in ipairs(groups(roster, plan, element)) do
      if #g.names >= 2 then out[#out + 1] = { key = g.key, element = element, names = g.names } end
    end
  end
  return out
end

function Coverage.Line(roster, set)
  local plan, out = families(roster, set), {}
  for _, element in ipairs(Data.DISPLAY) do
    for _, key in ipairs(Data.ByElement(element)) do
      if Data.TOTEMS[key].ligne then
        local by = {}
        for _, m in ipairs(roster) do
          if plan[m.name] and plan[m.name][element] == key then by[#by + 1] = m.name end
        end
        table.sort(by)
        out[#out + 1] = { key = key, element = element, covered = #by > 0, by = by }
      end
    end
  end
  return out
end

-- consigne[name] = { fire = id, earth = id, water = id, air = id } (0 = vide), pour les chamans qui ont l'addon.
-- Ne corrige que les doublons : le premier (ordre alphabétique) garde son totem, les suivants reçoivent
-- le premier totem de la ligne de couverture encore libre qu'ils connaissent ; sinon ils gardent le leur.
function Coverage.AutoAssign(roster, set)
  local plan, consigne = families(roster, set), {}
  for _, m in ipairs(roster) do
    if m.addon and m.sets and m.sets[set] then
      local row = {}
      for _, element in ipairs(Data.ELEMENTS) do row[element] = m.sets[set][element] or 0 end
      consigne[m.name] = row
    end
  end

  for _, element in ipairs(Data.ELEMENTS) do
    for _, g in ipairs(groups(roster, plan, element)) do
      for i = 2, #g.names do
        local m = g.members[g.names[i]]
        if consigne[m.name] and m.known and m.known[element] then
          local covered = {}
          for _, f in pairs(plan) do
            if f[element] then covered[f[element]] = true end
          end
          for _, key in ipairs(Data.ByElement(element)) do
            local id = m.knownIds and m.knownIds[key]
            if Data.TOTEMS[key].ligne and not covered[key] and m.known[element][key] and id then
              plan[m.name][element] = key
              consigne[m.name][element] = id
              break
            end
          end
        end
      end
    end
  end
  return consigne
end

-- Éléments où un ensemble ne suit pas la consigne (comparaison par famille, pas par rang).
function Coverage.Differs(setRow, consigneRow)
  local diff = {}
  if not setRow or not consigneRow then return diff end
  for _, element in ipairs(Data.ELEMENTS) do
    local want = consigneRow[element]
    if want and want ~= 0 then
      local wantKey, haveKey = Data.Family(want), Data.Family(setRow[element])
      if (wantKey or want) ~= (haveKey or setRow[element]) then diff[element] = true end
    end
  end
  return diff
end
