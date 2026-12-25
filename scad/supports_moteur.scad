// Thème SUPPORTS MOTEUR ET BOÎTE — berline compacte, 4 cylindres essence transversal, traction.
// Repère : X vers l'avant, Y vers la gauche, Z vers le haut. Unités : mm.
// Origine : sur l'axe du vilebrequin, dans le plan de joint moteur / boîte (y = 0).
// Moteur côté droit (Y < 0, distribution en bout), boîte côté gauche (Y > 0), échappement vers l'arrière (X < 0).
// Suspension pendulaire à trois points : support moteur hydroélastique sur le longeron droit, support de boîte sur le
// longeron gauche (le poids y repose), biellette anti-couple en bas, de la boîte au berceau (elle ne porte pas de poids,
// elle retient le basculement). Pièces modélisées montées ; l'éclaté est fait par le visualiseur.
// Les formes (sup_m_…) sont écrites par outils/supports_moteur_formes.py.
include <common.scad>
include <supports_moteur_formes.scad>
