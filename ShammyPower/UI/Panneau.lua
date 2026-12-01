local _, ns = ...

-- Panneau de répartition : une ligne par chaman, une icône par élément, doublons en rouge,
-- menu des totems sous l'icône cliquée, totems de buff posés avec le nom de qui les pose.
local Data, Comm, Coverage, Themes, L = ns.Data, ns.Comm, ns.Coverage, ns.Themes, ns.L
local P = { set = "elements", rows = {} }
ns.UI.Panneau = P

local CALL_SPELL = { elements = 66842, ancetres = 66843, esprits = 66844 }
local WIDTH, LEFT, NAME_W, CELL_W, ICON, ROW_H, TOP = 540, 14, 150, 92, 36, 68, -64
local COVER_ICON = 30

local draft = {} -- draft[nom][élément] = id choisi dans le panneau, pas encore envoyé

local function member(name)
  for _, m in ipairs(Comm.roster) do
    if m.name == name then return m end
  end
end

-- Le groupe tel que le panneau l'affiche : ensembles réels, remplacés par les choix en cours.
local function virtual()
  local list = {}
  for _, m in ipairs(Comm.roster) do
    local v = { name = m.name, subgroup = m.subgroup, addon = m.addon, known = m.known, knownIds = m.knownIds }
    if m.sets and m.sets[P.set] then
      local row = {}
      for _, element in ipairs(Data.ELEMENTS) do
        row[element] = (draft[m.name] and draft[m.name][element]) or m.sets[P.set][element] or 0
      end
      v.sets = { [P.set] = row }
    end
    list[#list + 1] = v
  end
  return list
end

function P.Model()
  local set, list = P.set, virtual()
  local dup = {}
  local duplicates = Coverage.Duplicates(list, set)
  for _, d in ipairs(duplicates) do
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
      local actual = Comm.roster[i].sets[set]
      local diff = (not dirty and consigne and consigne.data[v.name]) and Coverage.Differs(actual, consigne.data[v.name]) or {}
      row.cells = {}
      for _, element in ipairs(Data.ELEMENTS) do
        row.cells[element] = { id = v.sets[set][element], dup = (dup[v.name] and dup[v.name][element]) or false,
          differs = diff[element] or false }
      end
    end
    rows[#rows + 1] = row
  end
  return { set = set, rows = rows, line = Coverage.Line(list, set), duplicates = #duplicates, dirty = dirty,
    canSend = Comm.CanSend("player"), from = consigne and consigne.from or nil }
end

-- Totems que ce chaman connaît pour cet élément : { id, key, taken, current }, par ordre de priorité.
function P.Choices(name, element)
  local out, list = {}, virtual()
  local who
  for _, v in ipairs(list) do
    if v.name == name then who = v end
  end
  if not (who and who.sets and who.known and who.known[element]) then return out end
  local currentKey = Data.Family(who.sets[P.set][element])
  for _, key in ipairs(Data.ByElement(element)) do
    if who.known[element][key] and who.knownIds[key] then
      local taken = false
      for _, other in ipairs(list) do
        if other ~= who and other.sets and Data.Family(other.sets[P.set][element]) == key
          and (Data.TOTEMS[key].raid or other.subgroup == who.subgroup) then
          taken = true
        end
      end
      out[#out + 1] = { id = who.knownIds[key], key = key, taken = taken, current = key == currentKey }
    end
  end
  return out
end

function P.Pick(name, element, id)
  local m = member(name)
  if not (m and m.sets) then return end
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

function P.Send()
  if not Comm.CanSend("player") then return false end
  local data = {}
  for _, v in ipairs(virtual()) do
    if v.addon and v.sets then data[v.name] = v.sets[P.set] end
  end
  if next(data) == nil then return false end
  if not Comm.SendConsigne(P.set, data) then return false end
  draft = {}
  P.sentAt = true
  P.Render()
  return true
end

function P.SetSet(set)
  P.set = set
  draft = {}
  P.Render()
end

-- Affichage ---------------------------------------------------------------
local function closeFlyout()
  if P.flyout then
    P.flyout:Hide()
    P.flyout.entries = {}
  end
end

local function openFlyout(name, element, anchor, alignRight)
  local fly = P.flyout
  if fly:IsShown() and fly.name == name and fly.element == element then return closeFlyout() end
  fly.name, fly.element, fly.entries = name, element, {}
  local choices = P.Choices(name, element)
  if #choices == 0 then return closeFlyout() end
  for i, choice in ipairs(choices) do
    local item = fly.items[i]
    if not item then
      item = CreateFrame("Button", nil, fly)
      item:SetSize(196, 28)
      item.icon = Themes.NewIcon(item)
      item.icon:SetPoint("LEFT", item, "LEFT", 2, 0)
      item.icon:EnableMouse(false)
      item.text = item:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      item.text:SetPoint("LEFT", item.icon, "RIGHT", 6, 0)
      item.text:SetJustifyH("LEFT")
      local highlight = item:CreateTexture(nil, "HIGHLIGHT")
      highlight:SetAllPoints(item)
      highlight:SetTexture("Interface\\Buttons\\WHITE8x8")
      highlight:SetVertexColor(1, 1, 1, 0.12)
      fly.items[i] = item
    end
    item:ClearAllPoints()
    item:SetPoint("TOPLEFT", fly, "TOPLEFT", 4, -4 - (i - 1) * 28)
    item.icon.state = choice.current and "sel" or nil
    Themes.StyleIcon(item.icon, element, 24)
    ns.UI.SetIconSpell(item.icon, choice.id)
    item.text:SetText(Data.Name(choice.id) .. (choice.taken and ("  |cffe24b4a" .. L("TAKEN") .. "|r") or ""))
    item:SetScript("OnClick", function()
      closeFlyout()
      P.Pick(name, element, choice.id)
    end)
    item:Show()
    fly.entries[i] = item
  end
  for i = #choices + 1, #fly.items do fly.items[i]:Hide() end
  fly:SetSize(204, 8 + #choices * 28)
  fly:ClearAllPoints()
  if alignRight then
    fly:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
  else
    fly:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  end
  Themes.StyleFrame(fly)
  fly:Show()
end

local function newRow(index)
  local frame = P.frame
  local row = { frame = CreateFrame("Frame", nil, frame), cells = {} }
  row.frame:SetSize(WIDTH - 2 * LEFT, ROW_H)
  row.frame:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, TOP - (index - 1) * ROW_H)
  row.name = row.frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  row.name:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 0, -8)
  row.sub = row.frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  row.sub:SetPoint("TOPLEFT", row.frame, "TOPLEFT", 0, -24)
  row.noAddon = row.frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  row.noAddon:SetPoint("LEFT", row.frame, "LEFT", NAME_W + 8, 0)
  row.noAddon:SetText(L("NO_ADDON"))
  for i, element in ipairs(Data.DISPLAY) do
    local cell = { icon = Themes.NewIcon(row.frame) }
    cell.icon:SetPoint("TOP", row.frame, "TOPLEFT", NAME_W + (i - 0.5) * CELL_W, -2)
    ns.UI.SpellTooltip(cell.icon)
    cell.label = row.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cell.label:SetPoint("TOP", cell.icon, "BOTTOM", 0, -2)
    cell.label:SetWidth(CELL_W - 4)
    cell.label:SetHeight(24)
    cell.label:SetJustifyV("TOP")
    cell.icon:SetScript("OnClick", function(self) openFlyout(row.who, element, self, i > 2) end)
    row.cells[element] = cell
  end
  P.rows[index] = row
  return row
end

local function shortName(id)
  local name = Data.Name(id) or ""
  return (name:gsub("^Totem d[e'u]s? ?", ""):gsub(" Totem$", ""):gsub("^%l", string.upper))
end

function P.Render()
  if not (P.frame and P.frame:IsShown()) then return end
  closeFlyout()
  local model = P.Model()
  local call = Data.Name(CALL_SPELL[model.set])
  if not call or call == tostring(CALL_SPELL[model.set]) then call = L("SET_" .. model.set) end
  P.frame.title:SetText("Shammy Power · " .. call)
  for _, set in ipairs(Data.SETS) do
    P.tabs[set].selected = set == model.set
    Themes.StyleButton(P.tabs[set])
  end
  Themes.Text(P.tip, true)
  for i, element in ipairs(Data.DISPLAY) do
    P.headers[i]:SetTextColor(unpack(Themes.ELEMENT_COLORS[element]))
  end

  for i, data in ipairs(model.rows) do
    local row = P.rows[i] or newRow(i)
    row.who = data.name
    row.name:SetText(data.name)
    row.name:SetTextColor(0, 0.44, 0.87, 1)
    row.sub:SetText(L("GROUP", data.subgroup or 1) .. (data.me and (" · " .. L("YOU")) or ""))
    row.noAddon:SetShown(not data.cells)
    for _, element in ipairs(Data.DISPLAY) do
      local cell, info = row.cells[element], data.cells and data.cells[element]
      cell.icon:SetShown(info ~= nil)
      cell.label:SetShown(info ~= nil)
      if info then
        cell.icon.state = (info.dup and "dup") or (info.differs and "diff") or nil
        Themes.StyleIcon(cell.icon, element, ICON)
        ns.UI.SetIconSpell(cell.icon, info.id)
        cell.label:SetText(info.id ~= 0 and shortName(info.id) or L("EMPTY"))
        if info.dup then cell.label:SetTextColor(0.89, 0.29, 0.29, 1) else Themes.Text(cell.label, true) end
      end
    end
    row.frame:Show()
  end
  for i = #model.rows + 1, #P.rows do P.rows[i].frame:Hide() end
  P.empty:SetShown(#model.rows == 0)

  local y = TOP - math.max(#model.rows, 1) * ROW_H - 6
  P.coverTitle:ClearAllPoints()
  P.coverTitle:SetPoint("TOPLEFT", P.frame, "TOPLEFT", LEFT, y)
  Themes.Text(P.coverTitle, true)
  y = y - 18
  local step = (WIDTH - 2 * LEFT) / math.max(#model.line, 1)
  local lines = 1
  for i, item in ipairs(model.line) do
    local c = P.cover[i]
    if not c then
      c = { icon = Themes.NewIcon(P.frame) }
      ns.UI.SpellTooltip(c.icon)
      c.label = P.frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      c.label:SetPoint("TOP", c.icon, "BOTTOM", 0, -2)
      c.label:SetWidth(step - 2)
      c.label:SetJustifyV("TOP")
      P.cover[i] = c
    end
    c.icon.state = nil
    Themes.StyleIcon(c.icon, item.element, COVER_ICON)
    ns.UI.SetIconSpell(c.icon, Data.TOTEMS[item.key].id)
    c.icon.tex:SetDesaturated(not item.covered)
    c.icon:SetAlpha(item.covered and 1 or 0.35)
    c.icon:ClearAllPoints()
    c.icon:SetPoint("TOP", P.frame, "TOPLEFT", LEFT + (i - 0.5) * step, y)
    c.label:SetText(item.covered and table.concat(item.by, "\n") or L("NOBODY"))
    Themes.Text(c.label, not item.covered)
    lines = math.max(lines, #item.by)
  end
  y = y - COVER_ICON - 6 - lines * 12 - 6

  P.warn:ClearAllPoints()
  P.warn:SetPoint("TOPLEFT", P.frame, "TOPLEFT", LEFT, y)
  if model.duplicates > 0 then
    P.warn:SetText(L("DUP_WARN"))
    P.warn:SetTextColor(0.89, 0.29, 0.29, 1)
  else
    local hasDiff = false
    for _, r in ipairs(model.rows) do
      for _, cell in pairs(r.cells or {}) do
        if cell.differs then hasDiff = true end
      end
    end
    if hasDiff then
      P.warn:SetText(L("DIFF_HINT", model.from))
      P.warn:SetTextColor(0.94, 0.62, 0.15, 1)
    else
      P.warn:SetText(L("NO_DUP"))
      P.warn:SetTextColor(0.49, 0.81, 0.54, 1)
    end
  end
  y = y - 22

  P.fix:ClearAllPoints()
  P.fix:SetPoint("TOPLEFT", P.frame, "TOPLEFT", LEFT, y)
  P.send:ClearAllPoints()
  P.send:SetPoint("LEFT", P.fix, "RIGHT", 8, 0)
  P.send:SetShown(model.canSend)
  P.sent:SetText(P.sentAt and not model.dirty and L("SENT") or "")
  Themes.Text(P.sent, true)
  P.frame:SetHeight(-y + 24 + 14)
end

local function build()
  local frame = Themes.NewWindow("ShammyPowerPanel", "Shammy Power", WIDTH, 300)
  P.frame = frame
  P.tabs, P.headers, P.cover = {}, {}, {}
  for i, set in ipairs(Data.SETS) do
    local tab = Themes.NewButton(frame, L("SET_" .. set), 76, 18)
    tab:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -34 - (3 - i) * 80, -10)
    tab:SetScript("OnClick", function() P.SetSet(set) end)
    P.tabs[set] = tab
  end
  P.tip = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  P.tip:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -44)
  P.tip:SetWidth(NAME_W)
  P.tip:SetJustifyH("LEFT")
  P.tip:SetText(L("PANEL_TIP"))
  for i, element in ipairs(Data.DISPLAY) do
    local header = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    header:SetPoint("TOP", frame, "TOPLEFT", LEFT + NAME_W + (i - 0.5) * CELL_W, -46)
    header:SetText(L("EL_" .. element))
    P.headers[i] = header
  end
  P.empty = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  P.empty:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, TOP - 20)
  P.empty:SetText(L("NO_SHAMAN"))
  P.coverTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  P.coverTitle:SetText(L("COVERAGE"))
  P.warn = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  P.fix = Themes.NewButton(frame, L("FIX"), 170, 24)
  P.fix:SetScript("OnClick", P.Auto)
  P.send = Themes.NewButton(frame, L("SEND"), 170, 24)
  P.send:SetScript("OnClick", P.Send)
  P.sent = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  P.sent:SetPoint("LEFT", P.send, "RIGHT", 10, 0)

  P.flyout = CreateFrame("Frame", nil, frame, "BackdropTemplate")
  P.flyout:SetFrameStrata("TOOLTIP")
  P.flyout.items, P.flyout.entries = {}, {}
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
