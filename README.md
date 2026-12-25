# Pièces auto 3D

Démonstrateur web de vues éclatées 3D pour l'après-vente automobile : une voiture cliquable, des rubriques, et une vue éclatée interactive par sujet, avec une fiche par famille de pièces. Quatre motorisations : essence, diesel, hybride, électrique.

**Site : https://gtredlink.github.io/pauto3D/**

Toutes les formes sont modélisées dans OpenSCAD. Elles sont génériques : aucune ne reproduit la pièce d'une marque.

## Lancer le site chez soi

Il faut Python 3 avec numpy et OpenSCAD 2021.01. Les modèles compactés ne sont pas dans cette branche : il faut d'abord les fabriquer.

    python3 build.py <vue>      # fabrique une vue ; le nom est celui du fichier dans scad/themes/
    python3 serve.py            # puis http://127.0.0.1:8765/

Le site déjà fabriqué est dans la branche `gh-pages`.

## Publication automatique

Chaque envoi sur `main` lance `.github/workflows/site.yml` : contrôle des fiches, fabrication des seules vues dont la géométrie a changé, vignettes, parcours d'essai dans Chrome, puis publication. Une étape en échec bloque la publication ; le site en ligne reste celui d'avant. Une demande de fusion passe les mêmes contrôles, sans publier.

## Organisation

- `scad/<vue>.scad` : géométrie. `scad/themes/<vue>.json` : pièces, fiches, matières, éclaté, sources.
- `scad/site.json` : rubriques et ordre des vues. `scad/materiaux.json` : matières partagées.
- `web/` : visualiseur (HTML, CSS, JavaScript, three.js inclus).
- `outils/` : calcul des formes complexes, contrôles, vignettes.
- `BRIEF.md` : règles de modélisation. `docs/` : recherches et sources.

## Limites

Les cotes et les valeurs des fiches sont des ordres de grandeur. Pour une intervention, la documentation du constructeur fait foi.

## Licence

GPLv3 (`GPL-3.0-only`). three.js, inclus dans `web/vendor/three`, reste sous licence MIT. Détail dans `LICENSING.md`.

Modèles et fiches produits avec l'aide de Claude (Anthropic), contrôlés par des mesures de collision et recoupés sur les sources citées.
