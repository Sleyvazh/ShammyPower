# Shammy Power : conception (01/12/2026, validée par Flo)

Addon WoW Forever (interface 16001) pour les chamans. Nom : **Shammy Power** (dossier et id `ShammyPower`, variables enregistrées `ShammyPowerDB`). Inspiré de ShamanPower (TBC Anniversary, basé sur PallyPower), qui ne fonctionne pas sur Forever.

## Intention
Dans un groupe ou un raid, chaque chaman pose des totems différents des autres, et tout le monde voit si la couverture est complète. L'addon est installé et utilisé par les chamans eux-mêmes, en jeu.

## Objectifs
- **Chacun choisit, l'addon surveille (choix de Flo, part A).** Chaque chaman règle ses ensembles de totems comme il veut. L'addon partage le contenu de ses ensembles avec les autres chamans du groupe, et montre les doublons et les totems manquants.
- **Tableau de consignes (choix de Flo, part B).** N'importe quel chaman, ainsi que le chef de raid et ses assistants, peut remplir un tableau de répartition (à la main ou avec « Répartir automatiquement ») et l'envoyer. Chaque chaman reçoit sa consigne. Le dernier envoi remplace le précédent. Un chaman qui pose autre chose que sa consigne est signalé, sans être bloqué.
- **Les trois ensembles du jeu** (Appel des éléments, des ancêtres, des esprits) peuvent chacun recevoir une consigne (par exemple combat normal et boss à résistance).
- **Appliquer la consigne en un clic** : un bouton écrit la consigne dans l'ensemble correspondant de la barre de totems du jeu. Les chamans continuent de poser leurs totems avec la barre de Forever (option 1, choix de Flo).
- **Icônes des totems partout** (vraies icônes des sorts lues dans le client).
- **Thèmes au choix** : Forever (cadre doré), Épuré (sombre plat), Élémentaire (couleur par élément), EllesmereUI (auto, si installé). Réglages par joueur : thème, couleur d'accent, taille des icônes, opacité hors combat, bordure des icônes (carrée, rognée, ronde), durée restante (sur l'icône, barre sous l'icône, masquée). Maquettes validées le 01/12.

## Hors sujet (première version)
- Pas de barre de lancement propre façon ShamanPower (option 2, éventuellement plus tard).
- Pas de thèmes créés et partagés entre joueurs.
- Pas de suivi de portée des totems ni de qui reçoit le buff (Forever cache les buffs en combat).
- Pas d'appel de Furie sanguinaire / Marée de mana, pas de suivi des boucliers.

## À éviter absolument
- Toute action protégée en combat : l'écriture dans les ensembles (`SetMultiCastSpell`, protégée) passe uniquement par un bouton sécurisé `type = "multispell"` cliqué par le joueur, hors combat.
- Deviner une donnée cachée par Forever : si une information n'est pas disponible, l'addon le dit au lieu d'afficher quelque chose de faux.
- Erreurs Lua quand un chaman n'a pas l'addon ou une autre version : il apparaît comme « sans addon » dans le tableau.

## Contraintes trouvées
- Barre de totems façon Wrath : emplacements 133-136 (Éléments), 137-140 (Ancêtres), 141-144 (Esprits). Lecture : `GetActionInfo`, `GetMultiCastTotemSpells(slot)`, événement `UPDATE_MULTI_CAST_ACTIONBAR`. Écriture : bouton sécurisé `multispell` (méthode déjà utilisée par l'addon Forever Totems). À vérifier en jeu au tout début.
- Sur Forever, Grâce aérienne, Force de la terre, Furie-des-vents, Langue de feu et les totems de résistance touchent **tout le raid**. Les autres restent limités au groupe (liste exacte à vérifier en jeu). La couverture se calcule donc sur le raid pour les premiers et par groupe pour les autres.
- Temps de recharge global d'une seconde sur les totems, totems de buff de 5 minutes, Appel des éléments incanté.
- Totems posés : `GetTotemInfo(1..4)` (utilisé par plusieurs addons Forever).
- Messages d'addon : canal RAID / PARTY. Envoi bloqué ou limité en combat possible sur Forever : les envois attendent la fin du combat.

## Approches envisagées
- **1. Panneau + barre du jeu (choisie par Flo)** : tableau de répartition, bandeau de consigne, bouton qui écrit la consigne dans l'ensemble du jeu. Léger, ne remplace pas les raccourcis des chamans.
- 2. Barre propre façon ShamanPower : plus confortable, mais doublon avec la barre du jeu et plus d'actions protégées à gérer. Reportée.
- Écartée : portage de ShamanPower (TBC) : trop dépendant de données que Forever cache.

## Comportement retenu
- **Bandeau du chaman** : onglets des trois ensembles, quatre icônes (consigne), durée restante, « Consigne de <nom> · appliquée / à appliquer », bouton « Appliquer ».
- **Panneau de répartition** : une ligne par chaman, une colonne par élément, icônes ; doublons en avertissement ; ligne de couverture (ci-dessous) ; boutons « Répartir automatiquement » et « Envoyer la consigne ».
- **Couverture** (simplifiée à la demande de Flo, pas de liste à régler) : une ligne d'icônes des totems de buff du raid (Force de la terre, Grâce aérienne, Langue de feu, Furie-des-vents, Fontaine de mana…), allumée quand au moins un chaman l'a dans son ensemble, grisée sinon, avec le nom du chaman au survol. Les doublons sont signalés. « Répartir automatiquement » corrige seulement les doublons : le second chaman reçoit le premier totem grisé du même élément qu'il connaît, dans un ordre de priorité fixe intégré à l'addon.
- Textes en français (client frFR) avec repli en anglais, comme ses autres addons. Commande `/shammy`.

## Laissé au constructeur
- Format des messages d'addon, versions, limitation de débit.
- Ordre de priorité exact des totems par élément, et liste des totems de la ligne de couverture (à valider en jeu selon ce qui touche le raid).
- Tests hors jeu en Lua 5.1 (lupa) sur un faux client, puis vérification en jeu par Flo.
