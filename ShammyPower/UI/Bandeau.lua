local _, ns = ...

-- Bandeau du chaman : ses quatre totems (ensemble actuel), cadre orange quand un totem ne suit pas la consigne,
-- menu à icônes seules pour changer de totem, durée restante et bouton « Appliquer ».
local Data, Sets, Comm, Apply, Themes, L = ns.Data, ns.Sets, ns.Comm, ns.Apply, ns.Themes, ns.L
local B = {}
ns.UI.Bandeau = B

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local EMPTY = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local BASE_PAD, FLY_ICON, TAB_H, TAB_GAP = 9, 34, 22, 4
local TIP_COLORS = { warn = { 0.94, 0.63, 0.13 }, bad = { 1, 0.3, 0.3 }, info = { 0.9, 0.9, 0.9 } }

function ns.UI.SetIconSpell(icon, id)
  icon.spell = (id and id ~= 0) and id or nil
  icon.tex:SetTexture(icon.spell and (Data.Icon(id) or QUESTION) or EMPTY)
end

-- Infobulle du sort de l'icône, plus une ligne icon.tip (couleur icon.tipColor : "warn" ou "bad").
function ns.UI.SpellTooltip(icon)
  icon:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    if not self.spell and not self.tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.spell then
      if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(self.spell) else GameTooltip:SetText(Data.Name(self.spell)) end
    end
    if self.tip then
      local c = TIP_COLORS[self.tipColor or "warn"]
      GameTooltip:AddLine(self.tip, c[1], c[2], c[3])
    end
    GameTooltip:Show()
  end)
  icon:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

-- Secondes restantes du totem posé pour cet élément, ou nil (rien de posé, ou donnée cachée par le jeu).
function B.TimeLeft(element)
  if not GetTotemInfo then return nil end
  local good, have, _, start, duration = pcall(GetTotemInfo, Data.ELEMENT_INDEX[element])
  if not good then return nil end
  if issecretvalue and (issecretvalue(have) or issecretvalue(start) or issecretvalue(duration)) then return nil end
  if not have or type(start) ~= "number" or type(duration) ~= "number" or duration <= 0 then return nil end
  local left = start + duration - GetTime()
  if left <= 0 then return nil end
  return left
end

-- icons[élément] = { id = ensemble actuel, want = totem de la consigne, diff = ne suit pas la consigne, missing = consigne non apprise }
function B.State()
  local set = Apply.set
  local consigne = Comm.consignes[set]
  local row = consigne and Comm.me and consigne.data[Comm.me]
  local current, missing = Sets.Read()[set], Apply.Missing(set)
  local differs = row and ns.Coverage.Differs(current, row) or {}
  local icons = {}
  for _, element in ipairs(Data.ELEMENTS) do
    local want = row and row[element]
    if want == 0 then want = nil end
    icons[element] = { id = current[element], want = want, missing = missing[element] or false,
      diff = (differs[element] and not missing[element]) or false }
  end
  return { set = set, icons = icons, status = Apply.Status(set), from = row and consigne.from or nil,
    remaining = Apply.Remaining(set) }
end

-- Menu à icônes seules ---------------------------------------------------------------
local function closeFlyout()
  if B.flyout and B.flyout:IsShown() and not InCombatLockdown() then B.flyout:Hide() end
  if B.flyout then B.flyout.element = nil end
end

-- Totems connus pour un élément : ids que le client accepte, dans l'ordre de priorité.
local function knownFor(element)
  local list, seen = {}, {}
  for _, key in ipairs(Data.ByElement(element)) do
    local id = Sets.BestRank(key)
    if id then
      list[#list + 1] = id
      seen[key] = true
    end
  end
  for _, id in ipairs(Sets.KnownList()) do
    if not Data.Family(id) then
      local good, accepted = pcall(function()
        for _, other in ipairs({ GetMultiCastTotemSpells(132 + Data.ELEMENT_INDEX[element]) }) do
          if other == id then return true end
        end
      end)
      if good and accepted then list[#list + 1] = id end
    end
  end
  return list
end

function B.OpenFlyout(element)
  if InCombatLockdown() then return ns.Print(L("COMBAT_ONLY")) end
  local fly = B.flyout
  if fly:IsShown() and fly.element == element then return closeFlyout() end
  local state = B.State().icons[element]
  local ids = knownFor(element)
  fly.element, fly.entries = element, {}
  local slot = Data.Slot(Apply.set, element)
  for i, id in ipairs(ids) do
    local item = fly.items[i]
    if not item then
      item = Themes.NewIcon(fly, "ShammyPowerFlyoutItem" .. i, "SecureActionButtonTemplate")
      item:RegisterForClicks("AnyUp", "AnyDown")
      ns.UI.SpellTooltip(item)
      item:SetScript("PostClick", function()
        if InCombatLockdown() then return end
        closeFlyout()
        C_Timer.After(0.2, B.Refresh)
      end)
      fly.items[i] = item
    end
    item:SetAttribute("type", "multispell")
    item:SetAttribute("action", slot)
    item:SetAttribute("spell", id)
    item.state = (Data.Family(id) and Data.Family(id) == Data.Family(state.id)) and "sel" or nil
    Themes.StyleIcon(item, element, FLY_ICON)
    ns.UI.SetIconSpell(item, id)
    item.want:SetShown(state.want ~= nil and Data.Family(id) ~= nil and Data.Family(id) == Data.Family(state.want))
    item:ClearAllPoints()
    item:SetPoint("TOP", fly, "TOP", 0, -4 - (i - 1) * (FLY_ICON + 4))
    item:Show()
    fly.entries[i] = item
  end
  for i = #ids + 1, #fly.items do fly.items[i]:Hide() end
  if #ids == 0 then return closeFlyout() end
  fly:SetSize(FLY_ICON + 8, 8 + #ids * (FLY_ICON + 4) - 4)
  fly:ClearAllPoints()
  -- Accroché au bandeau (pas à l'icône) : une icône redimensionnée ne doit jamais tirer sur un cadre sécurisé.
  local size, gap, pad = Themes.Look("iconSize"), Themes.Gap(), Themes.Pad(BASE_PAD)
  local left = (B.frame:GetWidth() - (4 * size + 3 * gap)) / 2
  local index
  for i, e in ipairs(Data.DISPLAY) do
    if e == element then index = i end
  end
  fly:SetPoint("TOP", B.frame, "TOPLEFT", left + (index - 1) * (size + gap) + size / 2, -pad - TAB_H - 6 - size - 4)
  fly:Show()
end

-- Affichage ---------------------------------------------------------------
local function formatTime(left)
  if left >= 60 then return ("%d:%02d"):format(left / 60, left % 60) end
  return ("%d"):format(left)
end

local function updateTimers()
  local mode = ns.db.timer
  for _, element in ipairs(Data.DISPLAY) do
    local icon = B.icons[element]
    local left = mode ~= "masquee" and B.TimeLeft(element) or nil
    icon.time:SetText(left and mode == "icone" and formatTime(left) or "")
    if left and mode == "barre" then
      icon.bar:SetWidth(math.max(1, icon:GetWidth() * math.min(1, left / 300)))
      icon.bar:Show()
    else
      icon.bar:Hide()
    end
  end
  B.frame:SetAlpha(InCombatLockdown() and 1 or (ns.db.alphaOOC or 1))
end

local function layout()
  local frame = B.frame
  local size, gap, pad = Themes.Look("iconSize"), Themes.Gap(), Themes.Pad(BASE_PAD)
  -- Assez large pour que « Ancestors » / « Ancêtres » tienne dans son onglet.
  local width = math.max(pad * 2 + 4 * size + 3 * gap, 210 + pad * 2)
  frame:SetSize(width, pad * 2 + TAB_H + 6 + size + 8 + 14 + 6 + 22)
  -- Les trois onglets remplissent la largeur : trois parts égales, même écart.
  local stripW = width - 2 * pad
  local tabW = (stripW - 2 * TAB_GAP) / 3
  B.strip:ClearAllPoints()
  B.strip:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -pad)
  B.strip:SetSize(stripW, TAB_H)
  for i, set in ipairs(Data.SETS) do
    local tab = B.tabs[set]
    tab:SetSize(tabW, TAB_H)
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", frame, "TOPLEFT", pad + (i - 1) * (tabW + TAB_GAP), -pad)
  end
  local left = (width - (4 * size + 3 * gap)) / 2
  for i, element in ipairs(Data.DISPLAY) do
    local icon = B.icons[element]
    Themes.StyleIcon(icon, element, size)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", frame, "TOPLEFT", left + (i - 1) * (size + gap), -pad - TAB_H - 6)
  end
  B.status:ClearAllPoints()
  B.status:SetPoint("TOP", frame, "TOP", 0, -pad - TAB_H - 6 - size - 8)
  B.status:SetWidth(width - 2 * pad)
  local apply = Apply.button
  apply:SetParent(B.frame.body)
  apply:SetSize(width - 2 * pad, 22)
  apply:ClearAllPoints()
  apply:SetPoint("BOTTOM", frame, "BOTTOM", 0, pad)
  apply:Show()
end

function B.Refresh()
  if not B.frame then return end
  local state = B.State()
  for _, element in ipairs(Data.DISPLAY) do
    local icon, info = B.icons[element], state.icons[element]
    ns.UI.SetIconSpell(icon, info.id)
    icon.state = info.diff and "diff" or (B.flyout:IsShown() and B.flyout.element == element and "sel") or nil
    Themes.StyleIcon(icon, element)
    if info.missing and info.want then
      icon.tip, icon.tipColor = L("TIP_WANT_MISSING", Data.Name(info.want)), "bad"
    elseif info.diff then
      icon.tip, icon.tipColor = L("TIP_WANT", Data.Name(info.want)), "warn"
    else
      icon.tip = nil
    end
  end
  for _, set in ipairs(Data.SETS) do
    B.tabs[set].selected = set == state.set
    Themes.StyleButton(B.tabs[set])
  end
  local t = Themes.Get()
  B.strip.bg:SetVertexColor(unpack(t.flat and t.flat.bg or { 0, 0, 0, 0.4 }))
  -- Onglets en plaques (Forever, Flare) : pas de bande derrière.
  B.strip.bg:SetShown(not (t.modern or t.flare))
  B.status:SetText(state.from and L("ST_" .. state.status, state.from) or L("ST_aucune"))
  Themes.Text(B.status, state.status ~= "a_appliquer")
  local apply = Apply.button
  apply.label:SetText(state.remaining > 0 and L("APPLY_N", state.remaining) or L("APPLY"))
  Themes.StyleButton(apply)
  apply:SetAlpha(state.status == "a_appliquer" and 1 or 0.4)
  updateTimers()
end

function B.SetSet(set)
  closeFlyout()
  Apply.Prepare(set)
  B.Refresh()
end

local function build()
  local frame = CreateFrame("Frame", "ShammyPowerBandeau", UIParent, "BackdropTemplate")
  B.frame = frame
  -- Au-dessus du suivi de quêtes et des cadres d'unités, sous les fenêtres de l'addon.
  frame:SetFrameStrata("HIGH")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  local saved = ns.db.bandeau
  if type(saved) == "table" and saved.point then
    frame:SetPoint(saved.point, UIParent, saved.point, saved.x or 0, saved.y or 0)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
  end
  Themes.NewPanel(frame)
  local body = frame.body

  -- Déplacement : glisser n'importe où sur le bandeau, hors combat (il porte un bouton sécurisé),
  -- sauf s'il est verrouillé dans les réglages.
  B.moving = false
  local function startMove()
    if ns.db.locked or InCombatLockdown() then return end
    closeFlyout()
    B.moving = true
    frame:StartMoving()
  end
  local function stopMove()
    if not B.moving then return end
    B.moving = false
    frame:StopMovingOrSizing()
    local point, _, _, x, y = frame:GetPoint(1)
    ns.db.bandeau = { point = point, x = x, y = y }
  end
  function B.Draggable(widget)
    widget:RegisterForDrag("LeftButton")
    widget:SetScript("OnDragStart", startMove)
    widget:SetScript("OnDragStop", stopMove)
  end
  B.Draggable(frame)
  if frame.modern then B.Draggable(frame.modern) end

  -- Sélecteur d'ensemble compact.
  B.strip = CreateFrame("Frame", nil, body)
  B.strip.bg = B.strip:CreateTexture(nil, "BACKGROUND")
  B.strip.bg:SetAllPoints(B.strip)
  B.strip.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
  B.tabs, B.icons = {}, {}
  for _, set in ipairs(Data.SETS) do
    local tab = Themes.NewButton(B.strip, L("SET_" .. set), 56, TAB_H, "tab")
    tab:SetScript("OnClick", function() B.SetSet(set) end)
    B.Draggable(tab)
    B.tabs[set] = tab
  end

  for _, element in ipairs(Data.DISPLAY) do
    local icon = Themes.NewIcon(body)
    icon.bar = icon:CreateTexture(nil, "OVERLAY")
    icon.bar:SetTexture("Interface\\Buttons\\WHITE8x8")
    icon.bar:SetVertexColor(unpack(Themes.ELEMENT_COLORS[element]))
    icon.bar:SetHeight(3)
    icon.bar:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -2)
    icon.bar:Hide()
    ns.UI.SpellTooltip(icon)
    icon:SetScript("OnClick", function() B.OpenFlyout(element) end)
    B.Draggable(icon)
    B.icons[element] = icon
  end
  B.status = body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  B.status:SetJustifyH("CENTER")
  B.status:SetWordWrap(false)

  B.flyout = CreateFrame("Frame", "ShammyPowerBandeauFlyout", body, "BackdropTemplate")
  B.flyout:SetFrameStrata("DIALOG")
  B.flyout.items, B.flyout.entries = {}, {}
  B.flyout:Hide()
  Themes.Register(B.flyout)
  B.flyout:SetScript("OnHide", function() B.Refresh() end)

  local apply = Themes.AdoptButton(Apply.button, L("APPLY"), "action")
  B.Draggable(apply)

  ns.OutOfCombat("bandeau", layout)

  local elapsed = 0
  frame:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + (dt or 0)
    if elapsed < 0.25 then return end
    elapsed = 0
    updateTimers()
  end)

  Sets.OnChange(B.Refresh)
  Comm.OnUpdate(B.Refresh)
  Themes.OnChange(function()
    closeFlyout()
    ns.OutOfCombat("bandeau", layout)
    B.Refresh()
  end)
  ns.On("PLAYER_REGEN_ENABLED", B.Refresh)
  -- Juste avant le verrouillage de combat : on ferme le menu (il porte des boutons sécurisés).
  ns.On("PLAYER_REGEN_DISABLED", function()
    closeFlyout()
    B.Refresh()
  end)
  B.Refresh()
end

ns.OnReady(function()
  if ns.isShaman then build() end
end)
