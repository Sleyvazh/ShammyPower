local _, ns = ...

-- Lecture des trois ensembles de totems du jeu et des totems que le chaman connaît.
local Sets = {}
ns.Sets = Sets
local Data = ns.Data

local function secret(v) return issecretvalue ~= nil and issecretvalue(v) end

local lastSlot = {}      -- dernier id lu par emplacement
local lastSpells = {}    -- dernière liste lue par élément

function Sets.Read()
  local out = {}
  for _, set in ipairs(Data.SETS) do
    local row = {}
    for _, element in ipairs(Data.ELEMENTS) do
      local slot = Data.Slot(set, element)
      local id = 0
      if GetActionInfo then
        local good, kind, spell = pcall(GetActionInfo, slot)
        if good and (secret(kind) or secret(spell)) then
          -- Donnée cachée par le jeu (combat) : on garde ce qu'on savait.
          id = lastSlot[slot] or 0
        elseif good and kind == "spell" and type(spell) == "number" then
          id = spell
        end
      end
      lastSlot[slot] = id
      row[element] = id
    end
    out[set] = row
  end
  return out
end

-- Renvoie la liste des nombres, ou nil si le jeu cache une valeur.
local function numbers(...)
  local list = {}
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if secret(v) then return nil end
    if type(v) == "number" then list[#list + 1] = v end
  end
  return list
end

-- Ids que le client accepte pour un élément. Par emplacement (build 71139), sinon par index 1..4 (build 70009).
local function elementSpells(element)
  if not GetMultiCastTotemSpells then return {} end
  local index = Data.ELEMENT_INDEX[element]
  local good, list = pcall(function() return numbers(GetMultiCastTotemSpells(132 + index)) end)
  if good and list == nil then return lastSpells[element] or {} end
  if not (good and #list > 0) then
    good, list = pcall(function() return numbers(GetMultiCastTotemSpells(index)) end)
    if good and list == nil then return lastSpells[element] or {} end
    if not good then list = {} end
  end
  lastSpells[element] = list
  return list
end

-- { fire = { famille = true }, earth = …, water = …, air = … }
function Sets.Known()
  local out = {}
  for _, element in ipairs(Data.ELEMENTS) do
    local row = {}
    for _, id in ipairs(elementSpells(element)) do
      local key = Data.Family(id)
      if key then row[key] = true end
    end
    out[element] = row
  end
  return out
end

-- Tous les ids connus, à plat (pour les envoyer aux autres chamans).
function Sets.KnownList()
  local out = {}
  for _, element in ipairs(Data.ELEMENTS) do
    for _, id in ipairs(elementSpells(element)) do out[#out + 1] = id end
  end
  return out
end

-- L'id que le client accepte pour cette famille (le rang du joueur), ou nil s'il ne la connaît pas.
function Sets.BestRank(key)
  local t = Data.TOTEMS[key]
  if not t then return nil end
  for _, id in ipairs(elementSpells(t.element)) do
    if Data.Family(id) == key then return id end
  end
  return nil
end

local callbacks = {}
function Sets.OnChange(fn) callbacks[#callbacks + 1] = fn end
local function changed()
  for i = 1, #callbacks do callbacks[i]() end
end
ns.On("UPDATE_MULTI_CAST_ACTIONBAR", changed)
ns.On("SPELLS_CHANGED", changed)
ns.On("PLAYER_LOGIN", changed)
