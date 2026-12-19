local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

-- Blue Berline a Mana Spring (10497) dans l'eau ; on lui envoie Poison Cleansing (8166).
local BLUE_MS = "1|S|16387,10408,10497,10627|0,0,0,0|0,0,0,0|16387,10587,10479,10438,10442,10408,8143,10497,10463,10538,8166,10614,10627,10601,8177"
local BLUE_PC = "1|S|16387,10408,8166,10627|0,0,0,0|0,0,0,0|16387,10587,10479,10438,10442,10408,8143,10497,10463,10538,8166,10614,10627,10601,8177"

local function setup()
  ShammyPowerDB = { welcomed = true }
  stub.name, stub.surname = "Dominique", "Vivéclair"
  stub.inGroup, stub.leader = true, true
  stub.units.party1 = { name = "Blue", surname = "Berline", class = "SHAMAN" }
  stub.learn()
  stub.actions[134] = { "spell", 10442 }
  local ns = stub.load()
  stub.receive("Blue Berline", BLUE_MS, "PARTY")
  stub.slash("/shammy")
  return ns, ns.UI.Panneau
end

local function rowOf(model, name)
  for _, r in ipairs(model.rows) do if r.name == name then return r end end
end

local function uiRow(P, name)
  for _, r in ipairs(P.rows) do if r.who == name and r.frame:IsShown() then return r end end
end

test("after_send_panel_keeps_assignment", function()
  local ns, P = setup()
  P.Pick("Blue Berline", "water", 8166)
  P.Send()
  local cell = rowOf(P.Model(), "Blue Berline").cells.water
  eq(cell.id, 8166, "le panneau montre ce qui a ete demande")
  eq(cell.actual, 10497, "et garde le totem encore pose")
  eq(cell.pending, true)
end)

test("pending_cell_shows_current_badge", function()
  local ns, P = setup()
  P.Pick("Blue Berline", "water", 8166)
  P.Send()
  local c = uiRow(P, "Blue Berline").cells.water
  eq(c.icon.spell, 8166, "grande icone : le totem demande")
  eq(c.badge:IsShown(), true, "petit badge : le totem encore pose")
  eq(c.badge.spell, 10497)
  ok(c.icon.tip and c.icon.tip:find("Mana", 1, true), "infobulle : totem actuel")
  eq(c.icon.state, "pending")
end)

test("pending_status_names_who", function()
  local ns, P = setup()
  P.Pick("Blue Berline", "water", 8166)
  P.Send()
  local text = P.warn:GetText()
  ok(text:find("Blue Berline", 1, true), "qui n'a pas encore applique")
end)

test("applied_clears_pending", function()
  local ns, P = setup()
  P.Pick("Blue Berline", "water", 8166)
  P.Send()
  stub.receive("Blue Berline", BLUE_PC, "PARTY")
  local cell = rowOf(P.Model(), "Blue Berline").cells.water
  eq(cell.id, 8166)
  eq(cell.pending, false)
  eq(uiRow(P, "Blue Berline").cells.water.badge:IsShown(), false)
end)

test("other_rank_counts_as_applied", function()
  local ns, P = setup()
  -- Consigne en rang 1 (5730, Stoneclaw), le chaman pose son meilleur rang (10428) : c'est appliqué.
  P.Pick("Blue Berline", "earth", 10428)
  P.Send()
  stub.receive("Blue Berline", "1|S|16387,10428,10497,10627|0,0,0,0|0,0,0,0|10428", "PARTY")
  eq(rowOf(P.Model(), "Blue Berline").cells.earth.pending, false)
end)

test("coverage_follows_assignment", function()
  local ns, P = setup()
  P.Pick("Blue Berline", "water", 8166)
  P.Send()
  for _, item in ipairs(P.Model().line) do
    if item.key == "mana_spring" then eq(#item.by, 0, "plus personne ne pose Mana Spring dans le plan") end
    if item.key == "poison_cleansing" then eq(item.by[1], "Blue Berline") end
  end
end)

test("no_assignment_shows_reality", function()
  local ns, P = setup()
  local cell = rowOf(P.Model(), "Blue Berline").cells.water
  eq(cell.id, 10497)
  eq(cell.pending, false)
end)

-- Journal : les clics sur Appliquer sont notés, pour savoir si le jeu écrit vraiment.
test("apply_click_is_logged", function()
  local ns = stub.load()
  local b = ns.Apply.slots[1]
  b.element = "earth"
  b:SetAttribute("action", 134)
  b:SetAttribute("spell", 5730)
  b:GetScript("PreClick")(b)
  local found = false
  for _, line in ipairs(ShammyPowerCharDB.journal or {}) do
    if line:find("appliquer earth", 1, true) and line:find("5730", 1, true) then found = true end
  end
  ok(found, "clic journalise")
end)

return T
