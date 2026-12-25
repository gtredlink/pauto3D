# Cahier des charges — modélisation d'un thème

Démonstrateur web de **vues éclatées 3D** pour un site d'après-vente automobile destiné aux
professionnels (mécaniciens, distributeurs de pièces). Chaque thème est une scène : les pièces
montées, puis éclatées par une animation, chacune numérotée, étiquetée et cliquable.

## Chaîne de fabrication

```
scad/<theme>.scad  --(OpenSCAD 2021.01, moteur CGAL)-->  STL  --(build.py)-->  web/models/<theme>/*.stl
scad/themes/<theme>.json  (manifeste du thème)        -->  web/themes.json  -->  visualiseur three.js
```

- `python3 build.py <theme>` exporte les pièces de ce seul thème, en parallèle, avec un cache.
  **Ne jamais lancer `build.py` sans argument** : d'autres thèmes sont en cours chez d'autres personnes.
- Référence de qualité et de format : `scad/embiellage.scad` et `scad/themes/embiellage.json`.
- Outils communs : `scad/common.scad` (lire avant d'écrire) — `rrect`, `arc2d`, `at_polar`, `hex`,
  `rcyl` (cylindre à arêtes arrondies), `rbox`, `rbox_v`, `between`, `pipe`, `rod`, `soufflet`,
  `ressort` (hélice en polyèdre, rapide), constantes `fn_hi=144`, `fn_mid=72`, `fn_lo=40`, `eps`.

## Fichier `scad/<theme>.scad`

- Commence par `include <common.scad>` et un en-tête qui décrit le repère (origine, axes).
- **Uniquement des modules**, aucune géométrie au niveau racine (le fichier est inclus par d'autres).
- Un module par morceau de géométrie, **dessiné en position montée**. L'éclaté est fait par le visualiseur.
- Unités : mm. Z vers le haut sauf mention contraire dans l'en-tête.
- Préfixer les modules propres au thème si un nom risque d'être générique (`ref_boitier()` plutôt que `boitier()`),
  car un thème peut en inclure un autre.

## Manifeste `scad/themes/<theme>.json`

```json
{
  "id": "freinage_avant", "titre": "Freinage avant à disque", "scad": "freinage_avant.scad",
  "materiaux": { "freinage_avant_peinture_etrier": {"color": [0.55,0.04,0.03], "metalness": 0, "roughness": 0.35, "clearcoat": 0.6} },
  "pieces": [
    {"id": "disque", "num": 1, "libelle": "Disque de frein", "vendable": true,
     "precision": "Ventilé, Ø 300 × 28 mm, 5 trous", "qte": "2 (par essieu)", "position": "Essieu avant",
     "conseil": "Se remplace par paire, avec les plaquettes.", "associees": ["plaquettes"],
     "explode": [0, 0, 0],
     "geo": [{"call": "disque();", "mat": "fonte_usinee"},
             {"call": "disque_revetement();", "mat": "revetement_gris", "explode": [0, 0, 10]}]}
  ]
}
```

- `libelle` : **libellé de famille catalogue**, celui de TecDoc ou d'Autodoc (« Jeu de plaquettes de frein »,
  « Kit de distribution », « Rotule de suspension »…). Une famille vendue = une entrée, même si elle compte
  plusieurs exemplaires dans la scène (les 4 bougies = une entrée).
- `num` de 1 à N, dans un ordre logique de démontage.
- `precision` : une caractéristique utile au comptoir (cote, type, montage), courte et plausible pour une
  berline compacte essence (une variante diesel est indiquée seulement si la famille est diesel).
- `qte`, `position`, `conseil`, `associees` (ids d'autres pièces du thème) : à remplir quand c'est utile ;
  `conseil` reprend les bonnes pratiques d'atelier (remplacement par paire, avec le kit, couple de serrage, purge…).
- `vendable: false` seulement pour une pièce de contexte qui ne se vend pas seule (bloc-cylindres nu, essieu…).
- `explode` (mm, repère du `.scad`) : déplacement de la pièce à l'état éclaté. Un `explode` dans un `geo`
  remplace celui de la pièce pour ce morceau (et lui donne son propre repère numéroté).
- `mat` : un matériau de `scad/materiaux.json` (`acier_forge`, `acier_poli`, `acier`, `acier_noir`, `alu_piston`,
  `coussinet`, `bronze`, `fonte`, `fonte_usinee`, `caoutchouc`) ou un matériau ajouté dans le manifeste du thème,
  **dont le nom commence par l'id du thème** (`<theme>_...`). Champs : `color` (sRGB 0–1), `metalness`,
  `roughness`, optionnels `clearcoat`, `opacity` (verre, plastique translucide).

### Sous-repères (`label` d'un morceau) — obligatoire dès qu'une famille montre plusieurs choses

Quand une famille compte plusieurs morceaux qui ne sont pas « la même pièce vue d'un bloc », chaque morceau
porte un `label` court et explicite. Les morceaux de même `label` forment un sous-ensemble ; le visualiseur les
repère « 5a », « 5b »… et les détaille dans la nomenclature et la fiche. Cas typiques :
- **variantes** d'une même famille : `"Variante A — cartouche vissée"`, `"Variante B — élément filtrant"` ;
- **joint ou accessoire fourni** avec la pièce : `"Joint torique du couvercle (fourni avec l'élément)"` ;
- **côtés ou emplacements** : `"Côté gauche"`, `"Côté droit"`, `"Bride catalyseur / tube intermédiaire"`,
  `"Suspente du silencieux arrière"` ;
- **parties d'une pièce séparées à l'éclaté** : `"Corps de bielle"`, `"Chapeau de bielle (appairé)"`.
Deux morceaux d'une même pièce qui ne se séparent pas (corps + revêtement, boîtier + vis du même ensemble) gardent
le même `label` ou n'en ont pas. Un lecteur doit comprendre chaque repère sans connaître le modèle.

### Familles et sous-familles, jamais un produit précis — obligatoire

Le site représente des **familles de produits** d'un catalogue, pas un moteur ou une référence particulière.
- La géométrie est **représentative** de la famille (forme, proportions, interfaces typiques), sans reproduire une
  marque ou une référence.
- `precision` donne des **plages courantes** (« 150 à 350 bar selon la génération », « Ø 260 à 330 mm »), jamais la
  valeur d'une fiche produit ni un nom de référence ; on peut citer une valeur typique (« typiquement 200 bar »).
- `sous_familles` (liste de chaînes) : les sous-familles telles qu'on les trouve au catalogue, par exemple pour la pompe
  haute pression `["Monopiston entraînée par came (essence directe)", "Radiale 3 pistons (diesel)", "En ligne 1 à 2 pistons (diesel)"]`.
  Le site les affiche dans la fiche. Quand la vue modélise une sous-famille, le dire dans `precision` (« modèle représenté : … »).
- Les sources servent à vérifier les faits et les plages ; elles ne sont jamais citées comme « la » référence modélisée.

### Canal de vente (`canal`) — recommandé, obligatoire pour l'électrique et l'électronique

Une phrase courte qui commence par l'un de ces mots (le site la colore selon le premier mot) :
« Rechange indépendante … » (équipementiers, catalogues), « Réseau constructeur … » (pièce d'origine seulement),
« Échange standard … » (reconditionné contre l'ancienne pièce), « Réservé … » (habilitation, codage, calibrage obligatoires).
Exemples : « Réseau constructeur, neuf ou en échange standard », « Rechange indépendante (Bosch, Valeo, Mahle) — non : sans nom
de marque », « Réservé aux ateliers habilités B2VL/BCL ». Une pièce qui ne se vend pas seule garde `vendable: false`.
S'appuyer sur `docs/pieces_electrique_et_electronique.md`.

### Vérification sur des vues éclatées de référence — obligatoire

Avant de livrer, confronter le thème à **au moins deux sources publiques** (catalogue d'équipementier ou de
constructeur, manuel d'atelier, schéma TecDoc, fiche technique) avec `WebSearch`, et vérifier :
les familles présentes et celles qui manquent, la composition des kits (ce qui est fourni avec quoi : joints,
vis, colliers), l'ordre de montage et le sens d'éclatement, l'orientation des pièces (sens de montage, côté
moteur / côté roue), les quantités. On vérifie des **faits** ; on ne reproduit ni l'image, ni la mise en page,
ni la numérotation d'une source. Lister les sources consultées et les écarts corrigés dans le rapport final.

## Exigences de qualité

1. **Couvrir toutes les familles vendables du thème** (liste fournie avec la mission, à compléter si une
   famille courante manque). C'est le cœur du besoin : un distributeur doit y retrouver son catalogue.
2. **Réaliste et reconnaissable par un mécanicien** : vraies proportions et cotes plausibles, arêtes arrondies,
   détails fonctionnels (perçages, vis, nervures, dentures, connecteurs électriques, raccords, colliers, soufflets),
   un matériau par morceau (métal, caoutchouc, plastique, verre). Pas d'aspect « blocs » : utiliser
   `rotate_extrude`, `linear_extrude` + `offset` pour arrondir, `hull`, `polyhedron`.
3. **Budget de calcul** (OpenSCAD 2021.01, CGAL, sans Manifold ni BOSL2) : chaque morceau doit s'exporter en
   moins de 90 s et rester sous ~60 000 triangles. Éviter `minkowski`, les unions de centaines de `hull`/`sphere`,
   les `difference` avec des centaines d'outils. Préférer des profils 2D extrudés et des polyèdres.
4. **Éclaté lisible** : la pièce principale reste à `[0,0,0]`, les autres s'écartent le long des axes de
   montage, sans chevauchement à l'état éclaté, comme une vue éclatée de catalogue. L'encombrement éclaté
   reste raisonnable (pas plus d'environ 2 fois l'encombrement monté).
5. **Vérifier visuellement** : rendre l'état monté et l'état éclaté (outil `mcp__openscad__render`, ou
   `openscad -o x.png --imgsize=1200,900 --colorscheme=Tomorrow\ Night --render` sur un fichier de test placé
   dans le répertoire temporaire, qui applique `translate(explode)` à chaque appel), regarder les images,
   corriger, recommencer au moins une fois.
6. `python3 build.py <theme>` doit se terminer sans erreur.

## Interdits

- Ne pas modifier : `scad/common.scad`, `build.py`, `web/`, `scad/site.json`, `scad/materiaux.json`,
  ni les fichiers des autres thèmes. Ne rien installer, ne lancer aucun serveur.

## Variantes de conception (`variante`)
Quand une vue montre deux conceptions qui ne coexistent pas sur un même véhicule (servofrein électromécanique ou module intégré, rotor à aimants ou à cage…), la conception non montée est un morceau de géométrie avec `"variante": true` (et un `label` « Variante B — … »). Le visualiseur la cache en position montée et la fait apparaître à l'éclaté : son vecteur `explode` doit donc la poser à côté de la conception montée, sans la recouvrir.
