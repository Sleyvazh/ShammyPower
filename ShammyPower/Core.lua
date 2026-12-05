local ADDON, ns = ...

ns.DEFAULTS = {
  theme = "forever",
  accent = "c9a227",
  accentMode = "auto",
  iconSize = 38,
  alphaOOC = 1,
  border = "carree",
  timer = "icone",
  locked = false,
  labels = false,
}

ns.isShaman = select(2, UnitClass("player")) == "SHAMAN"

-- Nom complet d'un joueur. Sur WoW Forever, chaque personnage a un prénom et un nom de famille que
-- UnitName rend séparément ; le jeu veut les deux (« Blue Berline ») pour un message privé.
function ns.FullName(unit)
  local name, surname = UnitName(unit)
  if type(name) ~= "string" or name == "" then return nil end
  if type(surname) == "string" and surname ~= "" then return name .. " " .. surname end
  return name
end

-- FlareUI est-il installé ? (il se charge avant nous : OptionalDeps)
function ns.HasFlare()
  if C_AddOns and C_AddOns.IsAddOnLoaded then
    local good, loaded = pcall(C_AddOns.IsAddOnLoaded, "FlareUI")
    if good and loaded then return true end
  end
  return type(FlareUI2_DB) == "table"
end

local frame = CreateFrame("Frame")
local handlers = {}
local ready = {}
local pending, pendingOrder = {}, {}

-- Abonnement à un événement du jeu (plusieurs abonnés possibles).
function ns.On(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    frame:RegisterEvent(event)
  end
  table.insert(handlers[event], fn)
end

frame:SetScript("OnEvent", function(_, event, ...)
  local list = handlers[event]
  if not list then return end
  for i = 1, #list do list[i](...) end
end)

function ns.OnReady(fn) table.insert(ready, fn) end

-- Exécute fn tout de suite hors combat ; en combat, garde la dernière par clé jusqu'à la fin du combat.
function ns.OutOfCombat(key, fn)
  if not InCombatLockdown() then return fn() end
  if not pending[key] then table.insert(pendingOrder, key) end
  pending[key] = fn
end

function ns.Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cffc9a227Shammy Power|r : " .. tostring(msg))
end

local subcommands = {}
function ns.Slash(sub, fn) subcommands[sub] = fn end

SLASH_SHAMMY1 = "/shammy"
SlashCmdList.SHAMMY = function(msg)
  local sub, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  sub = sub:lower()
  local fn = subcommands[sub]
  if fn then return fn(rest) end
  if sub == "" or sub == "aide" or sub == "help" then return ns.Print(ns.L("HELP")) end
  ns.Print(ns.L("HELP"))
end

ns.On("ADDON_LOADED", function(name)
  if name ~= ADDON then return end
  -- Première installation avec FlareUI : le thème Flare d'office.
  local firstInstall = ShammyPowerDB == nil or ShammyPowerDB.theme == nil
  ShammyPowerDB = ShammyPowerDB or {}
  ShammyPowerCharDB = ShammyPowerCharDB or {}
  if firstInstall and ns.HasFlare() then ShammyPowerDB.theme = "flare" end
  for k, v in pairs(ns.DEFAULTS) do
    if ShammyPowerDB[k] == nil then ShammyPowerDB[k] = v end
  end
  if type(ShammyPowerDB.looks) ~= "table" then ShammyPowerDB.looks = {} end
  -- Thèmes retirés ou renommés (« natif », « epure ») : le thème Forever, devenu le défaut.
  local theme = ShammyPowerDB.theme
  if theme ~= "forever" and theme ~= "vanilla" and theme ~= "elementaire" and theme ~= "ellesmere" and theme ~= "flare" then
    ShammyPowerDB.theme = "forever"
  end
  ns.db, ns.chardb = ShammyPowerDB, ShammyPowerCharDB
end)

ns.On("PLAYER_LOGIN", function()
  local list = ready
  ready = {}
  for i = 1, #list do list[i]() end
end)

ns.On("PLAYER_REGEN_ENABLED", function()
  local order, fns = pendingOrder, pending
  pendingOrder, pending = {}, {}
  for i = 1, #order do fns[order[i]]() end
end)
