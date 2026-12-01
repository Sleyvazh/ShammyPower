local _, ns = ...

-- Textes : français sur un client frFR, anglais partout ailleurs.
local strings = {
  frFR = {
    HELP = "/shammy sonde : relève ce que le jeu donne sur les totems. /shammy sonde ecrire : bouton d'essai d'écriture.",
    PROBE_DONE = "Sonde enregistrée (%d emplacements lus, %d erreurs). Tape /reload, puis envoie le fichier WTF\\Account\\<compte>\\SavedVariables\\ShammyPower.lua.",
    PROBE_COMBAT = "Pas en combat : sors du combat puis relance la commande.",
    PROBE_NO_SPELL = "Aucun deuxième totem de terre trouvé : le bouton d'essai ne peut pas être créé (la sonde est quand même enregistrée).",
    PROBE_BUTTON = "Essai : mettre « %s » en Terre",
    PROBE_BUTTON_HINT = "Clique sur le bouton au milieu de l'écran (hors combat), puis regarde l'emplacement Terre de ton Appel des éléments.",
    PROBE_WRITE_OK = "Écriture réussie : l'emplacement Terre contient bien le totem voulu. Tape /reload, puis envoie le fichier.",
    PROBE_WRITE_KO = "Écriture sans effet : l'emplacement Terre n'a pas changé. Tape /reload, puis envoie le fichier quand même.",
  },
  enUS = {
    HELP = "/shammy sonde: records what the game exposes about totems. /shammy sonde ecrire: write-test button.",
    PROBE_DONE = "Probe saved (%d slots read, %d errors). Type /reload, then send the file WTF\\Account\\<account>\\SavedVariables\\ShammyPower.lua.",
    PROBE_COMBAT = "Not in combat: leave combat, then run the command again.",
    PROBE_NO_SPELL = "No second earth totem found: the test button can't be created (the probe is saved anyway).",
    PROBE_BUTTON = "Test: put \"%s\" in Earth",
    PROBE_BUTTON_HINT = "Click the button in the middle of the screen (out of combat), then look at the Earth slot of your Call of the Elements.",
    PROBE_WRITE_OK = "Write worked: the Earth slot now holds the requested totem. Type /reload, then send the file.",
    PROBE_WRITE_KO = "Write had no effect: the Earth slot did not change. Type /reload, then send the file anyway.",
  },
}
ns.strings = strings

function ns.L(key, ...)
  local lang = strings[GetLocale()] or strings.enUS
  local text = lang[key] or strings.enUS[key] or key
  if select("#", ...) > 0 then return text:format(...) end
  return text
end
