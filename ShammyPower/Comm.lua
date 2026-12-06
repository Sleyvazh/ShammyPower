local _, ns = ...

-- Messages entre chamans : annonce, ensembles de totems, consignes.
--   1|H|<version>                                       annonce : les chamans répondent par leurs ensembles
--   1|S|<f,e,w,a>|<f,e,w,a>|<f,e,w,a>|<ids connus>      mes trois ensembles et les totems que je connais
--   1|C|<seq>|<i>/<n>|<ensemble>|<nom>|<f,e,w,a>        une ligne de consigne par chaman
local Comm = { roster = {}, consignes = {}, members = {} }
ns.Comm = Comm
local Data, Sets = ns.Data, ns.Sets

local PREFIX = "ShammyPower"
local WIRE = "1"
local VERSION = "0.1.0"
local VALID_SET = { elements = true, ancetres = true, esprits = true }

local me
local peers = {}      -- nom -> { sets, known, knownIds } reçus des autres chamans
local buffers = {}    -- consignes en cours de réception
local highest = 0     -- plus grand numéro de consigne vu
local outbox, outboxOrder = {}, {}
local lastHello = -math.huge
local setsScheduled, resendScheduled, flushScheduled = false, false, false

local callbacks = {}
function Comm.OnUpdate(fn) callbacks[#callbacks + 1] = fn end
local function notify()
  for i = 1, #callbacks do callbacks[i]() end
end

-- Totems connus à partir d'une liste d'ids : { élément = { famille = true } } et { famille = id }.
local function describe(ids)
  local known, knownIds = { fire = {}, earth = {}, water = {}, air = {} }, {}
  for _, id in ipairs(ids) do
    local key = Data.Family(id)
    if key then
      known[Data.TOTEMS[key].element][key] = true
      knownIds[key] = id
    end
  end
  return known, knownIds
end
Comm.Describe = describe

local function channel()
  if IsInRaid() then return "RAID" end
  if IsInGroup() then return "PARTY" end
end

-- Envois ---------------------------------------------------------------
local function locked()
  if InCombatLockdown() then return true end
  if C_ChatInfo.InChatMessagingLockdown then
    local good, state = pcall(C_ChatInfo.InChatMessagingLockdown)
    if good and state then return true end
  end
  return false
end

local flush
local function queue(key, text)
  if not outbox[key] then outboxOrder[#outboxOrder + 1] = key end
  outbox[key] = text
  if not flushScheduled then
    flushScheduled = true
    C_Timer.After(5, function()
      flushScheduled = false
      flush()
    end)
  end
end

local function transmit(key, text)
  local where = channel()
  if not where then return end
  if locked() then return queue(key, text) end
  local good, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, where)
  if not good or result == false or (type(result) == "number" and result ~= 0) then
    queue(key, text)
  end
end

flush = function()
  if locked() or #outboxOrder == 0 then return end
  local order, texts = outboxOrder, outbox
  outboxOrder, outbox = {}, {}
  for _, key in ipairs(order) do transmit(key, texts[key]) end
end

local function row(r)
  return ("%d,%d,%d,%d"):format(r.fire or 0, r.earth or 0, r.water or 0, r.air or 0)
end

function Comm.SendSets()
  if not ns.isShaman then return end
  local sets = Sets.Read()
  transmit("S", table.concat({ WIRE, "S", row(sets.elements), row(sets.ancetres), row(sets.esprits),
    table.concat(Sets.KnownList(), ",") }, "|"))
end

local function scheduleSets()
  if setsScheduled or not ns.isShaman then return end
  setsScheduled = true
  C_Timer.After(2, function()
    setsScheduled = false
    Comm.SendSets()
  end)
end

local function hello()
  local now = GetTime()
  if now - lastHello < 5 then return end
  lastHello = now
  transmit("H", WIRE .. "|H|" .. VERSION)
end

-- Qui a le droit d'envoyer une consigne : un chaman du groupe, le chef ou un assistant.
function Comm.CanSend(name)
  if name == "player" or name == me then
    return ns.isShaman or UnitIsGroupLeader("player") or UnitIsGroupAssistant("player") or false
  end
  local m = Comm.members[name]
  return m ~= nil and (m.class == "SHAMAN" or (m.rank or 0) >= 1)
end

local function accept(consigne)
  local current = Comm.consignes[consigne.set]
  if current and current.seq >= consigne.seq then return false end
  Comm.consignes[consigne.set] = consigne
  if consigne.seq > highest then highest = consigne.seq end
  if ns.chardb then ns.chardb.consignes = Comm.consignes end
  notify()
  return true
end

local function sendLines(consigne)
  local names = {}
  for name in pairs(consigne.data) do names[#names + 1] = name end
  table.sort(names)
  for i, name in ipairs(names) do
    transmit("C:" .. consigne.set .. ":" .. i, table.concat({ WIRE, "C", ("%.0f"):format(consigne.seq),
      i .. "/" .. #names, consigne.set, name, row(consigne.data[name]) }, "|"))
  end
end

-- data[nom] = { fire = id, earth = id, water = id, air = id }
function Comm.SendConsigne(set, data)
  if not VALID_SET[set] or not Comm.CanSend("player") then return false end
  local copy = {}
  for name, r in pairs(data) do
    copy[name] = { fire = r.fire or 0, earth = r.earth or 0, water = r.water or 0, air = r.air or 0 }
  end
  local seq = math.max(time() * 100, highest) + 1
  local consigne = { seq = seq, from = me, set = set, data = copy }
  local parts = {}
  for name, r in pairs(copy) do parts[#parts + 1] = name .. "=" .. ns.RowText(r) end
  table.sort(parts)
  ns.Log("envoi %s : %s", set, table.concat(parts, " ; "))
  accept(consigne)
  sendLines(consigne)
  return true
end

-- Réception ---------------------------------------------------------------
local function split(text)
  local parts = {}
  for part in (text .. "|"):gmatch("(.-)|") do parts[#parts + 1] = part end
  return parts
end

local function parseRow(text)
  local f, e, w, a = (text or ""):match("^(%d+),(%d+),(%d+),(%d+)$")
  if not f then return nil end
  return { fire = tonumber(f), earth = tonumber(e), water = tonumber(w), air = tonumber(a) }
end

-- Expéditeur d'un message -> nom du membre : nom complet, sans royaume, ou prénom seul s'il n'y a pas d'ambiguïté.
local function resolve(sender)
  if type(sender) ~= "string" then return nil end
  if Comm.members[sender] then return sender end
  local short = sender:match("^(.-)%-[^%-]+$")
  if short and Comm.members[short] then return short end
  local base = short or sender
  if not base:find(" ", 1, true) then
    local found
    for name in pairs(Comm.members) do
      if name:match("^(%S+)") == base then
        if found then return sender end
        found = name
      end
    end
    if found then return found end
  end
  return sender
end

local function onSets(sender, parts)
  local m = Comm.members[sender]
  if not m or m.class ~= "SHAMAN" then return end
  local a, b, c = parseRow(parts[3]), parseRow(parts[4]), parseRow(parts[5])
  if not (a and b and c) then return end
  local ids = {}
  for id in (parts[6] or ""):gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
  local known, knownIds = describe(ids)
  peers[sender] = { sets = { elements = a, ancetres = b, esprits = c }, known = known, knownIds = knownIds }
  ns.Log("S de %s : %s | %s | %s", sender, parts[3], parts[4], parts[5])
  Comm.Rebuild()
end

local function onConsigne(sender, parts)
  if not Comm.CanSend(sender) then return end
  -- Numéro de consigne : entier simple, pas plus d'un jour dans le futur (sinon un seul envoi
  -- farfelu bloquerait toutes les consignes suivantes).
  local seq = (parts[3] or ""):match("^%d+$") and tonumber(parts[3])
  if seq and (seq >= 2 ^ 53 or seq > (time() + 86400) * 100 + 99) then seq = nil end
  local i, n = (parts[4] or ""):match("^(%d+)/(%d+)$")
  i, n = tonumber(i), tonumber(n)
  local set, name, r = parts[5], parts[6], parseRow(parts[7])
  if not (seq and i and n and VALID_SET[set] and name and name ~= "" and r) then return end
  if n < 1 or n > 40 or i < 1 or i > n then return end
  local id = sender .. "#" .. parts[3] .. "#" .. set
  local buffer = buffers[id]
  if not buffer then
    buffer = { n = n, got = 0, seen = {}, data = {} }
    buffers[id] = buffer
  end
  if buffer.n ~= n or buffer.seen[i] then return end
  buffer.seen[i] = true
  buffer.got = buffer.got + 1
  buffer.data[name] = r
  if buffer.got == n then
    buffers[id] = nil
    local got = {}
    for who, row in pairs(buffer.data) do got[#got + 1] = who .. "=" .. ns.RowText(row) end
    table.sort(got)
    ns.Log("consigne %s de %s : %s", set, sender, table.concat(got, " ; "))
    accept({ seq = seq, from = sender, set = set, data = buffer.data })
  end
end

ns.On("CHAT_MSG_ADDON", function(prefix, text, _, sender)
  if prefix ~= PREFIX or type(text) ~= "string" then return end
  local raw = sender
  sender = resolve(sender)
  if raw ~= sender then ns.Log("expediteur %s -> %s", tostring(raw), tostring(sender)) end
  if not sender or sender == me then return end
  local parts = split(text)
  if parts[1] ~= WIRE then return end
  if parts[2] == "H" then
    scheduleSets()
    if not resendScheduled then
      resendScheduled = true
      C_Timer.After(3, function()
        resendScheduled = false
        for _, consigne in pairs(Comm.consignes) do
          if consigne.from == me then sendLines(consigne) end
        end
      end)
    end
  elseif parts[2] == "S" then
    onSets(sender, parts)
  elseif parts[2] == "C" then
    onConsigne(sender, parts)
  end
end)

-- Composition du groupe ---------------------------------------------------------------
local function readMembers()
  local members = {}
  if IsInRaid() then
    for i = 1, GetNumGroupMembers() do
      local rosterName, rank, subgroup, _, _, class = GetRaidRosterInfo(i)
      local name = ns.FullName("raid" .. i) or rosterName
      if name then members[name] = { class = class, rank = rank or 0, subgroup = subgroup or 1 } end
    end
  elseif IsInGroup() then
    for _, unit in ipairs({ "party1", "party2", "party3", "party4" }) do
      local name = ns.FullName(unit)
      if name then
        members[name] = { class = select(2, UnitClass(unit)), rank = UnitIsGroupLeader(unit) and 2 or 0, subgroup = 1 }
      end
    end
  end
  if me and not members[me] then
    members[me] = { class = select(2, UnitClass("player")), rank = UnitIsGroupLeader("player") and 2 or 0, subgroup = 1 }
  end
  return members
end

function Comm.Rebuild()
  me = me or ns.FullName("player")
  Comm.me = me
  Comm.members = readMembers()
  for name in pairs(peers) do
    if not Comm.members[name] then peers[name] = nil end
  end
  local roster = {}
  for name, m in pairs(Comm.members) do
    if m.class == "SHAMAN" then
      local entry = { name = name, subgroup = m.subgroup, addon = false }
      if name == me then
        entry.addon = true
        entry.sets = Sets.Read()
        entry.known, entry.knownIds = describe(Sets.KnownList())
      elseif peers[name] then
        entry.addon = true
        entry.sets, entry.known, entry.knownIds = peers[name].sets, peers[name].known, peers[name].knownIds
      end
      roster[#roster + 1] = entry
    end
  end
  table.sort(roster, function(a, b) return a.name < b.name end)
  Comm.roster = roster
  notify()
end

-- Une consigne ne vaut que pour le groupe en cours : on l'oublie en le quittant.
local function forget()
  if channel() or next(Comm.consignes) == nil then return end
  for set in pairs(Comm.consignes) do Comm.consignes[set] = nil end
  highest = 0
  buffers = {}
  notify()
end

local function groupChanged()
  Comm.Rebuild()
  if channel() then
    hello()
    scheduleSets()
  else
    forget()
  end
end

ns.OnReady(function()
  me = ns.FullName("player")
  if C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
  local saved = ns.chardb.consignes
  if type(saved) == "table" then
    for set, consigne in pairs(saved) do
      if VALID_SET[set] and type(consigne) == "table" and type(consigne.seq) == "number"
        and type(consigne.data) == "table" then
        Comm.consignes[set] = consigne
        if consigne.seq > highest then highest = consigne.seq end
      end
    end
  end
  ns.chardb.consignes = Comm.consignes
  Comm.Rebuild()
end)
ns.On("GROUP_ROSTER_UPDATE", groupChanged)
-- À la connexion ou après un /reload, le groupe peut n'être connu qu'un instant plus tard.
ns.On("PLAYER_ENTERING_WORLD", function()
  Comm.Rebuild()
  C_Timer.After(3, groupChanged)
end)
ns.On("PLAYER_REGEN_ENABLED", function() flush() end)
Sets.OnChange(function()
  if not me then return end
  Comm.Rebuild()
  scheduleSets()
end)

-- /shammy etat : ce que l'addon voit (mes ensembles, les chamans du groupe, les consignes).
ns.Slash("etat", function()
  ns.Print(("v%s · moi : %s"):format(ns.VERSION or "?", tostring(me)))
  local mine = Sets.Read()
  for _, set in ipairs(ns.Data.SETS) do ns.Print(("  mes %s : %s"):format(set, ns.RowText(mine[set]))) end
  for _, m in ipairs(Comm.roster) do
    local line = {}
    for _, set in ipairs(ns.Data.SETS) do
      line[#line + 1] = set .. " " .. (m.sets and ns.RowText(m.sets[set]) or "?")
    end
    ns.Print(("  %s%s : %s"):format(m.name, m.addon and "" or " (sans addon)", table.concat(line, " · ")))
  end
  for set, c in pairs(Comm.consignes) do
    local got = {}
    for who, row in pairs(c.data) do got[#got + 1] = who .. "=" .. ns.RowText(row) end
    table.sort(got)
    ns.Print(("  consigne %s de %s : %s"):format(set, tostring(c.from), table.concat(got, " ; ")))
  end
end)
