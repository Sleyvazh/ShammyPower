local ADDON, ns = ...

-- Écrit la consigne dans les ensembles de totems du jeu.
-- Méthode vérifiée en jeu (sonde, build 71139) : un bouton sécurisé « multispell » cliqué hors combat écrit
-- un emplacement. Un seul clic du joueur suffit pour tout l'ensemble : le bouton Appliquer lance une macro
-- cachée qui clique quatre boutons « multispell » invisibles (ShPwA1…4), un par emplacement à écrire.
local Apply = { set = "elements" }
ns.Apply = Apply
local Data, Sets, Comm, Coverage = ns.Data, ns.Sets, ns.Comm, ns.Coverage

-- Raccourci clavier (Bindings.xml) : Options › Raccourcis › Addons › Shammy Power.
BINDING_HEADER_SHAMMYPOWER = "Shammy Power"
_G["BINDING_NAME_CLICK ShammyPowerApplyButton:LeftButton"] = ns.L("BIND_APPLY")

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

-- Arme les boutons cachés sur ce qu'il reste à écrire, et la macro du bouton Appliquer.
-- Chaque /click est écrit deux fois (appui et relâchement) : le jeu n'en exécute qu'un, selon l'option
-- « agir à l'appui de la touche ».
local function arm()
  local button = Apply.button
  if not button then return end
  local list, lines = pending(Apply.set), {}
  for i, slotButton in ipairs(Apply.slots) do
    local p = list[i]
    if p then
      slotButton.element = p.element
      slotButton:SetAttribute("type", "multispell")
      slotButton:SetAttribute("action", p.slot)
      slotButton:SetAttribute("spell", p.spell)
      local name = slotButton:GetName()
      lines[#lines + 1] = "/click " .. name .. " LeftButton 1"
      lines[#lines + 1] = "/click " .. name
    else
      slotButton.element = nil
      slotButton:SetAttribute("type", nil)
    end
  end
  if #lines > 0 then
    button:SetAttribute("type", "macro")
    button:SetAttribute("macrotext", table.concat(lines, "\n"))
  else
    button:SetAttribute("type", nil)
    button:SetAttribute("macrotext", nil)
  end
end

function Apply.Prepare(set)
  if set then Apply.set = set end
  if Apply.clicking then return end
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

  -- Les quatre boutons cachés qui écrivent chacun un emplacement.
  Apply.slots = {}
  for i = 1, 4 do
    local slotButton = CreateFrame("Button", "ShPwA" .. i, UIParent, "SecureActionButtonTemplate")
    slotButton:RegisterForClicks("AnyUp", "AnyDown")
    slotButton:Hide()
    slotButton:SetScript("PreClick", function(self)
      ns.Log("appliquer %s : emplacement %s, sort %s", tostring(self.element), tostring(self:GetAttribute("action")),
        tostring(self:GetAttribute("spell")))
    end)
    Apply.slots[i] = slotButton
  end

  -- Pendant le clic (et une seconde après), on ne touche plus aux boutons : la macro est en train de les cliquer.
  button:SetScript("PreClick", function() Apply.clicking = true end)
  button:SetScript("PostClick", function()
    if InCombatLockdown() then
      Apply.clicking = nil
      return
    end
    -- Ce que le jeu a vraiment écrit (journal de bord), puis on réarme sur ce qui resterait.
    C_Timer.After(1, function()
      local got = {}
      for _, element in ipairs(Data.ELEMENTS) do got[#got + 1] = tostring(Sets.Read()[Apply.set][element]) end
      ns.Log("apres clic : %s = %s", Apply.set, table.concat(got, ","))
      Apply.clicking = nil
      Apply.Prepare()
    end)
  end)

  local function refresh() Apply.Prepare() end
  Sets.OnChange(refresh)
  Comm.OnUpdate(refresh)
  -- Juste avant le verrouillage de combat : on désarme, pour qu'un clic en combat n'écrive rien.
  ns.On("PLAYER_REGEN_DISABLED", function()
    button:SetAttribute("type", nil)
    for _, slotButton in ipairs(Apply.slots) do
      slotButton.element = nil
      slotButton:SetAttribute("type", nil)
    end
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
