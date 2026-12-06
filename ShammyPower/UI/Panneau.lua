local _, ns = ...

-- Panneau de répartition : une ligne par chaman, une icône par élément, doublons en rouge,
-- menu des totems sous l'icône cliquée, totems de buff posés avec le nom de qui les pose.
local Data, Comm, Coverage, Themes, L = ns.Data, ns.Comm, ns.Coverage, ns.Themes, ns.L
local P = { set = "elements", rows = {} }
ns.UI.Panneau = P

local CALL_SPELL = { elements = 66842, ancetres = 66843, esprits = 66844 }

local draft = {} -- draft[nom][élément] = id choisi dans le panneau, pas encore envoyé

local function member(name)
  for _, m in ipairs(Comm.roster) do
    if m.name == name then return m end
  end
end

-- Le groupe tel que le panneau l'affiche : la consigne en cours (ce qui a été demandé), sinon les ensembles
-- réels ; par-dessus, les choix pas encore envoyés.
local function virtual()
  local list = {}
  local consigne = Comm.consignes[P.set]
  for _, m in ipairs(Comm.roster) do
    local v = { name = m.name, subgroup = m.subgroup, addon = m.addon, known = m.known, knownIds = m.knownIds }
    -- Chaman sans addon : ses totems ne sont pas connus ; on part de ce qui lui a été envoyé (ou de rien).
    local base = m.sets and m.sets[P.set]
    local wanted = consigne and consigne.data[m.name]
    if not base and not m.addon then base = wanted or {} end
    if base then
      local row = {}
      for _, element in ipairs(Data.ELEMENTS) do
        local planned = wanted and wanted[element] ~= 0 and wanted[element] or nil
        row[element] = (draft[m.name] and draft[m.name][element]) or planned or base[element] or 0
      end
      v.sets = { [P.set] = row }
    end
    list[#list + 1] = v
  end
  return list
end

function P.Model()
  local set, list = P.set, virtual()
  local dup, dupKeys = {}, {}
  local duplicates = Coverage.Duplicates(list, set)
  for _, d in ipairs(duplicates) do
    dupKeys[d.key] = true
    for _, name in ipairs(d.names) do
      dup[name] = dup[name] or {}
      dup[name][d.element] = true
    end
  end
  local consigne = Comm.consignes[set]
  local dirty = next(draft) ~= nil
  local rows = {}
  for i, v in ipairs(list) do
    local row = { name = v.name, subgroup = v.subgroup, addon = v.addon, me = v.name == Comm.me }
    if v.sets then
      -- Pas encore appliqué : la consigne demande un totem que le chaman n'a pas encore posé.
      local actual = Comm.roster[i].sets and Comm.roster[i].sets[set]
      local diff = (actual and consigne and consigne.data[v.name]) and Coverage.Differs(actual, consigne.data[v.name]) or {}
      row.cells = {}
      for _, element in ipairs(Data.ELEMENTS) do
        local id = v.sets[set][element]
        local edited = draft[v.name] and draft[v.name][element] ~= nil
        local pending = (diff[element] and not edited and actual ~= nil) or false
        row.cells[element] = { id = id, dup = (dup[v.name] and dup[v.name][element]) or false,
          differs = pending, pending = pending, actual = actual and actual[element] or nil }
      end
    end
    rows[#rows + 1] = row
  end
  return { set = set, rows = rows, line = Coverage.Line(list, set), duplicates = #duplicates, dupKeys = dupKeys, dirty = dirty,
    canSend = Comm.CanSend("player"), from = consigne and consigne.from or nil }
end

-- Totems que ce chaman connaît pour cet élément : { id, key, taken, current }, par ordre de priorité.
function P.Choices(name, element)
  local out, list = {}, virtual()
  local who
  for _, v in ipairs(list) do
    if v.name == name then who = v end
  end
  if not (who and who.sets) then return out end
  -- Sans addon, on ne sait pas ce qu'il connaît : tous les totems de l'élément sont proposés.
  local all = not who.addon
  if not all and not (who.known and who.known[element]) then return out end
  local currentKey = Data.Family(who.sets[P.set][element])
  for _, key in ipairs(Data.ByElement(element)) do
    local id = all and Data.TOTEMS[key].id or (who.knownIds and who.knownIds[key])
    if id and (all or who.known[element][key]) then
      local taken = false
      for _, other in ipairs(list) do
        if other ~= who and other.sets and Data.Family(other.sets[P.set][element]) == key
          and (Data.TOTEMS[key].raid or other.subgroup == who.subgroup) then
          taken = true
        end
      end
      out[#out + 1] = { id = id, key = key, taken = taken, current = key == currentKey }
    end
  end
  return out
end

function P.Pick(name, element, id)
  local m = member(name)
  if not (m and (m.sets or not m.addon)) then return end
  draft[name] = draft[name] or {}
  draft[name][element] = id
  P.Render()
end

function P.Auto()
  local consigne = Coverage.AutoAssign(virtual(), P.set)
  for name, row in pairs(consigne) do
    local m = member(name)
    for _, element in ipairs(Data.ELEMENTS) do
      if m and m.sets and row[element] ~= m.sets[P.set][element] then
        draft[name] = draft[name] or {}
        draft[name][element] = row[element]
      end
    end
  end
  P.Render()
end

-- Message privé (en anglais, avec des liens de sorts que le jeu affiche dans la langue de celui qui le reçoit).
local EN_ELEMENT = { earth = "Earth", fire = "Fire", water = "Water", air = "Air" }
local MAX_LEN = 255

local function spellLink(id)
  if C_Spell and C_Spell.GetSpellLink then
    local good, link = pcall(C_Spell.GetSpellLink, id)
    if good and link then return link end
  end
  if GetSpellLink then
    local good, link = pcall(GetSpellLink, id)
    if good and link then return link end
  end
  return "[" .. (Data.Name(id) or tostring(id)) .. "]"
end

local function whisperLines(row)
  local parts = {}
  for _, element in ipairs(Data.DISPLAY) do
    local id = row[element]
    if id and id ~= 0 then parts[#parts + 1] = EN_ELEMENT[element] .. " " .. spellLink(id) end
  end
  if #parts == 0 then return {} end
  local lines = {}
  local line = "[Shammy Power] Your totems for " .. spellLink(CALL_SPELL[P.set]) .. ": "
  local first = true
  for _, part in ipairs(parts) do
    local add = (first and "" or ", ") .. part
    if #line + #add > MAX_LEN then
      lines[#lines + 1] = line
      line = "[Shammy Power] " .. part
    else
      line = line .. add
    end
    first = false
  end
  lines[#lines + 1] = line
  return lines
end

function P.Whisper(name)
  if not Comm.CanSend("player") then return false end
  local row
  for _, v in ipairs(virtual()) do
    if v.name == name and v.sets then row = v.sets[P.set] end
  end
  local lines = row and whisperLines(row) or {}
  if #lines == 0 then return false end
  ns.OutOfCombat("whisper:" .. name, function()
    for _, text in ipairs(lines) do pcall(SendChatMessage, text, "WHISPER", nil, name) end
  end)
  return true
end

local function hasTotem(row)
  for _, element in ipairs(Data.ELEMENTS) do
    if row[element] and row[element] ~= 0 then return true end
  end
  return false
end

-- Ce que le panneau montre pour l'onglet en cours (journal de bord).
local function logPanel(tag)
  local parts = {}
  for _, row in ipairs(P.Model().rows) do
    local c = row.cells
    parts[#parts + 1] = row.name .. "=" .. (c and ("%d,%d,%d,%d"):format(c.fire.id or 0, c.earth.id or 0,
      c.water.id or 0, c.air.id or 0) or "-")
  end
  ns.Log("panneau %s %s : %s", tag, P.set, table.concat(parts, " ; "))
end

function P.Send()
  if not Comm.CanSend("player") then return false end
  logPanel("avant envoi")
  local data, whisper = {}, {}
  for _, v in ipairs(virtual()) do
    if v.sets and (v.addon or hasTotem(v.sets[P.set])) then data[v.name] = v.sets[P.set] end
    if v.sets and not v.addon and hasTotem(v.sets[P.set]) then whisper[#whisper + 1] = v.name end
  end
  if next(data) == nil then return false end
  if not Comm.SendConsigne(P.set, data) then return false end
  for _, name in ipairs(whisper) do P.Whisper(name) end
  draft = {}
  P.sentAt = true
  P.Render()
  logPanel("apres envoi")
  return true
end

function P.SetSet(set)
  P.set = set
  draft = {}
  P.Render()
end

-- Affichage ---------------------------------------------------------------
-- Tailles fixes : une ligne par chaman de hauteur constante, rien ne bouge selon les noms.
local WIDTH, LEFT, NAME_W, ICON, HEAD, MP_W = 440, 12, 104, 34, 22, 34
local CELL_W = (WIDTH - 2 * LEFT - NAME_W - MP_W) / 4
local COVER_ICON, LABEL_H, FLY_ICON = 28, 13, 30

local function rowHeight() return ns.db.labels and 56 or 42 end

local function closeFlyout()
  if P.flyout then
    P.flyout:Hide()
    P.flyout.entries = {}
    P.flyout.name, P.flyout.element = nil, nil
  end
end

local function openFlyout(name, element, anchor, alignRight)
  local fly = P.flyout
  if fly:IsShown() and fly.name == name and fly.element == element then return closeFlyout() end
  local choices = P.Choices(name, element)
  if #choices == 0 then return closeFlyout() end
  fly.name, fly.element, fly.entries = name, element, {}
  for i, choice in ipairs(choices) do
    local item = fly.items[i]
    if not item then
      item = Themes.NewIcon(fly)
      ns.UI.SpellTooltip(item)
      fly.items[i] = item
    end
    item.state = choice.current and "sel" or nil
    Themes.StyleIcon(item, element, FLY_ICON)
    ns.UI.SetIconSpell(item, choice.id)
    item.want:SetVertexColor(0.88, 0.23, 0.2, 1)
    item.want:SetShown(choice.taken)
    item.tip, item.tipColor = choice.taken and L("TAKEN") or nil, "bad"
    item:SetScript("OnClick", function()
      closeFlyout()
      P.Pick(name, element, choice.id)
    end)
    item:ClearAllPoints()
    item:SetPoint("TOP", fly, "TOP", 0, -4 - (i - 1) * (FLY_ICON + 4))
    item:Show()
    fly.entries[i] = item
  end
  for i = #choices + 1, #fly.items do fly.items[i]:Hide() end
  fly:SetSize(FLY_ICON + 8, 4 + #choices * (FLY_ICON + 4))
  fly:ClearAllPoints()
  if alignRight then
    fly:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 2, -4)
  else
    fly:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -2, -4)
  end
  fly:Show()
end

local function shortName(id)
  local name = Data.Name(id) or ""
  return (name:gsub("^Totem d[e'u]s? ?", ""):gsub(" Totem$", ""):gsub("^%l", string.upper))
end

local function newRow(index)
  local holder = P.frame.holder
  local row = { frame = CreateFrame("Frame", nil, holder), cells = {} }
  row.frame:SetWidth(WIDTH - 2 * LEFT)
  row.name = row.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  row.name:SetPoint("BOTTOMLEFT", row.frame, "LEFT", 0, 1)
  row.name:SetWidth(NAME_W - 4)
  row.name:SetJustifyH("LEFT")
  row.name:SetWordWrap(false)
  row.sub = row.frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  row.sub:SetPoint("TOPLEFT", row.frame, "LEFT", 0, -1)
  row.sub:SetWidth(NAME_W - 4)
  row.sub:SetJustifyH("LEFT")
  row.sub:SetWordWrap(false)
  row.mp = Themes.NewButton(row.frame, "MP", MP_W - 4, 20)
  row.mp:SetPoint("RIGHT", row.frame, "RIGHT", 0, 0)
  row.mp:SetScript("OnClick", function()
    if P.Whisper(row.who) then P.whispered = row.who end
    P.Render()
  end)
  row.mp:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L("MP_TIP"))
    GameTooltip:Show()
  end)
  row.mp:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  for i, element in ipairs(Data.DISPLAY) do
    local cell = { icon = Themes.NewIcon(row.frame) }
    ns.UI.SpellTooltip(cell.icon)
    cell.label = row.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cell.label:SetPoint("TOP", cell.icon, "BOTTOM", 0, -2)
    cell.label:SetSize(CELL_W - 4, LABEL_H)
    cell.label:SetWordWrap(false)
    cell.x = NAME_W + (i - 0.5) * CELL_W
    cell.icon:SetScript("OnClick", function(self) openFlyout(row.who, element, self, i > 2) end)
    -- Totem encore posé (consigne pas encore appliquée), en petit dans le coin.
    cell.badge = Themes.NewIcon(cell.icon)
    cell.badge:SetSize(18, 18)
    cell.badge:SetPoint("CENTER", cell.icon, "BOTTOMRIGHT", -2, 2)
    cell.badge:SetFrameLevel(cell.icon:GetFrameLevel() + 3)
    cell.badge:EnableMouse(false)
    cell.badge.state = "pending"
    Themes.StyleIcon(cell.badge, element, 18)
    cell.badge:Hide()
    row.cells[element] = cell
  end
  P.rows[index] = row
  return row
end

function P.Render()
  if not (P.frame and P.frame:IsShown()) then return end
  closeFlyout()
  local model = P.Model()
  local t = Themes.Get()
  local holder, labels, rowH = P.frame.holder, ns.db.labels, rowHeight()

  local call = Data.Name(CALL_SPELL[model.set])
  if not call or call == tostring(CALL_SPELL[model.set]) then call = L("SET_" .. model.set) end
  Themes.SetTitle(P.frame, "Shammy Power · " .. call)

  -- Onglets : sous la fenêtre en Forever (comme les fenêtres du jeu), en haut sinon.
  local bottom = t.modern and P.frame.modern ~= nil and #P.bottomTabs == #Data.SETS
  for i, set in ipairs(Data.SETS) do
    local top = P.tabs[set]
    top:SetShown(not bottom)
    top.selected = set == model.set
    Themes.StyleButton(top)
    local tab = P.bottomTabs[i]
    if tab then
      tab:SetShown(bottom)
      if set == model.set then
        if PanelTemplates_SelectTab then pcall(PanelTemplates_SelectTab, tab) end
      elseif PanelTemplates_DeselectTab then
        pcall(PanelTemplates_DeselectTab, tab)
      end
    end
  end

  for i, element in ipairs(Data.DISPLAY) do
    Themes.Font(P.headers[i])
    P.headers[i]:SetTextColor(unpack(Themes.ELEMENT_COLORS[element]))
  end

  for i, data in ipairs(model.rows) do
    local row = P.rows[i] or newRow(i)
    row.who = data.name
    row.frame:SetHeight(rowH)
    row.frame:ClearAllPoints()
    row.frame:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT, -HEAD - (i - 1) * rowH)
    row.name:SetText(data.name)
    Themes.Font(row.name)
    Themes.Font(row.sub)
    if data.addon then row.name:SetTextColor(0, 0.44, 0.87, 1) else row.name:SetTextColor(0.56, 0.53, 0.45, 1) end
    row.sub:SetText(L("GROUP", data.subgroup or 1) .. (data.me and (" · " .. L("YOU")) or "")
      .. (data.addon and "" or (" · " .. L("NO_ADDON_SHORT"))))
    row.mp:SetShown(not data.addon and model.canSend)
    row.mp.label:SetText(P.whispered == data.name and "✓" or "MP")
    local iconY = labels and -(rowH - ICON - 2 - LABEL_H) / 2 or -(rowH - ICON) / 2
    for _, element in ipairs(Data.DISPLAY) do
      local cell, info = row.cells[element], data.cells and data.cells[element]
      cell.icon:SetShown(info ~= nil)
      cell.label:SetShown(info ~= nil and labels)
      if info then
        cell.icon:ClearAllPoints()
        cell.icon:SetPoint("TOP", row.frame, "TOPLEFT", cell.x, iconY)
        cell.icon.state = (info.dup and "dup") or (info.pending and "pending") or nil
        Themes.StyleIcon(cell.icon, element, ICON)
        ns.UI.SetIconSpell(cell.icon, info.id)
        -- Petit badge : le totem encore posé, tant que la consigne n'est pas appliquée.
        local showBadge = info.pending and info.actual and info.actual ~= 0
        cell.badge:SetShown(showBadge and true or false)
        if showBadge then
          ns.UI.SetIconSpell(cell.badge, info.actual)
          cell.icon.tip, cell.icon.tipColor = L("CURRENT_TOTEM", Data.Name(info.actual) or "?"), "warn"
        elseif info.pending then
          cell.icon.tip, cell.icon.tipColor = L("CURRENT_TOTEM", L("EMPTY")), "warn"
        else
          cell.icon.tip = nil
        end
        cell.label:SetText(info.id ~= 0 and shortName(info.id) or (data.addon and L("EMPTY") or "+"))
        Themes.Font(cell.label)
        if info.dup then cell.label:SetTextColor(0.88, 0.35, 0.31, 1) else Themes.Text(cell.label, true) end
      end
    end
    row.frame:Show()
  end
  for i = #model.rows + 1, #P.rows do P.rows[i].frame:Hide() end
  P.empty:SetShown(#model.rows == 0)

  -- Couverture : une icône par totem de buff, une ligne fixe dessous.
  local y = -HEAD - math.max(#model.rows, 1) * rowH - 8
  P.separator:ClearAllPoints()
  P.separator:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT, y + 4)
  P.separator:SetPoint("TOPRIGHT", holder, "TOPLEFT", WIDTH - LEFT, y + 4)
  P.separator:SetVertexColor(unpack(t.flat and t.flat.edge or { 0.5, 0.5, 0.5, 0.4 }))
  local step = (WIDTH - 2 * LEFT) / math.max(#model.line, 1)
  for i, item in ipairs(model.line) do
    local c = P.cover[i]
    if not c then
      c = { icon = Themes.NewIcon(holder) }
      ns.UI.SpellTooltip(c.icon)
      c.label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      c.label:SetPoint("TOP", c.icon, "BOTTOM", 0, -2)
      c.label:SetSize(step - 2, LABEL_H)
      c.label:SetWordWrap(false)
      P.cover[i] = c
    end
    c.icon.state = nil
    Themes.StyleIcon(c.icon, item.element, COVER_ICON)
    ns.UI.SetIconSpell(c.icon, Data.TOTEMS[item.key].id)
    c.icon.tex:SetDesaturated(not item.covered)
    c.icon:SetAlpha(item.covered and 1 or 0.4)
    c.icon:ClearAllPoints()
    c.icon:SetPoint("TOP", holder, "TOPLEFT", LEFT + (i - 0.5) * step, y)
    c.icon.tip, c.icon.tipColor = item.covered and table.concat(item.by, ", ") or nil, "info"
    if #item.by == 0 then
      c.label:SetText("—")
      Themes.Text(c.label, true)
      c.label:SetAlpha(0.6)
    elseif #item.by == 1 then
      c.label:SetText(item.by[1])
      Themes.Text(c.label)
      c.label:SetAlpha(1)
    else
      c.label:SetText(L("N_SHAMANS", #item.by))
      c.label:SetAlpha(1)
      Themes.Font(c.label)
      if model.dupKeys[item.key] then c.label:SetTextColor(0.88, 0.35, 0.31, 1) else Themes.Text(c.label) end
    end
  end
  y = y - COVER_ICON - 2 - LABEL_H - 10

  local buttonW = (WIDTH - 2 * LEFT - 8) / 2
  P.fix:ClearAllPoints()
  P.fix:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT, y)
  P.fix:SetWidth(model.canSend and buttonW or (WIDTH - 2 * LEFT))
  P.send:ClearAllPoints()
  P.send:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT + buttonW + 8, y)
  P.send:SetWidth(buttonW)
  P.send:SetShown(model.canSend)
  y = y - 24 - 6

  P.warn:ClearAllPoints()
  P.warn:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT, y)
  P.warn:SetWidth(WIDTH - 2 * LEFT)
  -- Qui n'a pas encore appliqué la consigne, et pour quels éléments.
  local waiting = {}
  for _, r in ipairs(model.rows) do
    local els = {}
    for _, element in ipairs(Data.DISPLAY) do
      if r.cells and r.cells[element].pending then els[#els + 1] = L("EL_" .. element):lower() end
    end
    if #els > 0 then waiting[#waiting + 1] = r.name .. " (" .. table.concat(els, ", ") .. ")" end
  end
  Themes.Font(P.warn)
  Themes.Font(P.empty)
  if model.duplicates > 0 then
    P.warn:SetText(L("DUP_WARN"))
    P.warn:SetTextColor(0.88, 0.35, 0.31, 1)
  elseif #waiting > 0 and not model.dirty then
    P.warn:SetText(L("PENDING", table.concat(waiting, ", ")))
    P.warn:SetTextColor(0.94, 0.63, 0.13, 1)
  elseif P.sentAt and not model.dirty then
    P.warn:SetText(L("SENT"))
    P.warn:SetTextColor(0.49, 0.81, 0.54, 1)
  else
    P.warn:SetText(L("NO_DUP"))
    P.warn:SetTextColor(0.49, 0.81, 0.54, 1)
  end
  y = y - 14

  P.frame:SetHeight(Themes.Top(P.frame) - y + 10)
end

local function build()
  local frame = Themes.NewWindow("ShammyPowerPanel", "Shammy Power", WIDTH, 300, "HIGH")
  P.frame = frame
  frame.topExtra = 30
  frame.scalable = true
  Themes.StyleFrame(frame)
  local holder = frame.holder
  P.tabs, P.headers, P.cover, P.bottomTabs = {}, {}, {}, {}
  -- Thèmes dessinés : une rangée d'onglets sous la barre de titre, sur toute la largeur.
  local tabW = (WIDTH - 2 * LEFT - 2 * 4) / 3
  for i, set in ipairs(Data.SETS) do
    local tab = Themes.NewButton(frame.body, L("SET_" .. set), tabW, 22, "tab")
    tab:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT + (i - 1) * (tabW + 4), -36)
    tab:SetScript("OnClick", function() P.SetSet(set) end)
    P.tabs[set] = tab
  end
  -- Onglets du jeu sous la fenêtre (thème Forever), si le client a le modèle.
  for i, set in ipairs(Data.SETS) do
    local good, tab = pcall(CreateFrame, "Button", "ShammyPowerPanelTab" .. i, frame, "PanelTabButtonTemplate")
    if not good or not tab then
      Themes.missing.PanelTabButtonTemplate = true
      P.bottomTabs = {}
      break
    end
    tab:SetText(L("SET_" .. set))
    if PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, tab, 0) end
    if i == 1 then
      tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, 2)
    else
      tab:SetPoint("TOPLEFT", P.bottomTabs[i - 1], "TOPRIGHT", 3, 0)
    end
    tab:SetScript("OnClick", function() P.SetSet(set) end)
    P.bottomTabs[i] = tab
  end
  for i, element in ipairs(Data.DISPLAY) do
    local header = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    header:SetPoint("TOP", holder, "TOPLEFT", LEFT + NAME_W + (i - 0.5) * CELL_W, -2)
    header:SetText(L("EL_" .. element))
    P.headers[i] = header
  end
  -- Petit bouton des réglages, en haut à droite.
  -- Dans la colonne des noms de la ligne d'en-tête : ne recouvre ni le titre ni les en-têtes.
  P.gear = Themes.NewButton(holder, L("SETTINGS"), NAME_W - 8, 18, "flat")
  P.gear:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT, 0)
  P.gear:SetScript("OnClick", function() ns.UI.Options.Open() end)
  P.empty = holder:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  P.empty:SetPoint("TOPLEFT", holder, "TOPLEFT", LEFT, -HEAD - 12)
  P.empty:SetText(L("NO_SHAMAN"))
  P.separator = holder:CreateTexture(nil, "ARTWORK")
  P.separator:SetTexture("Interface\\Buttons\\WHITE8x8")
  P.separator:SetHeight(1)
  P.warn = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  P.warn:SetJustifyH("LEFT")
  P.warn:SetWordWrap(false)
  P.fix = Themes.NewButton(holder, L("FIX"), 200, 24)
  P.fix:SetScript("OnClick", P.Auto)
  P.send = Themes.NewButton(holder, L("SEND"), 200, 24)
  P.send:SetScript("OnClick", P.Send)

  P.flyout = CreateFrame("Frame", nil, holder, "BackdropTemplate")
  P.flyout:SetFrameStrata("TOOLTIP")
  P.flyout.items, P.flyout.entries = {}, {}
  Themes.Register(P.flyout)
  P.flyout:Hide()
  frame:SetScript("OnHide", closeFlyout)
end

function P.Toggle()
  if not P.frame then build() end
  if P.frame:IsShown() then
    closeFlyout()
    P.frame:Hide()
  else
    P.sentAt = nil
    P.frame:Show()
    P.Render()
  end
end
ns.Slash("", P.Toggle)

local function refresh() P.Render() end
Comm.OnUpdate(function()
  -- Les choix en cours d'un chaman parti n'ont plus de sens.
  for name in pairs(draft) do
    if not member(name) then draft[name] = nil end
  end
  refresh()
end)
ns.Sets.OnChange(refresh)
Themes.OnChange(refresh)
