# Shammy Power : plan de construction

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal :** un addon WoW Forever qui partage les ensembles de totems des chamans d'un groupe ou d'un raid, signale les doublons, montre la couverture, envoie des consignes et les écrit en un clic dans la barre de totems du jeu.

**Architecture :** des fichiers Lua qui partagent la table privée `ns` de l'addon. Une couche « données » sans interface (`Data`, `Sets`, `Coverage`, `Comm`) testée hors jeu, une couche « action » (`Apply`, bouton sécurisé), et une couche d'interface (`Themes`, `Bandeau`, `Panneau`, `Options`). Les tests tournent hors jeu dans Lua 5.1 (lupa) sur un faux client WoW. La tâche 1 est une sonde en jeu : elle confirme l'API de Forever avant d'écrire le reste.

**Tech Stack :** Lua 5.1 (WoW Forever, interface 16001), Python 3 + lupa pour les tests.

**Spec :** `claude/shammy-power-design.md` (projet « WoW shit »)

## Global Constraints

- Dossier, id et nom du `.toc` : `ShammyPower`. Variables enregistrées : `ShammyPowerDB` (par compte : thème et réglages) et `ShammyPowerCharDB` (par personnage : dernière consigne reçue).
- `.toc` : `## Interface: 16001`, `## Title: Shammy Power`, `## OptionalDeps: EllesmereUI`, `## SavedVariables: ShammyPowerDB`, `## SavedVariablesPerCharacter: ShammyPowerCharDB`.
- Préfixe des messages d'addon : `ShammyPower`. Commande : `/shammy` (jamais `/sp`, pris par ShamanPlan).
- Emplacements de la barre de totems : `133-136` Appel des éléments, `137-140` Appel des ancêtres, `141-144` Appel des esprits ; dans chaque ensemble l'ordre du jeu est **Feu, Terre, Eau, Air**. Ordre d'affichage : **Terre, Feu, Eau, Air**.
- Aucun appel protégé en combat. L'écriture dans les ensembles passe uniquement par des boutons sécurisés `type = "multispell"` déclenchés par un clic du joueur hors combat.
- Rien n'est deviné : une donnée absente (chaman sans addon, totem non appris, info cachée par Forever) s'affiche comme telle.
- Textes en français (client frFR) avec repli en anglais. Français grammaticalement correct.
- **Toute tâche qui touche l'interface commence par une maquette montrée à Flo, et attend son accord** (demande de Flo du 01/12).
- Thèmes : `forever`, `epure`, `elementaire`, `ellesmere`. Réglages par défaut : `theme = "forever"`, `accent = "c9a227"`, `iconSize = 38`, `alphaOOC = 1`, `border = "carree"` (`carree` / `rognee` / `ronde`), `timer = "icone"` (`icone` / `barre` / `masquee`).

## Review Focus

1. **Chef de raid ou assistant non chaman** (Flo est druide) : l'addon se charge en mode « panneau seul » (pas de bandeau, pas de bouton Appliquer), peut ouvrir le tableau, répartir et envoyer une consigne (tests en tâches 4 et 7).
2. **Totem de la consigne que le chaman n'a pas appris** (bas niveau, sort manquant) : icône barrée dans le bandeau, « Appliquer » saute cet emplacement sans erreur, « Répartir automatiquement » ne le donne jamais (tests en tâches 3 et 5).
3. **Clic sur « Appliquer » en combat, ou connexion / `/reload` en combat** : rien n'est écrit, aucune erreur « action bloquée », le bandeau affiche « hors combat seulement » (test en tâche 5).
4. **Consigne reçue en morceaux, dans le désordre, ou consigne plus ancienne arrivée après une plus récente** : seule la plus récente complète s'applique (test en tâche 4).
5. **Chaman qui quitte le groupe ou change de sous-groupe** : il disparaît du tableau et les doublons sont recalculés, sans erreur (tests en tâches 3 et 4).

---

### Task 1 : socle, faux client et sonde en jeu

**Files:**
- Create: `ShammyPower/ShammyPower.toc`, `ShammyPower/Locale.lua`, `ShammyPower/Core.lua`, `ShammyPower/Probe.lua`
- Create: `tests/run.py`, `tests/wowstub.lua`, `tests/test_core.lua`

**Interfaces:**
- Produces (dans `ns`) :
  - `ns.db`, `ns.chardb` : variables enregistrées complétées des valeurs par défaut (ne suppriment rien).
  - `ns.isShaman` : `select(2, UnitClass("player")) == "SHAMAN"`.
  - `ns.OutOfCombat(key, fn)` : tout de suite hors combat, sinon gardé (dernier par `key`) jusqu'à `PLAYER_REGEN_ENABLED`.
  - `ns.OnReady(fn)` : appelée à `PLAYER_LOGIN`.
  - `ns.On(event, fn)` : abonnement à un événement (plusieurs abonnés possibles).
  - `ns.L(key, ...)` : texte localisé.
  - `ns.Print(msg)` : chat, préfixé « Shammy Power : ».
  - `ns.Slash(sub, fn)` : sous-commande de `/shammy`.
- Faux client (`tests/wowstub.lua`) : mêmes bases que pour l'addon de bijoux (`CreateFrame`, `hooksecurefunc`, `InCombatLockdown` piloté par `stub.combat`, `C_Timer` à la main, `GetLocale`, `DEFAULT_CHAT_FRAME.messages`, `stub.fire`, `stub.protectedCalls`) plus : `UnitClass`, `UnitName`, `GetActionInfo(slot)` sur `stub.actions[slot]`, `GetMultiCastTotemSpells(slot)` sur `stub.known[slot]`, `GetTotemInfo(i)` sur `stub.totems[i]`, `C_Spell.GetSpellTexture` / `C_Spell.GetSpellName` sur `stub.spells[id]`, `IsInRaid`, `IsInGroup`, `GetNumGroupMembers`, `GetRaidRosterInfo(i)` sur `stub.roster`, `UnitIsGroupLeader`, `UnitIsGroupAssistant`, `C_ChatInfo.RegisterAddonMessagePrefix`, `C_ChatInfo.SendAddonMessage` (envois rangés dans `stub.sent`, renvoie le résultat de `stub.sendResult`, défaut 0), `SecureActionButtonTemplate` (attributs lisibles, `stub.click(button)` exécute `SetMultiCastSpell` simulé si hors combat, sinon l'ajoute à `protectedCalls`).
- `tests/run.py` : identique à l'addon de bijoux, avec `...` = `("ShammyPower", ns)` et les fichiers du `.toc` dans l'ordre.

Sonde (`/shammy sonde`, retirée de la version publiée mais gardée dans le dépôt) : affiche pour chaque emplacement 133-144 le sort présent (id, nom, id d'icône), pour chaque élément (133-136) la liste des sorts de `GetMultiCastTotemSpells` (id, nom, icône), les 4 `GetTotemInfo`, et l'existence de `SetMultiCastSpell`, `GetMultiCastTotemSpells`, `C_ChatInfo.SendAddonMessage`, `C_ChatInfo.InChatMessagingLockdown`. Elle crée aussi un bouton de test (`/shammy sonde ecrire`) : bouton sécurisé `multispell` qui écrit dans l'emplacement 134 (Terre, Éléments) le deuxième totem de terre connu, à cliquer en jeu. Tout est écrit dans `ShammyPowerDB.sonde` pour que Flo copie le fichier.

- [ ] **Step 1 : écrire les tests** `tests/test_core.lua` :
  - `defaults_filled` : DB vide → `theme == "forever"`, `iconSize == 38`, `border == "carree"`, `timer == "icone"` ; une clé inconnue reste.
  - `shaman_flag` : `UnitClass` = `"DRUID"` → `ns.isShaman == false`.
  - `out_of_combat_queue` : combat, deux `OutOfCombat("a", …)` → rien ; `PLAYER_REGEN_ENABLED` → seule la 2e, une fois.
  - `probe_records` : `stub.actions[134] = {"spell", 8075}`, `stub.known[134] = {8075, 8071}` → `/shammy sonde` remplit `ShammyPowerDB.sonde.slots[134].id == 8075` et `#ShammyPowerDB.sonde.known[134] == 2`.
- [ ] **Step 2 :** `python3 tests/run.py` → échec.
- [ ] **Step 3 :** écrire `.toc` (fichiers dans l'ordre `Locale.lua`, `Core.lua`, `Data.lua`, `Sets.lua`, `Coverage.lua`, `Comm.lua`, `Apply.lua`, `Themes.lua`, `UI\Bandeau.lua`, `UI\Panneau.lua`, `UI\Options.lua`, `Probe.lua` ; ceux qui n'existent pas encore sont vides), `Locale.lua`, `Core.lua`, `Probe.lua`.
- [ ] **Step 4 :** `python3 tests/run.py` → tout passe.
- [ ] **Step 5 :** `git init`, commit « socle, faux client et sonde ».
- [ ] **Step 6 (porte) :** zip `ShammyPower-sonde.zip` livré à Flo. Il lance `/shammy sonde` sur un chaman (idéalement 60, sinon le plus haut), clique le bouton d'écriture hors combat et regarde si son Appel des éléments a changé, puis renvoie `WTF\Account\<compte>\SavedVariables\ShammyPower.lua`. **On ne passe pas à la tâche 2 sans ce retour.** Si l'écriture ne marche pas, on revient vers Flo avant de continuer (le bouton Appliquer de la spec en dépend).

### Task 2 : catalogue des totems et lecture des ensembles

**Files:**
- Create: `ShammyPower/Data.lua`, `ShammyPower/Sets.lua`, `tests/test_sets.lua`

**Interfaces:**
- Consumes : `ns.On`, `ns.OnReady`.
- Produces :
  - `ns.Data.ELEMENTS = {"fire","earth","water","air"}` (ordre du jeu), `ns.Data.DISPLAY = {"earth","fire","water","air"}`, `ns.Data.SETS = {"elements","ancetres","esprits"}`, `ns.Data.Slot(set, element) -> number` (ex. `Slot("elements","earth") == 134`).
  - `ns.Data.Family(spellID) -> key|nil` : famille du totem indépendante du rang (`"windfury"`, `"strength_of_earth"`…), construite depuis la sonde. Clé = identifiant d'icône de la sonde (même icône pour tous les rangs), table `ns.Data.BY_ICON[iconID] = key`.
  - `ns.Data.TOTEMS[key] = { element, raid = bool, ligne = bool, priority = n }` : `raid` = touche tout le raid sur Forever (Force de la terre, Grâce aérienne, Furie-des-vents, Langue de feu, totems de résistance, d'après la spec ; la liste exacte vient de la sonde et des infobulles relevées par Flo), `ligne` = figure dans la ligne de couverture, `priority` = ordre de « Répartir automatiquement » dans l'élément (1 = d'abord).
  - `ns.Sets.Read() -> { elements = {fire=id|0, earth=…, water=…, air=…}, ancetres = …, esprits = … }`.
  - `ns.Sets.Known() -> { fire = {key=true,…}, earth = …, water = …, air = … }` (familles connues, depuis `GetMultiCastTotemSpells`), et `ns.Sets.BestRank(key) -> spellID|nil` (le rang le plus haut connu).
  - Rappel `ns.Sets.OnChange(fn)` déclenché sur `UPDATE_MULTI_CAST_ACTIONBAR`, `SPELLS_CHANGED`, `PLAYER_LOGIN`.

Valeurs de `TOTEMS` : ordre de priorité proposé (à corriger avec la sonde) — Terre : Force de la terre, Peau de pierre, Séisme, Lien terrestre ; Feu : Langue de feu, Magma, Incendiaire, Résistance au givre ; Eau : Fontaine de mana, Guérisseur, Résistance au feu, Purification du poison ; Air : Furie-des-vents, Grâce aérienne, Résistance à la nature, Mur des vents (noms exacts repris de la sonde). `ligne = true` pour Force de la terre, Langue de feu, Fontaine de mana, Furie-des-vents, Grâce aérienne, Peau de pierre, et les trois résistances.

- [ ] **Step 1 : écrire les tests** `tests/test_sets.lua` :
  - `slot_mapping` : `Slot("elements","fire") == 133`, `Slot("ancetres","air") == 140`, `Slot("esprits","water") == 143`.
  - `read_three_sets` : `stub.actions[134] = {"spell", <rang 4 de Force de la terre>}`, rien en 137 → `Read().elements.earth == <id>`, `Read().ancetres.fire == 0`.
  - `family_rank_free` : deux rangs de Furie-des-vents → même `Family`.
  - `known_and_best_rank` : `stub.known[136] = {rang1, rang3}` de Furie-des-vents → `Known().air.windfury == true`, `BestRank("windfury") == rang3`.
  - `unknown_spell_ignored` : un id absent du catalogue dans un emplacement → `Family` nil, `Read` le garde, pas d'erreur.
  - `change_fires` : `stub.fire("UPDATE_MULTI_CAST_ACTIONBAR")` → rappel appelé une fois.
- [ ] **Step 2 :** lancer, échec.
- [ ] **Step 3 :** écrire `Data.lua` (avec les ids et icônes de la sonde) et `Sets.lua`.
- [ ] **Step 4 :** lancer, tout passe.
- [ ] **Step 5 :** commit « catalogue et lecture des ensembles ».

### Task 3 : doublons, couverture et répartition automatique

**Files:**
- Create: `ShammyPower/Coverage.lua`, `tests/test_coverage.lua`

**Interfaces:**
- Consumes : `ns.Data`.
- Produces (fonctions pures, sans API du jeu) — `roster` = liste de `{ name, subgroup, addon = bool, sets = <forme de Sets.Read>, known = <forme de Sets.Known> }` :
  - `ns.Coverage.Duplicates(roster, set) -> { { key, names = {...} }, ... }` : deux chamans ou plus qui ont la même famille dans le même ensemble ; pour un totem `raid = true` sur tout le raid, sinon seulement dans le même `subgroup`.
  - `ns.Coverage.Line(roster, set) -> { { key, covered = bool, by = {names} }, ... }` : un élément par totem `ligne = true`, dans l'ordre d'affichage puis de priorité.
  - `ns.Coverage.AutoAssign(roster, set) -> consigne` où `consigne[name] = {fire=key|nil, earth=…, water=…, air=…}` : part des ensembles actuels ; pour chaque doublon, le premier chaman (ordre alphabétique) garde son totem, les suivants reçoivent le premier totem `ligne = true` non couvert du même élément **qu'ils connaissent**, par `priority` ; s'il n'y en a pas, ils gardent le leur (le doublon reste signalé). Les chamans `addon = false` ne sont jamais modifiés mais comptent pour la couverture si leurs ensembles sont connus (sinon ignorés).

- [ ] **Step 1 : écrire les tests** `tests/test_coverage.lua` :
  - `raid_wide_duplicate_across_groups` : Thrall (groupe 1) et Rehgar (groupe 3) avec Furie-des-vents → 1 doublon `windfury` avec les deux noms.
  - `party_totem_other_group_not_duplicate` : Fontaine de mana chez deux chamans de groupes différents → aucun doublon ; même groupe → 1 doublon.
  - `line_lit_and_grey` : Force de la terre posée par Thrall → `covered == true`, `by == {"Thrall"}` ; Grâce aérienne absente → `covered == false`.
  - `auto_fixes_duplicate` : Thrall et Rehgar sur Force de la terre, Rehgar connaît Peau de pierre → consigne de Rehgar `earth == "stoneskin"`, Thrall inchangé.
  - `auto_never_unknown_totem` (Review Focus 2) : Rehgar ne connaît que Force de la terre → il la garde, le doublon reste dans `Duplicates`.
  - `member_left_recomputed` (Review Focus 5) : retirer Rehgar du `roster` → plus de doublon, pas d'erreur.
  - `no_addon_member` : Drektar `addon = false`, `sets = nil` → ignoré, pas d'erreur.
- [ ] **Step 2 :** lancer, échec.
- [ ] **Step 3 :** écrire `Coverage.lua`.
- [ ] **Step 4 :** lancer, tout passe.
- [ ] **Step 5 :** commit « doublons, couverture et répartition ».

### Task 4 : messages entre chamans et consignes

**Files:**
- Create: `ShammyPower/Comm.lua`, `tests/test_comm.lua`

**Interfaces:**
- Consumes : `ns.Sets`, `ns.Data`, `ns.OutOfCombat`, `ns.On`, `ns.chardb`.
- Produces :
  - `ns.Comm.roster` : table au format de `Coverage` (soi-même compris si chaman), tenue à jour par `GROUP_ROSTER_UPDATE` (nom et sous-groupe depuis `GetRaidRosterInfo` ; membres hors groupe retirés ; chamans sans message reçu = `addon = false`).
  - `ns.Comm.SendSets()`, `ns.Comm.SendConsigne(set, consigne)`, `ns.Comm.CanSend(name) -> bool` (chaman du groupe, chef, ou assistant).
  - `ns.Comm.consigne` : `{ seq, from, set, data = {name = {fire, earth, water, air}} }` (la dernière complète), sauvegardée dans `ns.chardb.consigne`.
  - Rappel `ns.Comm.OnUpdate(fn)`.

Format (texte, champs séparés par `|`, ≤ 255 octets ; ids de sort, `0` = vide) :
- `1|H|<version>` : annonce à la connexion et à chaque `GROUP_ROSTER_UPDATE` (au plus une fois toutes les 5 s) ; les chamans qui la reçoivent répondent par leurs ensembles.
- `1|S|<f,e,w,a>|<f,e,w,a>|<f,e,w,a>` : mes trois ensembles (Éléments, Ancêtres, Esprits, ordre du jeu).
- `1|C|<seq>|<i>/<n>|<set>|<nom>|<f,e,w,a>` : une ligne de consigne par chaman ; `seq` = `time()` de l'envoyeur concaténé à un compteur ; une consigne n'est retenue que complète (`n` lignes de même `seq`) et si `seq` est plus grand que celui en cours, et que l'envoyeur passe `CanSend`.
Canal : `RAID` si en raid, sinon `PARTY`, rien hors groupe. En combat, ou si `SendAddonMessage` renvoie un code de blocage, les envois attendent `PLAYER_REGEN_ENABLED` (`OutOfCombat("send", …)`, le dernier état gagne). Les ensembles sont renvoyés (au plus toutes les 2 s) quand `Sets.OnChange` se déclenche.

- [ ] **Step 1 : écrire les tests** `tests/test_comm.lua` :
  - `sets_roundtrip` : `SendSets()` puis réception du même texte de la part de « Rehgar » → `roster` contient Rehgar avec ses trois ensembles, `addon == true`.
  - `consigne_complete_only` : 3 lignes `1/3`, `3/3` reçues, `2/3` absente → pas de consigne ; `2/3` arrive → consigne retenue.
  - `older_seq_ignored` (Review Focus 4) : consigne `seq` 200 retenue, puis consigne complète `seq` 150 → reste 200.
  - `sender_not_allowed` : envoyeur ni chaman, ni chef, ni assistant → ignoré.
  - `leader_druid_can_send` (Review Focus 1) : `ns.isShaman == false`, joueur chef → `CanSend("player") == true`, `SendConsigne` produit une ligne par chaman dans `stub.sent`.
  - `send_waits_combat` : en combat → `stub.sent` vide ; après `PLAYER_REGEN_ENABLED` → envoyé une fois.
  - `blocked_send_retried` : `stub.sendResult = 9` (bloqué) → renvoyé à la sortie du combat suivante.
  - `member_left` (Review Focus 5) : `GROUP_ROSTER_UPDATE` sans Rehgar → Rehgar retiré de `roster`, rappel appelé.
- [ ] **Step 2 :** lancer, échec.
- [ ] **Step 3 :** écrire `Comm.lua`.
- [ ] **Step 4 :** lancer, tout passe.
- [ ] **Step 5 :** commit « messages et consignes ».

### Task 5 : appliquer la consigne

**Files:**
- Create: `ShammyPower/Apply.lua`, `tests/test_apply.lua`

**Interfaces:**
- Consumes : `ns.Comm.consigne`, `ns.Sets`, `ns.Data`, `ns.OutOfCombat`.
- Produces :
  - `ns.Apply.button` : bouton sécurisé (`SecureActionButtonTemplate`, `type = "macro"`) que l'interface place sous le bouton « Appliquer » ; `macrotext` = une ligne `/click ShammyPowerApply<i>` par emplacement à changer, chacun des quatre boutons enfants étant `type = "multispell"`, `action = <emplacement>`, `spell = <BestRank(famille)>`. Méthode confirmée ou corrigée par la sonde (tâche 1) : si Flo a constaté que `/click` en chaîne ne marche pas, un bouton par élément à la place.
  - `ns.Apply.Prepare(set)` : recalcule les attributs hors combat (`OutOfCombat("apply", …)`), à chaque changement de consigne ou d'ensembles.
  - `ns.Apply.Status(set) -> "appliquee" | "a_appliquer" | "combat" | "aucune"`, `ns.Apply.Missing(set) -> {element=true}` (totems de la consigne non connus).

- [ ] **Step 1 : écrire les tests** `tests/test_apply.lua` :
  - `prepare_sets_attributes` : consigne Terre = Force de la terre (rang le plus haut 25361 dans le faux client) → enfant Terre `action == 134`, `spell == 25361`, `macrotext` contient `/click ShammyPowerApply2`.
  - `click_writes_slots` : `stub.click(ns.Apply.button)` hors combat → `stub.actions[134]` = Force de la terre, statut `"appliquee"`.
  - `unknown_skipped` (Review Focus 2) : consigne Air = Grâce aérienne non connue → aucune ligne pour Air dans `macrotext`, `Missing().air == true`, pas d'erreur.
  - `combat_no_write` (Review Focus 3) : `stub.combat = true` → `Prepare` ne touche aucun attribut, `Status == "combat"`, `stub.protectedCalls` vide ; après `PLAYER_REGEN_ENABLED`, attributs posés.
  - `already_applied_nothing` : ensembles déjà conformes → `Status == "appliquee"`, `macrotext` vide.
- [ ] **Step 2 :** lancer, échec.
- [ ] **Step 3 :** écrire `Apply.lua`.
- [ ] **Step 4 :** lancer, tout passe.
- [ ] **Step 5 :** commit « appliquer la consigne ».

### Task 6 : thèmes et réglages

**Files:**
- Create: `ShammyPower/Themes.lua`, `ShammyPower/UI/Options.lua`, `tests/test_themes.lua`

**Interfaces:**
- Consumes : `ns.db`.
- Produces :
  - `ns.Themes.Get() -> { bg, border, borderSize, text, sub, tab, tabText, iconBorder, perElement = bool }` (couleurs `{r,g,b,a}`) pour le thème choisi ; `ellesmere` lit les couleurs d'EllesmereUI si `EllesmereUI` existe, sinon retombe sur `epure` (un message unique).
  - `ns.Themes.StyleIcon(button, element)` (bordure carrée / rognée / ronde, taille `iconSize`, couleur par élément si `perElement`), `ns.Themes.StyleFrame(frame)`, `ns.Themes.OnChange(fn)`.
  - Couleurs des éléments : Terre `8a6a3a`, Feu `c8502a`, Eau `2a7ac8`, Air `3aa8a0`. Forever : fond `1b150e`, bordure `b8912f` 2 px, texte `f0d9a0`. Épuré : fond `15171c`, bordure `2e333d`, texte `e8e8e8`. Élémentaire : fond `101418`, bordure `2a3038`, icônes rondes bordées de la couleur de l'élément.
  - Panneau de réglages (catégorie « Shammy Power » dans les options du jeu, et `/shammy options`) : Thème, Couleur d'accent, Taille des icônes (24-56, pas de 1), Opacité hors combat (20-100 %, pas de 5), Bordure des icônes, Durée restante — libellés exacts de la maquette validée.

- [ ] **Step 0 (maquette) :** la maquette des thèmes a été validée par Flo le 01/12 ; rien à montrer de nouveau sauf changement.
- [ ] **Step 1 : écrire les tests** `tests/test_themes.lua` :
  - `default_forever` : `Get().border` = `b8912f`.
  - `ellesmere_fallback` : pas d'`EllesmereUI` → couleurs d'Épuré, 1 message.
  - `change_notifies` : changer `theme` par le panneau → rappel `OnChange` appelé une fois.
  - `icon_size_applied` : `iconSize = 44` → `StyleIcon` donne une taille de 44.
- [ ] **Step 2 :** lancer, échec.
- [ ] **Step 3 :** écrire `Themes.lua` et `Options.lua`.
- [ ] **Step 4 :** lancer, tout passe.
- [ ] **Step 5 :** commit « thèmes et réglages ».

### Task 7 : bandeau et panneau de répartition

**Files:**
- Create: `ShammyPower/UI/Bandeau.lua`, `ShammyPower/UI/Panneau.lua`, `tests/test_ui.lua`

**Interfaces:**
- Consumes : tout ce qui précède.
- Produces : `ns.UI.Bandeau` (affiché seulement si `ns.isShaman`), `ns.UI.Panneau` (`/shammy` l'ouvre et le ferme, pour tout le monde), `ns.UI.Refresh()` branché sur `Sets.OnChange`, `Comm.OnUpdate`, `Themes.OnChange`.

Contenu (d'après les maquettes) :
- **Bandeau** : onglets Éléments / Ancêtres / Esprits ; quatre icônes dans l'ordre d'affichage, consigne si elle existe, sinon l'ensemble actuel ; icône barrée si totem non connu ; durée restante depuis `GetTotemInfo` selon `timer` ; ligne « Consigne de <nom> · appliquée » / « à appliquer » / « hors combat seulement » ; bouton « Appliquer » posé sur `ns.Apply.button`. Déplaçable (Maj+glisser), position enregistrée, opacité `alphaOOC` hors combat.
- **Panneau** : une ligne par chaman du `roster` (« sans addon » en gris), une colonne par élément (icônes) ; cases en avertissement pour les doublons ; case marquée « ≠ consigne » quand l'ensemble d'un chaman ne suit pas la consigne en cours ; **ligne de couverture** (icônes `ligne = true`, allumées ou grisées, noms au survol) ; clic sur une case = menu des totems connus de ce chaman pour cet élément (modifie le brouillon de consigne) ; boutons « Répartir automatiquement » (remplit le brouillon avec `AutoAssign`) et « Envoyer la consigne » (visible seulement si `CanSend("player")`).

- [ ] **Step 0 (maquette) :** montrer à Flo la maquette du panneau avec la ligne de couverture et attendre son accord.
- [ ] **Step 1 : écrire les tests** `tests/test_ui.lua` :
  - `druid_panel_only` (Review Focus 1) : `isShaman == false` → bandeau jamais créé, `/shammy` ouvre le panneau, bouton « Envoyer » visible si chef.
  - `duplicate_cell_warned` : roster avec doublon Terre → les deux cases Terre en avertissement.
  - `coverage_icons` : Grâce aérienne non couverte → icône de couverture grisée.
  - `no_addon_row` : membre `addon = false` → ligne « sans addon ».
  - `struck_unknown` : consigne Air non connue → icône Air barrée dans le bandeau.
  - `differs_from_consigne` : consigne Terre = Force de la terre, ensemble de Rehgar = Peau de pierre → case Terre de Rehgar marquée « ≠ consigne » (signalée, pas bloquée).
- [ ] **Step 2 :** lancer, échec.
- [ ] **Step 3 :** écrire `Bandeau.lua` et `Panneau.lua`.
- [ ] **Step 4 :** lancer, tout passe.
- [ ] **Step 5 :** commit « bandeau et panneau ».

### Task 8 : paquet, documentation et vérification

**Files:**
- Create: `ShammyPower/README.md`, `CHANGELOG.md` (version 0.1.0, français puis anglais), `dist/ShammyPower-0.1.0.zip`

- [ ] **Step 1 :** README en français : ce que fait l'addon, ce qu'il ne fait pas (pas de barre de lancement, pas de portée), installation, `/shammy`, `/shammy options`.
- [ ] **Step 2 :** `python3 tests/run.py` → tout passe ; contrôle de syntaxe de chaque fichier ; aucune variable globale hors `ShammyPowerDB`, `ShammyPowerCharDB`, `SLASH_SHAMMY1`, `SlashCmdList.SHAMMY` et les noms des boutons `ShammyPowerApply*`.
- [ ] **Step 3 :** zip contenant seulement `ShammyPower/` (sans `tests/`, sans `Probe.lua` ni sa ligne dans le `.toc`).
- [ ] **Step 4 :** relecture par un relecteur neuf (méthode choisie par Flo).
- [ ] **Step 5 :** commit « 0.1.0 », zip dans les fichiers de Flo, plan et conception à jour dans le projet.

**Vérification en jeu par Flo (PC Windows) :** extraire le zip dans `C:\Games\World of Warcraft\_forever_\Interface\AddOns\` (chemin à adapter), relancer le jeu, puis à deux chamans au moins dans un groupe :
1. `/shammy` : chaque chaman voit les ensembles des autres.
2. Deux chamans avec Furie-des-vents : doublon signalé ; « Répartir automatiquement » propose un autre totem d'air au second.
3. « Envoyer la consigne » : chaque chaman voit « à appliquer » ; « Appliquer » hors combat met à jour son Appel des éléments ; Appel des éléments pose bien les totems de la consigne.
4. Clic sur « Appliquer » en combat : rien ne se passe, pas d'erreur.
5. Flo (druide, chef de groupe) ouvre le panneau et envoie une consigne.
6. Changement de thème et de taille d'icônes dans `/shammy options`.
