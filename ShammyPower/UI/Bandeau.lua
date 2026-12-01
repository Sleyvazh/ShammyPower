local _, ns = ...

-- Bandeau du chaman : ses quatre totems (la consigne s'il y en a une), la durée restante et le bouton « Appliquer ».
local Data, Sets, Comm, Apply, Themes, L = ns.Data, ns.Sets, ns.Comm, ns.Apply, ns.Themes, ns.L
local B = {}
ns.UI.Bandeau = B

local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local EMPTY = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local PAD, GAP = 8, 4

function ns.UI.SetIconSpell(icon, id)
  icon.spell = (id and id ~= 0) and id or nil
  icon.tex:SetTexture(icon.spell and (Data.Icon(id) or QUESTION) or EMPTY)
end

function ns.UI.SpellTooltip(icon)
  icon:SetScript("OnEnter", function(self)
    if not (GameTooltip and self.spell) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(self.spell) else GameTooltip:SetText(Data.Name(self.spell)) end
    if self.tip then GameTooltip:AddLine(self.tip, 1, 0.3, 0.3) end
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

function B.State()
  local set = Apply.set
  local consigne = Comm.consignes[set]
  local row = consigne and Comm.me and consigne.data[Comm.me]
  local current, missing = Sets.Read()[set], Apply.Missing(set)
  local icons = {}
  for _, element in ipairs(Data.ELEMENTS) do
    local want = row and row[element]
    icons[element] = { id = (want and want ~= 0) and want or current[element], struck = missing[element] or false }
  end
  return { set = set, icons = icons, status = Apply.Status(set), from = row and consigne.from or nil,
    remaining = Apply.Remaining(set) }
end

function B.SetSet(set)
  Apply.Prepare(set)
  B.Refresh()
end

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
  local frame, size = B.frame, ns.db.iconSize
  local width = math.max(PAD * 2 + 4 * size + 3 * GAP, 190)
  frame:SetSize(width, PAD * 2 + 18 + size + 6 + 14 + 26)
  for i, set in ipairs(Data.SETS) do
    local tab = B.tabs[set]
    tab:SetSize((width - 2 * PAD - 2 * GAP) / 3, 16)
    tab:ClearAllPoints()
    tab:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (i - 1) * ((width - 2 * PAD - 2 * GAP) / 3 + GAP), -PAD)
  end
  local left = (width - (4 * size + 3 * GAP)) / 2
  for i, element in ipairs(Data.DISPLAY) do
    local icon = B.icons[element]
    Themes.StyleIcon(icon, element)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", frame, "TOPLEFT", left + (i - 1) * (size + GAP), -PAD - 20)
  end
  B.status:ClearAllPoints()
  B.status:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -PAD - 20 - size - 8)
  B.status:SetWidth(width - 2 * PAD)
  local apply = Apply.button
  apply:SetParent(frame)
  apply:SetSize(width - 2 * PAD, 22)
  apply:ClearAllPoints()
  apply:SetPoint("BOTTOM", frame, "BOTTOM", 0, PAD)
  apply:Show()
end

function B.Refresh()
  if not B.frame then return end
  local state = B.State()
  for _, element in ipairs(Data.DISPLAY) do
    local icon, info = B.icons[element], state.icons[element]
    ns.UI.SetIconSpell(icon, info.id)
    icon.cross:SetShown(info.struck)
    icon.tip = info.struck and L("NOT_LEARNED") or nil
  end
  for _, set in ipairs(Data.SETS) do
    B.tabs[set].selected = set == state.set
    Themes.StyleButton(B.tabs[set])
  end
  B.status:SetText(state.from and L("ST_" .. state.status, state.from) or L("ST_aucune"))
  Themes.Text(B.status, state.status ~= "a_appliquer")
  local apply = Apply.button
  apply.label:SetText(state.remaining > 0 and L("APPLY_N", state.remaining) or L("APPLY"))
  Themes.StyleButton(apply)
  apply:SetAlpha(state.status == "a_appliquer" and 1 or 0.35)
  updateTimers()
end

local function build()
  local frame = CreateFrame("Frame", "ShammyPowerBandeau", UIParent, "BackdropTemplate")
  B.frame = frame
  frame:SetFrameStrata("MEDIUM")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  local saved = ns.db.bandeau
  if type(saved) == "table" and saved.point then
    frame:SetPoint(saved.point, UIParent, saved.point, saved.x or 0, saved.y or 0)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
  end
  -- Déplacement : glisser n'importe où sur le bandeau, hors combat (il porte un bouton sécurisé),
  -- sauf s'il est verrouillé dans les réglages.
  B.moving = false
  local function startMove()
    if ns.db.locked or InCombatLockdown() then return end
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

  B.tabs, B.icons = {}, {}
  for _, set in ipairs(Data.SETS) do
    local tab = Themes.NewButton(frame, L("SET_" .. set), 56, 16)
    tab:SetScript("OnClick", function() B.SetSet(set) end)
    B.Draggable(tab)
    B.tabs[set] = tab
  end
  for _, element in ipairs(Data.DISPLAY) do
    local icon = Themes.NewIcon(frame)
    icon.bar = icon:CreateTexture(nil, "OVERLAY")
    icon.bar:SetTexture("Interface\\Buttons\\WHITE8x8")
    icon.bar:SetVertexColor(unpack(Themes.ELEMENT_COLORS[element]))
    icon.bar:SetHeight(3)
    icon.bar:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -1)
    icon.bar:Hide()
    ns.UI.SpellTooltip(icon)
    B.Draggable(icon)
    B.icons[element] = icon
  end
  B.status = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  B.status:SetJustifyH("LEFT")

  local apply = Apply.button
  apply.bg = apply:CreateTexture(nil, "BACKGROUND")
  apply.bg:SetAllPoints(apply)
  apply.label = apply:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  apply.label:SetPoint("CENTER", apply, "CENTER", 0, 0)
  B.Draggable(apply)

  Themes.Register(frame)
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
    ns.OutOfCombat("bandeau", layout)
    B.Refresh()
  end)
  ns.On("PLAYER_REGEN_ENABLED", B.Refresh)
  ns.On("PLAYER_REGEN_DISABLED", B.Refresh)
  B.Refresh()
end

ns.OnReady(function()
  if ns.isShaman then build() end
end)
