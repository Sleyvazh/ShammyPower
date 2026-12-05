-- Faux client WoW pour les tests hors jeu de Shammy Power.
stub = {
  combat = false, class = "SHAMAN", name = "Thrall", locale = "frFR",
  actions = {}, known = {}, totems = {}, spells = {}, roster = {},
  sent = {}, sendResult = 0, protectedCalls = {}, frames = {}, timers = {},
  leader = false, assistant = false, inRaid = false, inGroup = false,
}

function eq(a, b, msg)
  if a ~= b then
    error((msg or "eq") .. " : attendu " .. tostring(b) .. ", obtenu " .. tostring(a), 2)
  end
end
function ok(v, msg) if not v then error(msg or "attendu vrai", 2) end end

-- Cadres ---------------------------------------------------------------
local Frame = {}
Frame.__index = function(t, k)
  local m = Frame[k]
  if m ~= nil then return m end
  if type(k) == "string" and k:match("^%u") then
    local f = function() end
    return f
  end
end
local PROTECTED = { SetAttribute = true, Show = true, Hide = true, SetPoint = true, ClearAllPoints = true }
local function guard(self, method)
  if self.secure and stub.combat and PROTECTED[method] then
    table.insert(stub.protectedCalls, (self.name or "?") .. ":" .. method)
    return true
  end
end
function Frame:RegisterEvent(e) self.events[e] = true end
function Frame:UnregisterEvent(e) self.events[e] = nil end
function Frame:SetScript(n, f) self.scripts[n] = f end
function Frame:GetScript(n) return self.scripts[n] end
function Frame:HookScript(n, f)
  local old = self.scripts[n]
  self.scripts[n] = function(...) if old then old(...) end; f(...) end
end
function Frame:Show() if guard(self, "Show") then return end; self.shown = true end
function Frame:Hide() if guard(self, "Hide") then return end; self.shown = false end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return self.shown end
function Frame:SetAlpha(a) self.alpha = a end
function Frame:GetAlpha() return self.alpha end
function Frame:SetPoint(...) if guard(self, "SetPoint") then return end; self.points[#self.points + 1] = { ... } end
function Frame:ClearAllPoints() if guard(self, "ClearAllPoints") then return end; self.points = {} end
function Frame:GetPoint(i) local p = self.points[i or 1]; if p then return unpack(p) end end
function Frame:GetNumPoints() return #self.points end
function Frame:SetSize(w, h)
  if stub.combat then stub.sizeInCombat = (stub.sizeInCombat or 0) + 1 end
  self.width, self.height = w, h
  if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, w, h) end
end
function Frame:SetWidth(w)
  self.width = w
  if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, w, self.height) end
end
function Frame:SetHeight(h) self.height = h end
function Frame:GetWidth() return self.width or 0 end
function Frame:GetHeight() return self.height or 0 end
function Frame:GetSize() return self.width or 0, self.height or 0 end
function Frame:SetAttribute(k, v) if guard(self, "SetAttribute") then return end; self.attributes[k] = v end
function Frame:GetAttribute(k) return self.attributes[k] end
function Frame:SetText(t) self.text = t end
function Frame:GetText() return self.text end
-- Hauteur approximative d'un texte : 13 px par ligne, 6 px par caractere, coupe a la largeur.
function Frame:GetStringHeight()
  local w = self.width or 0
  local len = #(self.text or "")
  if w <= 0 or self.noWrap then return 13 end
  return 13 * math.max(1, math.ceil(len * 6 / w))
end
function Frame:SetWordWrap(v) self.noWrap = not v end
function Frame:GetName() return self.name end
function Frame:GetParent() return self.parent end
function Frame:GetObjectType() return self.objectType end
function Frame:SetTexture(t) self.texture = t end
function Frame:GetTexture() return self.texture end
function Frame:SetDesaturated(v) self.desaturated = v and true or false end
function Frame:IsDesaturated() return self.desaturated end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetFrameStrata(st) self.strata = st end
function Frame:GetFrameStrata() return self.strata or "MEDIUM" end
function Frame:SetToplevel(v) self.toplevel = v end
function Frame:SetFrameLevel(l) self.level = l end
function Frame:SetAtlas(a) self.atlas = a end
function Frame:GetFontString() return self.fontString end
function Frame:SetText(t)
  if self.fontString then self.fontString.text = t end
  self.text = t
end
function Frame:LockHighlight() self.highlightLocked = true end
function Frame:UnlockHighlight() self.highlightLocked = false end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:SetBackdrop(b) self.backdrop = b end
function Frame:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function Frame:SetBackdropBorderColor(r, g, b, a) self.backdropBorderColor = { r, g, b, a } end
function Frame:SetVertexColor(r, g, b, a) self.vertexColor = { r, g, b, a } end
function Frame:SetTextColor(r, g, b, a) self.textColor = { r, g, b, a } end
function Frame:CreateMaskTexture() local m = CreateFrame("Texture", nil, self); m.isMask = true; return m end
function Frame:AddMaskTexture(m) self.masks = self.masks or {}; table.insert(self.masks, m) end
function Frame:RemoveMaskTexture(m) end
function Frame:EnableMouse(v) self.mouse = v and true or false end
function Frame:IsMouseEnabled() return self.mouse end
local function child(kind)
  return function(self, name) return CreateFrame(kind, name, self) end
end
Frame.CreateTexture = child("Texture")
-- Polices des modèles du jeu (chemin, taille) pour SetFont / GetFont.
stub.FONT_TEMPLATES = {
  GameFontNormal = { "Fonts\\FRIZQT__.TTF", 12 }, GameFontHighlight = { "Fonts\\FRIZQT__.TTF", 12 },
  GameFontNormalSmall = { "Fonts\\FRIZQT__.TTF", 10 }, GameFontHighlightSmall = { "Fonts\\FRIZQT__.TTF", 10 },
  GameFontDisableSmall = { "Fonts\\FRIZQT__.TTF", 10 }, GameFontDisable = { "Fonts\\FRIZQT__.TTF", 12 },
  GameFontNormalLarge = { "Fonts\\FRIZQT__.TTF", 16 }, NumberFontNormal = { "Fonts\\ARIALN.TTF", 14 },
}
function Frame:CreateFontString(name, layer, template)
  local fs = CreateFrame("FontString", name, self)
  local base = stub.FONT_TEMPLATES[template or "GameFontNormal"] or stub.FONT_TEMPLATES.GameFontNormal
  fs.fontPath, fs.fontSize, fs.fontFlags = base[1], base[2], ""
  return fs
end
function Frame:SetFont(path, size, flags) self.fontPath, self.fontSize, self.fontFlags = path, size, flags or ""; return true end
function Frame:GetFont() return self.fontPath, self.fontSize, self.fontFlags end
function Frame:SetScale(s) if self.secure and stub.combat then table.insert(stub.protectedCalls, (self.name or "?") .. ":SetScale") return end; self.scale = s end
function Frame:GetScale() return self.scale or 1 end
function Frame:SetGradient(orient, a, b) self.gradient = { orient, a, b } end

stub.missingTemplates = {}
stub.noAtlas = false
local function buildTemplate(f, template)
  if template:find("PortraitFrameTemplate", 1, true) then
    f.CloseButton = CreateFrame("Button", nil, f)
    f.NineSlice = CreateFrame("Frame", nil, f)
    f.Bg = f:CreateTexture()
    f.PortraitContainer = { portrait = f:CreateTexture() }
    function f:SetTitle(t) self.titleText = t end
    function f:SetPortraitToAsset(a) self.portraitAsset = a end
  end
  if template:find("UIPanelButtonTemplate", 1, true) then
    f.Left, f.Middle, f.Right = f:CreateTexture(), f:CreateTexture(), f:CreateTexture()
    f.fontString = f:CreateFontString()
  end
  if template:find("PanelTabButtonTemplate", 1, true) then
    f.fontString = f:CreateFontString()
  end
end
function CreateFrame(kind, name, parent, template)
  if template then
    for missing in pairs(stub.missingTemplates) do
      if template:find(missing, 1, true) then error("unknown template " .. missing) end
    end
  end
  local f = setmetatable({
    objectType = kind, name = name, parent = parent, template = template,
    events = {}, scripts = {}, points = {}, attributes = {}, shown = true, alpha = 1,
    secure = template ~= nil and tostring(template):find("Secure") ~= nil,
  }, Frame)
  stub.frames[#stub.frames + 1] = f
  if name then _G[name] = f end
  if template then buildTemplate(f, template) end
  return f
end
UIParent = CreateFrame("Frame", "UIParent")

function hooksecurefunc(tbl, name, fn)
  if type(tbl) == "string" then tbl, name, fn = _G, tbl, name end
  local old = tbl[name]
  tbl[name] = function(...) local r = { old(...) }; fn(...); return unpack(r) end
end

-- Pilotage ---------------------------------------------------------------
function stub.fire(event, ...)
  local list = {}
  for _, f in ipairs(stub.frames) do list[#list + 1] = f end
  for _, f in ipairs(list) do
    if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
  end
end
function stub.tick()
  local list = stub.timers
  stub.timers = {}
  for _, t in ipairs(list) do
    if not t.cancelled then
      t.fn()
      if t.ticker then stub.timers[#stub.timers + 1] = t end
    end
  end
end
function stub.click(button, mouse)
  local a = button.attributes
  if button.scripts.PreClick then button.scripts.PreClick(button, mouse or "LeftButton") end
  local function run(b)
    local at = b.attributes
    if at.type == "multispell" then
      if stub.combat then
        table.insert(stub.protectedCalls, "SetMultiCastSpell")
      elseif at.action and at.spell then
        stub.actions[at.action] = { "spell", at.spell }
        stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
      end
    elseif at.type == "macro" and at.macrotext then
      for line in at.macrotext:gmatch("[^\n]+") do
        local target = line:match("^/click%s+(%S+)")
        if target and _G[target] then run(_G[target]) end
      end
    end
  end
  run(button)
  if button.scripts.PostClick then button.scripts.PostClick(button, mouse or "LeftButton") end
end
function stub.slash(text)
  local cmd, rest = text:match("^(%S+)%s*(.*)$")
  for key, fn in pairs(SlashCmdList) do
    local i = 1
    while _G["SLASH_" .. key .. i] do
      if _G["SLASH_" .. key .. i] == cmd then return fn(rest) end
      i = i + 1
    end
  end
  error("commande inconnue : " .. cmd)
end
function stub.messages() return DEFAULT_CHAT_FRAME.messages end

-- Charge l'addon comme le jeu : fichiers du .toc dans l'ordre, puis ADDON_LOADED et PLAYER_LOGIN.
function stub.load(opts)
  opts = opts or {}
  local ns = {}
  local toc = assert(io.open(ADDON_DIR .. "/ShammyPower.toc"), "ShammyPower.toc introuvable")
  for line in toc:lines() do
    line = line:gsub("\r", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and not line:match("^#") then
      local path = ADDON_DIR .. "/" .. line:gsub("\\", "/")
      local fh = assert(io.open(path), "fichier du .toc introuvable : " .. line)
      local src = fh:read("*a")
      fh:close()
      local chunk = assert(loadstring(src, "@" .. line))
      chunk("ShammyPower", ns)
    end
  end
  toc:close()
  stub.fire("ADDON_LOADED", "ShammyPower")
  if not opts.nologin then
    stub.fire("PLAYER_LOGIN")
    stub.fire("PLAYER_ENTERING_WORLD")
  end
  return ns
end

-- API du jeu ---------------------------------------------------------------
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { messages = {} }
function DEFAULT_CHAT_FRAME:AddMessage(m) table.insert(self.messages, m) end
function GetLocale() return stub.locale end
function InCombatLockdown() return stub.combat end
stub.units = {}
function UnitClass(unit)
  local u = unit and unit ~= "player" and stub.units[unit]
  if unit and unit ~= "player" then
    if u then return u.class, u.class end
    return nil
  end
  return stub.class, stub.class
end
-- WoW Forever : prénom et nom de famille, rendus séparément (le nom complet est « Prénom Nom »).
function UnitName(unit)
  if unit and unit ~= "player" then
    local u = stub.units[unit]
    if u then return u.name, u.surname end
    return nil
  end
  return stub.name, stub.surname
end
function UnitExists(unit) return unit == "player" or stub.units[unit] ~= nil end
function UnitLevel() return 60 end
function GetBuildInfo() return "1.60.1", "70707", "Nov 4 2026", 16001 end
function GetTime() return stub.now or 0 end
time = function() return stub.now or 1000 end
function GetActionInfo(slot)
  local a = stub.actions[slot]
  if a then return a[1], a[2], "spell" end
end
function GetMultiCastTotemSpells(slot)
  return unpack(stub.known[slot] or {})
end
-- Totems releves par la sonde sur le build 71139 (chaman 60), plus deux rangs bas pour les tests.
stub.CATALOG = {
  fire = { { 10438, "Searing Totem", 135825 }, { 10587, "Magma Totem", 135826 }, { 10479, "Frost Resistance Totem", 135866 }, { 16387, "Flametongue Totem", 136040 } },
  earth = { { 10428, "Stoneclaw Totem", 136097 }, { 10408, "Stoneskin Totem", 136098 }, { 10442, "Strength of Earth Totem", 136023 }, { 8143, "Tremor Totem", 136108 }, { 2484, "Earthbind Totem", 136102 } },
  water = { { 10497, "Mana Spring Totem", 136053 }, { 10538, "Fire Resistance Totem", 135832 }, { 8170, "Disease Cleansing Totem", 136019 }, { 8166, "Poison Cleansing Totem", 136070 }, { 10463, "Healing Stream Totem", 135127 } },
  air = { { 10614, "Windfury Totem", 136114 }, { 8177, "Grounding Totem", 136039 }, { 10627, "Grace of Air Totem", 136046 }, { 10601, "Nature Resistance Totem", 136061 }, { 15112, "Windwall Totem", 136022 }, { 6495, "Sentry Totem", 136082 } },
}
for _, list in pairs(stub.CATALOG) do
  for _, t in ipairs(list) do stub.spells[t[1]] = { name = t[2], icon = t[3] } end
end
stub.spells[8512] = { name = "Windfury Totem", icon = 136114 }          -- rang 1
stub.spells[8075] = { name = "Strength of Earth Totem", icon = 136023 } -- rang 1
stub.spells[99999] = { name = "Totem inconnu", icon = 1 }
-- Donne au joueur tous les totems du niveau 60 (ou une liste d'ids par element).
function stub.learn(custom)
  for i, element in ipairs({ "fire", "earth", "water", "air" }) do
    local ids = {}
    if custom then ids = custom[element] or {}
    else for _, t in ipairs(stub.CATALOG[element]) do ids[#ids + 1] = t[1] end end
    stub.known[132 + i] = ids
  end
end
function SetMultiCastSpell(slot, id)
  if stub.directBlocked then
    stub.fire("ADDON_ACTION_FORBIDDEN", "ShammyPower", "SetMultiCastSpell()")
    return
  end
  if stub.combat then table.insert(stub.protectedCalls, "SetMultiCastSpell") return end
  stub.actions[slot] = { "spell", id }
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
end
function GetTotemInfo(i)
  local t = stub.totems[i]
  if t then return true, t.name, t.start, t.duration, t.icon end
  return false, "", 0, 0, nil
end
C_Spell = {
  GetSpellName = function(id) local s = stub.spells[id]; return s and s.name end,
  GetSpellTexture = function(id) local s = stub.spells[id]; return s and s.icon end,
}
C_Timer = {
  After = function(_, fn) stub.timers[#stub.timers + 1] = { fn = fn } end,
  NewTicker = function(_, fn)
    local t = { fn = fn, ticker = true }
    function t:Cancel() self.cancelled = true end
    stub.timers[#stub.timers + 1] = t
    return t
  end,
}
function IsInRaid() return stub.inRaid end
function IsInGroup() return stub.inGroup or stub.inRaid end
function GetNumGroupMembers() return #stub.roster end
function GetRaidRosterInfo(i)
  local m = stub.roster[i]
  if m then return m.name, m.rank or 0, m.subgroup or 1, 60, m.class, m.class end
end
function UnitIsGroupLeader(unit)
  if unit and unit ~= "player" then local u = stub.units[unit]; return u and u.leader or false end
  return stub.leader
end
function UnitIsGroupAssistant() return stub.assistant end
function stub.raid(list)
  stub.inRaid = true
  stub.roster = list
end
function stub.receive(sender, text, channel)
  stub.fire("CHAT_MSG_ADDON", "ShammyPower", text, channel or "RAID", sender)
end
function stub.lastSent(kind)
  for i = #stub.sent, 1, -1 do
    if not kind or stub.sent[i].text:match("^1|" .. kind) then return stub.sent[i] end
  end
end
function stub.countSent(kind)
  local n = 0
  for _, m in ipairs(stub.sent) do
    if m.text:match("^1|" .. kind) then n = n + 1 end
  end
  return n
end
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(p) stub.prefix = p; return true end,
  SendAddonMessage = function(prefix, text, channel, target)
    if stub.sendResult == 0 then
      stub.sent[#stub.sent + 1] = { prefix = prefix, text = text, channel = channel, target = target }
    end
    return stub.sendResult
  end,
}

UISpecialFrames = {}

C_Texture = { GetAtlasInfo = function(name) if stub.noAtlas then return nil end return { file = name } end }
NineSliceUtil = { ApplyLayoutByName = function(f, name) f.layout = name end }
function PanelTemplates_SelectTab(tab) tab.tabSelected = true end
function PanelTemplates_DeselectTab(tab) tab.tabSelected = false end
function PanelTemplates_TabResize() end
function stub.chat(text)
  for _, m in ipairs(DEFAULT_CHAT_FRAME.messages) do
    if m:find(text, 1, true) then return true end
  end
  return false
end

-- Talents façon client moderne (C_Traits), arbre unique avec les trois spécialisations côte à côte.
stub.talents = {
  { node = 101, x = 1200, y = 1500, rank = 3, max = 3, entry = 1101, def = 2101, spell = 16038, name = "Call of Flame" },
  { node = 201, x = 6000, y = 1500, rank = 0, max = 2, entry = 1201, def = 2201, spell = 16258, name = "Guardian Totems" },
  { node = 301, x = 10800, y = 3000, rank = 5, max = 5, entry = 1301, def = 2301, spell = 16187, name = "Restorative Totems" },
}
for _, t in ipairs(stub.talents) do stub.spells[t.spell] = { name = t.name, icon = 1 } end
C_ClassTalents = { GetActiveConfigID = function() return 77 end }
C_Traits = {
  GetConfigInfo = function(id) if id == 77 then return { ID = 77, treeIDs = { 5 }, name = "Shaman" } end end,
  GetTreeNodes = function(tree)
    local list = {}
    for _, t in ipairs(stub.talents) do list[#list + 1] = t.node end
    return list
  end,
  GetNodeInfo = function(_, node)
    for _, t in ipairs(stub.talents) do
      if t.node == node then
        return { ID = node, posX = t.x, posY = t.y, currentRank = t.rank, activeRank = t.rank, maxRanks = t.max,
          entryIDs = { t.entry }, activeEntry = { entryID = t.entry, rank = t.rank } }
      end
    end
  end,
  GetEntryInfo = function(_, entry)
    for _, t in ipairs(stub.talents) do
      if t.entry == entry then return { definitionID = t.def, maxRanks = t.max } end
    end
  end,
  GetDefinitionInfo = function(def)
    for _, t in ipairs(stub.talents) do
      if t.def == def then return { spellID = t.spell } end
    end
  end,
}
function IsPlayerSpell(id)
  for _, t in ipairs(stub.talents) do
    if t.spell == id then return t.rank > 0 end
  end
  return false
end
Settings = {
  RegisterCanvasLayoutCategory = function(frame, name)
    local cat = { frame = frame, name = name, ID = 9 }
    function cat:GetID() return self.ID end
    stub.settingsCategory = cat
    return cat
  end,
  RegisterAddOnCategory = function(cat) stub.settingsRegistered = cat end,
}

-- Faux EllesmereUI : enregistre les appels aux primitives d'habillage.
function stub.fakeEUI(opts)
  opts = opts or {}
  local calls = {}
  local S = {}
  for _, name in ipairs({ "SquareIcon", "ItemButton", "Shell", "Panel", "Tab", "Checkbox", "Button", "EditBox", "ScrollBar", "CloseButton", "Font" }) do
    S[name] = function(target, ...)
      calls[name] = calls[name] or {}
      table.insert(calls[name], target)
    end
  end
  EllesmereUI = { RegisterSkin = function(id, fn)
    stub.euiSkinId = id
    if opts.skinning ~= false then fn(S) end
  end }
  stub.eui = calls
  return calls
end
function stub.euiCount(name, target)
  local n = 0
  for _, t in ipairs((stub.eui or {})[name] or {}) do
    if target == nil or t == target then n = n + 1 end
  end
  return n
end

RAID_CLASS_COLORS = { SHAMAN = { r = 0, g = 0.44, b = 0.87, colorStr = "ff0070dd" } }
stub.whispers = {}
function SendChatMessage(text, chatType, lang, target)
  if stub.combat then table.insert(stub.protectedCalls, "SendChatMessage") return end
  table.insert(stub.whispers, { text = text, chatType = chatType, target = target })
end
C_Spell.GetSpellLink = function(id)
  local s = stub.spells[id]
  if s then return "|cff71d5ff|Hspell:" .. id .. ":0|h[" .. s.name .. "]|h|r" end
end
stub.spells[66842] = { name = "Call of the Elements", icon = 1 }
stub.spells[66843] = { name = "Call of the Ancestors", icon = 1 }
stub.spells[66844] = { name = "Call of the Spirits", icon = 1 }

-- LibSharedMedia (fournie par FlareUI ou un autre addon) : stub.lsm = nil pour s'en passer.
stub.lsm = { font = {}, border = {}, background = {} }
function LibStub(name, silent)
  if name ~= "LibSharedMedia-3.0" or not stub.lsm then
    if silent then return nil end
    error("LibStub : " .. tostring(name))
  end
  local lsm = stub.lsm
  return {
    Fetch = function(_, kind, key) return lsm[kind] and lsm[kind][key] end,
    IsValid = function(_, kind, key) return lsm[kind] and lsm[kind][key] ~= nil end,
    List = function(_, kind)
      local list = {}
      for k in pairs(lsm[kind] or {}) do list[#list + 1] = k end
      table.sort(list)
      return list
    end,
  }
end
function GetRealmName() return "Forever" end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
C_AddOns = { IsAddOnLoaded = function(name) return name == "FlareUI" and FlareUI2_DB ~= nil end }
