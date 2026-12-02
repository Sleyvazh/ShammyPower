local _, ns = ...

-- Sonde : relève ce que le client de Forever donne sur les totems, pour construire le reste
-- sur des faits. N'est pas livrée dans la version publiée.

local FIRST, LAST = 133, 144
local TEST_SLOT = 134 -- Terre, Appel des éléments

local function spellName(id)
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
  if GetSpellInfo then return (GetSpellInfo(id)) end
end

local function spellIcon(id)
  if C_Spell and C_Spell.GetSpellTexture then return (C_Spell.GetSpellTexture(id)) end
  if GetSpellTexture then return (GetSpellTexture(id)) end
end

local function slotSpell(slot)
  if not GetActionInfo then return nil end
  local kind, id = GetActionInfo(slot)
  return id, kind
end

local function knownSpells(slot)
  local out = {}
  if not GetMultiCastTotemSpells then return out end
  local list = { GetMultiCastTotemSpells(slot) }
  for i = 1, #list do
    local id = list[i]
    out[i] = { id = id, name = spellName(id), icon = spellIcon(id) }
  end
  return out
end

local function scanGlobals()
  local names = {}
  local function note(prefix, key, value)
    if type(key) == "string" and (key:find("MultiCast") or key:find("Totem")) and #names < 400 then
      names[#names + 1] = prefix .. key .. ":" .. type(value)
    end
  end
  for key, value in pairs(_G) do
    note("", key, value)
    if type(key) == "string" and key:match("^C_") and type(value) == "table" then
      for sub, v in pairs(value) do note(key .. ".", sub, v) end
    end
  end
  table.sort(names)
  return names
end

local function record()
  local s = { slots = {}, known = {}, totems = {}, api = {}, errors = {}, at = time() }
  local function try(label, fn)
    local good, err = pcall(fn)
    if not good then s.errors[#s.errors + 1] = label .. " : " .. tostring(err) end
  end

  try("build", function()
    local version, build, _, interface = GetBuildInfo()
    s.version, s.build, s.interface = version, build, interface
    s.class = select(2, UnitClass("player"))
    s.level = UnitLevel("player")
    s.locale = GetLocale()
  end)

  for _, name in ipairs({ "SetMultiCastSpell", "GetMultiCastTotemSpells", "GetActionInfo", "GetTotemInfo",
    "GetMultiCastBarOffset", "GetSpellInfo", "DestroyTotem" }) do
    s.api[name] = type(_G[name]) == "function"
  end
  s.api["C_ChatInfo.SendAddonMessage"] = type(C_ChatInfo) == "table" and type(C_ChatInfo.SendAddonMessage) == "function"
  s.api["C_ChatInfo.InChatMessagingLockdown"] = type(C_ChatInfo) == "table" and type(C_ChatInfo.InChatMessagingLockdown) == "function"
  s.api["C_Spell.GetSpellName"] = type(C_Spell) == "table" and type(C_Spell.GetSpellName) == "function"

  local read = 0
  for slot = FIRST, LAST do
    try("slot " .. slot, function()
      local id, kind = slotSpell(slot)
      if id then
        s.slots[slot] = { kind = kind, id = id, name = spellName(id), icon = spellIcon(id) }
      else
        s.slots[slot] = { empty = true }
      end
      read = read + 1
    end)
    try("known " .. slot, function() s.known[slot] = knownSpells(slot) end)
  end

  -- Autres emplacements d'action occupés, au cas où Forever range ses ensembles ailleurs.
  s.autres = {}
  for slot = 121, 180 do
    if slot < FIRST or slot > LAST then
      try("autre " .. slot, function()
        local id, kind = slotSpell(slot)
        if id then s.autres[slot] = { kind = kind, id = id, name = spellName(id) } end
      end)
    end
  end

  for i = 1, 4 do
    try("totem " .. i, function()
      local have, name, start, duration, icon = GetTotemInfo(i)
      s.totems[i] = { have = have, name = name, start = start, duration = duration, icon = icon }
    end)
  end

  try("globals", function() s.globals = scanGlobals() end)

  local old = ns.db.sonde
  if old and old.ecriture then s.ecriture = old.ecriture end
  if old and old.talents then s.talents = old.talents end
  ns.db.sonde = s
  return read, #s.errors
end

local function writeButton()
  if InCombatLockdown() then return ns.Print(ns.L("PROBE_COMBAT")) end
  local known = knownSpells(TEST_SLOT)
  local current = slotSpell(TEST_SLOT)
  local target
  for i = 1, #known do
    if known[i].id ~= current then target = known[i] end
    if target and i >= 2 then break end
  end
  if not target then return ns.Print(ns.L("PROBE_NO_SPELL")) end

  local button = ShammyPowerProbeButton
    or CreateFrame("Button", "ShammyPowerProbeButton", UIParent, "SecureActionButtonTemplate, UIPanelButtonTemplate")
  button:SetSize(340, 40)
  button:ClearAllPoints()
  button:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
  button:RegisterForClicks("AnyUp", "AnyDown")
  button:SetAttribute("type", "multispell")
  button:SetAttribute("action", TEST_SLOT)
  button:SetAttribute("spell", target.id)
  button:SetText(ns.L("PROBE_BUTTON", target.name or tostring(target.id)))
  button:Show()

  local before
  button:SetScript("PreClick", function() before = slotSpell(TEST_SLOT) end)
  button:SetScript("PostClick", function()
    C_Timer.After(0.5, function()
      local after = slotSpell(TEST_SLOT)
      ns.db.sonde.ecriture = { avant = before, voulu = target.id, apres = after, at = time() }
      ns.Print(ns.L(after == target.id and "PROBE_WRITE_OK" or "PROBE_WRITE_KO"))
    end)
  end)
  ns.Print(ns.L("PROBE_BUTTON_HINT"))
end

-- Talents : arbre moderne (C_Traits) et ancienne API, pour savoir comment lire spé et talents sur Forever.
local function recordTalents()
  local t = { api = {}, nodes = {}, tabs = {}, errors = {}, at = time() }
  local function try(label, fn)
    local good, err = pcall(fn)
    if not good then t.errors[#t.errors + 1] = label .. " : " .. tostring(err) end
  end
  t.api["C_ClassTalents.GetActiveConfigID"] = type(C_ClassTalents) == "table" and type(C_ClassTalents.GetActiveConfigID) == "function"
  t.api["C_Traits.GetNodeInfo"] = type(C_Traits) == "table" and type(C_Traits.GetNodeInfo) == "function"
  for _, name in ipairs({ "GetTalentInfo", "GetNumTalentTabs", "GetTalentTabInfo", "GetSpecialization", "IsPlayerSpell", "UnitGroupRolesAssigned" }) do
    t.api[name] = type(_G[name]) == "function"
  end

  if t.api["C_ClassTalents.GetActiveConfigID"] and t.api["C_Traits.GetNodeInfo"] then
    try("config", function()
      local configID = C_ClassTalents.GetActiveConfigID()
      t.configID = configID
      local info = configID and C_Traits.GetConfigInfo(configID)
      t.treeIDs = info and info.treeIDs or {}
      for _, treeID in ipairs(t.treeIDs) do
        for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
          try("node " .. nodeID, function()
            local node = C_Traits.GetNodeInfo(configID, nodeID)
            if not node then return end
            local entryID = (node.activeEntry and node.activeEntry.entryID) or (node.entryIDs and node.entryIDs[1])
            local entry = entryID and C_Traits.GetEntryInfo(configID, entryID)
            local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
            local spell = def and def.spellID
            local name = def and def.overrideName
            if not name and spell and C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(spell) end
            local known
            if spell and IsPlayerSpell then known = IsPlayerSpell(spell) and true or false end
            t.nodes[#t.nodes + 1] = { node = nodeID, tree = treeID, x = node.posX, y = node.posY,
              rank = node.currentRank or node.activeRank, max = node.maxRanks, entries = node.entryIDs and #node.entryIDs or 0,
              spell = spell, name = name, known = known }
          end)
        end
      end
    end)
  end

  if t.api.GetNumTalentTabs and t.api.GetTalentTabInfo then
    try("tabs", function()
      for tab = 1, GetNumTalentTabs() do
        local a, b, c, d = GetTalentTabInfo(tab)
        t.tabs[tab] = { a = a, b = b, c = c, d = d }
      end
    end)
  end
  if t.api.GetSpecialization then try("spec", function() t.spec = GetSpecialization() end) end
  if t.api.UnitGroupRolesAssigned then try("role", function() t.role = UnitGroupRolesAssigned("player") end) end

  ns.db.sonde = ns.db.sonde or {}
  ns.db.sonde.talents = t
  return #t.nodes, #t.errors
end

ns.Slash("sonde", function(arg)
  if arg and arg:lower():find("talent", 1, true) then
    local count, errors = recordTalents()
    return ns.Print(ns.L("PROBE_TALENTS", count, errors))
  end
  local read, errors = record()
  ns.Print(ns.L("PROBE_DONE", read, errors))
  if arg and arg:lower():find("crire", 1, true) then writeButton() end
end)
