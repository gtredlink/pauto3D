#!/usr/bin/env python3
"""Écarts de l'éclaté de la voiture d'accueil (mm), communs aux quatre motorisations : python3 outils/eclate_voiture.py
Rien ne descend sous le sol. coupe = [axe, seuil, écart au-dessus du seuil, écart au-dessous] : voir moities() dans web/app.js."""
import json
E = dict(contexte_caisse=[0,0,1350], contexte_vitrage=[0,0,1700], contexte_habitacle=[0,0,560], carrosserie=[0,0,1350], essuyage=[260,0,1050], direction=[60,0,330],
  moteur=[620,0,330], distribution=[620,-430,330], suralimentation=[1050,260,330], embrayage=[620,420,330], refroidissement=[1500,0,60], filtration=[850,-560,760],
  allumage=[620,0,820], demarrage_charge=[1000,620,560], climatisation=[330,0,640], alimentation=[-250,0,330], echappement=[0,0,0],
  hybridation=[620,420,330], batterie_ht=[0,0,150], traction_electrique=[650,0,330], recharge=[950,420,560], outillage=[-300,-1500,0], consommables=[-300,-1500,0], vetements=[-300,-1500,0], vitrage=[0,0,1700])
C = dict(pneumatiques=["y",0,[0,620,0],[0,-620,0]], freinage=["y",0,[0,330,0],[0,-330,0]], suspension=["y",0,[0,130,0],[0,-130,0]], transmission=["y",0,[0,170,0],[0,-170,0]],
  eclairage=["x",-1300,[760,0,420],[-620,0,420]])
G = dict(zone_freinage_servo=[330,0,640], zone_suspension_traverse=[0,0,0], hyb_onduleur=[620,420,620], hyb_onduleur_cables=[620,420,475], hyb_recharge=[0,-620,420], hyb_recharge_cables=[0,-620,420], hab_portes=["y",0,[0,760,560],[0,-760,560]])
for v in ("vehicule", "vehicule_diesel", "vehicule_ev", "vehicule_hybride"):
    f = f"scad/themes/{v}.json"; d = json.load(open(f))
    for p in d["pieces"]:
        p["explode"] = E.get(p["id"], [0,0,0]); p.pop("coupe", None)
        for g in p["geo"]:
            g.pop("coupe", None); g.pop("explode", None); k = g["call"].split("(")[0]; x = G.get(k)
            if x is None: x = C.get(p["id"])
            if x and isinstance(x[0], str): g["coupe"] = x
            elif x is not None: g["explode"] = x
    json.dump(d, open(f, "w"), ensure_ascii=False, indent=1)
