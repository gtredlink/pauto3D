// Vue LIGNE D'ÉCHAPPEMENT ET POST-TRAITEMENT DIESEL (filtre à particules, SCR, AdBlue) : 4 cylindres diesel transversal.
// Repère véhicule : x vers l'avant, y vers la gauche, z vers le haut ; origine au centre de la sortie de turbine.
// Ordre des gaz : sortie de turbine (bride 3 goujons), sonde lambda et température avant catalyseur d'oxydation, catalyseur
// d'oxydation, collier en V, température et prise de pression avant filtre, filtre à particules, prise de pression et
// température après filtre, capteur NOx amont, flexible, injecteur d'AdBlue incliné, mélangeur à ailettes, catalyseur SCR
// (bloc d'ammoniac en sortie), capteur NOx aval, silencieux arrière transversal. Réservoir d'AdBlue à l'arrière gauche avec
// son module (pompe, jauge, chauffage) et conduite chauffée jusqu'à l'injecteur. Tubes droits raccourcis.
// Les pièces sont des polyèdres fermés écrits par outils/echappement_diesel_formes.py (cotes à modifier là-bas) ; les corps
// coupés ont un panneau séparé (ecd_..._fenetre) : fermé en position montée, il s'écarte à l'éclaté et montre l'intérieur.
include <common.scad>
include <echappement_diesel_formes.scad>
