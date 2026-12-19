## 0.2.4

- "Apply" now writes the whole set in one click (it used to take one click per totem). The game still needs a click from you: the button runs a small hidden macro that fills the four slots.
- New key binding: Key Bindings › AddOns › Shammy Power › "Apply the assignment".

« Appliquer » remplit tout l'ensemble en un seul clic, et une touche de raccourci est disponible (Raccourcis › Addons › Shammy Power).

## 0.2.3

- After "Send to shamans", the panel keeps showing the assignment instead of jumping back to the totems currently set. A totem not applied yet has an orange frame and a small badge with the totem still set (tooltip: "Still set: …"), and the line under the panel lists who has not applied yet.
- The log now records each "Apply" click and what the game actually wrote.

Après l'envoi, le panneau garde la consigne affichée ; ce qui n'est pas encore appliqué est marqué (cadre orange, petit badge du totem encore posé, liste de qui n'a pas appliqué).

## 0.2.2

- New `/shammy etat` command: prints in chat what Shammy Power sees (your totem sets, the shamans of the group and their sets, the assignments received).
- Shammy Power now keeps a short log (the last 80 lines) of what it sends and receives, in its per-character saved file, to help track down bugs.

Nouvelle commande `/shammy etat` (ce que l'addon voit), et un court journal de ce qui part et arrive, pour aider à trouver les bugs.

## 0.2.1

- Fixed: "Send" whispered shamans without the addon by their first name only ("No player named Blue"). On WoW Forever every character has a first and a last name; Shammy Power now uses the full name everywhere (group list, assignments, whispers), and still recognises messages signed with the first name alone when only one member has it.

Corrigé : « Envoyer » écrivait au prénom seul (« pas de joueur nommé Blue »). Shammy Power utilise maintenant le nom complet (prénom et nom) des personnages de WoW Forever partout.

## 0.2.0

- New Flare theme, offered when FlareUI is installed (and picked on a first install): FlareUI's bronze frames, its tab and button style, and the global font you chose in FlareUI. Art by Malkkav (FlareUI, MIT).
- Set tabs (Elements, Ancestors, Spirits) now fill the banner and the panel: three equal tabs. Forever uses the game client's own grey-and-bronze buttons for tabs and buttons.
- Fully customisable look, saved per theme: background opacity, border (none, thin, normal, thick; on/off with Forever), border color, font and text size, scale, icon size, icon spacing and margins. New "Appearance" page in the settings, with a "Theme defaults" button.

Nouveau thème Flare (si FlareUI est installé), onglets sur toute la largeur, et apparence entièrement réglable pour chaque thème (fond, bordure, police, échelle, icônes, marges).

## 0.1.0 (beta)

First public beta for WoW Forever.

- Assignment panel (/shammy): every shaman's three totem sets, duplicates in red, buff-totem coverage, auto-fix of duplicates, send an assignment (shamans, leader, assistants).
- Shaman banner: current set, orange frame when a totem doesn't follow the assignment, icon menu to change a totem, time left, "Apply" button (out of combat).
- Shamans without the addon: pick their totems and whisper them, with spell links.
- Themes: Forever (default), Vanilla, Elemental, EllesmereUI. Settings in /shammy options and Options › AddOns.
- English and French.

Première bêta publique pour WoW Forever : panneau de répartition, bandeau du chaman, messages privés aux chamans sans addon, quatre thèmes, anglais et français.

## 0.1.5-beta

- Textes coupés corrigés : dans les thèmes Vanilla, Élémentaire et EllesmereUI, les onglets du panneau ont leur propre rangée sous le titre ; le bouton « Réglages » est dans la colonne des noms ; aucun libellé ne déborde de son bouton ni ne passe à la ligne.
- Réglages : l'explication de la couleur « Auto » n'apparaît qu'avec le thème EllesmereUI, et les rangées suivantes se placent dessous.

- Clipped texts fixed (tabs on their own row in drawn themes, Settings button in the name column, labels bounded).
- Settings: the "Auto" accent explanation only shows with the EllesmereUI theme.

## 0.1.4-beta

- Réglages refaits : tous les choix en boutons (thème, couleur d'accent, taille, opacité, bordure, durée, bandeau, noms), plus de curseurs ni de listes. Même chose sur l'écran d'accueil.
- Couleur d'accent « Auto » par défaut : celle d'EllesmereUI s'il en donne une, sinon la couleur de classe du chaman ; « Personnalisée… » ouvre le sélecteur de couleur.
- Bouton « Réglages » dans la fenêtre /shammy ; les réglages s'ouvrent à côté du panneau et passent devant (plus de fenêtres mélangées).
- Chamans sans addon : on choisit leurs totems (tous ceux de l'élément) et on leur envoie un message privé (bouton « MP », et automatiquement avec « Envoyer aux chamans »). Message en anglais, avec les liens des sorts.
- Couverture : un tiret sous les totems que personne ne pose. Portrait découpé en rond.

- Settings: every choice is now a button row. Accent color "Auto" (EllesmereUI's color, otherwise the shaman class color) or "Custom…".
- "Settings" button in the /shammy window; settings open next to the panel.
- Shamans without the addon: pick their totems and whisper them (MP button, and automatically with "Send to shamans"), in English with spell links.
- Coverage: a dash under totems nobody places. Round portrait.

## 0.1.3-beta

- Thème EllesmereUI : passe par les fonctions d'habillage d'EllesmereUI, donc suit exactement tes réglages d'habillage (couleurs, bordures, polices, icônes). Si l'habillage de Shammy Power est coupé dans EllesmereUI, un message le dit. Quitter ce thème demande un /reload.

- EllesmereUI theme: uses EllesmereUI's own skinning functions, so it follows your skin settings exactly. A message tells you if Shammy Power's skinning is off in EllesmereUI. Leaving this theme needs a /reload.

## 0.1.2-beta

- Réglages : « Bordure des icônes » et « Durée restante » en listes déroulantes.
- Entrée « Shammy Power » dans Options > AddOns du jeu, avec un bouton qui ouvre les réglages.
- /shammy sonde talents : relève les talents du chaman (pour la prochaine version : spé et talents dans le panneau, correction des doublons à valider).

- Settings: "Icon border" and "Time left" are now dropdown lists.
- "Shammy Power" entry in the game's Options > AddOns, with a button that opens the settings.
- /shammy sonde talents: records the shaman's talents (for the next version).

## 0.1.1-beta

- Nouveau thème « Forever » par défaut : cadres modernes du jeu (portrait du chaman, bordure métallique, boutons rouges, onglets sous la fenêtre, icônes façon barre d'action). L'ancien thème devient « Vanilla ».
- Bandeau : se déplace en le glissant n'importe où (verrou dans /shammy options) ; montre l'ensemble actuel, cadre orange si un totem ne suit pas la consigne ; clic sur une icône = menu à icônes seules pour changer de totem (hors combat).
- Panneau compact : tailles fixes, menu à icônes seules, couverture sur une ligne, réglage « Noms des totems ».
- /shammy diag : liste les pièces du thème Forever absentes du jeu.

- New default "Forever" theme using the game's modern frames; the old one is now "Vanilla".
- Banner: drag from anywhere (lock in /shammy options); shows the current set, orange frame when a totem doesn't follow the assignment; click an icon for an icons-only totem menu (out of combat).
- Compact panel: fixed sizes, icons-only menu, one-line coverage, "Totem names" setting.
- /shammy diag lists Forever skin pieces missing from the game.

## 0.1.0-beta

- Panneau de répartition : ensembles de chaque chaman, doublons, totems de buff posés, consignes.
- Bandeau du chaman et bouton « Appliquer ».
- Thèmes : Jeu (natif), Élémentaire, EllesmereUI. Écran d'accueil au premier lancement.

- Assignment panel: every shaman's sets, duplicates, buff totems placed, assignments.
- Shaman banner and "Apply" button.
- Themes: Game (native), Elemental, EllesmereUI. Welcome screen on first launch.
