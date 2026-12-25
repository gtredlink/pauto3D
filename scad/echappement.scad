// Vue LIGNE D'ÉCHAPPEMENT ESSENCE : berline compacte, 4 cylindres essence transversal, filtre à particules essence (GPF).
// Repère véhicule : x vers l'avant, y vers la gauche, z vers le haut ; origine au centre de la face d'échappement de la
// culasse (côté tablier), à hauteur des conduits ; entraxe des cylindres 85 et goujons comme dans culasse.scad.
// Ordre de la ligne : joint et collecteur 4 en 1, sonde amont, tube de descente avec précatalyseur, flexible sur rotule à
// ressorts, catalyseur, sonde aval, filtre à particules et ses deux prises de pression, silencieux intermédiaire, passage
// d'essieu, silencieux arrière transversal. Tubes droits raccourcis : 1,9 m au total au lieu de 3,8 m environ.
// Les pièces sont des polyèdres fermés écrits par outils/echappement_formes.py (cotes à modifier là-bas) ; les corps coupés
// ont un panneau séparé (ech_..._fenetre) : fermé en position montée, il s'écarte à l'éclaté et montre l'intérieur.
// Aucune pièce diesel : voir echappement_diesel. Un module par morceau, en position montée ; mm.
include <common.scad>
include <echappement_formes.scad>
