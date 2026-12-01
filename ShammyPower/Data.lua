local _, ns = ...

-- Catalogue des totems de WoW Forever, relevé en jeu (build 71139, chaman 60, docs/sonde-71139.lua).
local Data = {}
ns.Data = Data

Data.ELEMENTS = { "fire", "earth", "water", "air" }  -- ordre du jeu dans chaque ensemble
Data.DISPLAY = { "earth", "fire", "water", "air" }   -- ordre d'affichage
Data.SETS = { "elements", "ancetres", "esprits" }

local FIRST_SLOT = 133
local ELEMENT_INDEX = { fire = 1, earth = 2, water = 3, air = 4 }
local SET_INDEX = { elements = 1, ancetres = 2, esprits = 3 }
Data.ELEMENT_INDEX = ELEMENT_INDEX

-- Emplacement d'action de la barre de totems du jeu (133 à 144).
function Data.Slot(set, element)
  return FIRST_SLOT + (SET_INDEX[set] - 1) * 4 + (ELEMENT_INDEX[element] - 1)
end

Data.TOTEMS = {}
local BY_ID, BY_ICON = {}, {}

-- raid : touche tout le raid sur Forever (sinon le groupe seulement).
-- ligne : figure dans la ligne de couverture. priority : ordre dans l'élément (1 = d'abord).
local function totem(key, element, id, icon, priority, raid, ligne)
  Data.TOTEMS[key] = { key = key, element = element, id = id, icon = icon, priority = priority,
    raid = raid or false, ligne = ligne or false }
  BY_ID[id] = key
  BY_ICON[icon] = key
end

totem("strength_of_earth", "earth", 10442, 136023, 1, true, true)
totem("stoneskin", "earth", 10408, 136098, 2, false, true)
totem("tremor", "earth", 8143, 136108, 3)
totem("earthbind", "earth", 2484, 136102, 4)
totem("stoneclaw", "earth", 10428, 136097, 5)

totem("flametongue", "fire", 16387, 136040, 1, true, true)
totem("magma", "fire", 10587, 135826, 2)
totem("searing", "fire", 10438, 135825, 3)
totem("frost_resistance", "fire", 10479, 135866, 4, true, true)

totem("mana_spring", "water", 10497, 136053, 1, false, true)
totem("healing_stream", "water", 10463, 135127, 2)
totem("fire_resistance", "water", 10538, 135832, 3, true, true)
totem("poison_cleansing", "water", 8166, 136070, 4)
totem("disease_cleansing", "water", 8170, 136019, 5)

totem("windfury", "air", 10614, 136114, 1, true, true)
totem("grace_of_air", "air", 10627, 136046, 2, true, true)
totem("nature_resistance", "air", 10601, 136061, 3, true, true)
totem("grounding", "air", 8177, 136039, 4)
totem("windwall", "air", 15112, 136022, 5)
totem("sentry", "air", 6495, 136082, 6)

local function texture(id)
  if C_Spell and C_Spell.GetSpellTexture then
    local good, icon = pcall(C_Spell.GetSpellTexture, id)
    if good then return icon end
  end
end

-- Famille d'un totem, quel que soit son rang : par id relevé, sinon par icône (la même à tous les rangs).
function Data.Family(id)
  if type(id) ~= "number" or id == 0 then return nil end
  local key = BY_ID[id]
  if key then return key end
  local icon = texture(id)
  key = icon and BY_ICON[icon]
  if key then BY_ID[id] = key end
  return key
end

function Data.Icon(id)
  if type(id) ~= "number" or id == 0 then return nil end
  local key = BY_ID[id]
  return texture(id) or (key and Data.TOTEMS[key].icon) or nil
end

function Data.Name(id)
  if type(id) ~= "number" or id == 0 then return nil end
  if C_Spell and C_Spell.GetSpellName then
    local good, name = pcall(C_Spell.GetSpellName, id)
    if good and name then return name end
  end
  return tostring(id)
end

local byElement = {}
-- Familles d'un élément, par ordre de priorité.
function Data.ByElement(element)
  if not byElement[element] then
    local list = {}
    for key, t in pairs(Data.TOTEMS) do
      if t.element == element then list[#list + 1] = key end
    end
    table.sort(list, function(a, b) return Data.TOTEMS[a].priority < Data.TOTEMS[b].priority end)
    byElement[element] = list
  end
  return byElement[element]
end
