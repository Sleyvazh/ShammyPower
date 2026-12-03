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

## Décisions du 02/12/2026 (Flo) — elles remplacent ce qui précède quand elles le contredisent
- **Sonde en jeu faite** (chaman 60, build 71139, fichier `docs/sonde-71139.lua` du dépôt) : emplacements 133-144 confirmés, écriture par bouton sécurisé `multispell` confirmée (Force de la terre → Peau de pierre), 20 totems relevés (ids et icônes). Pas de Totem Nova de feu ni de Vague de mana dans la liste de ce chaman.
- **Thèmes** (révisé le 02/12 après le premier essai en jeu) : **« Forever » par défaut** = cadres modernes du client (PortraitFrameTemplate avec l'icône de classe chaman en portrait, bordure métallique NineSlice, boutons rouges UIPanelButtonTemplate, onglets PanelTabButtonTemplate sous la fenêtre, cadre d'icône de barre d'action), chaque pièce vérifiée avec repli ; « Vanilla » (anciennes fenêtres, l'ex-« natif ») ; « Élémentaire » ; « EllesmereUI » (carte cachée s'il n'est pas installé). Épuré retiré. `/shammy diag` liste les pièces absentes.
- **Écran d'accueil** au premier lancement : choix du thème + réglages (accent, taille des icônes, opacité, bordure, durée restante).
- **Panneau** : fenêtre façon jeu, grille d'icônes (une ligne par chaman, une colonne par élément), nom du totem sous l'icône, doublons en rouge sur les cases, **menu des totems sous l'icône cliquée** (pas de molette), « déjà pris » dans le menu, totems de buff posés avec le nom de qui les pose (« personne » sinon). Boutons « Corriger les doublons » et « Envoyer aux chamans ».
- **Portée** : Fontaine de mana, Guérisseur et Peau de pierre comptés par groupe ; Force de la terre, Grâce aérienne, Furie-des-vents, Langue de feu et les trois résistances sur tout le raid.
- **Consigne** : une par ensemble ; effacée quand le chaman quitte le groupe ou le raid.
- **Appliquer** : un emplacement par clic avec réarmement (méthode vérifiée) ; essai « tout d'un coup » par `/shammy essai`, à faire tester en jeu avant de l'adopter.
- **Langue** : français sur client frFR, anglais sinon ; noms des totems fournis par le jeu.
- **Méthode de travail** : poser les questions à Flo au lieu de trancher ; maquette avant chaque changement d'interface.
- Encore à soumettre à Flo : réglages dans une fenêtre propre (`/shammy options`) plutôt que dans les options du jeu ; bordure et durée restante en boutons à trois choix plutôt qu'en listes déroulantes.
- **Bandeau** (02/12, après essai en jeu) : glisser n'importe où, verrou dans les réglages ; icônes = **ensemble actuel**, cadre orange si le totem ne suit pas la consigne (consigne dans l'infobulle) ; clic sur une icône = **menu à icônes seules** (colonne sous l'icône, nom au survol, jaune = actuel, pastille verte = consigne), écrit directement dans l'ensemble (boutons sécurisés) ; en combat, message dans le chat.
- **Panneau compact** (02/12) : tailles fixes (rien ne bouge selon les noms), menu à icônes seules (point rouge = déjà pris), couverture sur une ligne fixe (nom, « 2 chamans », « personne », liste complète au survol), cadres rouge (doublon) / orange (écart à la consigne), réglage « Noms des totems » (masqués par défaut).
- **Thème EllesmereUI** (02/12) : doit suivre exactement les réglages d'habillage du joueur → primitives d'EllesmereUI (`RegisterSkin("ShammyPower")`, S.Shell / S.Panel / S.Button / S.SquareIcon / S.CloseButton / S.Font), une fois par objet ; habillage coupé dans EllesmereUI → cadre dessiné sombre + message ; quitter ce thème → message « /reload ». Les quatre thèmes sont gardés (maquette validée).
- **Doublons** (02/12) : « Corriger les doublons » = proposition à valider (boutons fixes : Corriger→Valider, Envoyer→Annuler ; liste des changements sous les boutons ; cases proposées en pointillés verts ; raison au survol). Règle : 1) talent qui améliore le totem (Restorative Totems : Fontaine de mana/Guérisseur ; Call of Flame : feu ; Guardian Totems : Peau de pierre/Mur des vents/Glèbe ; Earth's Grasp : Griffes de pierre/Lien terrestre), 2) spé déduite des talents (Resto : eau + utilitaires ; Amélio : Furie-des-vents, Force de la terre, Langue de feu ; Élé : feu de dégâts + Grâce aérienne), 3) ordre alphabétique. Pas de grille de préférences. Icône de spé devant le nom + étoile dorée sur un totem amélioré par talent. **En attente de la sonde des talents (/shammy sonde talents, 0.1.2-beta).**
- **Réglages** : aussi une entrée Options › AddOns › Shammy Power (texte + bouton « Ouvrir les réglages ») ; bordure et durée restante en listes déroulantes.
- **02/12 après-midi (Flo, captures en jeu)** : thème Forever validé en jeu (`/shammy diag` : toutes les pièces présentes). Réglages **tout en boutons** (thème compris, plus de curseurs ni de listes déroulantes, qui remplacent la décision précédente) ; accent **Auto** (EllesmereUI sinon couleur de classe du chaman) + **Personnalisée…** ; bouton « Réglages » dans le panneau ; réglages ouverts à côté du panneau, strate au-dessus ; tiret « — » dans la couverture ; portrait rond (coin carré qui dépassait). **Chamans sans addon** : cases à remplir (tous les totems de l'élément), bouton « MP » par ligne + MP automatique à l'envoi ; message en anglais avec liens de sorts (affichés dans la langue de celui qui le reçoit), coupé à 255 caractères, envoyé hors combat ; réservé à ceux qui peuvent envoyer une consigne.
- **02/12 soir** : textes coupés corrigés (onglets du panneau sur leur rangée sous le titre dans les thèmes dessinés, bouton Réglages dans la colonne des noms, libellés bornés sur une ligne) ; explication de l'accent « Auto » affichée **seulement avec le thème EllesmereUI** (choix de Flo). Le fichier envoyé par Flo le 02/12 vient de son druide : la sonde des talents reste à faire par un chaman.
- **03/12 — 0.1.0 Bêta pour CurseForge** (choix de Flo : Bêta tout de suite, commandes de test gardées, licence MIT, logo = icône de classe Chaman fournie par Flo). Guide de publication : doc « Shammy Power — publier sur CurseForge ». Corrections avant publication : bandeau en strate HIGH (passait sous le suivi de quêtes), largeur mini 228 (onglet « Ancestors » coupé) ; relecture finale (agent neuf) : pas de redimensionnement d'icône en combat + menu du bandeau accroché au bandeau, numéros de consigne absurdes refusés. 6 points mineurs reportés (voir le journal du dépôt).
