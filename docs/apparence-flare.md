# Apparence réglable et thème Flare (0.2.0)

Décisions prises avec Flo le 5 décembre 2026, d'après les maquettes `maquette-flare.png`, `maquette-onglets.png` et la maquette des réglages.

## Thème Flare

- Proposé seulement si FlareUI est installé. Pris d'office à la première installation de Shammy Power quand FlareUI est là. Si FlareUI disparaît, on revient à Forever (le choix reste en mémoire).
- Reprend l'art de FlareUI (licence MIT, auteur Malkkav, crédité) sans le copier : on pointe vers ses fichiers, présents puisque l'addon est installé.
  - Fond : `Interface\DialogFrame\UI-DialogBox-Background-Dark`, opacité 75 % par défaut.
  - Bordure : `FlareUI Frames` (16 px), teinte bronze `#A67D45` ; fine = `FlareUI Thin` (8 px), épaisse = `FlareUI Thick`.
  - Titre et onglet actif `#CC9957`, onglet inactif `#8F8275`, icônes d'en-tête `#9C7A4A`, ligne sous l'en-tête `Interface\Common\UI-TooltipDivider-Transparent`.
  - Boutons et onglets : la pastille des réglages de FlareUI (bordure `FlareUI Thick` à 12 px sur un dégradé brun `0.09/0.065/0.04` → `0.24/0.17/0.10`, texte or `1/0.84/0.5`, bord `0.98/0.74/0.36` au survol et quand l'onglet est actif).
  - Police : la police globale choisie par le joueur dans FlareUI (`FlareUI2_DB`, profil du personnage, `fonts.global.face`, lue par LibSharedMedia), Friz Quadrata sinon.

## Onglets Éléments / Ancêtres / Esprits

- Toute la largeur du contenu, trois parts égales, 4 px d'écart, dans le bandeau et dans le panneau (thèmes dessinés).
- Forever : la face grise à bord bronze des listes du client (`common-dropdown-c-button`, `-hover-1`, `-pressed-1`, `-open` pour l'onglet actif), texte jaune, blanc quand actif ou survolé. Bouton plat si l'atlas manque.
- Flare : la pastille FlareUI ci-dessus.
- Le bouton Appliquer et les boutons du panneau prennent le même style que les onglets dans ces deux thèmes.

## Réglages d'apparence

- Fenêtre des réglages en deux onglets : « Général » (réglages existants sauf la taille des icônes) et « Apparence ».
- « Apparence » est mémorisé pour chaque thème (`ShammyPowerDB.looks[thème]`, seulement ce qui diffère du thème). Bouton « Valeurs du thème » pour tout remettre.
- Réglages (boutons de choix, sauf la police) :
  - Opacité du fond : 100, 85, 75, 50, 30 %.
  - Bordure : aucune, fine, normale, épaisse. Forever : avec ou sans (le cadre du jeu ne s'épaissit pas), et pas de couleur.
  - Couleur de bordure : thème, accent, personnalisée (sélecteur de couleur).
  - Police : liste déroulante (« police du thème » puis les polices de LibSharedMedia, ou celles du jeu).
  - Taille du texte : petite (−1), normale, grande (+2).
  - Échelle : 80, 90, 100, 115, 130 % (bandeau et panneau seulement, appliquée hors combat ; la fenêtre des réglages garde sa taille).
  - Taille des icônes : petite, moyenne, grande (30, 38, 46) ; l'ancien réglage global devient la valeur de chaque thème.
  - Espace entre icônes : serré (3), normal (6), large (10).
  - Marges : compactes (−4), normales, larges (+6).
- EllesmereUI : tout est réglable. La valeur par défaut de chaque réglage de fond, de bordure et de police est « EllesmereUI » : on ne touche à rien et l'habillage d'EllesmereUI s'applique ; un autre choix passe par-dessus.
