// Thème PNEUMATIQUES (structure et familles) — pneu tourisme radial sans chambre, cote d'exemple 205/55 R16.
// Repère commun avec le thème « roues » : origine au centre de la roue ; Y = axe de roue, +Y vers l'extérieur du véhicule
// (flanc marqué) ; X vers l'avant, Z vers le haut. Unités : mm. Pas de jante : elle est dans le thème « roues ».
// Angles comptés de +X (avant) vers +Z (haut). Corps complet de 100° à 360°, tranches des couches visibles sur ses deux coupes ;
// secteur ouvert de 0° à 100° : bande de roulement jusqu'à 80°, sous-couche 71°, nappe de recouvrement 58°, ceintures 45° et 32°,
// carcasse 17°, gomme intérieure 0°. Les câbles nus dépassent de 6 à 7° du bord de leur nappe.
// Géométrie représentative de la famille : aucune sculpture ni aucun marquage de manufacturier.
// Maillages calculés par outils/pneus_formes.py (section du pneu, sculpture, câbles, marquage et étiquette).
include <common.scad>
include <pneus_formes.scad>

// ---------- cotes utiles à la jante (thème « roues »)
PN_RJ = 203.2;          // rayon d'assise des talons (16 pouces)
PN_RE = 316;            // rayon extérieur neuf : 203,2 + 0,55 x 205
PN_YF = 82.3;           // |y| de la face d'appui du talon contre le rebord de jante (jante 6,5 J : 165 mm entre rebords)
PN_RF = 219;            // hauteur maximale du rebord de jante sous le cordon de protection
PN_YT = [63.5, 80];     // |y| de l'assise cylindrique du talon, de la pointe au rebord
