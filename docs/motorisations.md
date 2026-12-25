# Motorisations automobiles — référence pour la modélisation des vues éclatées

## 0. Objet, véhicule de référence et repère

Ce document briefe les agents qui modélisent les pièces du démonstrateur. Il décrit, pour quatre
motorisations, ce qui existe réellement sur une berline compacte européenne récente (segment C,
2015-2025), où c'est monté, comment c'est conçu et ce qui manque au site.

Le véhicule de référence est celui des scènes `scad/vehicule.scad` et `scad/vehicule_ev.scad` :
berline compacte générique, moteur transversal avant, traction, conduite à gauche.

Toutes les positions sont données dans le repère du projet (`scad/common.scad`) :
**X vers l'avant, Y vers la gauche, Z vers le haut, origine au sol à l'aplomb de l'essieu avant.**
Sur une voiture à conduite à gauche, Y positif est donc le côté conducteur, Y négatif le côté passager.

## 1. État du site au 2026-12-14 à 22 h 20

Constat fait en lisant `scad/site.json`, les manifestes `scad/themes/*.json` et les en-têtes des
fichiers `.scad`. D'autres personnes travaillent en même temps sur le site : ce constat peut déjà
avoir bougé au moment où vous le lisez.

### 1.1 Trois états possibles pour un thème

| État | Signification | Thèmes concernés |
|---|---|---|
| Modélisé | Manifeste présent dans `scad/themes/` | 28 thèmes, dont `injection_directe_essence` (apparu à 21 h 57) et `injection_diesel` (apparu à 22 h 09, pendant la rédaction) |
| Déclaré sans manifeste | Présent dans `site.json`, aucune pièce | `batterie_traction`, `moteur_electrique`, `electronique_puissance`, `gestion_thermique_ve`, `recharge` |
| Absent | Ni dans `site.json`, ni manifeste | Suralimentation, dépollution diesel, recirculation des gaz (EGR), réservoir et circuit de carburant complet, hybride |

Conséquence : « Gestion thermique VE », « Batterie de traction », « Recharge » et « Onduleur et
convertisseur » n'ont pas à être créés. Ils sont déclarés et attendent leurs pièces. Les listes de
pièces proposées plus bas servent à les peupler.

### 1.2 Thèmes déjà modélisés qui ne sont pas justes pour toutes les motorisations affichées

Ces thèmes sont affichés pour une motorisation dont ils montrent des pièces qui n'existent pas sur
elle. Un mécanicien le verrait tout de suite.

| Thème | Affiché pour | Pièces fausses pour le véhicule électrique | Remarque |
|---|---|---|---|
| Filtration | essence, diesel, électrique | Filtre à huile, boîtier et couvercle de filtre à huile, filtre à carburant, raccord de carburant | Sur un véhicule électrique, seul le filtre d'habitacle subsiste. Le filtre à gazole diesel (décanteur d'eau) n'est pas montré. |
| Démarrage et charge | essence, diesel, électrique | Alternateur, poulie roue libre, régulateur, démarreur, contacteur et lanceur | Sur un véhicule électrique, la batterie 12 V est rechargée par le convertisseur DC/DC ; il n'y a ni démarreur ni alternateur. |
| Climatisation | essence, diesel, électrique | Embrayage magnétique du compresseur ; compresseur entraîné par courroie | Le véhicule électrique a un compresseur électrique haute tension sans poulie. |
| Commande de freinage | essence, diesel, électrique | Flexible de dépression et clapet anti-retour (s'il n'y a ni pompe à vide électrique ni servofrein électrique dans la scène) | Le servofrein à dépression suppose une source de vide : collecteur (essence atmosphérique), pompe à vide mécanique (diesel, essence turbo) ou électrique. Voir §6. |

D'autres thèmes mélangent les motorisations sans le dire :

- **Ligne d'échappement** : l'en-tête annonce une essence Euro 6d avec filtre à particules essence
  (GPF). Le « Filtre à particules / à suie » et le « Capteur, pression des gaz d'échappement » sont
  donc ceux d'un GPF. La ligne diesel (catalyseur d'oxydation, FAP, injecteur AdBlue, SCR, capteurs
  NOx) n'existe pas.
- **Allumage et préchauffage** : bougies d'allumage et bobines (essence) côte à côte avec bougies et
  boîtier de préchauffage (diesel). Un moteur n'a jamais les deux.
- **Injection essence indirecte** : le thème contient une « Vanne EGR » et un circuit **avec retour**
  (régulateur en bout de rampe, référencé à la dépression du collecteur). Les deux sont peu
  représentatifs d'un moteur multipoint 2015-2025 (voir §2).
- **Embiellage** montre un volant moteur rigide avec couronne ; **Embrayage** montre un volant
  bimasse. Les deux existent, mais pas sur le même moteur : il faut le dire dans les fiches.

### 1.3 Incohérence d'implantation entre la scène véhicule et les thèmes

Les thèmes récents placent l'admission **à l'avant** de la culasse et l'échappement **à l'arrière**,
côté tablier :

- `echappement.scad` : « le collecteur est à l'arrière du moteur » ;
- `alimentation_injection.scad` et `injection_directe_essence.scad` : origine sur la « face avant de
  la culasse », côté admission.

La scène d'accueil `vehicule.scad` mélange les deux dispositions : le manchon d'air arrive sur la
face avant du moteur (x = 380, `zone_filtration`), mais la rampe d'injection est derrière le bloc
(x = 110, `zone_alimentation`) et le catalyseur devant (x = 480, presque contre le radiateur,
`zone_echappement`). Les deux orientations existent dans la réalité (la face échappement varie selon
les moteurs, §2.4), mais une même voiture n'en a qu'une. L'orientation des thèmes correspond aux
moteurs transversaux du groupe Volkswagen (voir §3.4). Il faut choisir un moteur de référence et
aligner la scène véhicule et les thèmes dessus.

Les thèmes `culasse`, `kit_distribution` et `courroie_accessoires` utilisent un repère moteur
(X = axe du vilebrequin, distribution vers -X). Pour les recaler dans le véhicule, la distribution
est à droite du véhicule (Y négatif) et la boîte à gauche (Y positif), ce qui correspond à la
disposition majoritaire des tractions à moteur transversal
([kfz-tech.de, boîte de traction transversale](https://www.kfz-tech.de/Engl/UngleichachsigesGetriebe.htm) :
la boîte est « le plus souvent à gauche », avec quelques exceptions inversées).

### 1.4 Comment lire la suite

- Les faits viennent de pages publiques citées en lien. Toutes n'ont pas été ouvertes : certaines
  ne sont connues que par l'extrait renvoyé par le moteur de recherche. L'annexe en fin de document
  classe chaque source en « page lue » ou « extrait seulement ». Un fait qui ne repose que sur un
  extrait est à confirmer avant d'en faire une consigne.
- Ce qui ne vient d'aucune source est marqué **« usuel, non sourcé »** ou **« non vérifié »**. Ce
  sont des points de départ pour le modeleur, pas des références.
- Les normes payantes (NF C 18-550, IEC 62196, ISO 17840) sont citées par leurs pages publiques de
  présentation ; leur texte n'a pas été consulté.
- Les libellés de famille suivent le style des catalogues TecDoc, Autodoc, Oscaro et Mister-Auto
  déjà employé dans `themes.json` (« Pièce, précision »). Ils n'ont pas été vérifiés un par un dans
  TecDoc, dont l'accès est réservé aux professionnels.
- Les pages « SSP p. X » renvoient au programme d'autoformation Volkswagen 820433 (§4.1).

## 2. Essence à injection indirecte (multipoint, MPI)

### 2.1 Ce que c'est en 2015-2025

Sur le segment C, l'injection indirecte est devenue **minoritaire** entre 2015 et 2025. Elle reste
sur les versions d'entrée de gamme atmosphériques et sur certains moteurs hybrides. Cette tendance
est cohérente avec les gammes des constructeurs consultées, mais aucune source trouvée ne la chiffre.

Exemples réels :

- **Peugeot 308 II 1.2 PureTech 82** (code EB2F, 3 cylindres atmosphérique) : sous 90 ch, le
  1.2 PureTech est atmosphérique à « injection indirecte basse pression »
  ([fiches-auto.fr, fiabilité du 1.2 PureTech](https://www.fiches-auto.fr/articles-auto/fiabilite-moteurs-essence/s-2279-fiabilite-du-12-puretech.php)).
  PSA appelle ces versions atmosphériques « VTi » (1.2 VTi de 60 kW, 2012) et les versions turbo
  « e-THP » ([présentation PSA aux Arts et Métiers, 2014](https://am.arts-et-metiers.asso.fr/manifestation_cr/840_compte_rendu.pdf)).
  **Contradiction relevée :** la fiche L'argus de la même version indique « injection directe
  essence » ([L'argus, 308 II 1.2 PureTech 82](https://www.largus.fr/fiche-technique/Peugeot/308/II/2015/Berline+5+Portes/12+Puretech+82ch+Style+5p-1500073.html)).
  Les autres sources et la désignation VTi indiquent que L'argus se trompe.
- **Renault Mégane IV 1.6 SCe 115** (code H4M) : injection multipoint dans le collecteur, 1598 cm³
  ([auto-data.net](https://www.auto-data.net/en/renault-megane-iv-1.6-sce-115hp-22552)).
- **Toyota Corolla hybride 1.8** (2ZR-FXE) : cycle Atkinson, injection indirecte seule d'après un
  extrait de recherche dont la source n'a pas pu être identifiée (le résumé SAE consulté ne le dit
  pas clairement) ; **à confirmer** ([SAE 2016-01-0684](https://saemobilus.sae.org/downloads/papers/2016-01-0684/Full%20Text%20PDF)).
  Les moteurs Toyota plus récents dits **D-4S** combinent injection directe et indirecte sur le même
  cylindre ([Toyota, moteurs](https://global.toyota/en/powertrain/engine/)).

### 2.2 Architecture et fonctionnement

- **Circuit carburant.** Une pompe électrique immergée dans le réservoir (unité d'alimentation)
  envoie l'essence à basse pression vers une rampe posée sur le collecteur d'admission. Un injecteur
  électromagnétique par cylindre pulvérise l'essence dans le conduit d'admission, sur la tulipe de
  la soupape. Le mélange air-essence se forme avant d'entrer dans le cylindre.
  - Pression : quelques bars. L'injecteur Bosch EV14, injecteur multipoint courant, est donné pour
    une pression système de 5 bar au plus
    ([fiche Bosch EV14](https://www.bosch-motorsport.com/content/downloads/Raceparts/Resources/pdf/Data%20Sheet_67797771_Injection_Valve_EV_14.pdf)).
    La valeur de 3 bar parfois citée pour le PureTech 82 n'a pas été retrouvée dans une source fiable.
  - Les circuits récents sont le plus souvent **sans retour** : le régulateur de pression est dans le
    module de pompe, au réservoir, et une seule conduite monte au moteur. Le circuit **avec retour**
    (régulateur en bout de rampe, référencé à la dépression du collecteur, conduite de retour) est
    l'architecture plus ancienne. *Ordre de grandeur usuel, non vérifié sur un moteur précis de la
    période.*
- **Circuit d'air.** Filtre à air → débitmètre (ou capteur de pression du collecteur) → boîtier
  papillon motorisé → collecteur d'admission (souvent en plastique) → conduits de culasse.
- **Circuit des gaz.** Collecteur d'échappement → catalyseur trois voies, avec une sonde lambda
  amont et une sonde aval → silencieux. Pas de filtre à particules en général : l'exigence en nombre
  de particules d'Euro 6 vise les moteurs à injection directe
  ([DieselNet, filtres à particules essence](https://dieselnet.com/tech/gasoline_particulate_filters.php)).
- **Recyclage des vapeurs.** Un filtre à charbon actif (canister) capte les vapeurs du réservoir ;
  une électrovanne de purge les renvoie à l'admission. Commun à toutes les motorisations essence.
- **Allumage.** Une bobine crayon par bougie, commandée par le calculateur.
- **Vide pour le servofrein.** Un moteur essence atmosphérique à papillon crée lui-même la
  dépression dans son collecteur : il n'a en général **pas de pompe à vide**. Voir §6.

### 2.3 Organes

| Famille (style catalogue) | Rôle | Emplacement | Ordres de grandeur (compacte) | Vendus avec |
|---|---|---|---|---|
| Unité d'alimentation en carburant | Pompe de gavage, jauge, souvent filtre et régulateur intégrés | Dans le réservoir, sous la banquette arrière ; accès par une trappe sous l'assise *(usuel, non sourcé)* | 3 à 5 bar (voir EV14 ci-dessus) ; réservoir 50 à 53 L ([Caradisiac, Golf 8](https://www.caradisiac.com/fiches-techniques/modele--volkswagen-golf-8/2021/viii+2.0+tdi+scr+115+bvm6/) ; [L'argus, 308 II](https://www.largus.fr/fiche-technique/Peugeot/308/II/2015/Berline+5+Portes/12+Puretech+82ch+Style+5p-1500073.html)) | Bague de serrage, joint de module |
| Filtre à carburant | Arrête les particules | Intégré au module de pompe (« à vie ») ou en ligne sous la caisse | — | Raccords rapides |
| Rampe d'injection | Distribue l'essence aux injecteurs | Sur le collecteur d'admission, face admission de la culasse | Tube acier ou inox | Injecteurs, joints |
| Injecteur | Pulvérise l'essence dans le conduit | Un par cylindre, entre rampe et collecteur | Électromagnétique, alimenté en 12 V *(usuel)* | Kit de joints, injecteur (2 joints toriques par injecteur, *usuel*) |
| Boîtier papillon | Dose l'air | Entrée du collecteur d'admission | Motorisé, avec capteur de position | Joint de boîtier |
| Débitmètre de masse d'air | Mesure l'air aspiré | Sur la durite entre boîtier de filtre et papillon | — | — |
| Capteur, pression du tuyau d'admission | Mesure la pression collecteur | Sur le collecteur | — | Joint torique |
| Valve, filtre à charbon actif | Purge du canister | Près du collecteur | — | — |
| Catalyseur | Trois voies | Au plus près du collecteur d'échappement | — | Joints, kit de montage |
| Sonde lambda (amont, aval) | Régulation et diagnostic du catalyseur | Avant et après le catalyseur | Filetage M18 × 1,5 *(usuel, non vérifié)* | — |
| Bobine d'allumage, bougie d'allumage | Allumage | Puits de bougie au centre de la culasse | Couple de bougie « par exemple 23 Nm » selon Bosch, à remplacer par la valeur du constructeur ([brochure Bosch GDI](https://www.boschaftermarket.com/xrm/media/images/country_specific/ea/parts_17/gasoline_parts_3/pdf_19/gdi_repair_en.pdf)) | — |

### 2.4 Implantation sur la compacte de référence

```
                 AVANT DU VÉHICULE (+X)
   radiateur / condenseur
   ┌──────────────────────────────────────────────┐
   │ boîtier filtre à air   (avant, à droite ou à gauche selon modèle)
   │      │ durite + débitmètre
   │      ▼
   │  papillon → collecteur d'admission + rampe + injecteurs   ← face AVANT de la culasse
   │  ┌───────────── culasse ─────────────┐
   │  │ bobines et bougies au centre      │   distribution (-Y, droite)
   │  └───────────── bloc ────────────────┘   boîte de vitesses (+Y, gauche)
   │  collecteur d'échappement + catalyseur  ← face ARRIÈRE (côté tablier)
   └──────────────────────────────────────────────┘
                 tablier, puis habitacle (-X)
   ligne d'échappement → sous le plancher, dans le tunnel → silencieux arrière
   réservoir : sous la banquette arrière, devant l'essieu arrière
```

- **Face admission / face échappement : ça varie.** Chez Volkswagen, tous les moteurs transversaux
  de la plateforme MQB (Golf VII et suivantes) ont l'admission à l'avant (côté froid) et
  l'échappement à l'arrière (côté tablier), avec le moteur incliné de 12° vers l'arrière
  ([kfz-tech.de, plateforme MQB](https://www.kfz-tech.de/Engl/Hersteller/VW/VWMQB2012.htm)).
  D'autres constructeurs ont gardé l'échappement à l'avant sur certains moteurs ; ce point n'a pas
  été vérifié pour le PureTech ni pour le SCe. Les thèmes du site suivent la disposition VW.
- **Distribution à droite, boîte à gauche** : disposition la plus fréquente
  ([kfz-tech.de](https://www.kfz-tech.de/Engl/UngleichachsigesGetriebe.htm)).
- **Rampe et injecteurs** : sur le collecteur d'admission, injecteurs inclinés vers les soupapes
  d'admission. Sur un moteur à collecteur plastique, la rampe est souvent fixée par deux vis sur le
  collecteur ou la culasse.
- **Canister, filtre et pompe** : leurs emplacements exacts n'ont pas été trouvés en source publique
  pour les modèles cités. Disposition usuelle *(non vérifiée)* : canister près du réservoir ou dans
  le passage de roue arrière ; pompe dans le réservoir sous la banquette arrière.

### 2.5 Conception et montage utiles pour la vue éclatée

- **Injecteur multipoint** : corps avec bobine et connecteur 2 broches, joint torique en haut (côté
  rampe) et en bas (côté collecteur). Il est tenu entre la rampe et le collecteur, parfois par un
  clip par injecteur. **Axe de dépose** : le long de l'axe de l'injecteur, après dépose de la rampe.
- **Rampe** : 2 à 3 vis ; ordre de démontage logique : débrancher connecteurs, débrancher la
  conduite (raccord rapide), dévisser la rampe, tirer rampe et injecteurs ensemble *(usuel, non
  sourcé)*.
- **Boîtier papillon** : 3 à 4 vis sur le collecteur, joint torique ou plat, connecteur *(usuel,
  non sourcé)*.
- Couples de serrage : non trouvés en source publique pour ces moteurs.

### 2.6 Particularités, pannes et entretien

- **Ce qu'un mécanicien remarquerait si c'était faux** : injecteurs plantés dans la culasse au lieu
  du collecteur ; pompe haute pression présente ; filtre à particules dans la ligne ; pompe à vide.
- **Courroie de distribution dans l'huile du PureTech** (versions atmosphériques comprises) : le
  revêtement se délite avant l'échéance, la courroie gonfle, les débris bouchent la crépine de la
  pompe à huile et celle de la pompe à vide, avec baisse de la pression d'huile et de l'assistance
  de freinage ([blog VAICO](https://blog.vierol-shop.de/en/puretech-timing-belt-repair-kits/)).
  Le PureTech 82 a aussi fait l'objet d'un rappel pour une buse de refroidissement
  ([fiches-auto.fr](https://www.fiches-auto.fr/articles-auto/fiabilite-moteurs-essence/s-2279-fiabilite-du-12-puretech.php)).
  *Remarque :* la mention d'une pompe à vide sur le PureTech montre qu'un moteur essence peut en
  avoir une même atmosphérique ; la règle « pas de pompe à vide » du §2.2 est une tendance.
- **Entretien courant** : bougies, filtre à air, joints d'injecteurs lors d'une dépose.

### 2.7 Rubriques du site concernées et manques

- **Déjà là** : `alimentation_injection` (injection indirecte), `allumage_prechauffage` (partie
  allumage), `echappement`, `filtration`, `culasse`, `embiellage`, `lubrification`,
  `kit_distribution`, `courroie_accessoires`, `refroidissement`.
- **À corriger dans `alimentation_injection`** :
  - remplacer le circuit avec retour par un circuit sans retour, ou dire clairement dans la fiche que
    c'est l'architecture ancienne ;
  - retirer la « Vanne EGR » ou la signaler comme rare sur un multipoint de la période (la
    recirculation se fait surtout par le calage variable des arbres à cames) — *usuel, non vérifié
    sur chaque moteur* ;
- **À adapter dans `echappement`** : préciser que le filtre à particules essence (GPF) ne se trouve
  qu'en injection directe ; un MPI a catalyseur et deux sondes lambda.
- **Thème manquant possible : « Réservoir et circuit de carburant »** (commun aux thermiques) :
  réservoir, unité d'alimentation, bague de serrage, jauge, goulotte et bouchon de remplissage,
  canister et valve de purge, conduites et raccords rapides, filtre en ligne. Aujourd'hui ces pièces
  sont « ramenées près du moteur » dans les scènes d'injection, ce que l'en-tête reconnaît.

## 3. Essence à injection directe, souvent turbo (TSI, PureTech turbo, TCe)

### 3.1 Exemples réels

- **Volkswagen 1.0 et 1.5 TSI evo** (Golf VIII) : rampe jusqu'à 350 bar, jusqu'à 5 injections par
  cycle, collecteur d'échappement intégré à la culasse, filtre à particules « directement en aval du
  moteur ». Le 1.5 TSI evo de 130 ch a un turbo à géométrie variable ; pression de suralimentation
  absolue 2,3 bar (4 cylindres) et 2,8 bar (3 cylindres) ; turbo du 1.0 donné pour 950 °C et
  289 000 tr/min
  ([Volkswagen newsroom, TSI evo](https://www.volkswagen-newsroom.com/en/press-releases/the-compact-all-rounder-tsi-evo-engine-with-a-capacity-of-10-and-15-litres-6695)).
- **PSA 1.2 PureTech 110/130** (EB2DT/EB2DTS) : injecteur central vertical à 5 trous, 200 bar,
  turbo mono-entrée à soupape de décharge (wastegate), 2,4 bar maxi, 240 000 tr/min, 980 °C,
  collecteur d'échappement intégré à la culasse, courroie de distribution dans l'huile, pompe à
  huile à débit variable
  ([présentation PSA, 2014](https://am.arts-et-metiers.asso.fr/manifestation_cr/840_compte_rendu.pdf)).
  La version hybride légère 136 ch passe à 350 bar et reçoit un catalyseur chauffé électriquement
  ([fiches-auto.fr](https://www.fiches-auto.fr/articles-auto/fiabilite-moteurs-essence/s-2279-fiabilite-du-12-puretech.php)).
- **Renault 1.3 TCe** (115 à 160 ch, Mégane IV) : injection directe à 250 bar, double déphaseur
  ([Renault, communiqué 1.3 TCe](https://media.renault.com/?p=47317)).

### 3.2 Architecture et fonctionnement

- **Circuit carburant à deux étages.** La pompe du réservoir envoie l'essence à environ 4 bar vers
  une pompe haute pression montée sur la culasse. Celle-ci comprime à la demande entre environ 40 et
  350 bar selon la charge et la rampe alimente des injecteurs qui débouchent **dans la chambre de
  combustion** ([brochure Bosch, réparation GDI](https://www.boschaftermarket.com/xrm/media/images/country_specific/ea/parts_17/gasoline_parts_3/pdf_19/gdi_repair_en.pdf) ;
  [Bosch Mobility, injection directe essence](https://bosch-mobility.com/en/solutions/powertrain/gasoline/gasoline-direct-injection/)).
  Un capteur de pression sur la rampe ferme la boucle.
- **Pompe haute pression** : monopiston, entraînée par une came à plusieurs bossages sur un arbre à
  cames, via un poussoir à galet. Électrovanne de dosage et limiteur de pression intégrés. D'après
  l'extrait de la page Bosch, les versions de série vont jusqu'à 250 bar (HDP 5.25) et 350 bar
  (HDP 6.35) ([Bosch Mobility, pompe haute pression](https://www.bosch-mobility.com/en/solutions/pumps/high-pressure-pump/)).
  La fiche Bosch Motorsport HDP 5 donne 200 bar, 1,1 cm³ par tour d'arbre à cames, environ 780 g,
  poussoir à galet de 26 mm ; c'est une pièce de compétition, mais la conception est la même
  ([Bosch Motorsport HDP 5](https://www.bosch-motorsport.com/products/fuel-and-spark/fuel-pumps/hp-fuel-pump-hdp-5/)).
- **Circuit d'air suralimenté** : filtre → débitmètre → compresseur du turbo → intercooler →
  papillon → collecteur. Deux conceptions d'intercooler :
  - **air/air en façade**, devant ou sous le radiateur, avec deux grosses durites ;
  - **air/eau intégré au collecteur d'admission**, refroidi par une boucle basse température avec
    sa pompe électrique (VW EA211)
    ([motorreviewer, EA211](https://www.motorreviewer.com/engine.php?engine_id=116) ;
    [kfz-tech.de, MQB](https://www.kfz-tech.de/Engl/Hersteller/VW/VWMQB2012.htm)).
- **Circuit des gaz** : collecteur intégré à la culasse → turbine du turbo → catalyseur trois voies
  couplé au turbo → **filtre à particules essence (GPF/OPF)** proche du moteur ou sous plancher →
  silencieux. Le GPF s'est généralisé en Europe avec Euro 6d (limite de 6 × 10¹¹ particules/km,
  essais en conduite réelle)
  ([DieselNet](https://dieselnet.com/tech/gasoline_particulate_filters.php) ;
  [AECC, synthèse 2017](https://www.aecc.eu/wp-content/uploads/2020/08/2017-AECC-technical-summary-on-GPF-final.pdf)).
  Certains constructeurs ont atteint la limite sans filtre ; la présence du GPF varie donc.
- **Vide pour le servofrein** : un moteur turbo crée peu de dépression dans son collecteur ; une
  pompe à vide mécanique est fréquente (voir §6).

### 3.3 Organes propres à l'injection directe turbo

| Famille (style catalogue) | Rôle | Emplacement | Ordres de grandeur | Vendus avec |
|---|---|---|---|---|
| Pompe à haute pression | Monte la pression à 200-350 bar | Sur la culasse, entraînée par came d'arbre à cames | 200 à 350 bar ; ~1,1 cm³/tour d'AAC (Bosch, ci-dessus) | Poussoir à galet, joint, conduite HP |
| Poussoir, pompe haute pression | Transmet la came au piston | Alésage de la culasse sous la pompe | Ø 26 mm (Bosch Motorsport) | — |
| Rampe d'injection haute pression | Accumulateur | Face admission de la culasse | — | Capteur de pression |
| Capteur, pression de carburant | Mesure la pression rail | Extrémité de la rampe | — | — |
| Injecteur (haute pression) | Injection dans la chambre | Dans la culasse : latéral sous les conduits d'admission (VW) ou central vertical (PSA) | Électromagnétique ; Bosch HDEV5/HDEV6 ; HDEV4 piézo ([Bosch](https://www.boschaftermarket.com/xrm/media/images/country_specific/ea/parts_17/gasoline_parts_3/pdf_19/gdi_repair_en.pdf)) | Kit de joints, injecteur |
| Conduite haute pression | Pompe → rampe | Tube acier rigide | — | — |
| Turbocompresseur | Suralimentation | Contre le collecteur intégré, face échappement | 2,3-2,8 bar abs. ; 240 000-289 000 tr/min ; 950-980 °C (VW, PSA) | Kit de montage (joints, goujons, écrous), conduites d'huile et d'eau |
| Intercooler, échangeur | Refroidit l'air comprimé | Façade (air/air) ou collecteur d'admission (air/eau) | — | Durites de suralimentation, colliers |
| Durite de suralimentation | Relie turbo, intercooler, papillon | Bas avant du compartiment | — | Colliers |
| Pompe à eau additionnelle | Boucle basse température intercooler / turbo | Compartiment moteur | Électrique 12 V | — |
| Filtre à particules / à suie, échappement (GPF) | Particules | Juste après le catalyseur couplé, ou sous plancher | Cordiérite en nid d'abeilles à parois filtrantes ([DieselNet](https://dieselnet.com/tech/gasoline_particulate_filters.php)) | Capteur de pression différentielle |
| Pompe à vide | Vide du servofrein | Bout d'arbre à cames (usuel) | — | Joint |

### 3.4 Implantation

- **Volkswagen (Golf VII/VIII)** : admission à l'avant, échappement côté tablier ; un « module
  échappement » réunit turbo et catalyseur ; intercooler intégré au module d'admission ; moteur
  incliné de 12° vers l'arrière ([kfz-tech.de, MQB](https://www.kfz-tech.de/Engl/Hersteller/VW/VWMQB2012.htm)).
  C'est la disposition retenue par les thèmes du site.
- **PSA PureTech turbo** : sur les illustrations de la présentation PSA, turbo et catalyseur
  rapproché sont sur la même face et le catalyseur descend juste sous le turbo. La face (avant ou
  tablier) n'a pas pu être déterminée ; à vérifier sur une documentation atelier avant de modéliser
  un PureTech précis.
- **Ordre le long de la ligne d'air** (VW) : boîtier de filtre (avant) → débitmètre → compresseur
  du turbo (arrière du moteur) → retour vers l'avant → papillon → collecteur avec intercooler intégré.
- **Ordre le long de la ligne d'échappement** : collecteur intégré → turbine → catalyseur couplé →
  GPF (couplé ou en tête de ligne sous plancher) → tube flexible → silencieux intermédiaire →
  silencieux arrière. Un GPF sous plancher régénère mal sur trajets courts en hiver
  ([AVL, développement GPF](https://www.avl.com/documents/5490654/6605734/AVL+PTE+Techday+%234_02_GPF+Development+and+Calibration_GWolbank.pdf)).
- **Pompe haute pression** : sur la culasse, à une extrémité, au droit d'une came de l'arbre à cames.
  Le thème `injection_directe_essence` (version de 22 h 10) la place côté boîte, entraînée par
  l'arbre à cames d'admission, avec une came à 3 ou 4 bossages ; c'est une disposition plausible,
  mais l'arbre et l'extrémité exacts **n'ont pas été vérifiés** pour un moteur précis et varient
  selon les constructeurs.

### 3.5 Conception et montage utiles pour la vue éclatée

- **Injecteur haute pression Bosch (HDEV)** : pièces remplaçables listées par Bosch —
  bague en PTFE d'étanchéité de chambre de combustion (posée à neuf avec un outil d'expansion puis
  calibrée), élément de découplage, joint torique avec bague d'appui côté rampe ; coffret d'outils
  BTG 5120 ([brochure Bosch](https://www.boschaftermarket.com/xrm/media/images/country_specific/ea/parts_17/gasoline_parts_3/pdf_19/gdi_repair_en.pdf)).
  Axe de dépose : axe de l'injecteur, avec un extracteur, après dépose de la rampe ou de la bride.
- **Pompe haute pression** : pompe « enfichable » (corps qui entre dans un alésage de la culasse),
  bride à 2 vis, poussoir à galet entre came et piston, électrovanne de dosage et amortisseur de
  pulsations sur le corps ([Bosch](https://www.bosch-mobility.com/en/solutions/pumps/high-pressure-pump/) ;
  [Bosch Motorsport](https://www.bosch-motorsport.com/products/fuel-and-spark/fuel-pumps/hp-fuel-pump-hdp-5/)).
  Axe de dépose : axe du piston, perpendiculaire à l'arbre à cames.
- **Turbo** : sous-ensembles visibles = carter de turbine, carter de compresseur, cartouche
  centrale (CHRA : arbre, roues, paliers), soupape de décharge et son actionneur (capsule à tige
  chez PSA, d'après les illustrations PSA). Matériaux usuels *(non sourcés)* : turbine en fonte ou
  acier moulé, compresseur en aluminium. Les fixations précises
  (goujons, colliers en V) et les couples n'ont pas été trouvés en source publique.
- **Consignes** : le remplacement systématique de la conduite HP et des joints PTFE à chaque dépose
  est une pratique courante des constructeurs, **non sourcée ici** ; Bosch décrit le remplacement
  des joints sans le rendre systématique.

### 3.6 Particularités, pannes et entretien

- **Ce qu'un mécanicien remarquerait si c'était faux** : injecteurs dans le collecteur ; absence de
  conduite rigide entre pompe HP et rampe ; absence de capteur de pression sur la rampe ;
  intercooler absent sur un moteur turbo ; GPF placé avant le catalyseur.
- **Encrassement des conduits et des soupapes d'admission** (l'essence ne lave plus les soupapes) :
  PSA cite l'« encrassement du conduit d'admission » parmi les risques traités au développement, avec
  pré-allumage, cliquetis, dilution d'huile et encrassement des injecteurs
  ([PSA 2014](https://am.arts-et-metiers.asso.fr/manifestation_cr/840_compte_rendu.pdf)).
- **Pré-allumage à bas régime (LSPI)** sur les moteurs turbo très chargés : favorisé par les
  gouttelettes d'huile et les détergents au calcium ; les huiles API SP / ILSAC GF-6 sont testées
  pour cela depuis 2020 ([Lubes'n'Greases](https://www.lubesngreases.com/magazine/24_5/quenching-lspi-in-modern-engines/)).
  Conséquence pratique : respecter la norme d'huile du constructeur.
- **Courroie dans l'huile du PureTech** : voir §2.6 ; kits VAICO avec courroie, joints, vis, huile
  homologuée, filtre et bouchon ; références différentes avant et après 2018 et entre atmosphérique
  et turbo ([blog VAICO](https://blog.vierol-shop.de/en/puretech-timing-belt-repair-kits/)).
  Rappel de juillet 2025 sur le serrage des tuyaux près de la pompe haute pression
  ([fiches-auto.fr](https://www.fiches-auto.fr/articles-auto/fiabilite-moteurs-essence/s-2279-fiabilite-du-12-puretech.php)).
- **Turbo** : graissage et refroidissement après arrêt (pompe électrique sur la boucle basse
  température chez VW).

### 3.7 Rubriques du site concernées et manques

- **Déjà là** : `injection_directe_essence` (pompe HP, poussoir, rampe, capteur, injecteurs, kit de
  joints : cohérent avec Bosch). Depuis 22 h 10, le manifeste donne 150 à 350 bar « selon
  génération » et une injection latérale ou centrale « selon moteur » : c'est conforme aux sources
  (200 bar PSA 2014, 250 bar TCe, 350 bar TSI evo).
- **Manque : thème « Suralimentation »** (partagé avec le diesel, voir §4.7). Pièces proposées pour
  l'essence : turbocompresseur (carter turbine, carter compresseur, cartouche CHRA, soupape de
  décharge et actionneur), kit de montage du turbo (joints, goujons, écrous), conduite d'huile et
  retour d'huile du turbo, conduites de liquide de refroidissement du turbo, durites de
  suralimentation et colliers, intercooler (air/air ou air/eau), pompe à eau additionnelle,
  capteur de pression de suralimentation, soupape de recirculation (décharge du compresseur).
- **Manque dans `echappement`** : rien pour l'essence turbo si le GPF reste ; ajouter le
  catalyseur couplé au turbo et le dire dans la fiche.
- **Manque dans `commande_frein`** : pompe à vide (voir §6).

## 4. Diesel à rampe commune (TDI, BlueHDi, Blue dCi)

### 4.1 Exemples réels et source principale

- **Volkswagen 2.0 TDI EA288** (Golf VII). La source la plus détaillée trouvée est le programme
  d'autoformation Volkswagen SSP 820433, hébergé par un club d'utilisateurs
  ([SSP 820433, EA288](https://pics.tdiclub.com/data/517/820433_EA288.pdf), cité « SSP p. X »).
  **Attention :** il décrit la version américaine de 2014 (code CRBC, 1800 bar) et ne décrit pas
  de SCR. Les principes et l'implantation valent pour la Golf européenne ; les pressions et la
  dépollution non.
- **Volkswagen 2.0 TDI EA288 evo** (Golf VIII) : 2200 bar ; FAP à revêtement SCR de 3,4 L proche du
  moteur, puis second SCR de 2,5 à 3 L sous le plancher, avec deux injections d'AdBlue (« twin
  dosing ») ; EGR basse pression seule mentionnée
  ([Volkswagen newsroom, 2.0 TDI Euro 6d](https://www.volkswagen-newsroom.com/en/press-releases/clean-and-cultivated-the-20-tdi-engine-with-new-euro-6d-emission-standard-6721)).
- **PSA 1.5 BlueHDi DV5** (308 II et III) : 1499 cm³, alésage 75 mm, course 84,8 mm, 75 à 130 ch,
  2000 bar, turbo fixe ou variable selon la puissance
  ([motor1.com, moteur DV5](https://fr.motor1.com/news/591278/moteur-diesel-psa-technologie/)).
  Les sources se contredisent sur ses injecteurs : piézoélectriques pour motor1,
  électromagnétiques pour fiches-auto. Stellantis décrit pour l'Euro 6d-TEMP un catalyseur
  d'oxydation / adsorbeur de NOx à froid suivi d'un SCR
  ([Stellantis media, Grandland X](https://www.media.stellantis.com/em-en/opel/press/new-euro-6d-temp-diesel-engine-for-opel-grandland-x)).
- **Renault 1.5 dCi K9K** (Mégane IV) : génération Euro 6b à **piège à NOx** formant un ensemble
  avec le FAP ([L'argus, rappel Renault](https://www.largus.fr/actualite-automobile/emissions-de-nox-renault-rappel-les-captur-et-kadjar-15-dci-8323391.html)),
  puis génération **Blue dCi** à SCR et AdBlue ([Renault UK, moteurs](https://www.renault.co.uk/renault-engines.html)).

Pressions de rampe sur la période : 1800 bar (EA288 de 2014), 2000 bar (DV5), 2200 bar (EA288 evo).
La pompe Bosch CP4 couvre 1800 à 2700 bar, à un ou deux pistons, avec unité de dosage reliée au
calculateur ; son arbre est entraîné par courroie, chaîne ou pignons selon le moteur
([Bosch, pompe CP4](https://www.bosch-mobility.com/en/solutions/pumps/high-pressure-pump-cp4/)).
Le SSP ne nomme pas le modèle de pompe de l'EA288.

### 4.2 Architecture et fonctionnement

- **Circuit gazole** (EA288, SSP p. 30-37) : pompe de gavage électrique dans le réservoir (3,5 à
  5 bar) → filtre à gazole → pompe haute pression avec électrovanne de dosage → rampe avec capteur
  de pression et régulateur de pression → 4 injecteurs → **retour** des injecteurs (0,4 à 1 bar)
  et de la rampe vers le réservoir. À froid, le gazole réchauffé par la pompe HP est renvoyé en amont
  du filtre pour éviter le figeage des paraffines : le SSP ne décrit pas de résistance de
  réchauffage sur ce moteur ; d'autres filtres en ont une.
  Le retour est la différence la plus visible avec l'essence : un diesel a des **conduites de
  retour** sur chaque injecteur.
- **Filtre à gazole** : il sépare aussi l'eau. Les filtres Bosch ont une chambre de décantation avec
  vis de purge et un clapet thermostatique ([affiche Bosch, filtres diesel](https://www.boschaftermarket.com/xrm/media/images/parts/filters_1/pdf_32/poster_bosch_diesel_filter_technology.pdf)).
  La rampe commune est très sensible à l'eau et aux particules
  ([Mahle, gestion du carburant](https://mahle.com/en/products-and-services/commercial-vehicles/fuel-management)).
- **Circuit d'air** (EA288, SSP p. 42-48) : débitmètre → compresseur du turbo → papillon (placé
  **avant** le refroidisseur) → refroidisseur d'air **air/eau soudé dans le collecteur d'admission**,
  avec sa pompe et son radiateur basse température en façade. D'autres moteurs ont un intercooler
  air/air classique en façade (non vérifié pour DV5 et K9K).
- **Turbo à géométrie variable** : une couronne d'ailettes pivotantes autour de la roue de turbine
  règle la section de passage ; ailettes fermées à bas régime pour plus de pression
  ([Garrett, turbos à géométrie variable](https://www.garrettmotion.com/turbocharger-technology/diesel-turbochargers/variable-geometry-turbos-for-diesel-engines)).
  Garrett situe le turbo unique à géométrie variable sur des diesels de voiture de 1,3 à 4,5 L.
- **Recirculation des gaz (EGR)** :
  - **haute pression** : prélèvement dans le collecteur d'échappement, avant la turbine, vers
    l'admission, avec un refroidisseur et un by-pass (SSP p. 50, 66) ;
  - **basse pression** : prélèvement **après le FAP**, refroidisseur EGR, vanne, réinjection
    **avant le compresseur** ; un volet d'échappement après le FAP crée la contre-pression utile
    (SSP p. 51-54). Les gaz étant filtrés, le refroidisseur ne s'encrasse pas de suie.
  Le SSP ne permet pas de dire si une même version a les deux.
- **Ligne d'échappement** :
  1. catalyseur d'oxydation (DOC) et FAP dans **un seul module** proche du moteur (SSP p. 55-57) ;
     FAP en titanate d'aluminium ou carbure de silicium ;
  2. selon la génération : SCR seul en aval, FAP à revêtement SCR (SCRF), ou piège à NOx (LNT) ;
  3. injecteur d'AdBlue et **mélangeur** en amont du SCR (le mélangeur est la difficulté de
     conception des montages rapprochés ([SAE 2019-24-0142](https://saemobilus.sae.org/content/2019-24-0142))) ;
  4. catalyseur de blocage de l'ammoniac en sortie de SCR (EA288 evo).
- **AdBlue** : solution d'urée à 32,5 % (ISO 22241), cristallise vers -11 °C ; réservoir et conduite
  chauffés ([TotalEnergies, fiche AdBlue](https://eboutique.totalenergies.fr/img/cms/2020-12-04%20-%20FT%20TOTAL%20ADBLUE%20FR.pdf) ;
  [TotalEnergies, AdBlue et SCR](https://services.totalenergies.fr/actualites/adblue-et-diesel-sc-tout-ce-quil-faut-savoir)).
  Réservoir : environ 16 L sur Mégane 2016-2024 ([carwiki.de](https://carwiki.de/renault-megane-adblue-tank/)),
  15 à 20 L en général chez Dacia ([Dacia UK](https://dacia.co.uk/environmental-standards/diesel-petrol-engines.html)),
  12 L sur une Golf VIII Alltrack ([auto-data.net](https://www.auto-data.net/fr/volkswagen-golf-viii-alltrack-2.0-tdi-200hp-4motion-dsg-41835)).
- **Préchauffage** (EA288, SSP p. 63-64) : bougies en acier pilotées par un boîtier, préchauffage à
  11,5 V au plus, plus de 1000 °C en 2 s ; **post-chauffage** à 4,4 V effectifs jusqu'à 5 min. Les
  bougies céramiques montent plus haut (jusqu'à 1350 °C selon [NGK](https://www.ngkntk.com/uk/products/glow-plugs))
  et peuvent post-chauffer jusqu'à 15 min ([La Tribune Auto, Bosch céramique](https://www.latribuneauto.com/reportages/environnement/1751-bosch-lance-une-nouvelle-generation-de-bougies-de-prechauffage-en-ceramique)).
  Un circuit 4 cylindres appelle environ 60 A au départ ([Hella, info technique bougies de préchauffage](https://www.hella.com/tibi/ti/fr/electrics/ti_fr_electrics_bougie_de_prechauffage.pdf)).
- **Volant bimasse** : masse primaire côté vilebrequin, masse secondaire côté boîte, reliées par des
  ressorts arqués ; il filtre les à-coups de combustion, les plus forts sur un diesel
  ([Schaeffler, volant bimasse](https://www.schaeffler.com/remotemedien/media/_shared_media/08_media_library/01_publications/schaeffler_2/symposia_1/downloads_11/1_Dual_Mass_Flywheel_1.pdf)).
- **Pompe à vide** : le diesel n'a pas de papillon, donc pas de dépression d'admission ; une pompe à
  vide mécanique est obligatoire (voir §6).

### 4.3 Organes

| Famille (style catalogue) | Rôle | Emplacement | Ordres de grandeur | Vendus avec |
|---|---|---|---|---|
| Pompe haute pression (rampe commune) | Comprime le gazole | Sur le moteur, entraînée par la courroie de distribution (EA288) | 1800-2500 bar | Pignon, joint, électrovanne de dosage |
| Rampe commune | Accumulateur HP | Sur la culasse, côté admission *(usuel, non sourcé)* | — | Capteur de pression, régulateur de pression |
| Capteur, pression de carburant / Valve de régulation de pression | Boucle de pression | Extrémités de la rampe | — | — |
| Injecteur (diesel) | Injection dans la chambre | Vertical, au centre de la culasse | Électromagnétique ou piézo ; codé (IMA, C2I, IQA…) | Rondelle cuivre (pare-flamme), joints toriques, bride, vis |
| Conduite haute pression, injection | Rampe → injecteur, pompe → rampe | Tubes acier à cônes | — | — |
| Conduite de retour (fuite) | Retour injecteurs | Au-dessus des injecteurs | 0,4-1 bar | Clips, joints |
| Filtre à carburant (gazole) | Particules + eau | Compartiment moteur | Purge d'eau, capteur de température | Joints |
| Turbocompresseur (géométrie variable) | Suralimentation | Collecteur d'échappement, face tablier (VW) | Ailettes fermées à bas régime | Kit de montage, conduites d'huile |
| Intercooler / refroidisseur d'air de suralimentation | Refroidit l'air | Collecteur d'admission (air/eau, VW) ou façade (air/air) | — | Durites, colliers |
| Vanne EGR | Dose les gaz recirculés | Collecteur d'admission (HP) ou module avant compresseur (BP) | Électrique, souvent refroidie par liquide | Joint |
| Radiateur, réaspiration des gaz d'échappement (refroidisseur EGR) | Refroidit les gaz recirculés | Contre le moteur | — | Joints, durites |
| Catalyseur (d'oxydation) | Oxyde CO et HC | Dans le module proche du turbo | Platine, palladium | Kit de montage |
| Filtre à particules / à suie, échappement | Retient les suies | Même module, ou sous plancher | Régénération passive 350-500 °C, active 550-650 °C (SSP p. 58-60) | Capteurs, kit de montage |
| Capteur, pression des gaz d'échappement (différentielle) | Mesure le colmatage | Près du FAP, sur le tablier ou le moteur | — | Flexibles |
| Capteur, température des gaz d'échappement | Pilote la régénération | Avant turbine, avant et après FAP | 2 à 3 sondes | — |
| Catalyseur SCR | Réduit les NOx | Proche moteur (SCRF) et/ou sous plancher | 2,5-3,4 L (VW evo) | Kit de montage |
| Injecteur d'AdBlue (« Module de dosage pour AdBlue ») | Pulvérise l'urée | Sur la ligne, avant le mélangeur et le SCR | — | Joint |
| Réservoir d'AdBlue / unité d'alimentation (« Commande, injection d'urée pour AdBlue ») | Stocke et pompe l'AdBlue | Arrière du véhicule, près du réservoir de gazole | 12 à 20 L | Pompe, chauffage, jauge |
| Capteur NOx | Régulation du SCR | Amont et aval du SCR | — | Calculateur intégré au câble |
| Bougie de préchauffage | Aide au démarrage, post-chauffage | Culasse, à côté de chaque injecteur | Acier 11,5 V / 4,4 V eff. ; céramique jusqu'à 1350 °C | — |
| Relais / boîtier de préchauffage | Pilote les bougies | Compartiment moteur | ~60 A au départ (4 cyl.) | — |
| Pompe à vide | Vide du servofrein | Bout d'arbre à cames ou carter | 0,7 à 0,9 bar de vide ([Motorservice](https://www.ms-motorservice.com/cn/en/technipedia/damage-to-vacuum-pumps-due-to-insufficient-lubricating-oil-supply-561)) | Joint |
| Volant moteur bimasse | Filtre les à-coups | Entre moteur et boîte | — | Kit d'embrayage (Valeo FULLPACK DMF, LuK RepSet DMF) |

Les libellés AdBlue entre guillemets sont ceux de Mister-Auto
([module de dosage pour AdBlue](https://www.mister-auto.com/module-de-dosage-pour-adblue-4255-g/) ;
[commande, injection d'urée pour AdBlue](https://www.mister-auto.com/commande-injection-d-uree-pour-adblue-4382-g/)).

### 4.4 Implantation sur la compacte de référence

```
                         AVANT (+X)
  radiateur moteur + radiateur basse température (air de suralimentation) + condenseur
  ┌─────────────────────────────────────────────────────────────┐
  │ filtre à air → débitmètre ─┐                                 │
  │  collecteur d'admission avec refroidisseur air/eau + papillon│ ← face AVANT
  │  rampe commune, injecteurs verticaux au centre, bougies      │
  │  [distribution -Y : courroie → AAC → pompe HP → pompe à eau] │ boîte +Y, volant bimasse
  │  collecteur d'échappement + turbo VGT                         │ ← face ARRIÈRE (tablier)
  │  module DOC + FAP (+ SCR), fixé au bloc et à la culasse      │
  │  module EGR basse pression entre FAP et compresseur          │
  └─────────────────────────────────────────────────────────────┘
     tube flexible → volet d'échappement → (SCR sous plancher) → silencieux
     réservoir de gazole sous la banquette arrière ; réservoir d'AdBlue à l'arrière
```

- **Volkswagen (EA288)** : admission à l'avant, échappement côté tablier, moteur incliné de 12°
  ([kfz-tech.de, MQB](https://www.kfz-tech.de/Engl/Hersteller/VW/VWMQB2012.htm)) ; turbo intégré au
  collecteur d'échappement ; module catalyseur + FAP fixé **au bloc et à la culasse en 4 points** ;
  puis tube flexible et volet d'échappement sous la caisse (SSP p. 43, 54, 56).
- **Pompe haute pression (EA288)** : entraînée par la **courroie de distribution**, dont le trajet
  est vilebrequin → tendeur → pignon d'arbre à cames → **pignon de pompe HP** → pompe à eau, avec
  deux galets ; la pompe à huile et la pompe à vide ont leur propre courroie, dans l'huile (SSP p. 7,
  12). Sur d'autres diesels, la pompe HP est entraînée par chaîne ou par un arbre à cames : **à
  vérifier par moteur**.
- **Injecteurs (EA288)** : Bosch électromagnétiques, verticaux au centre de la culasse ; une bride
  tient deux injecteurs (SSP p. 32).
- **Bougies de préchauffage** : dans la culasse, à côté de chaque injecteur, accessibles par le
  dessus une fois le cache moteur déposé *(usuel, non sourcé)*.
- **Réservoir d'AdBlue** : chez Volkswagen, près du réservoir de gazole, avec un bouchon le plus
  souvent à côté du bouchon de gazole selon le modèle
  ([Volkswagen NZ, AdBlue](https://volkswagen.co.nz/adblue)). D'autres modèles l'ont dans le
  logement de roue de secours ou avec une goulotte sous le capot *(usuel, non sourcé)* : **ça
  varie**.
- **DV5 et K9K** : face échappement, position du SCR et de l'injecteur d'AdBlue, type
  d'intercooler et entraînement de la pompe HP **non vérifiés**.
- **Distances** : aucune distance publiée n'a été trouvée le long des lignes d'air et d'échappement.

### 4.5 Conception et montage utiles pour la vue éclatée

- **Turbo à géométrie variable** : carter de compresseur, cartouche centrale (arbre, roues,
  paliers), carter de turbine ; à l'intérieur, couronne avec ailettes sur pivots, leviers et anneau
  de synchronisation, démontables en cartouche ([brevet US 8480358](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/8480358)).
  Actionneur : capsule à dépression avec biellette et capteur de position sur l'EA288 (SSP
  p. 43-44) ; électrique rotatif sur d'autres turbos ([brevet US 9429033](https://image-ppubs.uspto.gov/dirsearch-public/print/downloadPdf/9429033)).
- **Injecteur électromagnétique** (SSP p. 33) : connecteur, électrovanne (ressort, armature),
  chambre de commande avec gicleurs, piston de commande, aiguille ; raccord HP latéral, retour en
  tête.
- **Ordre de dépose d'un injecteur** (manuel SEAT Leon, rampe commune VW plus ancienne)
  ([workshop-manuals.com](https://workshop-manuals.com/seat/leon-mk1/power_unit/4_cylinder_diesel_engine_%282.0_litre_engine_common_rail_generation_ii%29/fuel_preparation_system_diesel_injection/injectors/injectors_removing_and_installing/)) :
  1. conduites de retour ;
  2. connecteurs, en bouchant tout de suite les ouvertures ;
  3. écrous de conduite HP côté injecteur, puis côté rampe ;
  4. vis de bride ;
  5. extraction à l'outil, verticalement.
  À la repose : rondelle cuivre et joints toriques neufs ; saisie du code de correction de
  l'injecteur dans le calculateur. **Axe de dépose : vertical.**
- **Conduites HP : les sources divergent.** Delphi recommande une conduite neuve à chaque
  remplacement d'injecteur ([Delphi, bonnes pratiques](https://www.delphiautoparts.com/apac/mom/how-to/article/best-practice-advice-for-servicing-common-rail-injectors)) ;
  le manuel SEAT autorise la réutilisation si le cône n'est ni déformé ni fissuré. Suivre le
  constructeur.
- **Module DOC + FAP (EA288)** : fixé en 4 points avec éléments de compensation de jeu ; outils
  spécifiques (SSP p. 56, 69). Le type de collier n'est pas légendé.
- **Pompe HP (EA288)** : pignon déposé avec un extracteur et piges de calage dédiés (SSP p. 67-69).
- **Bougies de préchauffage** : couples très bas et risque de casse. Exemple Audi (autre moteur) :
  desserrage à 20 Nm au plus, serrage à 12 Nm ; au-delà, dépose de la culasse
  ([workshop-manuals.com, Audi A3](https://workshop-manuals.com/audi/a3_mk2/power_unit/tdi_injection_and_glow_plug_system_%284-cyl._2.0_ltr._unit_injector_4-valve%29/ignition_system_glow_plug_system/glow_plug_system/removing_and_installing_glow_plugs/)).

### 4.6 Particularités, pannes et entretien

- **Ce qu'un mécanicien remarquerait si c'était faux** : bougies d'allumage ou bobines sur un
  diesel ; injecteurs sans conduite de retour ; pas de filtre à gazole avec purge d'eau ; papillon
  absent ; pas de pompe à vide ; FAP sans capteur de pression différentielle ; SCR sans injecteur
  d'AdBlue en amont ; volant rigide avec embrayage classique sur un diesel récent.
- **Propreté du circuit HP** : boucher immédiatement chaque raccord, travailler dans un
  environnement propre ; l'eau dans le gazole use les injecteurs
  ([Bosch, filtres diesel](https://www.boschaftermarket.com/xrm/media/images/parts/filters_1/pdf_32/poster_bosch_diesel_filter_technology.pdf) ;
  [Donaldson, eau dans le carburant](https://www.donaldson.com/en/resources/technical-articles/fuels-number-one-enemy-is-all-wet/)).
- **Régénération du FAP** : passive en roulage soutenu, active par post-injection (environ 620 °C
  avant FAP) ; au-delà d'une charge maximale (45 g sur l'EA288), remplacement ; les cendres d'huile
  ne s'éliminent pas (SSP p. 58-62). Les trajets courts empêchent la régénération. PSA utilise sur
  certains moteurs un additif (Eolys) en poche ; **non confirmé pour le DV5**
  ([Motorsactu](https://motorsactu.com/additif-fap-cerine-eolys-infineum-ou-powerflex-que-choisir/?amp=1)).
- **AdBlue** : cristallisation qui bouche l'injecteur, la pompe ou les conduites ; voyant dû au
  capteur, à la pompe de dosage ou à l'injecteur ([TotalEnergies](https://services.totalenergies.fr/actualites/adblue-et-diesel-sc-tout-ce-quil-faut-savoir)).
- **Chaîne d'arbres à cames du DV5** : sous-dimensionnée, elle s'allonge ; chaîne de 8 mm au lieu de
  7 depuis février 2023 ; huile imposée
  ([L'argus](https://www.largus.fr/actualite-automobile/casse-chaine-1-5-bluehdi-pas-de-plate-forme-d-indemnisation-pour-le-moment-30038450.html)).
- **Volant bimasse** : remplacer embrayage et volant ensemble, jamais de conversion en volant rigide
  ([Schaeffler/LuK, via Motor Equipment News](https://www.pressreader.com/new-zealand/motor-equipment-news/20151001/281818577657242)).
- **Bougies grippées** : voir couples ci-dessus.

### 4.7 Rubriques du site concernées et manques

- **Déjà là** : `allumage_prechauffage` (bougie et boîtier de préchauffage), `embrayage` (volant
  bimasse), `echappement` (ligne essence GPF), `commande_frein` (servofrein à dépression sans pompe
  à vide). Le filtre à gazole avec décanteur est dans `injection_diesel` ; `filtration` ne montre
  qu'un filtre essence en ligne, à signaler dans sa fiche.
- **`injection_diesel` vient d'être modélisé** (manifeste apparu à 22 h 09, 17 pièces). Sa liste
  correspond à ce document : unité d'alimentation, filtre à gazole avec décanteur, vis de purge,
  réchauffeur et capteur d'eau, pompe HP entraînée par la distribution côté distribution avec
  vanne de régulation de débit, rampe avec capteur et régulateur, conduites HP, injecteurs verticaux
  entre les arbres à cames avec rondelle cuivre et bride, conduite de retour de fuite. Points à
  dire dans les fiches : le réchauffeur électrique n'existe pas sur tous les moteurs (l'EA288 réchauffe
  par retour de gazole chaud, SSP p. 35) ; la bride tient deux injecteurs sur l'EA288 (SSP p. 32) ;
  la pompe à vide n'est pas dans ce thème (voir `commande_frein`).
- **Manque : thème « Suralimentation »** (commun avec l'essence turbo, §3.7) : turbocompresseur à
  géométrie variable (carter compresseur, cartouche, carter turbine, couronne d'ailettes,
  actionneur et capteur de position), kit de montage, conduites d'huile, durites de
  suralimentation, refroidisseur d'air (air/air ou air/eau) et son radiateur basse température,
  capteur de pression de suralimentation, papillon d'admission diesel.
- **Manque : thème « Dépollution diesel (FAP, SCR/AdBlue, EGR) »** :
  - EGR : vanne EGR haute pression, refroidisseur EGR, module EGR basse pression, volet
    d'échappement ;
  - post-traitement : module catalyseur d'oxydation + FAP, capteur de pression différentielle et
    flexibles, sondes de température, sonde lambda large bande ;
  - SCR : injecteur d'AdBlue, mélangeur, catalyseur SCR (ou SCRF), catalyseur de blocage, capteurs
    NOx amont et aval, réservoir d'AdBlue avec pompe, chauffage et jauge, goulotte et bouchon bleu,
    conduite chauffée.
  Ce thème est trop riche pour une seule vue : il peut se scinder en « Recirculation des gaz (EGR) »
  et « Post-traitement diesel (FAP, SCR) ».
- **À adapter** : `filtration` (filtre à gazole avec purge d'eau), `allumage_prechauffage` (à
  scinder, §6), `commande_frein` (pompe à vide), `kit_distribution` (pompe HP sur la courroie).

## 5. Électrique à batterie (VE)

### 5.1 Exemples réels

- **Peugeot e-308** (plateforme EMP2, traction) : 54 kWh brut (51 utiles), 400 V, chimie NMC811,
  moteur de 115 kW et 260 Nm, chargeur embarqué de 11 kW triphasé
  ([electrive.com, e-308](https://www.electrive.com/2022/09/13/peugeot-reveals-details-to-the-electric-308-and-308-sw)) ;
  58,4 kWh brut après le restylage de 2025
  ([electrive.com, 2025](https://www.electrive.com/2025/08/26/peugeot-unveils-the-new-e-308-with-a-bigger-battery)).
  Pack de **340 kg** selon la fiche batteries officielle Peugeot
  ([Peugeot, rapport batteries 12/2024](https://public.servicebox.peugeot.com/APddb/Battery_Report_20241203_Peugeot.pdf)).
  Le moteur M3 de 115 kW / 260 Nm, 400 V, est produit par Emotors (Stellantis-Nidec)
  ([Stellantis, production de moteurs électriques](https://www.stellantis.com/en/news/press-releases/2022/december/electric-motors-production-ramp-up-to-reach-more-than-1-million-in-france-by-2024)).
  Masse du véhicule : environ 1 674 à 1 684 kg contre 1 289 kg pour une 308 1.2 PureTech 130,
  soit 300 à 400 kg de plus selon les versions comparées
  ([auto-data.net, e-308](https://auto-data.net/en/peugeot-308-iii-phase-i-2021-e-308-54-kwh-156hp-49111) ;
  [autotijd.be, 308 PureTech 130](https://autotijd.be/en/weight/peugeot/308/12-puretech-130-hp-2937) ;
  [Express & Star](https://www.expressandstar.com/lifestyle/cars/first-drive-the-peugeot-e-308-is-a-stylish-and-well-rounded-ev-5843376)).
  **Aucune fiche de secours e-308 n'a été trouvée** : pour Stellantis, l'implantation vient de la
  fiche de la e-2008 (autre plateforme).
- **Renault Mégane E-Tech Electric** (CMF-EV, traction) : moteur synchrone **à rotor bobiné, sans
  aimants ni terres rares** (référence 6AM, jusqu'à 160 kW)
  ([Renault Group, moteurs sans terres rares](https://renaultgroup.com/en/magazine/energy-and-powertrains/all-about-electric-motors-with-no-rare-earths/)) ;
  96 kW / 250 Nm ou 160 kW / 300 Nm, moteur de 145 kg ; pack 40 kWh (8 modules de 24 cellules, une
  couche) ou 60 kWh (12 modules, deux couches), même enveloppe de 1 960 × 1 450 × 110 mm, 395 kg,
  refroidissement liquide intégré au bac inférieur ; recharge AC jusqu'à 22 kW, DC jusqu'à 130 kW ;
  empattement 2,70 m ([Renault, dossier de presse Mégane E-Tech](https://media.renault.com/?p=94595)).
- **Hyundai Kona Electric** (2023+, traction) : moteur synchrone à aimants permanents de 99 ou
  150 kW ; batterie 296 V / 48,6 kWh ou 358 V / 64,8 kWh
  ([Hyundai, guide d'intervention d'urgence Kona Electric](https://www.hyundai.com/content/dam/hyundai/au/en/documents/Hyundai%20Emergency%20Response%20Guide%20-%20KONA%20Electric.pdf)).
- **Variante propulsion** : la VW ID.3 a son moteur sur l'essieu arrière
  ([fiche de secours Euro NCAP, ID.3 2023](https://euroncaprescuesheets.blob.core.windows.net/rescuesheets/Volkswagen/Volkswagen_ID.3__Hatchback_2023_5d_Electric_EN.pdf)).
  Le site modélise un essieu électrique **avant** (`vehicule_ev.scad`), ce qui correspond à la
  e-308, à la Mégane et au Kona.

### 5.2 Architecture et fonctionnement haute tension

```
 prise Type 2 / CCS ──► chargeur embarqué (AC→DC) ──┐
        └──── broches DC (recharge rapide) ──────────┤
                                                     ▼
 pack (modules + BMS) ─► boîte de jonction : contacteurs +/-, précharge, fusibles,
                         capteur de courant, pyrofusible
                                                     │ câbles orange
              ┌──────────────────────┬───────────────┼──────────────────┐
              ▼                      ▼               ▼                  ▼
       onduleur ─► moteur ─► réducteur + différentiel ─► cardans   DC/DC ─► 12 V
       compresseur de clim électrique      chauffage PTC HT (si présent)
```

- **Mise sous tension** : le contacteur négatif se ferme, puis le contacteur de précharge (avec sa
  résistance) charge les condensateurs de l'onduleur ; à 90-95 % de la tension du pack, le
  contacteur positif se ferme et la précharge s'ouvre
  ([Texas Instruments, note d'application](https://www.ti.com/document-viewer/ja-jp/lit/html/SLVAF35/GUID-C085775C-2E48-4FBD-A54F-2AD18E308CB1)).
  L'ordre exact varie selon les conceptions (certains brevets ferment le négatif après la précharge).
- **Boîte de jonction (BDU)** : contacteurs, fusibles, circuit de précharge et capteurs de courant,
  placés dans le pack ou dessus, souvent à l'avant, pour pouvoir la remplacer d'un bloc
  ([Battery Design, battery disconnect unit](https://www.batterydesign.net/hv/battery-disconnect-unit/)).
- **Pyrofusible** : coupure irréversible d'une barre omnibus par une charge pyrotechnique,
  déclenchée par le calculateur d'airbag ou le BMS. La fiche Autoliv PSS-1 donne : jusqu'à 400 V
  continu, 300 A permanents, coupure en moins de 3 ms (0,8 ms typique), barre en cuivre de 32 mm²,
  bornes M6 ou M8, 60 g au plus ([Autoliv, fiche PSS-1](https://www.autoliv.com/sites/autoliv/files/2026-02/PSS-1_Tech_Sheet_2026.pdf)).
  Le fournisseur du pyrofusible des modèles de référence n'est pas connu.
  Sur ID.3, la haute tension est coupée au déclenchement de l'airbag et le système est hors tension
  environ 20 s après (fiche de secours ID.3).
- **Moteur** : synchrone à aimants permanents (majoritaire), synchrone à rotor bobiné (Renault,
  « légèrement plus gros »), asynchrone (surtout en moteur secondaire avant sur les 4 roues
  motrices) ([Renault Group](https://renaultgroup.com/en/magazine/energy-and-powertrains/all-about-electric-motors-with-no-rare-earths/)).
- **Réducteur** : un seul rapport fixe et un différentiel, sans embrayage ni boîte à plusieurs
  rapports ([evkx.net, réducteurs](https://evkx.net/technology/motors/gears/) ;
  [Transport for NSW, essieu électrique](https://www.transport.nsw.gov.au/operations/freight-hub/towards-net-zero-emissions-freight-policy/knowledge-hub/e-axle)).
  Le rapport de réduction (souvent cité autour de 9 à 11:1) **n'a pas été vérifié** pour les
  modèles de référence.
- **Recharge** : prise Type 2 à 7 broches pour le courant alternatif (IEC 62196-2) ; la prise
  Combo 2 (CCS, IEC 62196-3) ajoute deux grosses broches DC en dessous
  ([IEC 62196-2](https://webstore.iec.ch/publication/64364) ;
  [IEC 62196-3](https://webstore.iec.ch/en/publication/59923) ; texte des normes non consulté ;
  description d'après [Wikipedia, IEC 62196](https://en.wikipedia.com/wiki/IEC_62196)).
  La prise côté véhicule verrouille le connecteur par un actionneur, avec déverrouillage manuel de
  secours ([Phoenix Contact, prise véhicule](https://www.phoenixcontact.com/us/products/1211212)).
- **Batterie 12 V** : toujours présente, rechargée par le convertisseur DC/DC ; plomb AGM le plus
  souvent, parfois lithium ([Varta, véhicules électrifiés](https://www.varta-automotive.com/knowledge/technology/xev) ;
  [Exide](https://www.exidegroup.com/en/solutions/automotive/hybrid-and-electric-vehicles)).
  Une 12 V faible empêche le système haute tension de s'initialiser
  ([Midtronics](https://www.midtronics.com/?p=28418)).

### 5.3 Organes

| Famille (style catalogue) | Rôle | Emplacement | Ordres de grandeur (compacte) | Remarque après-vente |
|---|---|---|---|---|
| Batterie de traction (pack) | Stocke l'énergie | Sous le plancher, entre les essieux | 40-65 kWh, 300-420 V, 340-395 kg ; Mégane 1 960 × 1 450 × 110 mm | Échange standard ou reconditionnement ; modules réparables selon conception |
| Module de batterie | Groupe de cellules | Dans le pack | Mégane : 24 cellules par module | Réparation par module chez certains constructeurs ([heise.de](https://heise.de/hintergrund/Batteries-in-electric-cars-Part-4-Refurbishment-instead-of-exchange-for-new-part-7533130.html)) ; impossible en « cell-to-pack » ([Journal de l'Automobile](https://journalauto.com/industrie/batteries-automobiles-le-cell-to-pack-menace-t-il-leur-reparabilite/)) |
| Calculateur de gestion de batterie (BMS) | Surveille cellules, températures, isolement | Dans le pack | — | Constructeur |
| Boîte de jonction / unité de coupure (BDU) | Contacteurs, précharge, fusibles, capteur de courant | Dans ou sur le pack, souvent à l'avant | — | Pièce la plus remplacée du pack (Battery Design) |
| Pyrofusible | Coupure en cas de choc | Dans la BDU ou sur le pack | Autoliv PSS-1 : 400 V, 300 A, < 3 ms, ≤ 60 g | Non réarmable : à remplacer après déclenchement |
| Sectionneur de service (« service plug ») | Coupure manuelle | Variable, voir §5.4 | — | Réservé aux interventions habilitées ou aux secours |
| Câble haute tension | Liaisons HT | Sous le plancher, compartiment avant | Gaine orange | Connecteurs verrouillés |
| Moteur électrique de traction | Propulsion, récupération | Essieu avant, transversal | 96-160 kW ; 250-300 Nm ; 145 kg (Mégane) | Constructeur |
| Réducteur (avec différentiel) | Rapport fixe | Accolé au moteur | Rapport non vérifié | Huile de réducteur |
| Onduleur de traction | DC du pack → AC triphasé du moteur | Sur ou au-dessus du moteur (bloc « tout-en-un ») | IGBT ou SiC (SiC sur l'E-GMP 800 V de Hyundai/Kia : [Hyundai](https://www.hyundai.com/worldwide/en/newsroom/detail/0000000812)) | Constructeur |
| Convertisseur DC/DC | HT → 12-14 V | Compartiment avant ; parfois réuni avec le chargeur (ICCU Hyundai) | Puissance non vérifiée (souvent 2-3 kW) | Rare en après-vente |
| Chargeur embarqué (OBC) | AC réseau → DC pack | Compartiment avant ou arrière, près de la prise | 7,4 / 11 / 22 kW | Rare en après-vente |
| Prise de charge, véhicule électrique | Type 2 + CCS Combo 2 | Trappe : aile avant ou arrière, calandre | 200 A DC (exemple Phoenix Contact) | Trappe et volet, actionneur de verrouillage |
| Câble de recharge | Mode 3 | Coffre | — | Vendu en accessoire |
| Batterie 12 V | Réseau de bord, réveil du système HT | Compartiment avant (Kona : à droite) ou coffre | AGM ou lithium, ~10-45 Ah (Exide) | Remplacement courant, codage du capteur |

### 5.4 Implantation sur la compacte de référence

```
  vue de dessus (X vers le haut de la page = avant)

            ┌──────── avant ────────┐
            │ radiateur basse temp. │
            │ batterie 12 V  ──  boîte à fusibles
            │ OBC / DC/DC / onduleur au-dessus du moteur
            │ moteur + réducteur entre les roues avant, cardans
            │ compresseur de clim électrique, chauffage PTC, vannes
            ├── tablier ────────────┤
            │  BDU (avant du pack)  │
            │   ┌───────────────┐   │
            │   │  pack sous    │   │   ← de l'arrière des roues avant
            │   │  le plancher  │   │     jusqu'à l'essieu arrière
            │   │  sectionneur ?│   │     (sous la banquette sur Mégane)
            │   └───────────────┘   │
            ├── essieu arrière ─────┤
            │ prise de recharge : aile AR ou AV selon modèle
            └──────── arrière ──────┘
```

- **Pack** : sous le plancher entre les essieux sur tous les modèles consultés. Sur la e-2008, le
  pack est en **H** : une branche dans le tunnel, une partie sous les sièges avant, une partie plus
  large sous la banquette arrière ; il va de l'arrière des roues avant à l'essieu arrière
  ([Peugeot, fiche d'aide à la décision e-2008](https://service.citroen.com/AP/secours/AP/documents/PDF_FAD/FAD_e2008_1PP1_fr_FR.pdf)).
  Sur la Mégane, il couvre tout le plancher entre les essieux et se loge entre les traverses de la
  plateforme ; **ne pas lever le véhicule sous la zone avant du pack**, où passent les câbles orange
  ([Renault, fiche de secours Mégane E-Tech](https://cdn.group.renault.com/ren/at/renaultat/rettungskarten/Megane_E_TechElectric.pdf)).
  Épaisseur : 110 mm sur Mégane. La scène `vehicule_ev.scad` le dessine de x ≈ -2 530 à -430 mm
  (empattement de la scène : 2 600 mm), 2 100 × 1 360 × 120 mm : derrière les roues avant et
  jusqu'à l'essieu arrière, comme sur la e-2008, avec des dimensions proches de la Mégane.
- **Sectionneur de service : ça varie fortement.**
  - Mégane : sous l'assise centrale de la banquette arrière (fiche Renault ;
    [The Next Web](https://thenextweb.com/news/renaults-megane-e-tech-has-new-features-for-quenching-battery-fires-fireman-access-qr-code)).
  - e-2008 : prise « eService » sous le capot, sur le dessus d'un bloc d'électronique de puissance.
  - Kona 2023+ : fusible-interrupteur dans la boîte à fusibles sous le capot.
  - ID.3 : trois possibilités (connecteur basse tension sous le capot, boîte à fusibles de
    l'habitacle, câble à couper sous le feu arrière).
  La scène `vehicule_ev.scad` le place sur le dessus du pack à x ≈ -1 500, c'est-à-dire sous les
  sièges avant (x = -1 650), alors que la banquette est à x = -2 650. Cela ne correspond à aucun
  des cas trouvés : à déplacer sous la banquette (cas Mégane) ou sous le capot (cas e-2008, Kona).
- **Boîte de jonction** : à l'avant du pack, accessible pour dépose d'un bloc (Battery Design ;
  Kona : boîtes de jonction avant et arrière). La scène la place à x ≈ -560, à l'avant du pack :
  cohérent.
- **Moteur, réducteur, onduleur** : un bloc entre les roues avant. Sur le Kona, le chargeur et le
  DC/DC sont réunis dans un boîtier (ICCU) **au-dessus du bloc moteur**, avec la 12 V au-dessus
  (guide Hyundai). Sur la Mégane, un grand bloc orange occupe le compartiment avant (fiche Renault).
  L'emplacement de l'OBC et du DC/DC sur la e-308 et la Mégane **n'a pas été vérifié**.
- **Batterie 12 V** : sous le capot sur e-2008, Mégane, Kona et ID.3. Côté : droite du compartiment
  sur le Kona (écrit dans le guide) ; avant gauche d'après le schéma e-2008. Les vues de dessus des
  fiches ne disent pas toujours si elles sont vues de dessus ou de dessous : ne retenir un côté que
  s'il est écrit.
- **Prise de recharge : ça varie.** Arrière gauche (schéma e-2008), aile avant probablement droite
  (Mégane), avant au centre au-dessus de la calandre (Kona), aile arrière droite (ID.3). Pour la
  e-308, les sources se contredisent (arrière droite pour [EV Database](https://ev-database.org/car/1744/Peugeot-e-308),
  arrière gauche pour [fiches-auto.fr](https://www.fiches-auto.fr/fiches-techniques/electriques/f-545-peugeot-e-308-compacte-156-ch-58-kwh.php)).
  La scène place la prise sur l'aile arrière gauche (variante documentée sur la e-2008) et le
  chargeur embarqué à l'arrière droit ; l'emplacement du chargeur, lui, **n'a pas été vérifié**
  (sur le Kona il est à l'avant, au-dessus du moteur).
- **Câbles orange** : sous le plancher, du pack vers l'avant (onduleur, DC/DC, compresseur, PTC) et
  vers l'arrière si le chargeur ou la prise y sont (guide Hyundai).

### 5.5 Conception et montage utiles pour la vue éclatée

- **Pack** : bac inférieur (structure et plaque de refroidissement ; tubes d'aluminium moulés de
  18 mm de haut sur Mégane), modules, BMS, BDU, faisceaux et barres omnibus vissées, couvercle plat
  vissé tout autour du bord, pattes de fixation, connecteur HT et connecteurs de refroidissement à
  l'avant (Renault ; vue du pack dans le guide Hyundai). Joint de couvercle et évent de
  décompression : **non vérifiés** en source publique.
- **Ordre logique de dépose du pack** (manuel Tesla Model 3 : à prendre pour la logique, pas pour
  les valeurs) ([Tesla, manuel atelier](https://service.tesla.com/docs/Model3/ServiceManual/2024/en-us/GUID-D41ED767-F102-487B-84B3-3D13DC573776.html)) :
  1. vidanger le liquide de refroidissement ;
  2. consigner la haute tension ;
  3. débrancher barres omnibus, connecteurs HT et basse tension, durites, déposer les carénages ;
  4. table élévatrice sous le pack ;
  5. déposer les vis périphériques et centrales ;
  6. lever la caisse : le pack sort **vers le bas**.
  Couples Tesla, pour ordre de grandeur seulement : vis latérales 35 Nm, supports avant 110 Nm,
  barres omnibus 9 Nm.
- **Moteur** : carter, stator bobiné, rotor (aimants, ou bobinage alimenté par bagues sur un rotor
  bobiné), roulements, capteur de position du rotor (résolveur), refroidissement par eau ou huile ;
  onduleur vissé sur le carter et relié par barres omnibus triphasées ; réducteur accolé côté
  cardans. Cette description est la **conception usuelle, non vérifiée** pour les modèles cités.
- **Connecteurs HT** : verrouillés ; la boucle d'interverrouillage (HVIL) qui coupe la HT à
  l'ouverture d'un connecteur est courante mais **non vérifiée** en source publique ici.

### 5.6 Particularités, pannes, entretien et sécurité

- **Ce qu'un mécanicien remarquerait si c'était faux** : alternateur, démarreur, courroie
  d'accessoires, embrayage ou boîte à plusieurs rapports sur un VE ; câbles HT d'une autre couleur
  que l'orange ; pack sans protection sous caisse ; compresseur de clim avec poulie ; pas de
  batterie 12 V.
- **Habilitation** : toute intervention sur un véhicule électrique ou hybride relève de la norme
  NF C 18-550 (opérations sur véhicules et engins à source d'énergie électrique embarquée)
  ([AFNOR, NF C18-550](https://www.boutique.afnor.org/en-gb/standard/nf-c18550/operations-on-vehicles-and-construction-equipment-with-thermal-engine-power/fa059742/1506) ;
  texte non consulté). L'INRS la décline dans la brochure ED 6313 « Opérations sur véhicules et
  engins » ([INRS, ED 6313](https://www.inrs.fr/media.html?refINRS=ED+6313)). La FAQ de l'INRS
  confirme que la NF C 18-550 est la référence, que les symboles d'habilitation véhicules sont
  complétés par la lettre L, que B2XL vise les opérations sur batteries de véhicules, et recommande
  un recyclage tous les 3 ans (2 ans pour une pratique occasionnelle)
  ([INRS, FAQ habilitation](https://www.inrs.fr/risques/electriques/habilitation-electrique-foire-aux-questions.html)).
  Les autres titres courants viennent d'un organisme de formation et sont **à vérifier dans
  l'ED 6313** : B0L (travaux non électriques sur véhicule consigné), B1VL (exécutant), B2VL (chargé
  de travaux), BCL (chargé de consignation)
  ([organisme de formation](https://travail-industrie.com/nos-formations/formation-habilitation-vehicules-electriques-b0l-b2vl/)).
  Les batteries stationnaires relèvent de la NF C 18-510.
- **Consignation** : les étapes générales sont couper la 12 V, retirer le sectionneur, attendre la
  décharge des condensateurs, vérifier l'absence de tension, d'après un article d'outilleur
  ([Midtronics](https://www.midtronics.com/blog/steps-confirm-ev-safe-to-work-on/), extrait
  seulement). Délais publiés : plus de 5 min sur Kona (guide Hyundai), 5 à 15 min selon les
  constructeurs (Midtronics). **L'ordre des gestes et le délai sont ceux du constructeur.**
- **Pannes** : défaut d'isolement qui empêche la mise sous tension
  ([bulletin NHTSA, smart](https://static.nhtsa.gov/odi/tsbs/2018/MC-10151944-9999.pdf)) ;
  batterie 12 V faible ; contacteurs qui ne se ferment pas.
- **Freinage** : peu sollicité grâce à la récupération ; disques qui rouillent, plaquettes qui se
  vitrifient (voir §6).
- **Pneus** : marquage HL (« High Load ») pour les VE lourds, défini par l'ETRTO
  ([Michelin](https://www.michelinman.com/auto/auto-tips-and-advice/electric-mobility-guide/tires-rated-for-high-load-capacity) ;
  [Continental](https://www.continental.com/en/press/press-releases/2021-01-21-load-index-code/)).
- **Incendie** : très grandes quantités d'eau, risque de réinflammation (guide Hyundai) ; accès
  pompiers au pack sous la banquette arrière sur Mégane (fiche Renault).

### 5.7 Rubriques du site concernées et manques

- **Déclarés sans pièces, à peupler :**
  - `batterie_traction` : bac inférieur avec plaque de refroidissement, modules, BMS, boîte de
    jonction (contacteurs +/-, contacteur et résistance de précharge, fusible, capteur de courant),
    pyrofusible, sectionneur de service, barres omnibus, couvercle, joint de couvercle, vis
    périphériques, connecteur HT, raccords de refroidissement, protection sous caisse.
  - `moteur_electrique` : carter, stator, rotor, roulements, résolveur, flasques, réducteur (carter,
    pignons, différentiel), joints spi de sortie, bouchons de vidange et de remplissage, supports.
  - `electronique_puissance` : onduleur, convertisseur DC/DC, barres omnibus triphasées, connecteurs
    HT, raccords de refroidissement ; éventuellement le chargeur s'il est groupé (cas Hyundai).
  - `recharge` : trappe et volet de recharge, prise Type 2 / CCS Combo 2 avec actionneur de
    verrouillage et capteur de température, faisceau de prise, chargeur embarqué, câble de
    recharge mode 3.
  - `gestion_thermique_ve` : voir §6.1.
- **À adapter pour le VE** (thèmes affichés pour l'électrique mais pensés pour le thermique) :
  `filtration`, `demarrage_charge`, `climatisation`, `commande_frein` (voir §1.2 et §7).

## 6. Organes auxiliaires qui changent avec la motorisation

### 6.1 Gestion thermique du véhicule électrique

- **Boucles** : une boucle de liquide (eau glycolée) refroidit le moteur et l'électronique de
  puissance et passe par un radiateur basse température en façade ; la batterie a sa propre boucle,
  refroidie par un **refroidisseur de batterie (chiller)**, échangeur à plaques entre le liquide et
  le fluide frigorigène de la climatisation ([Valeo, chillers](https://www.valeo.com/en/catalogue/ths/battery-chillers/) ;
  [Mahle, gamme chillers](https://www.mahle-aftermarket.com/media/homepage/facelift/media-center/klima/chiller/en_mahle_chiller_range_01_2026_web.pdf)).
  Mahle vise une batterie sous 40 °C. Les boucles sont reliées par des **vannes multivoies** et
  animées par des **pompes à eau électriques** ([Bosch, pompe PCE](https://www.bosch-mobility.com/en/solutions/pumps/electrical-coolantpump-pce) ;
  [Hanon, modules de pompe à chaleur](https://www.hanonsystems.com/En/Solutions/heat-pump-systems-and-modules)).
  L'exemple le plus documenté de vanne multivoies est l'« octovalve » Tesla (deux vannes 4 voies
  empilées, un moteur pas à pas) ([InsideEVs](https://insideevs.com/news/452464/tesla-model-y-heat-pump-system-details/)).
- **Pompe à chaleur** : la climatisation fonctionne à l'envers pour chauffer l'habitacle en
  récupérant la chaleur de l'air extérieur, du moteur et de la batterie. Fluides : R1234yf, R744
  (CO₂) ou R290 selon les systèmes (Hanon). Gains annoncés : environ +30 % d'autonomie en hiver
  (Valeo, VW), +9 % sur autoroute sous 10 °C (Renault) ; une étude universitaire mesure seulement
  4 à 6 % ([Valeo, pompe à chaleur R744](https://www.valeo.com/en/catalogue/ths/r744-standard-heat-pump/) ;
  [Renault Group, Mégane épisode 6](https://www.renaultgroup.com/en/magazine/technology/all-new-megane-e-tech-electric-road-trip-to-the-heart-of-innovations-episode-6) ;
  [Politecnico di Torino](https://iris.polito.it/retrieve/handle/11583/2988266/710803)).
  Sur la Mégane, la batterie est chauffée par l'eau du circuit moteur, la pompe à chaleur récupère la
  chaleur de la batterie et du moteur, et **il n'y a pas de résistance de chauffage** (Renault).
- **Chauffage PTC haute tension** : 1 kW électrique donne au plus 1 kW de chaleur ; un VE compact a
  besoin d'environ 4,5 kW à -15 °C ([Mahle Workshop Heroes](https://workshop-heroes.mahle.com/en/article/cold-range-electric-vehicles)).
  Seule valeur produit trouvée : 5 kW à 350 V (Mahle-Behr, 2011). Présence et type (sur l'eau ou
  sur l'air) **varient selon les constructeurs** ; la Mégane n'en a pas.
- **Compresseur de climatisation électrique** : à spirales (scroll), moteur électrique avec onduleur
  et calculateur intégrés, alimenté en haute tension (plus de 200 V), débit réglé par la vitesse ;
  environ 20 % plus léger qu'un compresseur à courroie ; huile POE ou PAG **isolante**, jamais de
  PAG standard ; station de climatisation avec rinçage et réservoir d'huile séparé
  ([Hella Tech World, compresseurs haute tension](https://www.hella.com/techworld/ae/bi/air-conditioning-high-voltage-compressors/)).
  Emplacement exact (sur le bloc moteur ou le berceau) non vérifié.
- **Pièces proposées pour `gestion_thermique_ve`** : radiateur basse température, motoventilateur,
  vase d'expansion, pompes à eau électriques (2 à 3), vanne multivoies, refroidisseur de batterie
  (chiller) avec détendeur électronique, condenseur à eau (si pompe à chaleur), chauffage PTC haute
  tension, durites et raccords rapides, capteurs de température. Le compresseur électrique peut
  rester dans `climatisation` (version VE) ou venir ici.

### 6.2 Freinage

- **Source de vide du servofrein** :
  - essence atmosphérique à papillon : dépression du collecteur, en général suffisante (déduit des
    sources ci-dessous) ;
  - diesel, essence à injection directe, turbo, distribution variable : **pompe à vide mécanique**,
    le plus souvent à palettes en bout d'arbre à cames, parfois en tandem avec la pompe à carburant
    ou la pompe à huile ; vide d'environ 0,7 à 0,9 bar ; composant de sécurité
    ([Motorservice, pompes à vide](https://www.ms-motorservice.com/sg/en/technipedia/vacuum-pumps-4) ;
    [Motorservice, avaries](https://www.ms-motorservice.com/cn/en/technipedia/damage-to-vacuum-pumps-due-to-insufficient-lubricating-oil-supply-561)) ;
  - **pompe à vide électrique** en appoint (départ à froid, altitude) ou comme seule source sur VE et
    hybride ; exemple Hella UP28 : 13,5 V, moins de 10 A
    ([Hella, pompes à vide électriques](https://www.hella.com/techworld/uk/ti/electric-vacuum-pumps)).
- **Servofrein électromécanique, sans vide** : Bosch iBooster, qui répartit le freinage entre
  récupération et hydraulique jusqu'à 0,3 g ([Bosch, iBooster](https://www.bosch-mobility.com/media/global/solutions/passenger-cars-and-light-commercial-vehicles/driving-safety-systems/brake-booster/ibooster/summary-ibooster.pdf)) ;
  Continental MK C1, bloc unique (maître-cylindre, assistance, ABS, ESC) qui remplace servofrein et
  pompe à vide, en série depuis 2016 ([Continental Engineering, MK C1](https://conti-engineering.com/components/mk-c1-evo/)).
  Quelle solution sur la e-308 ou la Mégane : **non vérifié**.
- **Entretien sur VE** : freins mécaniques sollicités environ un cinquième de moins ; plaquettes qui
  vieillissent et se vitrifient ; disques qui rouillent ; disques à traitement anticorrosion proposés
  en après-vente ([Hella, freins des VE](https://www.hella.com/techworld/us/lounge/brakes-electric-cars/) ;
  [Brembo, kit VE](https://www.bremboparts.com/europe/en/products/beyond/ev-kit)).

### 6.3 Démarrage et charge, distribution, climatisation

- **Stop & start** (essence et diesel récents) : batterie EFB ou AGM, capteur de batterie (IBS) qui
  doit reconnaître la nouvelle batterie, d'où un codage au diagnostic
  ([Varta, codage BEM](https://www.varta-automotive.com/en/knowledge/articles/article-details/the-right-code-of-the-bem-for-battery-replacement)).
- **Hybridation légère 48 V** : alterno-démarreur à courroie à la place de l'alternateur, jusqu'à
  environ 10 kW, convertisseur 48 V / 12 V ([Infineon](https://infineon.com/cms/en/applications/automotive/powertrain-systems/belt-starter-generator-48v) ;
  [Valeo, iBSG](https://www.valeo.com/en/catalogue/pts/48v-belt-starter-generator-ibsg/)).
- **Distribution** : courroie sèche, courroie dans l'huile (PureTech, contrôle de largeur par le
  goulot, 100 000 km ou 6 ans selon NTN-SNR, avec remplacement de la pompe à vide
  ([NTN-SNR, PureTech turbo](https://www.ntn-snr.com/sites/default/files/2023-03/TECHinfo%201.2%20PureTech%20Turbo_EN_rev.pdf))),
  ou chaîne (PureTech hybride léger depuis 2023 selon [Honest John](https://honestjohn.co.uk/advice/owning-advice/wet-belt/) ;
  DV5). Le diesel EA288 entraîne la pompe HP par la courroie. Le VE n'a pas de distribution.
- **Climatisation** : depuis le 1er janvier 2017, les véhicules neufs ne peuvent plus utiliser de
  gaz fluoré à pouvoir de réchauffement supérieur à 150 ; le R1234yf a remplacé le R134a
  ([directive 2006/40/CE](https://eur-lex.europa.eu/eli/dir/2006/40/oj/eng)). Thermique :
  compresseur entraîné par la courroie d'accessoires (à embrayage magnétique ou à cylindrée variable
  sans embrayage). VE et hybrides : compresseur électrique haute tension (§6.1).

## 7. Différences par rubrique du site

Légende : **=** identique ; **≈** même fonction, pièces ou variantes différentes ; **∅** absent.
« Essence MPI », « Essence DI » (injection directe, turbo le plus souvent), « Diesel », « VE ».

| Rubrique | Essence MPI | Essence DI turbo | Diesel | VE | Ce qui diffère réellement |
|---|---|---|---|---|---|
| Moteur (embiellage, culasse, lubrification, supports) | référence | ≈ | ≈ | ∅ (supports ≈) | Culasse : bougie d'allumage centrale (essence) contre injecteur vertical central + bougie de préchauffage (diesel) ; injecteurs dans la culasse en DI ; collecteur d'échappement souvent intégré à la culasse en turbo ; graissage du turbo. VE : pas de moteur thermique, mais le groupe moto-réducteur a ses supports et sa biellette anti-couple. |
| Distribution et courroies | courroie ou chaîne | courroie (dans l'huile chez PSA) ou chaîne | courroie ou chaîne, **entraîne la pompe HP** (EA288) | ∅ | Kit de distribution diesel avec pignon de pompe HP ; courroie d'accessoires absente sur VE ; alterno-démarreur 48 V en hybride léger. |
| Freinage (avant, arrière) | = | = | = | ≈ | Mêmes disques et étriers à masse égale ; VE plus lourd (300-400 kg), disques à traitement anticorrosion ; tambours arrière encore présents sur certains VE (non vérifié par modèle). |
| Commande de freinage | servofrein à dépression du collecteur (pompe à vide sur certains moteurs, ex. PureTech) | + pompe à vide | + pompe à vide | servofrein électrique ou pompe à vide électrique | Voir §6.2. |
| Filtration | filtre essence au réservoir, « à vie » | idem | **filtre à gazole avec purge d'eau**, à remplacer | filtre d'habitacle seul | Le filtre essence intégré au module n'est pas une pièce d'usure ([Bosch, qualité des filtres](https://www.boschaftermarket.com/xrm/media/images/parts/filters_1/pdf_32/magazine_article_bosch_filter_quality.pdf)) ; pas de filtre à huile ni à carburant sur VE. |
| Embrayage | volant rigide ou bimasse | bimasse fréquent (PSA : volant double amortisseur) | **bimasse** | ∅ (réducteur) | Boîtes automatiques à double embrayage ou convertisseur selon versions ; VE sans embrayage. |
| Transmission (cardans) | = | = | = | ≈ | Cardans de même conception ; couple au démarrage plus élevé sur VE (non chiffré ici). |
| Suspension et train roulant | = | = | ≈ (avant plus lourd) | ≈ | VE : masse et pneus HL ; ressorts et amortisseurs spécifiques probables, non vérifiés. |
| Direction | = | = | = | = | Direction assistée électrique sur toutes ; la pompe hydraulique a pratiquement disparu ([Vehicle Service Pros](https://vehicleservicepros.com/service-repair/article/53084009/the-rise-of-electric-power-steering)). Le thème du site n'a pas de moteur d'assistance : manque commun. |
| Échappement | catalyseur + 2 sondes lambda | catalyseur couplé au turbo + **GPF** | **DOC + FAP + SCR/AdBlue** (ou piège à NOx), capteurs NOx, températures, pression différentielle | ∅ | Deux lignes à part ; le thème actuel est une ligne essence GPF. |
| Refroidissement | circuit moteur | + boucle basse température (intercooler air/eau, turbo) | + refroidisseur EGR, boucle basse température | **gestion thermique VE** (batterie, électronique, chiller, pompe à chaleur) | Voir §6.1. |
| Climatisation | compresseur à courroie | idem | idem | **compresseur électrique HT**, huile isolante, pompe à chaleur | Voir §6.1 et §6.3. |
| Allumage et préchauffage | bougies + bobines | idem | **bougies de préchauffage + boîtier** | ∅ | Un moteur a l'un ou l'autre, jamais les deux. |
| Alimentation et injection | MPI 3-5 bar | GDI 200-350 bar | rampe commune 1800-2500 bar avec retour | ∅ | Trois thèmes distincts, déjà prévus. |
| Démarrage et charge | démarreur + alternateur (stop & start : EFB/AGM, IBS) | idem, ou alterno-démarreur 48 V | idem | **pas de démarreur ni d'alternateur** ; 12 V chargée par DC/DC | Voir §6.3. |
| Éclairage, essuyage | = | = | = | = | Strictement communs. |
| Carrosserie et habitacle | = | = | trappe de remplissage AdBlue possible | **trappe de recharge**, protection sous caisse | Le reste est commun. |
| Batterie HT, traction électrique, recharge | ∅ | ∅ | ∅ | propres au VE | — |

### 7.1 Recommandation : quelles vues scinder, lesquelles garder communes

**À scinder par motorisation** (une vue par variante, parce que les pièces elles-mêmes changent) :

1. **Échappement** → « Ligne d'échappement essence (catalyseur, GPF) » et « Post-traitement
   diesel (DOC, FAP, SCR, AdBlue) ».
2. **Allumage et préchauffage** → « Allumage (essence) » et « Préchauffage (diesel) ».
3. **Alimentation et injection** → déjà scindé en trois thèmes ; garder.
4. **Climatisation** → « Climatisation à compresseur entraîné » (thermique) et « Climatisation à
   compresseur électrique » (VE), ou rattacher la version VE à `gestion_thermique_ve`.
5. **Démarrage et charge** → « Démarrage et charge » (thermique) et « Batterie 12 V et DC/DC » (VE).
6. **Refroidissement** → circuit moteur thermique d'un côté, `gestion_thermique_ve` de l'autre
   (déjà déclaré).
7. **Filtration** → retirer le VE de ce thème, ou en faire une variante « filtre d'habitacle seul » ;
   montrer le filtre à gazole à purge d'eau dans la version diesel.
8. **Commande de freinage** → une version « servofrein à dépression + pompe à vide » (thermique)
   et une version « servofrein électrique » (VE). Si une seule vue reste, la fiche doit dire d'où
   vient le vide.

**À garder communs, avec une mention des écarts dans la fiche** :

- Freinage avant et arrière (préciser : disques VE à traitement anticorrosion, plaquettes peu
  sollicitées).
- Transmission et cardan, suspension (préciser : masse VE, pneus HL), direction.
- Éclairage, essuyage, carrosserie (préciser : trappe de recharge sur VE).
- Moteur (embiellage, culasse, lubrification) et distribution : communs **aux thermiques**, avec une
  fiche qui dit ce qui change en diesel (injecteur central, bougie de préchauffage, pignon de pompe
  HP) et en essence turbo (graissage du turbo, collecteur intégré).
- Embrayage : commun aux thermiques ; préciser volant rigide ou bimasse.

## 8. Hybrides (piste)

- **Hybride non rechargeable (HEV)** : Toyota répartit la puissance du moteur thermique par un train
  épicycloïdal ([Toyota](https://global.toyota/en/detail/220017)) ; Renault E-Tech utilise une
  boîte à crabots sans embrayage ni synchroniseurs, avec un alterno-démarreur haute tension qui
  synchronise les rapports ([Renault Group, boîte à crabots](https://www.renaultgroup.com/en/magazine/our-group-news/the-dogbox-a-key-choice-for-renault-e-tech-full-hybrid-powertrains/)).
- **Hybride rechargeable (PHEV)** : chez Stellantis, moteur électrique intégré à la boîte (e-EAT8,
  puis e-DCT à double embrayage avec moteur de 21 kW)
  ([Stellantis media, e-DCT](https://www.media.stellantis.com/em-en/corporate/press/stellantis-takes-full-control-of-edct-transmission-production-activities-in-france-and-italy)).
- **Pour le site** : un hybride cumule presque tout — moteur thermique (souvent essence, MPI chez
  Toyota), échappement, batterie haute tension plus petite, onduleur, moteur électrique dans la
  boîte, compresseur de climatisation électrique, servofrein électrique, prise de recharge (PHEV).
  Une motorisation « hybride » réutiliserait les thèmes thermiques et électriques existants, plus un
  thème « Boîte hybride » à créer.

## 9. Montage, fixations et axes de dépose (pour le champ `explode`)

Axes donnés dans le repère du projet (X avant, Y gauche, Z haut), pour la disposition retenue par
les thèmes : admission à l'avant, échappement côté tablier, distribution à droite (-Y), boîte à
gauche (+Y). « Sourcé » renvoie à la section où la source est citée ; **« usuel »** veut dire
pratique d'atelier courante, **non sourcée** ici : à confirmer sur la documentation du constructeur
avant d'en faire une consigne.

### 9.1 Essence (MPI et injection directe)

| Pièce | Fixation | Étanchéité | Ordre de dépose | Axe de dépose | Statut |
|---|---|---|---|---|---|
| Injecteur MPI | Tenu entre rampe et collecteur, parfois clip | 2 joints toriques | Après la rampe | Axe de l'injecteur, vers le haut et l'avant | Usuel |
| Rampe MPI | 2 à 3 vis | Joints toriques des injecteurs | Connecteurs, raccord rapide, vis | +Z / +X | Usuel |
| Injecteur haute pression (latéral) | Bride et vis, ou tenu par la rampe | Bague PTFE de chambre, élément de découplage, joint torique et bague d'appui | Rampe, puis extracteur | Axe de l'injecteur, vers l'avant (+X) incliné | Pièces sourcées (Bosch, §3.5) ; axe usuel |
| Pompe haute pression essence | Bride 2 vis sur la culasse | Joint torique ou joint de bride | Conduite HP, connecteur, vis, pompe, poussoir | Axe du piston, perpendiculaire à l'arbre à cames | Conception sourcée (Bosch, §3.5) ; axe usuel |
| Bougie d'allumage | Vissée | Joint ou siège conique | Bobine, puis bougie | +Z (incliné de 12° vers l'arrière chez VW) | Inclinaison sourcée (kfz-tech, §2.4) |
| Turbo essence | Goujons et écrous sur le collecteur intégré, colliers sur la sortie | Joints de bride | Durites, conduites d'huile et d'eau, ligne, écrous | Selon modèle (souvent -Z) | Usuel |
| Catalyseur couplé / GPF | Bride ou collier, supports | Joint de bride | Sondes, collier, supports | -Z | Usuel |

### 9.2 Diesel

| Pièce | Fixation | Étanchéité | Ordre de dépose | Axe de dépose | Statut |
|---|---|---|---|---|---|
| Injecteur | Bride et vis (une bride pour deux injecteurs sur EA288) | Rondelle cuivre, joints toriques | Retours, connecteurs, écrous HP, vis de bride, extraction | +Z (vertical) | Sourcé (SSP, manuel SEAT, §4.5) |
| Conduite HP | Écrous à cône | Cône métal sur métal | Côté injecteur puis côté rampe | Selon tracé | Sourcé ; réemploi selon constructeur (§4.5) |
| Pompe haute pression | Vis de bride, pignon sur la courroie | Joint | Courroie, pignon (extracteur), vis | -Y (vers la distribution) | Entraînement sourcé (SSP) ; axe déduit, non vérifié |
| Bougie de préchauffage | Vissée | Siège conique | Connecteur, bougie à faible couple | +Z | Couples exemple Audi (§4.5) ; axe usuel |
| Module DOC + FAP | 4 points au bloc et à la culasse (EA288), éléments de compensation | Joints de bride | Capteurs, flexibles, fixations | -Z | Fixation sourcée (SSP p. 56) ; axe usuel |
| Turbo VGT | Intégré au collecteur (EA288) | Joints | Durites, conduites, actionneur | Selon modèle | Usuel |
| Vanne EGR | Vis | Joint de bride | Connecteur, durites de refroidissement si refroidie | Selon modèle | Usuel |
| Injecteur d'AdBlue | Bride ou collier sur la ligne | Joint | Connecteur, conduite, fixation | Axe de l'injecteur, souvent par dessous | Usuel |

### 9.3 Électrique

| Pièce | Fixation | Étanchéité | Ordre de dépose | Axe de dépose | Statut |
|---|---|---|---|---|---|
| Pack de batterie | Vis périphériques et centrales sous caisse | Joint de couvercle (non vérifié) | Vidange, consignation, connecteurs et barres, durites, table, vis | -Z | Sourcé (manuel Tesla, §5.5), à titre de logique |
| Couvercle du pack | Vis tout autour du bord | Joint (non vérifié) | Après dépose du pack | +Z | Vis sourcées (guide Hyundai) |
| Sectionneur de service | Embroché, verrou | — | Selon fiche constructeur | +Z (sous l'assise de banquette sur Mégane) | Sourcé (fiche Renault) |
| Onduleur | Vis sur le carter moteur, barres triphasées | Joint, raccords de refroidissement | Consignation, connecteurs HT, barres, durites | +Z | Usuel |
| Moteur + réducteur | Supports sur le berceau | Joints spi de sortie | Cardans, onduleur, supports | -Z (avec ou sans berceau) | Usuel |
| Prise de recharge | Vis sur la caisse, derrière la trappe | Joint de trappe | Garniture intérieure, faisceau, vis | Vers l'extérieur (±Y ou +X selon modèle) | Usuel |
| Batterie 12 V | Bride de maintien | — | Borne négative d'abord | +Z | Ordre des bornes sourcé (guide Hyundai, fiche Renault) |

## 10. Synthèse

### 10.1 Matrice organes × motorisations

Légende : **P** présent ; **∅** absent ; **D** présent mais différent.

| Organe | Essence MPI | Essence DI turbo | Diesel | VE |
|---|---|---|---|---|
| Bloc, embiellage, culasse, lubrification | P | D (injecteurs dans la culasse, turbo graissé) | D (injecteur central, préchauffage) | ∅ |
| Distribution | P | D (courroie dans l'huile ou chaîne) | D (entraîne la pompe HP) | ∅ |
| Courroie d'accessoires, alternateur, démarreur | P | P (ou 48 V) | P | ∅ |
| Injection | P (3-5 bar, collecteur) | D (200-350 bar, chambre) | D (1800-2500 bar, retour) | ∅ |
| Bougies et bobines d'allumage | P | P | ∅ | ∅ |
| Bougies et boîtier de préchauffage | ∅ | ∅ | P | ∅ |
| Turbo et intercooler | ∅ (en général) | P (wastegate ou VGT) | P (VGT) | ∅ |
| EGR | ∅ en général (non vérifié par moteur) | variable | P (HP et/ou BP) | ∅ |
| Catalyseur trois voies | P | P | ∅ | ∅ |
| GPF | ∅ | P (souvent) | ∅ | ∅ |
| DOC + FAP | ∅ | ∅ | P | ∅ |
| SCR + AdBlue (ou piège à NOx) | ∅ | ∅ | P | ∅ |
| Filtre à carburant | D (au réservoir, à vie) | D (idem) | D (gazole, purge d'eau) | ∅ |
| Embrayage et volant | P (rigide ou bimasse) | P (bimasse fréquent) | P (bimasse) | ∅ |
| Réducteur à rapport fixe | ∅ | ∅ | ∅ | P |
| Cardans | P | P | P | P |
| Servofrein | P (vide du collecteur, ou pompe à vide selon moteur) | D (pompe à vide) | D (pompe à vide) | D (électrique ou pompe électrique) |
| Récupération au freinage | ∅ | ∅ (sauf hybride) | ∅ | P |
| Refroidissement moteur | P | D (+ boucle BT) | D (+ refroidisseur EGR) | D (gestion thermique VE) |
| Compresseur de climatisation | P (courroie) | P (courroie) | P (courroie) | D (électrique HT) |
| Chauffage d'habitacle | chaleur moteur | chaleur moteur | chaleur moteur (+ appoint possible) | D (PTC et/ou pompe à chaleur) |
| Batterie 12 V | P | P (EFB/AGM si stop & start) | P | D (chargée par DC/DC) |
| Pack HT, BDU, sectionneur, câbles orange | ∅ | ∅ | ∅ | P |
| Moteur électrique, onduleur, DC/DC | ∅ | ∅ (sauf 48 V) | ∅ | P |
| Chargeur embarqué, prise de recharge | ∅ | ∅ | ∅ | P |
| Direction assistée électrique | P | P | P | P |
| Éclairage, essuyage, carrosserie | P | P | P | P (+ trappe de recharge) |

### 10.2 Thèmes à ajouter ou à adapter, par priorité

Priorité fixée sur deux critères : ce qu'un professionnel verrait comme une erreur aujourd'hui, puis
le volume de pièces vendues en après-vente.

1. **Choisir un moteur de référence et aligner les scènes dessus.** Aujourd'hui `vehicule.scad`
   a l'air à l'avant, la rampe à l'arrière et le catalyseur à l'avant, tandis que les thèmes ont
   l'admission à l'avant et l'échappement côté tablier (disposition VW, la seule vérifiée). Visible
   dès la page d'accueil. Dans la même passe, déplacer le sectionneur de service de la scène VE
   (§5.4).
2. **Adapter les thèmes affichés pour le VE** : `filtration`, `demarrage_charge`, `climatisation`,
   `commande_frein` (retirer le VE de leur liste ou créer la variante VE). Erreur visible dès qu'on
   choisit « Électrique ».
3. **Relire `injection_diesel`** (modélisé à 22 h 09) contre §4 : réchauffeur et bride selon
   moteur, implantation côté distribution et face avant cohérente avec les thèmes.
4. **Créer « Post-traitement diesel (FAP, SCR, AdBlue) »** et **« Recirculation des gaz (EGR) »**,
   ou un seul thème « Dépollution diesel ». FAP, vanne EGR, injecteur et pompe AdBlue, capteurs de
   pression et NOx sont des pièces très demandées.
5. **Créer « Suralimentation »** (commun essence turbo et diesel) : turbo, intercooler, durites,
   capteurs.
6. **Scinder « Allumage et préchauffage »** en deux vues.
7. **Peupler `batterie_traction`, `moteur_electrique`, `electronique_puissance`, `recharge`,
   `gestion_thermique_ve`** (déclarés sans pièces). Ordre conseillé : `recharge` (prise et câble
   sont les seules pièces HT réellement vendues en après-vente courante), `gestion_thermique_ve`,
   `batterie_traction`, `electronique_puissance`, `moteur_electrique`.
8. **Ajouter la pompe à vide** (mécanique et électrique) dans `commande_frein`, et une variante
   servofrein électrique.
9. **Créer « Réservoir et circuit de carburant »** (commun aux thermiques) : les scènes d'injection
   ramènent aujourd'hui pompe et filtre près du moteur.
10. **Ajouter le moteur d'assistance électrique** au thème `direction` (commun aux quatre
    motorisations).
11. **Moderniser `alimentation_injection`** : circuit sans retour, vanne EGR retirée ou signalée.
12. **Hybride** : plus tard, en réutilisant les thèmes thermiques et électriques, avec un thème
    « Boîte hybride ».

### 10.3 Ce qui n'a pas pu être vérifié

- Face échappement et position du SCR et de l'injecteur d'AdBlue sur les PSA DV5 et Renault K9K ;
  face échappement des PureTech turbo et TCe.
- Arbre à cames et extrémité d'entraînement de la pompe haute pression essence par moteur ; nombre
  de bossages de la came.
- Rapport de réduction des VE de référence ; puissance du DC/DC ; emplacement de l'OBC et du DC/DC
  sur e-308 et Mégane ; fiche de secours de la e-308.
- Servofrein (électrique ou pompe à vide électrique) sur e-308 et Mégane.
- Couples de serrage constructeur (sauf exemples cités) et types de colliers des lignes
  d'échappement.
- Joint de couvercle, évent et boucle d'interverrouillage (HVIL) des packs.
- Distances le long des lignes d'air et d'échappement : aucune valeur publiée trouvée.
- Libellés exacts TecDoc (accès réservé) ; ceux du document suivent le style des catalogues publics.


## Annexe — statut des sources

**Pages lues** (ouvertes et lues, en tout ou en partie) :
Bosch Mobility (injection directe essence, pompe CP4) ; brochure Bosch de réparation GDI ;
Bosch Motorsport HDP 5 ; Hella (info technique bougies de préchauffage, pompes à vide électriques,
compresseurs haute tension, freins des VE) ; Motorservice (pompes à vide) ; Mahle Workshop Heroes ;
Hanon (pompes à chaleur) ; Garrett (turbos à géométrie variable) ; Autoliv (fiche PSS-1) ;
Texas Instruments (séquence de précharge) ; Delphi (bonnes pratiques injecteurs) ;
Volkswagen SSP 820433 (EA288) ; Volkswagen newsroom (TSI evo, 2.0 TDI Euro 6d) ; présentation PSA
aux Arts et Métiers (2014) ; Renault (communiqué 1.3 TCe, magazine Mégane épisode 6, moteurs sans
terres rares) ; fiches de secours e-2008 (Peugeot), Mégane E-Tech (Renault), Kona Electric
(Hyundai), ID.3 (Euro NCAP) ; rapport batteries Peugeot ; manuels workshop-manuals.com (SEAT Leon,
injecteurs) ; kfz-tech.de (plateforme MQB, boîte transversale) ; fiches-auto.fr (fiabilité
1.2 PureTech) ; L'argus (308 II 1.2 PureTech 82, chaîne DV5) ; motor1.com (DV5) ; blog VAICO ;
InsideEVs (octovalve) ; INRS (FAQ habilitation).
Lues par un résumé automatique de la page : Battery Design (BDU), dossier de presse Renault
Mégane E-Tech, electrive.com (e-308 2022), The Next Web, manuel atelier Tesla.

**Extrait de recherche seulement** (à confirmer avant usage comme consigne) :
Bosch (EV14, page pompe haute pression, affiche filtres diesel, iBooster, pompe PCE, qualité des
filtres) ; Continental (MK C1, pneus) ; Valeo (chillers, pompe à chaleur R744, iBSG, kits
FULLPACK) ; Mahle (chillers, gestion du carburant) ; Schaeffler/LuK (volant bimasse) ; NGK ;
Phoenix Contact ; Brembo ; Varta ; Exide ; Infineon ; Donaldson ; DieselNet ; AECC ; AVL ; SAE ;
TotalEnergies ; Corning ; Michelin ; motorreviewer.com ; auto-data.net ; autotijd.be ;
Caradisiac ; Express & Star ; carwiki.de ; Dacia UK ; Volkswagen NZ ; Renault UK ; Stellantis
media et communiqués ; Toyota ; Hyundai newsroom ; Midtronics ; NHTSA ; brevets USPTO ;
Lubes'n'Greases ; NTN-SNR ; Honest John ; Mister-Auto (titres de pages, accès refusé) ; Vehicle
Service Pros ; evkx.net ; Transport for NSW ; Politecnico di Torino ; Journal de l'Automobile ;
heise.de ; EV Database ; AFNOR, IEC et page média INRS ED 6313 (pages de présentation) ;
organisme de formation travail-industrie.com ; Motorsactu ; La Tribune Auto ; Wikipedia (IEC 62196) ;
workshop-manuals.com (Audi A3, bougies).
