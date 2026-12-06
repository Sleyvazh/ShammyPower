local ADDON, ns = ...

-- Écrit la consigne dans les ensembles de totems du jeu.
-- Méthode vérifiée en jeu (sonde, build 71139) : un bouton sécurisé « multispell » cliqué hors combat.
-- Un clic écrit un emplacement ; le bouton se réarme aussitôt sur le suivant.
local Apply = { set = "elements" }
ns.Apply = Apply
local Data, Sets, Comm, Coverage = ns.Data, ns.Sets, ns.Comm, ns.Coverage

local done = {} -- éléments tout juste écrits, en attendant que le jeu confirme

local function myRow(set)
  local consigne = Comm.consignes[set]
  local row = consigne and Comm.me and consigne.data[Comm.me]
  return row, consigne
end

-- L'id à écrire pour un id de consigne : mon rang de la même famille, ou l'id lui-même si je le connais.
local function target(want)
  local key = Data.Family(want)
  if key then return Sets.BestRank(key) end
  for _, id in ipairs(Sets.KnownList()) do
    if id == want then return id end
  end
  return nil
end

-- Emplacements à écrire : { element, slot, spell }, dans l'ordre du jeu.
local function pending(set)
  local row = myRow(set)
  if not row then return {}, {} end
  local diff = Coverage.Differs(Sets.Read()[set], row)
  local list, missing = {}, {}
  for _, element in ipairs(Data.ELEMENTS) do
    if row[element] and row[element] ~= 0 then
      local spell = target(row[element])
      if not spell then
        missing[element] = true
      elseif diff[element] then
        list[#list + 1] = { element = element, slot = Data.Slot(set, element), spell = spell }
      end
    end
  end
  return list, missing
end

function Apply.Missing(set)
  local _, missing = pending(set)
  return missing
end

function Apply.Remaining(set)
  return #(pending(set))
end

function Apply.Status(set)
  if not ns.isShaman or not myRow(set) then return "aucune" end
  if #(pending(set)) == 0 then return "appliquee" end
  if InCombatLockdown() then return "combat" end
  return "a_appliquer"
end

local function arm()
  local button = Apply.button
  if not button then return end
  local nextOne
  for _, p in ipairs(pending(Apply.set)) do
    if not done[p.element] then
      nextOne = p
      break
    end
  end
  if nextOne then
    button.element = nextOne.element
    button:SetAttribute("type", "multispell")
    button:SetAttribute("action", nextOne.slot)
    button:SetAttribute("spell", nextOne.spell)
  else
    button.element = nil
    button:SetAttribute("type", nil)
  end
end

function Apply.Prepare(set)
  if set then Apply.set = set end
  ns.OutOfCombat("apply", arm)
end

if ns.isShaman then
  -- Bouton rouge du jeu si le client a le modèle, bouton nu sinon (le thème le dessine).
  local good, button = pcall(CreateFrame, "Button", "ShammyPowerApplyButton", UIParent,
    "SecureActionButtonTemplate, UIPanelButtonTemplate, BackdropTemplate")
  if not good or not button then
    button = CreateFrame("Button", "ShammyPowerApplyButton", UIParent, "SecureActionButtonTemplate, BackdropTemplate")
  end
  button:RegisterForClicks("AnyUp", "AnyDown")
  button:Hide()
  Apply.button = button

  -- L'élément visé est noté avant le clic : le jeu peut réarmer le bouton pendant le clic.
  button:SetScript("PreClick", function(self)
    self.clicked = self.element
    self.clickedSlot = self:GetAttribute("action")
    ns.Log("appliquer %s : emplacement %s, sort %s, type %s", tostring(self.element), tostring(self.clickedSlot),
      tostring(self:GetAttribute("spell")), tostring(self:GetAttribute("type")))
  end)
  button:SetScript("PostClick", function(self)
    if InCombatLockdown() then return end
    if self.clicked then done[self.clicked] = true end
    local slot = self.clickedSlot
    self.clicked, self.clickedSlot = nil, nil
    arm()
    C_Timer.After(1, function()
      -- Ce que le jeu a vraiment écrit (journal de bord).
      if slot and GetActionInfo then
        local good, kind, spell = pcall(GetActionInfo, slot)
        ns.Log("apres clic : emplacement %s = %s %s", tostring(slot), tostring(good and kind), tostring(good and spell))
      end
      done = {}
      Apply.Prepare()
    end)
  end)

  local function refresh()
    done = {}
    Apply.Prepare()
  end
  Sets.OnChange(refresh)
  Comm.OnUpdate(refresh)
  -- Juste avant le verrouillage de combat : on désarme, pour qu'un clic en combat n'écrive rien.
  ns.On("PLAYER_REGEN_DISABLED", function()
    button.element = nil
    button:SetAttribute("type", nil)
  end)
  ns.On("PLAYER_REGEN_ENABLED", refresh)
end

-- Essai « un seul clic » (/shammy essai) : écrit tous les emplacements d'un coup, sans bouton sécurisé.
-- Le résultat est noté dans ShammyPowerDB.essai pour savoir si le client l'accepte.
local blocked = false
local function onBlocked(addon, what)
  if addon == ADDON then
    blocked = true
    ns.Log("action bloquee par le jeu : %s", tostring(what))
  end
end
ns.On("ADDON_ACTION_FORBIDDEN", onBlocked)
ns.On("ADDON_ACTION_BLOCKED", onBlocked)

ns.Slash("essai", function()
  if not ns.isShaman then return end
  if InCombatLockdown() then return ns.Print(ns.L("PROBE_COMBAT")) end
  if type(SetMultiCastSpell) ~= "function" then return ns.Print(ns.L("TRIAL_NO_API")) end
  local list = pending(Apply.set)
  if #list == 0 then return ns.Print(ns.L("TRIAL_NOTHING")) end
  blocked = false
  for _, p in ipairs(list) do pcall(SetMultiCastSpell, p.slot, p.spell) end
  C_Timer.After(0.5, function()
    local remaining = Apply.Remaining(Apply.set)
    ns.db.essai = { at = time(), tried = #list, remaining = remaining, blocked = blocked }
    ns.Print(ns.L(remaining == 0 and not blocked and "TRIAL_OK" or "TRIAL_KO", #list - remaining, #list))
  end)
end)
