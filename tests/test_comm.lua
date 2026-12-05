local T = {}
local function test(n, f) T[#T + 1] = { n, f } end

local function raid()
  stub.raid({
    { name = "Thrall", class = "SHAMAN", subgroup = 1, rank = 0 },
    { name = "Rehgar", class = "SHAMAN", subgroup = 2, rank = 0 },
    { name = "Drektar", class = "SHAMAN", subgroup = 2, rank = 0 },
    { name = "Flo", class = "DRUID", subgroup = 1, rank = 2 },
    { name = "Garrosh", class = "WARRIOR", subgroup = 1, rank = 0 },
  })
end
local function find(ns, name)
  for _, m in ipairs(ns.Comm.roster) do
    if m.name == name then return m end
  end
end
local SETS = "1|S|16387,10442,10497,10614|0,0,0,0|0,0,0,8177|16387,10442,10408,10497,10614,10627,8177"

test("roster_lists_shamans_only", function()
  raid()
  stub.learn()
  local ns = stub.load()
  eq(#ns.Comm.roster, 3)
  eq(ns.Comm.roster[1].name, "Drektar")
  eq(find(ns, "Drektar").addon, false)
  eq(find(ns, "Rehgar").subgroup, 2)
  eq(find(ns, "Thrall").addon, true, "soi-meme")
  eq(find(ns, "Thrall").known.air.windfury, true)
  eq(find(ns, "Flo"), nil)
end)

test("solo_shaman_sees_himself", function()
  stub.learn()
  stub.actions[136] = { "spell", 10614 }
  local ns = stub.load()
  eq(#ns.Comm.roster, 1)
  eq(ns.Comm.roster[1].sets.elements.air, 10614)
  ns.Comm.SendSets()
  eq(#stub.sent, 0, "rien n'est envoye hors groupe")
end)

test("party_roster", function()
  stub.inGroup = true
  stub.units.party1 = { name = "Rehgar", class = "SHAMAN" }
  stub.units.party2 = { name = "Flo", class = "DRUID", leader = true }
  stub.learn()
  local ns = stub.load()
  eq(#ns.Comm.roster, 2)
  ns.Comm.SendSets()
  eq(stub.lastSent("S").channel, "PARTY")
  eq(ns.Comm.CanSend("Flo"), true, "chef de groupe")
end)

test("sets_roundtrip", function()
  raid()
  stub.learn()
  stub.actions[133] = { "spell", 16387 }
  stub.actions[134] = { "spell", 10442 }
  stub.actions[144] = { "spell", 8177 }
  local ns = stub.load()
  ns.Comm.SendSets()
  local sent = stub.lastSent("S")
  eq(sent.channel, "RAID")
  eq(sent.prefix, "ShammyPower")
  ok(#sent.text <= 255, "message trop long : " .. #sent.text)
  stub.receive("Rehgar", sent.text)
  local r = find(ns, "Rehgar")
  eq(r.addon, true)
  eq(r.sets.elements.fire, 16387)
  eq(r.sets.elements.earth, 10442)
  eq(r.sets.ancetres.fire, 0)
  eq(r.sets.esprits.air, 8177)
  eq(r.known.air.windfury, true)
  eq(r.knownIds.windfury, 10614)
end)

test("sender_with_realm_suffix", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar-Sulfuron", SETS)
  eq(find(ns, "Rehgar").addon, true)
end)

test("own_echo_ignored", function()
  raid()
  stub.learn()
  local ns = stub.load()
  stub.receive("Thrall", SETS)
  eq(find(ns, "Thrall").sets.elements.fire, 0, "mes ensembles viennent du jeu, pas du reseau")
end)

test("garbage_messages_ignored", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", "")
  stub.receive("Rehgar", "1|S|a,b|c")
  stub.receive("Rehgar", "2|S|1,2,3,4|1,2,3,4|1,2,3,4|1")
  stub.receive("Rehgar", "1|C|x|1/1|elements|Thrall|1,2,3,4")
  stub.receive("Rehgar", "1|C|500|1/1|inconnu|Thrall|1,2,3,4")
  stub.fire("CHAT_MSG_ADDON", "AutreAddon", SETS, "RAID", "Rehgar")
  eq(find(ns, "Rehgar").addon, false)
  eq(ns.Comm.consignes.elements, nil)
end)

test("hello_makes_shaman_answer", function()
  raid()
  stub.learn()
  stub.load()
  local before = stub.countSent("S")
  stub.receive("Rehgar", "1|H|0.1.0")
  stub.tick()
  eq(stub.countSent("S"), before + 1)
end)

test("consigne_complete_only", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", "1|C|500|1/3|elements|Thrall|16387,10442,10497,10614")
  stub.receive("Rehgar", "1|C|500|3/3|elements|Drektar|10587,10408,10463,10627")
  eq(ns.Comm.consignes.elements, nil)
  stub.receive("Rehgar", "1|C|500|2/3|elements|Rehgar|10479,8143,10538,10601")
  local c = ns.Comm.consignes.elements
  ok(c, "consigne retenue")
  eq(c.from, "Rehgar")
  eq(c.seq, 500)
  eq(c.data.Thrall.earth, 10442)
  eq(c.data.Drektar.air, 10627)
  eq(ShammyPowerCharDB.consignes.elements.seq, 500, "sauvegardee")
end)

test("consigne_per_set", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|16387,10442,10497,10614")
  stub.receive("Rehgar", "1|C|400|1/1|esprits|Thrall|10479,8143,10538,10601")
  eq(ns.Comm.consignes.elements.seq, 500)
  eq(ns.Comm.consignes.esprits.seq, 400, "chaque ensemble a sa consigne")
end)

test("older_seq_ignored", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", "1|C|200|1/1|elements|Thrall|16387,10442,10497,10614")
  stub.receive("Drektar", "1|C|150|1/1|elements|Thrall|10587,10408,10463,10627")
  eq(ns.Comm.consignes.elements.seq, 200)
  eq(ns.Comm.consignes.elements.data.Thrall.fire, 16387)
  stub.receive("Drektar", "1|C|201|1/1|elements|Thrall|10587,10408,10463,10627")
  eq(ns.Comm.consignes.elements.from, "Drektar", "la plus recente remplace")
end)

test("absurd_seq_rejected", function()
  raid()
  stub.learn()
  local ns = stub.load()
  for _, bad in ipairs({ "99999999999999999999", "1e999", "nan", "inf", "-5", "12.5", "0x10" }) do
    stub.receive("Rehgar", "1|C|" .. bad .. "|1/1|elements|Thrall|16387,10442,10497,10614")
  end
  eq(ns.Comm.consignes.elements, nil, "aucune consigne retenue")
  stub.receive("Rehgar", "1|C|" .. ((stub.now or 1000) + 10 * 86400) * 100 .. "|1/1|elements|Thrall|16387,10442,10497,10614")
  eq(ns.Comm.consignes.elements, nil, "trop loin dans le futur")
  ns.Comm.SendConsigne("elements", { Thrall = { fire = 0, earth = 10408, water = 0, air = 0 } })
  ok(ns.Comm.consignes.elements, "on peut toujours envoyer")
end)

test("highest_reset_when_leaving_group", function()
  raid()
  stub.now = 1000
  local ns = stub.load()
  stub.receive("Rehgar", "1|C|" .. (1000 + 3600) * 100 .. "|1/1|elements|Thrall|16387,10442,10497,10614")
  ok(ns.Comm.consignes.elements)
  stub.inRaid, stub.roster = false, {}
  stub.fire("GROUP_ROSTER_UPDATE")
  raid()
  stub.fire("GROUP_ROSTER_UPDATE")
  stub.receive("Drektar", "1|C|100001|1/1|elements|Thrall|10587,10408,10463,10627")
  eq(ns.Comm.consignes.elements.from, "Drektar", "nouveau groupe : on repart de zero")
end)

test("sender_not_allowed", function()
  raid()
  local ns = stub.load()
  stub.receive("Garrosh", "1|C|500|1/1|elements|Thrall|16387,10442,10497,10614")
  stub.receive("Inconnu", "1|C|600|1/1|elements|Thrall|16387,10442,10497,10614")
  eq(ns.Comm.consignes.elements, nil)
  stub.receive("Flo", "1|C|700|1/1|elements|Thrall|16387,10442,10497,10614")
  eq(ns.Comm.consignes.elements.from, "Flo", "le chef de raid druide peut")
end)

test("leader_druid_can_send", function()
  raid()
  stub.class, stub.name, stub.leader = "DRUID", "Flo", true
  local ns = stub.load()
  eq(ns.isShaman, false)
  eq(ns.Comm.CanSend("player"), true)
  eq(#ns.Comm.roster, 3, "le druide n'est pas dans le tableau")
  ns.Comm.SendConsigne("elements", {
    Thrall = { fire = 16387, earth = 10442, water = 10497, air = 10614 },
    Rehgar = { fire = 10587, earth = 10408, water = 10463, air = 10627 },
  })
  eq(stub.countSent("C"), 2)
  ok(stub.lastSent("C").text:match("^1|C|%d+|2/2|elements|Thrall|16387,10442,10497,10614$"), stub.lastSent("C").text)
  eq(ns.Comm.consignes.elements.from, "Flo", "appliquee chez l'envoyeur aussi")
end)

test("plain_member_cannot_send", function()
  raid()
  stub.class, stub.name = "WARRIOR", "Garrosh"
  local ns = stub.load()
  eq(ns.Comm.CanSend("player"), false)
  ns.Comm.SendConsigne("elements", { Thrall = { fire = 0, earth = 0, water = 0, air = 0 } })
  eq(stub.countSent("C"), 0)
end)

test("new_consigne_beats_any_seen", function()
  raid()
  stub.learn()
  local ns = stub.load()
  stub.receive("Rehgar", "1|C|" .. ((stub.now or 1000) + 3600) * 100 .. "|1/1|elements|Thrall|16387,10442,10497,10614")
  ns.Comm.SendConsigne("elements", { Thrall = { fire = 0, earth = 10408, water = 0, air = 0 } })
  eq(ns.Comm.consignes.elements.from, "Thrall", "horloge en retard : le dernier envoi gagne quand meme")
  ok(ns.Comm.consignes.elements.seq > ((stub.now or 1000) + 3600) * 100)
end)

test("send_waits_combat", function()
  raid()
  stub.learn()
  local ns = stub.load()
  local before = stub.countSent("S")
  stub.combat = true
  ns.Comm.SendSets()
  ns.Comm.SendSets()
  eq(stub.countSent("S"), before)
  stub.combat = false
  stub.fire("PLAYER_REGEN_ENABLED")
  eq(stub.countSent("S"), before + 1, "une seule fois, le dernier etat")
end)

test("blocked_send_retried", function()
  raid()
  stub.learn()
  local ns = stub.load()
  local before = stub.countSent("S")
  stub.sendResult = 9
  ns.Comm.SendSets()
  eq(stub.countSent("S"), before)
  stub.sendResult = 0
  stub.fire("PLAYER_REGEN_ENABLED")
  eq(stub.countSent("S"), before + 1)
end)

test("member_left", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", SETS)
  local n = 0
  ns.Comm.OnUpdate(function() n = n + 1 end)
  table.remove(stub.roster, 2)
  stub.fire("GROUP_ROSTER_UPDATE")
  eq(find(ns, "Rehgar"), nil)
  eq(#ns.Comm.roster, 2)
  ok(n >= 1, "rappel appele")
end)

test("subgroup_change_followed", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", SETS)
  stub.roster[2].subgroup = 5
  stub.fire("GROUP_ROSTER_UPDATE")
  eq(find(ns, "Rehgar").subgroup, 5)
  eq(find(ns, "Rehgar").addon, true, "ses ensembles sont gardes")
end)

test("set_change_resent", function()
  raid()
  stub.learn()
  stub.load()
  local before = stub.countSent("S")
  stub.actions[136] = { "spell", 10627 }
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
  stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")
  stub.tick()
  eq(stub.countSent("S"), before + 1, "regroupe en un envoi")
  ok(stub.lastSent("S").text:find("10627", 1, true))
end)

test("saved_consigne_restored_in_group", function()
  raid()
  ShammyPowerCharDB = { consignes = { elements = { seq = 500, from = "Rehgar", set = "elements", data = {} } } }
  local ns = stub.load()
  stub.tick()
  ok(ns.Comm.consignes.elements, "toujours en raid apres un /reload : gardee")
end)

test("saved_consigne_dropped_when_not_in_group", function()
  ShammyPowerCharDB = { consignes = { elements = { seq = 500, from = "Rehgar", set = "elements", data = {} } } }
  local ns = stub.load()
  stub.tick()
  eq(ns.Comm.consignes.elements, nil)
  eq(ShammyPowerCharDB.consignes.elements, nil)
end)

test("consigne_dropped_on_leaving_group", function()
  raid()
  local ns = stub.load()
  stub.receive("Rehgar", "1|C|500|1/1|elements|Thrall|16387,10442,10497,10614")
  ok(ns.Comm.consignes.elements)
  local n = 0
  ns.Comm.OnUpdate(function() n = n + 1 end)
  stub.inRaid, stub.roster = false, {}
  stub.fire("GROUP_ROSTER_UPDATE")
  eq(ns.Comm.consignes.elements, nil, "effacee en quittant le raid")
  ok(n >= 1)
end)

-- WoW Forever : chaque personnage a un prénom et un nom (« Blue Berline »), que UnitName rend séparément.
local function foreverParty()
  stub.name, stub.surname = "Thrall", "Hellscream"
  stub.inGroup = true
  stub.units.party1 = { name = "Blue", surname = "Berline", class = "SHAMAN" }
  stub.units.party2 = { name = "Teteau", surname = "Carré", class = "SHAMAN" }
end

test("forever_full_names_in_party", function()
  foreverParty()
  stub.learn()
  local ns = stub.load()
  eq(ns.Comm.me, "Thrall Hellscream")
  ok(find(ns, "Blue Berline"), "nom complet du membre")
  ok(find(ns, "Teteau Carré"))
  ok(find(ns, "Thrall Hellscream").addon, "soi-meme, en nom complet")
  eq(find(ns, "Blue"), nil)
end)

test("forever_full_names_in_raid", function()
  stub.name, stub.surname = "Thrall", "Hellscream"
  stub.raid({
    { name = "Thrall", class = "SHAMAN", subgroup = 1, rank = 0 },
    { name = "Blue", class = "SHAMAN", subgroup = 2, rank = 0 },
  })
  stub.units.raid1 = { name = "Thrall", surname = "Hellscream", class = "SHAMAN" }
  stub.units.raid2 = { name = "Blue", surname = "Berline", class = "SHAMAN" }
  stub.learn()
  local ns = stub.load()
  ok(find(ns, "Blue Berline"), "nom complet en raid aussi")
  eq(find(ns, "Blue Berline").subgroup, 2)
  ok(find(ns, "Thrall Hellscream").addon)
end)

test("forever_sender_forms_match_member", function()
  foreverParty()
  local ns = stub.load()
  stub.receive("Blue Berline", SETS)
  eq(find(ns, "Blue Berline").addon, true)
  stub.receive("Teteau Carré-Forever", SETS)
  eq(find(ns, "Teteau Carré").addon, true, "suffixe de royaume")
end)

test("forever_sender_first_name_only", function()
  foreverParty()
  local ns = stub.load()
  stub.receive("Blue", SETS)
  eq(find(ns, "Blue Berline").addon, true, "prenom seul : un seul membre possible")
end)

test("forever_first_name_ambiguous_ignored", function()
  foreverParty()
  stub.units.party3 = { name = "Blue", surname = "Moon", class = "SHAMAN" }
  local ns = stub.load()
  stub.receive("Blue", SETS)
  eq(find(ns, "Blue Berline").addon, false, "deux Blue : on ne devine pas")
  eq(find(ns, "Blue Moon").addon, false)
end)

return T
