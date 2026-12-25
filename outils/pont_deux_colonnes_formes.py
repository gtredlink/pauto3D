#!/usr/bin/env python3
"""Écrit scad/themes/pont_deux_colonnes.json : fiches, matières et écartements du pont à deux colonnes."""
import json, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
E = "Réseau du fabricant du pont ou distributeurs d'équipement de garage"
D = "Distributeurs d'équipement et d'outillage de garage"
CH = [0, -930, 0]                                         # sortie du chariot, par l'ouverture de la colonne
VI = [0, -420, 0]
def plus(a, *b): return [a[i] + sum(x[i] for x in b) for i in range(3)]
def g(call, mat, ex=(0, 0, 0), label=None, variante=False):
    q = {"call": call, "mat": mat, "explode": list(ex)}
    if label: q["label"] = label
    if variante: q["variante"] = True
    return q
A = "Colonne maîtresse, assemblée"; H = "Version hydraulique"
P = []
def piece(id, libelle, canal, fam, precision, qte, position, conseil, geo, assoc, **k):
    P.append({"id": id, "num": len(P) + 1, "libelle": libelle, "vendable": True, "canal": canal, "sous_familles": fam, "precision": precision, "qte": qte,
              "position": position, "conseil": conseil, "associees": assoc, "explode": geo[0]["explode"], "geo": geo, **k})

piece("pont", "Pont élévateur à deux colonnes", D + " ; pose et mise en service par un installateur",
      ["Électromécanique, vis et écrou, un moteur par colonne", "Hydraulique, vérins et chaînes", "À embase au sol", "Sans embase, liaison par le haut", "Bras symétriques ou asymétriques", "Capacité renforcée pour utilitaire"],
      "Le pont le plus courant en mécanique générale : il prend le véhicule par le bas de caisse, les roues pendent et tout le dessous reste libre. Ordre de grandeur en 3 à 3,5 t : levée de 1,9 à 2 m en 40 s environ, 2,4 à 2,5 m de passage entre colonnes. Norme de construction : EN 1493. Modèle représenté : 3,2 t, colonnes de 2 839 mm",
      "1", "Travée d'atelier, bras rentrés pour laisser passer le véhicule",
      "Avant de lever : poids sous la capacité, répartition avant-arrière dans les limites du pont, portières fermées. Régler les quatre tampons sous les points de levage du constructeur, lever de quelques centimètres, secouer le véhicule, contrôler l'assise, puis monter. Personne dessous pendant le mouvement. Déposer un moteur ou un pont arrière déplace le centre de gravité : ajouter une chandelle haute. Vérification générale périodique tous les 12 mois (arrêté du 1er mars 2004), rapport conservé.",
      [g("pd_m_colonne();", "pe_gris", label=A), g("pd_m_carter();", "pe_bleu", label=A), g("pd_m_vis();", "pe_acier", label=A), g("pd_m_bras();", "pe_chariot", label=A), g("p2_liaison();", "pe_sombre", label=A), g("pd_m_noir();", "pe_gomme", label=A), g("pd_m_secteurs();", "pe_zinc", label=A)],
      ["tampons", "bras", "ecrous", "commande"], ancre=[0, -1590, 1900])
piece("colonne", "Colonne", E, ["Colonne maîtresse, avec la commande", "Colonne opposée", "Extension de hauteur"],
      "Profil en C, ouvert vers le véhicule : le chariot coulisse à l'intérieur. Toute la charge, décalée vers le centre, tire sur le haut de la colonne et sur les chevilles. La platine du haut porte la vis et le moteur",
      "2", "De part et d'autre du véhicule",
      "Chercher fissure aux soudures du pied, déformation des lèvres et trace d'usure à l'intérieur. Contrôler l'aplomb dans les deux sens. Graisser les pistes du chariot tous les six mois environ. Ne jamais percer ni souder une colonne.",
      [g("pd_colonne();", "pe_gris")], ["embase", "chariot"])
piece("carter", "Carter de protection", E, ["Carter de tête de colonne", "Protection de vis ou de chaîne", "Jeu de fixations"],
      "Couvre le moteur, la courroie et les poulies. Sur la colonne, une bande souple ou une tôle protège la vis de la poussière", "2", "En tête de colonne",
      "Le remonter avant toute remise sous tension : la courroie et les poulies happent les doigts. Le déposer pont en bas, interrupteur général coupé et cadenassé.",
      [g("p2_capot();", "pe_bleu", [0, 0, 540]), g("p2_bandeau();", "pe_bleu", [0, 170, 0], "Bandeau de colonne")], ["entrainement"])
piece("entrainement", "Moteur, courroie et poulies", E + " ; courroie en fourniture industrielle",
      ["Moteur triphasé avec protection thermique", "Courroie à nervures ou courroie crantée", "Poulie motrice", "Poulie de vis"],
      "Un moteur par colonne entraîne la vis par une courroie : petite poulie au moteur, grande poulie sur la vis, donc vitesse réduite et couple multiplié. Ordre de grandeur : 2,4 à 3 kW par colonne, 400 V triphasé", "1 par colonne", "En tête de colonne, sous le carter",
      "Contrôler la courroie une fois par an : usure, propreté, tension. Courroie grasse, craquelée ou qui patine : la remplacer. Trop tendue, elle use le palier de la vis. Moteur chaud ou protection qui déclenche : chercher d'abord surcharge, vis sèche ou phase manquante.",
      [g("pd_moteur();", "pe_moteur", [0, 0, 240], "Moteur"), g("pd_arbre();", "pe_acier", [0, 0, 240], "Moteur"), g("pd_support();", "pe_zinc", [0, 0, 190], "Support de moteur"), g("pd_poulie_moteur();", "pe_alu", [0, 0, 140], "Poulie motrice"), g("pd_courroie();", "pe_gomme", [0, 0, 90], "Courroie"), g("pd_poulie_vis();", "pe_alu", [0, 0, 40], "Poulie de vis")],
      ["vis", "carter"])
piece("vis", "Vis de levage et paliers", E, ["Vis à filet trapézoïdal", "Butée ou roulement supérieur", "Palier inférieur", "Feutre et réserve de lubrifiant"],
      "Elle tourne sans monter ni descendre : c'est l'écrou, donc le chariot, qui se déplace. Suspendue à sa butée haute, elle travaille en traction. Le pas est assez faible pour que la charge ne redescende pas seule, moteur arrêté", "1 par colonne", "À l'intérieur de la colonne",
      "Lubrifiant selon la notice : huile ou graisse, jamais un mélange des deux. Une vis sèche use l'écrou en quelques mois. Limaille couleur bronze au pied de la colonne, bruit ou à-coups : arrêter le pont et contrôler l'écrou. Filet marqué : remplacer vis et écrous ensemble.",
      [g("pd_vis();", "pe_acier", VI, "Vis de levage"), g("pd_butee();", "pe_chrome", plus(VI, [0, 0, 110]), "Butée supérieure"), g("pd_palier_bas();", "pe_sombre", plus(VI, [0, 0, -20]), "Palier inférieur")],
      ["ecrous", "entrainement"])
piece("ecrous", "Écrou porteur et écrou de sécurité", E, ["Écrou porteur en bronze ou en polymère", "Écrou de sécurité en acier", "Jeu des deux écrous", "Vis de contrôle d'usure"],
      "L'écrou porteur supporte le chariot : plus tendre que la vis, il s'use à sa place. L'écrou de sécurité le suit sans charge, quelques millimètres plus bas. Si le filet du premier cède, le second retient la charge et permet seulement de descendre", "1 jeu par colonne", "Sur la vis, sous la platine du chariot",
      "L'usure rapproche les deux écrous : c'est ce jeu que l'on mesure, tous les six à douze mois. Limite selon le pont, de 1 à 3 mm d'usure : prendre celle de la notice. Limite atteinte : pont arrêté, remplacement par jeu. Si l'écrou de sécurité a porté, ne plus relever. Régler le jeu d'origine au montage, sinon l'usure suivante est invisible.",
      [g("pd_ecrou_porteur();", "pe_bronze", plus(VI, [0, 0, 900]), "Écrou porteur"), g("pd_ecrou_securite();", "pe_zinc", plus(VI, [0, 0, 700]), "Écrou de sécurité"), g("pd_vis_controle();", "pe_rouge", plus(VI, [90, 0, 790]), "Vis de contrôle d'usure")],
      ["vis", "chariot"])
piece("chariot", "Chariot et patins de guidage", E, ["Chariot nu", "Jeu de patins en polymère", "Galets de guidage"],
      "Il monte dans la colonne et porte les deux bras. Le poids le fait basculer vers le véhicule : les patins du haut appuient d'un côté, ceux du bas de l'autre, et guident sans contact entre métaux", "1 par colonne", "Dans la colonne",
      "Jeu excessif, bras qui pique du nez ou colonne marquée : remplacer les patins, par jeu complet. Ordre de grandeur sur une notice : 0,5 mm de jeu d'usure. Contrôler les soudures de la chape des bras.",
      [g("pd_chariot();", "pe_chariot", CH, "Chariot"), g("pd_patins();", "pe_vert", plus(CH, [0, 60, 860]), "Patins de guidage")], ["bras", "ecrous", "colonne"])
piece("butoir", "Protège-portière", D, ["Butoir en caoutchouc", "Bande adhésive en mousse", "Rouleau vertical"],
      "Évite que la portière ouverte tape contre le chariot ou la colonne", "2", "Sur la face du chariot, à hauteur de portière",
      "Le remplacer s'il est coupé ou décollé. Toujours refermer les portières avant de lever ou de descendre.",
      [g("pd_butoir();", "pe_gomme", plus(CH, [0, -420, 330]))], ["chariot"])
piece("bras", "Bras télescopique et axe", E, ["Bras court, côté moteur", "Bras long", "Bras à double extension", "Axe de pivot"],
      "Il pivote sur le chariot et s'allonge pour atteindre le point de levage. Bras courts du côté du moteur, bras longs de l'autre, sur les ponts asymétriques. Ordre de grandeur : de 0,6 m rentré à 1,2 m sorti ; certains bras longs atteignent 1,5 m", "4", "Deux par chariot",
      "Contrôler flexion, fissure, jeu à l'axe et butée de fin de course de l'extension : un bras sans butée se déboîte. Extensions légèrement huilées tous les six mois. Un bras plié se remplace, il ne se redresse pas.",
      [g("pd_bras(0);", "pe_jaune", plus(CH, [420, -330, 0]), "Bras court"), g("pd_bras(1);", "pe_jaune", plus(CH, [-520, -330, 0]), "Bras long"), g("pd_axe(1);", "pe_acier", plus(CH, [0, 0, 330]), "Axe de pivot"), g("pd_axe(-1);", "pe_acier", plus(CH, [0, 0, 330]), "Axe de pivot")],
      ["verrouillage", "tampons"])
piece("verrouillage", "Verrouillage des bras", E, ["Secteur denté du bras", "Doigt à pignon", "Ressort de rappel", "Tirette"],
      "Bras libres en position basse, bloqués dès que le chariot quitte le sol : le doigt descend sous l'effet de son ressort et ses dents prennent celles du bras. Sans lui, un bras peut pivoter et le véhicule tomber", "4", "Au pivot de chaque bras",
      "À contrôler chaque jour : doigt libre, dents entièrement engagées. Dents à la brosse, une trace de graisse. Dent cassée ou doigt tordu : remplacer le secteur et le doigt ensemble. Pont levé, essayer de pousser chaque bras à la main avant de monter plus haut.",
      [g("pd_secteurs();", "pe_zinc", plus(CH, [0, 0, 190]), "Secteur denté"), g("pd_doigts();", "pe_rouge", plus(CH, [0, 0, 270]), "Doigt de verrouillage"), g("pd_ressorts();", "pe_chrome", plus(CH, [0, 0, 440]), "Ressort de rappel")],
      ["bras"])
piece("tampons", "Tampon de levage et vis de réglage", D, ["Tampon rond en caoutchouc", "Tampon à encoche pour bas de caisse à arête", "Vis de réglage simple ou double", "Rehausse pour utilitaire et 4×4"],
      "Quatre points d'appui réglables en hauteur par une vis : le véhicule reste horizontal même si ses points de levage ne le sont pas. Ordre de grandeur : 85 à 160 mm du sol en position basse", "4", "Au bout de chaque bras",
      "Contrôler le caoutchouc chaque semaine : coupé, gras ou durci, il se remplace. Vis propre, légèrement huilée, jamais dévissée au-delà de son repère. Rehausses prévues par le fabricant seulement. Véhicule électrique : appui sur les seuls points du constructeur, jamais sous la batterie.",
      [g("pd_tampon(0);", "pe_gomme", plus(CH, [420, -330, 260]), "Tampon"), g("pd_tampon(1);", "pe_gomme", plus(CH, [-520, -330, 260]), "Tampon"), g("pd_tampon_vis(0);", "pe_acier", plus(CH, [420, -330, 130]), "Vis de réglage"), g("pd_tampon_vis(1);", "pe_acier", plus(CH, [-520, -330, 130]), "Vis de réglage")],
      ["bras", "pont"])
piece("synchronisation", "Capteur de position et synchronisation", E, ["Capteur de rotation de vis", "Fin de course haut et bas", "Câble de liaison", "Caniveau de sol ou arche"],
      "Rien de mécanique ne relie les deux vis, seulement un câble sous le caniveau de sol : un capteur compte les tours de chacune et la commande arrête un instant le moteur en avance pour garder les deux chariots au même niveau. D'autres ponts relient les colonnes par une chaîne, un arbre ou des câbles", "1 capteur par colonne", "En tête de colonne ; liaison au sol ou par le haut",
      "Pont qui s'arrête ou monte par à-coups : contrôler distance et propreté du capteur, connecteur, câble écrasé sous le caniveau. Ne jamais ponter un capteur : un chariot plus haut que l'autre fait glisser le véhicule.",
      [g("pd_disque();", "pe_zinc", [210, 0, 20], "Disque de comptage"), g("pd_capteur();", "pe_cuivre", [330, 0, 20], "Capteur de rotation")], ["commande", "entrainement"])
piece("commande", "Coffret de commande", E, ["Coffret complet", "Boutons de montée et de descente", "Arrêt d'urgence", "Interrupteur général cadenassable", "Carte de commande et contacteurs"],
      "Commande à action maintenue : relâcher le bouton arrête le mouvement. Sur beaucoup de ponts, la descente s'arrête à une dizaine de centimètres du sol, puis reprend avec un signal sonore quand on appuie de nouveau, pour protéger les pieds", "1", "Sur la colonne maîtresse",
      "Essayer l'arrêt d'urgence et le relâchement des boutons. Relever le code affiché avant de couper. Interrupteur général coupé et cadenassé avant d'ouvrir ; intervention réservée à un électricien habilité.",
      [g("pd_m() p2_boitier();", "pe_noir", [330, 0, 0], "Coffret"), g("pd_m() p2_boutons_noirs();", "pe_gris", [400, 0, 0], "Montée et descente"), g("pd_m() p2_bouton_jaune();", "pe_jaune", [400, 0, 0], "Arrêt d'urgence"), g("pd_m() p2_bouton_rouge();", "pe_rouge", [440, 0, 0], "Arrêt d'urgence"), g("pd_m() p2_afficheur();", "pe_ecran", [400, 0, 0], "Afficheur")],
      ["synchronisation"])
piece("embase", "Embase et chevilles d'ancrage", E + " ; chevilles en fourniture professionnelle", ["Embase au sol", "Cheville mécanique à expansion", "Tige et scellement chimique", "Cales de mise à niveau"],
      "Les chevilles empêchent la colonne de basculer vers le véhicule. Ordre de grandeur : 8 à 12 chevilles pour le pont, diamètre 12 à 20 mm, béton C20/25 au moins ; l'épaisseur de dalle demandée va jusqu'à 200 ou 300 mm selon le pont", "1 par colonne", "Au pied des colonnes",
      "Suivre la notice du pont pour le béton, l'épaisseur et le couple (exemple : 100 à 120 Nm pour des chevilles M20). Resserrer à la clé dynamométrique tous les six mois. Béton neuf : attendre trois à quatre semaines. Cheville qui tourne ou béton fissuré : pont arrêté.",
      [g("p2_embase();", "pe_gris", [0, 0, -260], "Embase"), g("p2_chevilles();", "pe_zinc", [0, 0, -150], "Écrous de cheville"), g("pd_cheville();", "pe_zinc", [230, 0, -40], "Cheville mécanique entière", True), g("pd_cheville_bague();", "pe_acier", [230, 0, -40], "Cheville mécanique entière", True)],
      ["colonne"])
piece("hydraulique", "Entraînement hydraulique (autre conception)", E + " ; pochette de joints chez les spécialistes de l'hydraulique", ["Vérin de colonne", "Chaîne de levage", "Câble de synchronisation", "Cliquet et électroaimant", "Groupe hydraulique"],
      "Sur l'autre grande famille de ponts, un vérin par colonne pousse une roue ; la chaîne qui passe dessus tire le chariot, deux fois plus vite que la tige. Deux câbles croisés gardent les chariots au même niveau. À l'arrêt, le chariot repose sur un cliquet, pas sur l'huile", "1 ensemble par colonne", "À la place de la vis et de l'écrou",
      "Descendre sur les cliquets avant de passer dessous et vérifier qu'ils sont enclenchés des deux côtés. Régler les câbles à tension égale, les graisser tous les deux mois environ, remplacer un câble dont un brin est cassé. Chaîne allongée ou piquée, vérin qui suinte : pont arrêté.",
      [g("pd_h_verin();", "pe_moteur", label="Vérin", variante=True), g("pd_h_tige();", "pe_chrome", label="Tige de vérin", variante=True), g("pd_h_roue();", "pe_alu", label="Roue de chaîne", variante=True), g("pd_h_chaine();", "pe_acier", label="Chaîne de levage", variante=True), g("pd_h_cables();", "pe_zinc", label="Câble de synchronisation", variante=True), g("pd_h_cremaillere();", "pe_gris", label="Crans de sécurité", variante=True), g("pd_h_cliquet();", "pe_rouge", label="Cliquet", variante=True), g("pd_h_aimant();", "pe_noir", label="Électroaimant", variante=True)],
      ["vis", "ecrous"])
ref = json.load(open(f"{R}/scad/themes/pont_elevateur.json"))
mat = dict(ref["materiaux"]); mat["pe_chariot"] = {"color": [0.2, 0.25, 0.32], "metalness": 0.2, "roughness": 0.42}; mat["pe_cuivre"] = {"color": [0.72, 0.4, 0.18], "metalness": 0.8, "roughness": 0.35}
used = {q["mat"] for p in P for q in p["geo"]}
T = {"id": "pont_deux_colonnes", "titre": "Pont élévateur à deux colonnes", "scad": "pont_deux_colonnes.scad", "camera": [1, -0.7, 0.36], "materiaux": {k: v for k, v in mat.items() if k in used},
     "sources": ["Cotes et puissance : brochure de ponts à deux colonnes 3,2 t, https://ravaglioli.com/wp-content/uploads/brb_media/00554382_2-post-lifts-kpn32-series-br-fr-2026-1.pdf",
        "Écrous, courroie, synchronisation, chevilles, entretien : notice de ponts électromécaniques 3 à 4 t, https://www.autosfera.lt/images/Manuals/Slift/230-235-240-E3-manual-en.pdf",
        "Usure de l'écrou, verrouillage des bras, lubrification : notice BA364501, pages 8, 28 et 31 à 34, https://www.maha.de/",
        "Version hydraulique, câbles, sol : https://www.twinbusch.de/twimg/fr/content/downloads/handbuecher/pdf/2-saeulen/twinbusch_242-e_handbuch_fr.pdf et https://www.twinbusch.de/twimg/fr/content/downloads/handbuecher/pdf/2-saeulen/twinbusch_280_handbuch_fr.pdf",
        "Limite d'usure de l'écrou : https://2mhp.fr/lentretien-du-materiel/", "Vérification périodique de 12 mois : https://lorraine.msa.fr/lfp/documents/98910/101660182/Fiche+-+La+v%C3%A9rification+des+engins+et+accessoires+de+levage.pdf"],
     "pieces": P}
json.dump(T, open(f"{R}/scad/themes/pont_deux_colonnes.json", "w"), ensure_ascii=False, indent=1)
