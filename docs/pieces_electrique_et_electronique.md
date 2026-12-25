# Pièces électriques et électroniques — ce qui se vend réellement en après-vente

## 0. Objet, méthode et niveau de preuve

Ce document répond à la question : « pour l'électrique, qu'est-ce qui se vend en familles et
sous-familles de pièces détachées (BMS, calculateurs, écrans tactiles, ordinateurs) ? ». Il couvre
aussi les calculateurs de toutes les motorisations et les règles d'accès au marché. Il complète
`docs/motorisations.md` (§5 et §6.1) sans le répéter : l'architecture haute tension, l'implantation
et l'habilitation y sont déjà décrites.

Recherche faite le 2026-12-14, uniquement sur des sources publiques. Trois niveaux de preuve sont
signalés dans le texte :

- **page lue** : la page a été ouverte et lue ;
- **extrait** : seul l'extrait d'un moteur de recherche a été vu, la page n'a pas été ouverte ;
- **refusée** : la page a refusé la lecture automatique (erreur 403). C'est le cas des fiches et
  catégories d'Autodoc, Mister-Auto, piecesauto-pro, auto-infos et de la brochure SUSTAINera
  « batterie de traction ». Pour ces sites, on sait seulement qu'une catégorie existe (titre et
  adresse de la page) ; **leur arborescence n'a pas été vue**.

Les sources américaines (NHTSA, I-CAR, presse américaine) et les sources anciennes (avant 2023) sont
signalées comme telles : elles illustrent une pratique, elles ne décrivent pas le marché européen.

**TecDoc** : deux recherches n'ont rien trouvé de public sur les groupes de produits TecDoc propres
au véhicule électrique. Le seul fait vérifié est que Valeo marque ses pièces « NEV parts » d'un logo
visible dans TecDoc ([Valeo, offre thermique VE](https://www.valeoservice.com/en-com/newsroom/valeo-accelerates-its-ev-thermal-offer), page lue).
Les noms de familles proposés plus bas sont donc au **style catalogue**, pas des intitulés TecDoc
vérifiés.

## 1. Réponse courte

1. **Le catalogue indépendant du véhicule électrique est surtout fait de pièces périphériques** :
   thermique (pompes électriques, refroidisseurs de batterie, radiateurs, compresseurs électriques,
   chauffages haute tension), batterie 12 V, freinage, filtres d'habitacle, balais d'essuie-glace,
   câbles de recharge. Bosch, par exemple, cite pour le VE des balais, des filtres d'habitacle, des
   batteries 12 V EFB et AGM, des plaquettes et des disques, plus du diagnostic et de la formation
   ([Bosch, offre VE et hybride](https://boschaftermarket.com/gb/en/news/latest-news-and-stories/boschs-existing-offer-for-electric-and-hybrid-vehicles), page lue).
   Febi annonce plus de 9 300 pièces pour hybrides et électriques, centrées sur le freinage, la
   direction, la suspension, la thermique et les pièces antivibratoires
   ([febi, juin 2025](https://www.febi.com/info/news/driving-the-future-febi-expands-support-for-hybrid-and-fully-electric-vehicles), page lue).
2. **La haute tension arrive à peine chez les équipementiers.** Mahle a annoncé pour octobre et fin
   2025 des filtres d'entrée de recharge et des chargeurs embarqués, d'abord pour Renault et
   Stellantis (déploiement effectif non vérifié)
   ([Mahle, 3 septembre 2025](https://newsroom.mahle.com/press/en/press-releases/mahle-pioneers-with-high-voltage-charging-technologies-for-the-aftermarket--110016), page lue).
   ZF vend des kits de réparation d'essieux électriques depuis fin 2023 et étend l'offre aux
   moteurs, onduleurs et réducteurs en 2026
   ([electrive, 9 septembre 2026](https://www.electrive.com/2026/09/09/zf-introduces-new-repair-kits-for-electric-drivetrains/), page lue).
3. **Le BMS, les modules de batterie, l'onduleur et le pack complet restent des pièces du
   constructeur**, vendues neuves ou reconditionnées par son réseau (Renault, Stellantis), ou
   réparées par des ateliers spécialisés. Aucune source trouvée ne montre un BMS ou un module vendu
   comme famille de catalogue chez un distributeur indépendant.
4. **Calculateurs, écrans tactiles et combinés** : ils se vendent neufs chez le constructeur, et
   en après-vente surtout sous forme de **réparation de l'unité du client** ou d'échange
   reconditionné (Actronics, FORVIA ReparLab, SUSTAINera), plus l'occasion. Le blocage n'est pas
   la pièce, c'est le **codage** (antidémarrage, protection des composants, calibrage).
5. **« Ordinateurs »** : dans le vocabulaire catalogue, l'ordinateur de bord est un calculateur
   (combiné ou unité multimédia). Les « ordinateurs centraux » des architectures récentes n'ont pas
   été trouvés comme pièce d'après-vente (non vérifié). Les ordinateurs que vendent Bosch ou Hella
   sont des **outils de diagnostic** (équipement d'atelier), pas des pièces du véhicule.

## 2. Véhicule électrique : familles, sous-familles et circuits de vente

### 2.1 Tableau de synthèse

« Réseau » signifie le réseau du constructeur (concessions et centres agréés). « IAM » signifie le
marché indépendant (distributeurs et garages indépendants). Les colonnes résument les sections 2.2
à 2.8, où sont les sources.

| Famille (style catalogue) | Sous-familles | Qui la vend | Réparable ou échange | Contraintes |
|---|---|---|---|---|
| Batterie de traction | Pack neuf ; pack reconditionné (échange) ; module ; cellule | Réseau seulement | Échange standard reconditionné (Renault, Stellantis) ; réparation par module dans des centres agréés ou chez quelques indépendants | Habilitation, levage du pack, passeport batterie dès 2027 |
| Calculateur de gestion de batterie (BMS) | Calculateur maître ; cartes de surveillance des cellules (découpage d'usage courant, non sourcé) | Réseau ; aucune offre indépendante trouvée | Remplacement dans le pack, par le réseau | Programmation au diagnostic du constructeur (non vérifié en détail) |
| Boîte de jonction et protections | Boîte de jonction complète ; contacteurs ; résistance de précharge ; fusibles HT ; pyrofusible ; sectionneur de service | Réseau (non trouvé en IAM) | Remplacement par élément ou par boîte | Pyrofusible à remplacer après déclenchement |
| Câbles et connecteurs HT | Faisceau HT par liaison ; connecteurs | Réseau | Remplacement du faisceau, réparation encadrée par le constructeur | Habilitation ; règles du constructeur |
| Recharge, côté véhicule | Prise de charge ; trappe et volet ; actionneur de verrouillage ; chargeur embarqué ; filtre d'entrée | Réseau ; Mahle pour le chargeur et le filtre (Renault, Stellantis) ; réparateurs pour le chargeur | Neuf, réparation (Actronics), reconditionné | Habilitation ; mise à jour logicielle possible |
| Recharge, hors véhicule | Câble mode 2 ; câble mode 3 ; borne murale (wallbox) | IAM largement (Vemo, Delphi, Hella, Mahle) ; distributeurs électriques | Remplacement | Pose d'une borne au-delà de 3,7 kW par un installateur qualifié IRVE |
| Électronique de puissance | Onduleur ; convertisseur DC/DC ; boîtier chargeur et DC/DC réunis | Réseau ; Renault reconditionné ; réparateurs ; ZF kits onduleur (2026) | Échange reconditionné, réparation | Habilitation ; circuit de refroidissement ; logiciel |
| Moteur électrique et réducteur | Moteur neuf ou reconditionné ; kits de réparation (roulements, capteurs, joints, raccords) ; huile de réducteur | Réseau ; Renault reconditionné ; ZF (kits et reconditionné) | Réparation sur véhicule par kit, ou échange | Habilitation selon l'opération |
| Gestion thermique VE | Pompes à eau électriques ; refroidisseur de batterie (chiller) ; radiateurs basse et haute température ; condenseur ; chauffage HT ; vannes (offre de rechange non trouvée) ; liquide | IAM (Bosch, Valeo, Mahle) | Neuf | Liquide à faible conductivité selon constructeur |
| Climatisation VE | Compresseur électrique HT ; huile POE ; détendeur électronique | IAM (Valeo, Mahle) ; Stellantis reconditionné | Neuf ou reconditionné | Huile isolante, station dédiée, habilitation |
| Batterie 12 V | AGM ; EFB ; lithium 12 V | IAM | Remplacement | Réinitialisation du capteur de batterie ; changement de chimie : règle non vérifiée |
| Freinage VE | Disques et plaquettes VE ; kits disques + plaquettes anticorrosion | IAM (Brembo, ZF-TRW, Bosch) | Remplacement | Non documenté ici |
| Commande de freinage VE | Servofrein électromécanique ; bloc de freinage intégré | Réseau (non trouvé en IAM) | Remplacement | Calibrage après remplacement : non vérifié |
| Usure courante VE | Pneus « HL » ; filtre d'habitacle ; balais | IAM | Remplacement | Indice de charge des pneus |

### 2.2 Batterie de traction, BMS, boîte de jonction, câbles HT

- **Pack reconditionné en échange standard, par le constructeur.** Stellantis vend depuis
  septembre 2026, via SUSTAINera, des batteries haute tension reconditionnées pour « la plupart »
  de ses modèles électriques et hybrides rechargeables, avec la garantie des pièces d'origine MOPAR
  ([electrive, 4 septembre 2026](https://www.electrive.com/2026/09/04/stellantis-selling-refurbished-high-voltage-batteries/), page lue).
  Renault propose depuis mars 2024 des batteries reconditionnées pour Zoe, Twingo E-Tech et
  Mégane E-Tech, annoncées jusqu'à 30 % moins chères que le neuf, produites à Flins
  ([elektroauto-news, mars 2024](https://www.elektroauto-news.net/news/renault-e-auto-ersatzteil-motor-batterie), page lue).
  Le canal de vente aux indépendants **n'est pas précisé** dans ces sources.
- **Réparation par module : surtout dans le réseau.** L'argus cite une vingtaine de centres formés
  chez Renault et 49 chez Volkswagen en mars 2024 ; il ajoute que même reconditionnée, une batterie
  dépasse souvent 10 000 € ([L'argus, avril 2024](https://www.largus.fr/actualite-automobile/voitures-electriques-faut-il-redouter-des-batteries-impossibles-a-reparer-30033156.html), page lue).
  Auto-infos parle de 26 centres Renault spécialisés en Europe et d'ateliers mobiles
  ([auto-infos](https://www.auto-infos.fr/article/batteries-de-traction-renault-deploie-ses-ateliers-mobiles.292586), extrait).
  Les chiffres varient selon les sources et les dates.
- **Indépendants : rares.** Un garagiste normand est présenté comme l'un des rares indépendants
  français à réparer des batteries ([Automobile Propre](https://www.automobile-propre.com/articles/temoignage-ce-garagiste-normand-redonne-vie-aux-batteries-des-voitures-electriques/), extrait).
  Au Royaume-Uni, un atelier signale l'absence d'approvisionnement organisé en modules d'occasion
  testés ([PMM](https://pmmonline.co.uk/article/the-importance-of-ev-battery-repairs/), extrait).
  La conception « cell-to-pack » empêche la réparation par module (voir `motorisations.md` §5.3).
- **Ce que l'Europe prépare.** LKQ Europe rapporte un projet d'acte délégué qui permettrait de
  remplacer une batterie par une conception plus récente sans perdre l'homologation, mais en
  réservant la demande au constructeur et la pose aux ateliers qu'il agrée ; LKQ y voit un risque
  de monopole ([LKQ Europe](https://lkqeurope.com/article/public-affairs/battery-replacements-and-battle-aftermarket-access), page lue).
  L'état de ce projet au 2026-12-14 **n'a pas été vérifié**.
- **BMS.** Aucune offre de BMS au catalogue indépendant n'a été trouvée. Hella fabrique des BMS
  haute tension pour les constructeurs (première monte), ce qui ne dit rien de la rechange
  ([Hella, commandes en série 2023](https://www.hella.com/en/Newsroom/Press-Releases/2023-05-16-HELLA-wins-numerous-series-orders-in-the-field-of-electromobility-737/), extrait).
  Le « PSA Battery Control Unit BPGA » que le réparateur Actronics affiche parmi ses nouveautés
  ([Actronics](https://www.actronics.co.uk/), page lue) **n'est pas un BMS de traction** : le BPGA
  (boîtier de protection et de gestion des alimentations) gère la batterie 12 V des Peugeot et
  Citroën, posé près d'elle dans le compartiment moteur
  ([Autobiz](https://autobiz.ie/all/peugeot-308-bpga-module-replacement), extrait). Le règlement batteries impose que le BMS d'une batterie de VE contienne les données
  d'état de santé et de durée de vie attendue, et en ouvre la lecture (§4.3).
- **Boîte de jonction, contacteurs, fusibles HT, pyrofusible, sectionneur.** Aucune offre
  indépendante trouvée. Le manuel public de Tesla montre que le pyrofusible se remplace après
  déclenchement des airbags ou des prétensionneurs, avec des vis neuves et l'enregistrement du
  numéro de série de la pièce neuve dans le système du constructeur
  ([Tesla, manuel atelier Model Y](https://service.tesla.com/docs/ModelY/ServiceManual/en-us/GUID-ECA1FB37-410B-4CFC-9071-27D0F55C33B4.html), extrait).
  C'est un exemple d'un seul constructeur.
- **Câbles HT.** Tesla réserve la réparation de certains faisceaux à ses centres et demande de
  remplacer le faisceau si la réparation ne peut pas atteindre la qualité d'usine
  ([Tesla, règles de réparation des faisceaux](https://service.tesla.com/docs/BodyRepair/Body_Repair_Procedures/Model_3/HTML/en-us/GUID-71A7C183-C58B-45EF-B2B3-5D4177AED19E.html), extrait).
  La règle des autres constructeurs **n'a pas été vérifiée**.
- **Diagnostic de la batterie** : c'est ce que les équipementiers vendent vraiment aux ateliers
  autour du pack. Mahle annonce une capacité résiduelle en 15 minutes avec son E-HEALTH Charge
  ([Mahle](https://www.servicesolutions.mahle.com/eu/fr/product-lines/batterypro/e-health-charge/), extrait) ;
  Bosch a lancé trois appareils de test et de charge des batteries haute tension
  ([Bosch](https://www.bosch-presse.de/pressportal/de/en/three-new-bosch-devices-for-testing-and-charging-electric-vehicles-high-voltage-batteries-268879.html), extrait).

### 2.3 Recharge

- **Chargeur embarqué et filtre d'entrée** : annoncés par Mahle, via les grossistes pour les
  ateliers, filtres à partir d'octobre 2025 et chargeurs à partir de fin 2025 (déploiement effectif
  non vérifié), d'abord pour Renault, Peugeot, Citroën,
  DS et Opel ; d'autres pièces haute tension sont annoncées pour 2026
  ([Mahle, communiqué](https://newsroom.mahle.com/press/en/press-releases/mahle-pioneers-with-high-voltage-charging-technologies-for-the-aftermarket--110016), page lue ;
  [Mahle, gamme e-mobilité](https://www.mahle-aftermarket.com/ap/en/products/e-mobility-&-electronics/), page lue).
  Actronics répare des chargeurs embarqués ([Actronics](https://www.actronics.co.uk/), page lue).
  Le besoin de codage après pose **n'est pas dit** par Mahle.
- **Chargeur et DC/DC réunis (cas Hyundai et Kia)** : le boîtier ICCU a fait l'objet de rappels aux
  États-Unis, et Hyundai a étendu sa garantie à 15 ans en 2026
  ([cars.com](https://cars.com/articles/report-hyundai-extends-warranty-on-problematic-ev-charging-control-unit-523858/), extrait, source américaine).
  C'est une pièce de réseau.
- **Prise, trappe, actionneur de verrouillage** : Hella fabrique des actionneurs qui verrouillent
  la fiche pendant la charge ([Hella](https://www.hella.com/soe/en/News/Safe-charging-with-HELLA-6478/), extrait),
  mais aucune offre de rechange indépendante pour la prise, la trappe ou l'actionneur n'a été
  trouvée. Les actionneurs de trappe vus chez Vemo et febi sont des trappes **à carburant**.
- **Câbles de recharge** : la famille la mieux établie en catalogue. Autodoc a une catégorie « câble
  de charge » ([Autodoc](https://www.auto-doc.fr/accessoires-auto/cable-de-charge), refusée) ; on y
  trouve Vemo (Type 2, 32 A, 22 kW) ([Autodoc UK, Vemo](https://www.autodoc.co.uk/vemo/22804073), extrait), Delphi vend des câbles mode 2 en Europe depuis 2022
  ([Delphi](https://www.delphiautoparts.com/en-gb/newsroom/news/article/2022/12/02/delphi-technologies-aftermarket-announces-global-power-electronics-program-for-rapidly-growing-electrified-market), extrait),
  Hella classe les câbles de recharge dans son groupe « équipement de recharge »
  ([Hella, e-mobilité](https://www.hella.com/techworld/en/car-parts/e-mobility/), page lue).
  Sous-familles utiles : mode 2 (prise domestique, boîtier de protection intégré, environ 2 kW au
  plus) et mode 3 (borne, Type 2 vers Type 2, monophasé 3,7 à 7,4 kW ou triphasé 11 à 22 kW)
  ([Que Choisir](https://www.quechoisir.org/conseils-voiture-electrique-les-differentes-solutions-de-recharge-n132962/), extrait).
- **Bornes murales** : vendues aussi par les distributeurs de pièces auto, par exemple Mister-Auto
  ([catégorie wallbox](https://www.mister-auto.com/wallbox-625-m/), extrait). Les groupes de
  distribution s'organisent avec des électriciens IRVE
  ([L'argus](https://www.largus.fr/pros/actualite-automobile/bornes-de-recharge-une-marque-pour-les-groupes-de-distribution-auto-10793401.html), extrait).
  En France, l'installation au-delà de 3,7 kW exige un installateur qualifié IRVE (décret
  n° 2017-26) ([Légifrance](https://www.legifrance.gouv.fr/jorf/id/JORFSCTA000033860627), texte non
  consulté ; [IZI by EDF](https://izi-by-edf.fr/blog/comment-obtenir-la-qualification-irve/), extrait).
  La borne n'est pas une pièce du véhicule : elle relève d'un thème « accessoires de recharge ».

### 2.4 Électronique de puissance (onduleur, DC/DC)

- Renault vend depuis 2024 une électronique de puissance reconditionnée pour Zoe et Kangoo E-Tech
  ([elektroauto-news](https://www.elektroauto-news.net/news/renault-e-auto-ersatzteil-motor-batterie), page lue).
- ZF annonce en 2026 un kit de réparation d'onduleur, mais pour son hybride 8HP de quatrième
  génération ([electrive, 2026](https://www.electrive.com/2026/09/09/zf-introduces-new-repair-kits-for-electric-drivetrains/), page lue).
- Actronics répare des onduleurs ([Actronics](https://www.actronics.co.uk/), page lue).
- Delphi vendait aux États-Unis en 2020-2021 un module onduleur de Chevrolet Volt : exemple ancien
  et américain ([Delphi](https://www.delphiautoparts.com/en-gb/newsroom/news/article/2022/12/02/delphi-technologies-aftermarket-announces-global-power-electronics-program-for-rapidly-growing-electrified-market), extrait).
- Mahle (marque Nagares) liste des convertisseurs DC/DC dans son électronique, sans préciser
  s'il s'agit de convertisseurs de véhicule électrique de série
  ([Mahle](https://www.mahle-aftermarket.com/ap/en/products/e-mobility-&-electronics/), page lue).
- **Conclusion** : onduleur et DC/DC neufs au catalogue indépendant **non trouvés** ; la pièce est
  reconditionnée par le constructeur ou réparée.

### 2.5 Moteur électrique et réducteur

- **Moteur reconditionné** : Renault pour Zoe, Twingo, Kangoo et Master E-Tech depuis 2024
  ([elektroauto-news](https://www.elektroauto-news.net/news/renault-e-auto-ersatzteil-motor-batterie), page lue).
  Stellantis ne cite pas de moteur dans son offre reconditionnée de 2026 (electrive, page lue).
- **Kits de réparation ZF** : 43 kits pour 43 cas de réparation d'essieux électriques fin 2023, sans
  déposer le moteur ni l'essieu, par des techniciens formés
  ([electrive, 2023](https://www.electrive.com/2023/12/01/zf-offers-electric-drive-repair-kits-in-the-aftermarket), extrait) ;
  en Amérique du Nord, les cas cités sont les raccords de refroidissement qui fuient, le verrou de
  stationnement, les capteurs de vitesse et de température et les arbres de transmission
  ([S&P Global](https://aftermarketinsight.spglobal.com/news/3378/zf-aftermarket-unveils-electric-axle-drive-repair-kits-in-north-america), extrait) ;
  plus de 100 variantes et des kits moteur, onduleur, mécatronique et réducteur annoncés en
  septembre 2026, avec du reconditionné quand la réparation n'est pas possible
  ([electrive, 2026](https://www.electrive.com/2026/09/09/zf-introduces-new-repair-kits-for-electric-drivetrains/), page lue).
  Les comptes diffèrent selon les sources et les marchés.
- **Roulements, résolveur** : le résolveur vendu seul **n'a pas été trouvé**. Les roulements
  apparaissent dans les kits de réducteur ZF (2026). Sur la Zoe, l'atelier Revolte remplace les
  roulements après dépose du rotor, quand le réseau proposerait l'échange du moteur
  ([auto-infos, Revolte](https://www.auto-infos.fr/article/reparer-plutot-que-remplacer-immersion-dans-les-ateliers-de-revolte.292604), extrait, page refusée).
- **Huile de réducteur et fluides** : ZF vend une gamme « Lifeguard e-Fluids »
  ([ZF, e-mobilité](https://aftermarket.zf.com/en/aftermarket-portal/for-workshops/e-mobility/), page lue).
  La spécification de l'huile de réducteur est celle du constructeur.

### 2.6 Gestion thermique et climatisation

- **Pompes à eau électriques** : Bosch comptait 50 références dont 14 pour hybrides et électriques,
  couvrant 60 % du parc européen équipé de pompes électriques (communiqué d'environ 2021-2022,
  à actualiser) ([Bosch](https://bosch-presse.de/pressportal/de/en/bosch-extends-its-portfolio-of-electric-coolant-pumps-for-the-aftermarket-247744.html), extrait).
- **Refroidisseurs de batterie (chillers), radiateurs, chauffages HT** : Valeo compte 362 références
  d'échangeurs pour véhicules à énergie nouvelle et vise plus de 500 début 2027 ; l'offre comprend
  refroidisseurs, chauffages haute tension, radiateurs, condenseurs et échangeurs d'air
  ([Valeo](https://www.valeoservice.com/en-com/newsroom/valeo-accelerates-its-ev-thermal-offer), page lue).
  Mahle a une gamme de refroidisseurs de rechange (série ACH)
  ([Mahle, brochure 2026](https://www.mahle-aftermarket.com/media/homepage/facelift/media-center/klima/chiller/en_mahle_chiller_range_01_2026_web.pdf), extrait).
- **Compresseur électrique** : Valeo Service UK a lancé quatre compresseurs haute tension (Hyundai
  Ioniq et Kona, Kia Niro et XCeed) et quatre refroidisseurs, après un premier refroidisseur pour
  l'ID.3 ([Garage Talk](https://www.garagetalkonline.co.uk/ev-alt-fuel/valeo-extends-ev-aftermarket-line-up-with-new-high-voltage-compressors-and-chillers), page lue, année non indiquée).
  Stellantis ajoute des compresseurs électriques reconditionnés en 2026 (electrive, page lue).
- **Huile POE** : 1 % d'huile PAG suffit à dégrader l'isolement d'un compresseur haute tension ;
  la contamination vient souvent de la station de climatisation ; d'où des flexibles dédiés et des
  stations conformes à la norme SAE J2788
  ([Fender Bender](https://www.fenderbender.com/running-a-shop/operations/article/33025160/servicing-hv-compressors), extrait, source américaine ;
  [Delphi, guide climatisation VE](https://www.delphiautoparts.com/en-gb/mom/need-to-know/article/ev-and-hybrid-car-air-conditioning-service--a-full-guide-to-ac-maintenance), extrait).
  Mahle vend l'huile POE en flacons dosés ([Mahle](https://www.mahle-aftermarket.com/eu/en/services/future-mobility/), extrait) ;
  Bosch annonce des stations qui gèrent PAG et POE avec rinçage des flexibles (Bosch, page lue).
- **Liquide de refroidissement** : il existe des liquides à faible conductivité pour le
  refroidissement indirect des batteries, par exemple Liqui Moly Battery Coolant EV 200, recommandé
  pour Hyundai et Kia ([Liqui Moly](https://www.liqui-moly.com/fr/fr/liquide-refrigerant-de-batterie-ev-200-p005420.html), extrait),
  et des fluides diélectriques pour le refroidissement direct des cellules (Castrol ON)
  ([J2R Auto](https://j2rauto.com/produits/castrol-un-liquide-de-refroidissement-pour-les-batteries-de-vehicules-electriques), extrait).
  **Ça varie selon les constructeurs** : beaucoup de VE utilisent un liquide glycolé classique.
- **Pompe à chaleur** : vendue par éléments (refroidisseur, condenseur, compresseur, vannes) ; un
  module de pompe à chaleur complet en rechange **n'a pas été trouvé**.

### 2.7 Batterie 12 V

- Batteries EFB et AGM pour VE chez Bosch (page lue) ; Hella a lancé une batterie lithium 12 V
  pour la rechange, présentée comme secours du réseau haute tension pour la direction et le
  freinage ([Aftermarket News](https://www.aftermarketnews.com/?p=249971), extrait, page refusée).
- Certains constructeurs montent d'origine une 12 V au lithium (Kia)
  ([Kia, manuel du propriétaire](https://ownersmanual.kia.com/full_webhelp/CL4/2026/en_US/topics/t00779.html), extrait).
  Remplacer une 12 V au plomb par une lithium (ou l'inverse) : la règle n'a pas été vérifiée ;
  seul un forum d'utilisateurs en parle, ce qui ne suffit pas.
- Après remplacement, le capteur de batterie doit souvent être réinitialisé au diagnostic
  ([Midtronics](https://www.midtronics.com/blog/replacing-12v-battery-ev/), extrait ;
  [Varta, codage](https://varta-automotive.com/en-gb/knowledge/articles/article-details-new/the-right-coding-of-the-battery-energy-management-system-for-battery-replacement), extrait).

### 2.8 Freinage, usure, habilitation

- **Freins** : Brembo vend un kit disques + plaquettes pour VE, disques traités contre la corrosion,
  plaquettes sans cuivre, à monter ensemble (« EV discs only with EV pads »)
  ([Brembo, Beyond EV Kit](https://www.bremboparts.com/europe/en/products/beyond/ev-kit), extrait) ;
  ZF vend des plaquettes TRW « Electric Blue » (ZF, page lue) ; Bosch cite plaquettes et disques
  pour VE sans chiffre de couverture (Bosch, page lue).
- **Commande de freinage** : aucune offre indépendante de servofrein électromécanique (type
  iBooster) ni de bloc de freinage intégré (type MK C1) n'a été trouvée ; la procédure après
  remplacement (calibrage) n'a pas été vérifiée. La pompe à
  vide électrique, elle, existe en rechange (Hella, voir `motorisations.md` §6.2).
- **Usure** : balais (Bosch : 98 % des VE et hybrides européens), filtres d'habitacle (Bosch :
  plus de 90 %) (Bosch, page lue) ; pneus marqués HL (voir `motorisations.md` §5.6).
- **Habilitation** : voir `motorisations.md` §5.6 (NF C 18-550, INRS ED 6313 ; les titres B1VL,
  B2VL, BCL restent à vérifier dans l'ED 6313). Pour mémoire, ZF forme en Allemagne selon la
  DGUV 200-006 en trois niveaux : travaux généraux, travaux hors tension, travaux sous tension
  ([ZF](https://aftermarket.zf.com/en/aftermarket-portal/for-workshops/e-mobility/), page lue).

## 3. Calculateurs et électronique embarquée, toutes motorisations

### 3.1 Les cinq façons dont un calculateur se vend

1. **Neuf chez le constructeur**, programmé ou à programmer au diagnostic du constructeur.
2. **Neuf chez un équipementier** : surtout pour l'ABS. Hella se présente comme l'un des premiers à
   proposer des calculateurs ABS sur le marché indépendant
   ([Hella, calculateurs ABS](https://www.hella.com/partnerworld/au/Product-range/Electronics/ABS-control-units-13060), extrait).
   Bosch eXchange reconditionne démarreurs, alternateurs, injecteurs et pompes à rampe commune ;
   aucune brochure trouvée ne cite de calculateur
   ([Bosch eXchange](https://boschaftermarket.com/gb/en/services/programs/bosch-exchange), extrait).
3. **Réparation de l'unité du client** (on envoie la pièce, elle revient réparée) : elle garde son
   identité et ses données, donc pas de codage en général. Actronics répare calculateurs moteur,
   ABS, combinés, calculateurs de boîte (y compris DSG), calculateurs d'habitacle, boîtiers
   papillon, actionneurs de turbo, modules de climatisation, écrans, chargeurs embarqués,
   onduleurs, avec deux ans de garantie et « 80 000 solutions plug and play »
   ([Actronics](https://www.actronics.co.uk/), page lue). Pour l'ABS MK60, il annonce une
   réparation sans apprentissage ([Actronics, MK60](https://www.actronics.co.uk/abs-ecu/ate-mk60-ecu-only), extrait).
   ECU Testing couvre aussi la direction assistée électrique et la boîte
   ([ECU Testing](https://www.ecutesting.com/categories/electronic-control-module-repair/), extrait).
4. **Échange reconditionné du constructeur ou de son partenaire** : FORVIA ReparLab répare plus de
   1 500 produits en 15 familles (navigation et autoradios, calculateurs, réservoirs d'AdBlue,
   combinés, ABS depuis peu), avec 96 % de réussite, et vise le marché indépendant
   ([FORVIA, avril 2025](https://www.forvia.com/en/press/forvia-showcase-its-repair-and-remanufacturing-activities-rematec), page lue) ;
   Stellantis en fait son offre de réparation électronique SUSTAINera
   ([Stellantis UK](https://www.media.stellantis.com/uk-en/corporate-communications/press/electronic-repair-sustainera-offer-expansion-in-uk), extrait).
   Ne pas confondre ces 1 500 références avec les 1 500 produits e-mobilité de Hella.
5. **Occasion** (casse, plateformes) : prix bas, mais pièce liée à un autre véhicule, donc codage
   ou « clonage » ; des annonces vendent des calculateurs « immo off » (antidémarrage supprimé),
   pratique que ce document ne recommande pas et dont la légalité n'a pas été vérifiée.

Lecture proposée par ce document (pas une définition trouvée en source) : « **plug and play** »
veut dire en pratique l'unité du client réparée, ou une unité clonée à
partir de la sienne. « **À coder** » veut dire : unité neuve ou d'occasion qu'il faut apprendre au
véhicule avec l'outil et l'accès du constructeur.

### 3.2 Calculateurs par famille

Liste établie d'après une liste grand public des calculateurs
([fiches-auto.fr](https://www.fiches-auto.fr/articles-auto/electronique/s-3345-liste-des-calculateurs-d-une-voiture.php), page lue)
et les offres des réparateurs ci-dessus. La colonne « codage » dit ce qui est usuel ; **le détail
varie selon les constructeurs**.

| Famille | Motorisations | Comment ça se vend | Codage, programmation, calibrage |
|---|---|---|---|
| Calculateur moteur | essence, diesel | Constructeur neuf ; réparation ; occasion | Initialisation de la pièce remplacée et codage de variante (annexe X) ; l'appariement à l'antidémarrage peut exiger l'accès SERMI selon l'opération et le constructeur |
| Calculateur de boîte automatique / mécatronique | essence, diesel (et hybrides) | Constructeur ; réparation (Actronics, DSG) ; ZF mécatronique reconditionnée (8HP) | Apprentissage des embrayages ou des passages |
| Calculateur de gestion du véhicule électrique | électrique | Constructeur | Logiciel constructeur (non vérifié en détail) |
| Boîtier de servitude intelligent (BSI, BCM) et boîte à fusibles | toutes | Constructeur ; réparation ; occasion | Codage des options ; souvent maillon de l'antidémarrage |
| Calculateur ABS/ESP et bloc hydraulique | toutes | Hella neuf (ABS) ; réparation (MK60 chez Actronics) ; constructeur | Pas d'apprentissage pour l'unité réparée (Actronics, MK60) ; pour une unité neuve, non vérifié |
| Calculateur d'airbag | toutes | Constructeur | Règle après déclenchement des airbags : non vérifiée pour l'Europe |
| Direction assistée électrique (crémaillère avec moteur et calculateur) | toutes | Constructeur ; réparation du calculateur (ECU Testing) | Réglage après pose : non vérifié |
| Combiné d'instruments | toutes | Constructeur ; réparation (ReparLab, Actronics) ; occasion | Report du kilométrage, codage ; parfois protection des composants (§4.4) |
| Écran tactile, unité multimédia et navigation, autoradio | toutes | Constructeur ; réparation (ReparLab : écrans et défauts d'affichage) ; occasion | Codage, mise à jour logicielle ; protection des composants chez certains |
| Module télématique et eCall | toutes (eCall sur les nouveaux types depuis le 31 mars 2018) | Constructeur | Non vérifié (activation, carte SIM, batterie de secours) |
| Radar avant, caméra de pare-brise, radars d'angle mort | toutes, de plus en plus | Constructeur ; équipementiers en première monte | Calibrage statique ou dynamique obligatoire selon constructeur (§3.3) |
| Capteurs de stationnement à ultrasons | toutes | IAM (Valeo : 56 marques, 246 modèles, chiffre de son site) | Non vérifié |
| Calculateurs propres au VE (BMS, onduleur, chargeur, DC/DC) | électrique | Voir §2 | Voir §2 |

Sources complémentaires du tableau : ZF mécatronique reconditionnée
([electrive, 2026](https://www.electrive.com/2026/09/09/zf-introduces-new-repair-kits-for-electric-drivetrains/), page lue) ;
réparation sans apprentissage (Actronics, MK60, extrait) ; eCall obligatoire sur les
nouveaux types depuis le 31 mars 2018, règlement (UE) 2015/758
([EUR-Lex](https://eur-lex.europa.eu/eli/reg/2015/758/oj/eng), texte non consulté ;
[Parlement européen, résumé](https://oeil.europarl.europa.eu/oeil/fr/procedure-document-summary/pdf?id=1390027), extrait) ;
capteurs Valeo ([Valeo Service](https://valeoservice.com/newsroom/adas-technology-valeo-parking-sensors), extrait).
Report du kilométrage : un guide officiel britannique demande de vérifier la légitimité et de
garder trace avant toute correction ([gov.uk](https://assets.publishing.service.gov.uk/media/555de49340f0b669c4000155/mileage-checklist.pdf), extrait, Royaume-Uni) ;
l'ADAC rappelle que la fraude au compteur est un problème européen
([ADAC](https://www.fib.is/static/files/Frettir/adac-position-tacho-betrug-en-stand-04_2021-002.pdf), extrait).
La règle française précise **n'a pas été vérifiée**.

### 3.3 Calibrage des aides à la conduite (ADAS)

- Le règlement (UE) 2019/2144 (« GSR2 ») rend obligatoires plusieurs aides (freinage d'urgence,
  maintien de voie, détection de fatigue, etc.) pour les nouveaux types depuis le 7 juillet 2022 et
  pour tous les véhicules neufs depuis le 7 juillet 2024
  ([Automobile Propre](https://www.automobile-propre.com/articles/regle-europeenne-gsr2-ce-qui-change-pour-les-voitures-neuves-des-le-7-juillet-2024/), extrait).
  Conséquence : caméra de pare-brise et radar avant deviennent courants sur le parc récent.
- **Le calibrage est imposé par la procédure du constructeur, pas par le GSR2** : Fiducial le dit
  explicitement ; il distingue le calibrage statique (cible, laser, atelier) et dynamique (sur
  route), non interchangeables ([Fiducial](https://www.fiducial.fr/Automobile-Motocycle-et-Machinisme-Agricole/Logiciel-et-DMS-pour-garage-mecanique/Glossaire/Definition-qu-est-ce-que-la-calibration-ADAS), extrait).
- Déclencheurs usuels : remplacement du pare-brise portant la caméra, remplacement ou dépose d'un
  radar, d'un pare-chocs ou d'une calandre, réparation de structure, parfois géométrie. La base I-CAR dit que le remplacement
  d'un radar avant impose normalement un calibrage
  ([I-CAR](https://rts.i-car.com/crn-461.html), extrait, source américaine).
- Carglass indiquait que le calibrage dynamique couvrait près de 60 % des besoins et durait 30 à
  55 minutes ([L'argus](https://www.largus.fr/pros/actualite-automobile/carglass-a-recalibre-10-000-cameras-en-2016-8489398.html), extrait, 2016).
- Capteurs radar et caméras vendus en rechange indépendante : **non trouvés** (seuls les capteurs
  de stationnement le sont, chez Valeo).

### 3.4 Faisceaux et capteurs

- Les faisceaux complets sont des pièces du constructeur. Le marché indépendant vend des **kits de
  réparation de câbles** par organe : feu arrière, vanne EGR, injecteur, alternateur, capteur de
  vitesse, chez Herth+Buss Elparts et Vemo, avec équivalences entre marques
  ([Oscaro, kit feu arrière](https://www.oscaro.com/kit-de-reparation-pour-cables-feu-arriere-herthbuss-elparts-51277261-8477336-6346-p), extrait ;
  [piecesauto-pro, Vemo injecteur](https://www.piecesauto-pro.fr/vemo-18262401), extrait).
- Les capteurs sont une grande famille du catalogue, déjà présente dans les thèmes du site
  (capteur ABS dans `freinage_avant`, PMH et cliquetis dans `allumage`, NOx dans
  `echappement_diesel`, etc.) : ne pas les dupliquer dans une rubrique électronique.

## 4. Règles du marché

### 4.1 Accès aux informations : règlement (UE) 2018/858

- L'article 61 oblige le constructeur à donner aux opérateurs indépendants un accès non
  discriminatoire aux informations OBD et de réparation ; l'annexe X en fixe le détail
  ([EUR-Lex, 2018/858](https://eur-lex.europa.eu/eli/reg/2018/858), texte non consulté).
- Contenu de l'annexe X, lu dans la **version britannique conservée** (antérieure à l'amendement
  de 2026 : numéros de points indicatifs)
  ([legislation.gov.uk, annexe X](https://www.legislation.gov.uk/eur/2018/858/annex/X?view=plain), page lue) :
  reprogrammation des calculateurs par des interfaces non propriétaires (ISO 22900-2, SAE J2534) ;
  initialisation et codage des pièces remplacées ; base de données des pièces par numéro d'origine
  et par VIN ; accès aux fonctions de sécurité pour les opérateurs agréés.
- Le règlement délégué (UE) 2021/1244 renvoie à la norme EN ISO 18541
  ([EUR-Lex, 2021/1244](https://eur-lex.europa.eu/eli/reg_del/2021/1244/oj), texte non consulté).
- **Le règlement délégué (UE) 2026/699** modifie l'annexe X
  ([EUR-Lex, 2026/699](https://eur-lex.europa.eu/eli/reg_del/2026/699), texte non consulté). Selon
  l'analyse du cabinet Noerr ([Noerr](https://www.noerr.com/en/insights/delegated-regulation-eu-2026-699-sets-out-new-guidelines-for-secure-gateways-obd-access-and-rmi), page lue) :
  le constructeur peut exiger l'authentification de l'outil de diagnostic et, pour les opérations
  qui modifient le véhicule, de l'atelier et parfois du technicien ; il doit fournir les
  informations sur les ADAS, le diagnostic, la réparation et la manipulation des batteries, et dire
  si une mise à jour ou un codage de variante est nécessaire. Calendrier : entrée en vigueur le
  23 juin 2026, échéances jusqu'au 23 juin 2028.
- **Arrêt Carglass (CJUE, C-296/22, 5 octobre 2023)** : le constructeur ne peut pas ajouter de
  conditions d'accès que le règlement ne prévoit pas, comme une connexion obligatoire à son serveur
  ou un enregistrement préalable ; l'accès en lecture et en écriture est dû
  ([Osborne Clarke](https://osborneclarke.com/news/ecj-decision-vehicle-manufacturers-may-not-restrict-access-vehicle-data-stream), extrait ;
  [Taylor Wessing](https://www.taylorwessing.com/en/insights-and-events/insights/2023/10/access-to-vehicle-data), extrait).

### 4.2 SERMI : l'accès aux informations « sécurité »

- SERMI est le dispositif européen d'agrément qui donne aux indépendants l'accès aux informations
  liées à la sécurité du véhicule (clés, démarrage, serrures, calculateurs) ; il ne concerne pas
  l'entretien courant ([IMI](https://tide.theimi.org.uk/industry-latest/blogs/sermi-explained), extrait).
  Approuvé par la coopération européenne pour l'accréditation en mai 2023
  ([ENAC](https://enac.es/web/english/accreditation-news/-/asset_publisher/v4jDu9zDT459/content/sermi-scheme-approved), extrait).
- Fonctionnement ([Digidentity, opérateurs indépendants](https://www.digidentity.eu/services/sermi-information/independent-operators), page lue) :
  l'atelier est agréé par un organisme d'évaluation accrédité dans son pays ; chaque employé qui
  manipule ces informations reçoit sa propre autorisation ; un certificat numérique unique, valable
  5 ans, remplace les certificats par marque. Mise en œuvre échelonnée par pays.
- Conséquence pour le site : remplacer un calculateur moteur, un BSI ou un module de clé **peut
  exiger** l'agrément SERMI, selon l'opération et le constructeur. La page lue parle d'accès à
  l'information, pas du remplacement des pièces ; la date d'application en France n'a pas été
  vérifiée.

### 4.3 Batteries : règlement (UE) 2023/1542

- Le BMS d'une batterie de VE doit contenir les données d'état de santé et de durée de vie
  attendue ([Herbert Smith Freehills](https://www.hsfkramer.com/fr/insights/2024-09/EU-Batteries-Regulation--Next-implementation-stage-aims-at-greater-transparency-), extrait) ;
  l'article 14 en ouvre la lecture seule, de façon non discriminatoire, à l'acheteur et aux
  opérateurs indépendants qui agissent pour lui
  ([Energy-Storage.news](https://www.energy-storage.news/eu-batteries-regulations-article-14-turns-bess-health-data-into-a-contracting-issue/), extrait, commentaire sur le stockage stationnaire).
  Texte officiel : [EUR-Lex, 2023/1542](https://eur-lex.europa.eu/eli/reg/2023/1542/oj/eng) (non consulté).
- **Passeport batterie** obligatoire à partir du 18 février 2027 pour les batteries de VE, avec un
  code QR ([Commission européenne](https://single-market-economy.ec.europa.eu/batteries_en), extrait).
  Le remplacement d'une batterie haute tension créera un nouvel enregistrement
  ([Messe Frankfurt](https://automotive.messefrankfurt.com/global/en/news-insights/industry-insights/european-battery-passport.html), extrait).

### 4.4 Ce qui reste réservé au réseau du constructeur

- **Pack, modules, BMS, onduleur, boîte de jonction, câbles HT** : vendus par le réseau ; réparation
  dans des centres agréés (§2.2). Le projet d'acte délégué sur le remplacement des batteries
  pourrait réserver la pose aux ateliers agréés (LKQ, §2.2).
- **Protection des composants** : chez Volkswagen, un combiné, une unité multimédia ou un module de
  climatisation remplacés doivent être débloqués en ligne via le serveur GeKo du constructeur
  ([Jalopnik](https://jalopnik.com/2122451/volkswagen-component-locking-home-repair-impossible/), extrait, presse américaine) ;
  Volkswagen oriente les indépendants vers erWin et un support dédié
  ([Volkswagen UK](https://volkswagen.co.uk/need-help/partnering-with-volkswagen/technical-form), extrait).
  Les autres constructeurs ont des dispositifs voisins **non vérifiés** ici.
- **Calibrages** des systèmes de freinage intégrés et du servofrein électrique : outils du
  constructeur (exemple Tesla, §2.8).
- **Ce qui n'est pas réservé** : le règlement 2018/858 et l'arrêt Carglass garantissent l'accès aux
  informations et au diagnostic ; ce qui se ferme, c'est l'approvisionnement en pièces
  (constructeur seul) et les fonctions de sécurité (SERMI).

## 5. Recommandations pour le site

### 5.1 Principes

- Les manifestes ont les champs `libelle`, `vendable`, `sous_familles`, `conseil`. Proposition :
  `vendable: true` seulement si la pièce s'achète en rechange (réseau ou indépendant) ; le **canal**
  (« réseau constructeur seulement », « équipementier », « reconditionné en échange standard »,
  « réparation de la pièce du client ») et la **contrainte** (habilitation, codage, calibrage) vont
  en tête du `conseil`. Si l'équipe veut filtrer par canal, ajouter un champ `canal` serait plus
  propre, mais c'est une décision de structure à prendre par l'équipe.
- Au 2026-12-14 à 22 h 37, parmi les neuf thèmes électriques, seul `recharge` a un manifeste.
  `batterie_12v_ve`, `climatisation_ve`, `commande_frein_ve` et `filtre_habitacle_ve` sont déclarés
  dans `site.json` sans manifeste, comme les cinq signalés dans `motorisations.md` §1.1.

### 5.2 Thème par thème

**`batterie_traction`** — garder les pièces proposées par `motorisations.md` §5.7, avec ces
réglages :

| Pièce (`libelle`) | `vendable` | `sous_familles` | Début de `conseil` |
|---|---|---|---|
| Batterie de traction | true | Pack neuf ; pack reconditionné | Réseau constructeur seulement, reconditionné en échange standard chez Renault et Stellantis ; habilitation ; passeport batterie dès 2027 |
| Module de batterie | true | Module (selon conception du pack) | Réseau ou centre de réparation agréé ; impossible sur un pack « cell-to-pack » |
| Calculateur de gestion de batterie (BMS) | true | Calculateur maître ; carte de surveillance des cellules (découpage d'usage courant, non sourcé) | Réseau constructeur seulement ; programmation au diagnostic du constructeur (non vérifié en détail) |
| Boîte de jonction | true | Boîte complète ; contacteur ; résistance de précharge ; fusible HT ; capteur de courant | Réseau ; disponibilité des éléments seuls variable |
| Pyrofusible | true | — | Réseau ; à remplacer après déclenchement |
| Sectionneur de service | true | — | Réseau ; emplacement variable (voir `motorisations.md` §5.4) |
| Câble haute tension, connecteurs | true | Par liaison | Réseau ; ne pas réparer hors procédure constructeur |
| Bac, couvercle, joint de couvercle, vis, barres omnibus | false | — | Pièces de structure du pack, non vendues seules d'après les sources vues (non vérifié) |

Ajouter : « Liquide de refroidissement de batterie » (`vendable: true`, sous-familles : liquide
glycolé selon spécification constructeur ; liquide à faible conductivité ; conseil : jamais un
liquide « universel » sans la référence du constructeur).

**`moteur_electrique`** — ajouter le **reconditionné** et les **kits de réparation**, qui sont ce qui
se vend vraiment :

- « Moteur électrique de traction » : sous-familles par type de moteur (« synchrone à aimants »,
  « synchrone à rotor bobiné ») ; conseil : réseau constructeur, neuf ou reconditionné en échange
  standard (Renault : Zoe, Twingo, Kangoo, Master).
- « Kit de réparation, groupe motopropulseur électrique » (nouveau) : sous-familles « roulements de
  réducteur », « capteur de vitesse », « capteur de température », « raccords de refroidissement »,
  « verrou de stationnement », « joints de sortie » ; conseil : ZF, réparation sans dépose du moteur,
  technicien formé.
- « Huile de réducteur » : `vendable: true`, spécification constructeur.
- Stator, rotor, carter, flasques, résolveur : `vendable: false` sauf preuve contraire (non trouvés
  seuls) ; les garder dans la vue éclatée pour la compréhension.

**`electronique_puissance`** — onduleur et convertisseur DC/DC : `vendable: true` ; conseil : réseau
constructeur, neuf ou reconditionné en échange standard (Renault), ou réparation de la pièce du
client (Actronics) ; pour le DC/DC, ajouter la sous-famille « chargeur et DC/DC réunis » (cas
Hyundai et Kia) si le chargeur est montré ici. Barres omnibus et raccords : `vendable: false` (non vérifié).

**`recharge`** (manifeste existant) — quatre corrections :

- « Chargeur embarqué » : garder les sous-familles techniques ; écrire dans le conseil le canal :
  réseau constructeur, équipementier (Mahle, annoncé pour des modèles Renault et Stellantis) ou
  réparation de la pièce du client (Actronics). Ajouter la pièce « Filtre d'entrée de recharge »
  (Mahle), `vendable: true`.
- « Câble haute tension » : conseil à compléter par « réseau constructeur seulement ».
- « Câble de recharge » : garder ; préciser les puissances (mode 2 environ 2 kW ; mode 3 monophasé
  3,7 à 7,4 kW, triphasé 11 à 22 kW). Ajouter éventuellement « Borne murale (wallbox) »,
  `vendable: true`, conseil : hors véhicule, pose par un installateur IRVE au-delà de 3,7 kW. Si
  l'équipe préfère ne montrer que le véhicule, la mettre dans un thème « accessoires de recharge ».
- Prise, trappe, actionneur, capteur de température : leur vente en rechange indépendante n'a pas
  été trouvée ; garder `vendable: true` (le réseau les vend) mais écrire « réseau constructeur » dans
  le conseil.

**`gestion_thermique_ve`** — c'est le thème le mieux couvert par le marché indépendant. Garder la
liste de `motorisations.md` §6.1 et ajouter les sous-familles : pompe à eau électrique (« boucle
batterie », « boucle moteur et électronique ») ; refroidisseur de batterie (chiller) ; radiateur
basse température ; chauffage haute tension (« sur liquide », « sur air ») ; liquide (voir
ci-dessus). Le conseil peut citer Bosch, Valeo, Mahle. Vanne multivoies : la garder dans la vue,
mais aucune offre de rechange n'a été trouvée (conseil : réseau constructeur).

**`climatisation_ve`** — compresseur électrique (conseil : neuf chez Valeo ou Mahle, reconditionné
chez Stellantis) ;
huile POE en pièce à part (conseil : 1 % de PAG dégrade l'isolement ; station et flexibles dédiés) ;
détendeur électronique ; condenseur ; évaporateur ; déshydrateur ; filtre déshydrateur. Retirer
toute poulie ou embrayage magnétique.

**`batterie_12v_ve`** — batterie 12 V avec sous-familles « AGM », « EFB », « lithium 12 V » ;
capteur de batterie seulement s'il n'est pas déjà repris de `demarrage_charge` (y renvoyer plutôt
que dupliquer) ; conseil : réinitialiser le capteur ; ne changer de chimie que si le constructeur
le prévoit (règle non vérifiée). Le convertisseur
DC/DC reste dans `electronique_puissance` et peut être montré ici en contexte, `vendable: false`
pour éviter le doublon.

**`filtre_habitacle_ve`** — filtre d'habitacle avec sous-familles « particules », « charbon actif »,
« antiallergène ou biofonctionnel » (sous-familles d'usage courant, non vérifiées par source ici).
Rien de spécifique au VE n'a été trouvé, sinon la couverture de plus de 90 % chez Bosch.

**`commande_frein_ve`** — servofrein électromécanique et bloc de freinage intégré : `vendable: true`,
conseil « réseau constructeur ; calibrage au diagnostic après remplacement » ; pompe à vide
électrique (si le modèle représenté en a une) : `vendable: true`, équipementier. Le liquide de frein
à faible conductivité peut y figurer.

Pièces d'usure à rattacher à des thèmes existants plutôt qu'à créer : kit disques + plaquettes VE
(sous-famille de `freinage_avant` pour l'électrique), pneus HL (pas de thème pneus sur le site).

### 5.3 Proposition de rubrique « Électronique et calculateurs »

Rubrique commune, avec des thèmes filtrés par motorisation. À insérer dans `site.json` (forme
proposée, non appliquée) :

```json
{
  "id": "electronique",
  "titre": "Électronique et calculateurs",
  "resume": "Calculateurs, boîtier de servitude, sécurité, instruments et multimédia, aides à la conduite",
  "motorisations": ["essence", "diesel", "electrique"],
  "themes": [
    { "id": "calculateurs_moteur_boite", "titre": "Calculateurs moteur et boîte", "motorisations": ["essence", "diesel"] },
    { "id": "servitude_habitacle", "titre": "Boîtier de servitude et calculateurs d'habitacle" },
    { "id": "calculateurs_securite", "titre": "Calculateurs de sécurité : ABS/ESP, airbag, direction" },
    { "id": "instruments_multimedia", "titre": "Combiné, écran tactile, multimédia et télématique" },
    { "id": "aides_conduite", "titre": "Aides à la conduite : radar, caméra, capteurs de stationnement" }
  ]
}
```

Listes de pièces proposées (`libelle` → `sous_familles` éventuelles, puis le `conseil`, qui porte
le canal et la contrainte, comme dit en §5.1) :

- **`calculateurs_moteur_boite`** (essence, diesel ; l'équivalent électrique est déjà dans
  `electronique_puissance`) :
  - Calculateur moteur → sous-familles par technologie (essence, diesel) ; conseil : neuf
    constructeur, réparation de la pièce du client ou occasion à coder ; l'appariement à
    l'antidémarrage peut exiger l'agrément SERMI.
  - Calculateur de boîte automatique / mécatronique → sous-familles par type de boîte (convertisseur,
    double embrayage) ; conseil : neuf, reconditionné ou réparé ; apprentissage après pose (usage
    courant, non sourcé).
  - Le boîtier de préchauffage reste dans `prechauffage` (pas de doublon).
- **`servitude_habitacle`** (toutes) :
  - Boîtier de servitude intelligent (BSI / BCM) → conseil : neuf, réparé ou occasion à coder.
  - Boîte à fusibles et relais du compartiment moteur → neuve constructeur.
  - Calculateur de climatisation, module de commande → conseil : neuf ou réparé.
  - Antenne et lecteur de clé, transpondeur → conseil : constructeur ; la programmation des clés
    peut exiger l'agrément SERMI.
- **`calculateurs_securite`** (toutes) :
  - Calculateur ABS/ESP → conseil : neuf équipementier (Hella) ou constructeur, ou réparation de
    la pièce du client ; codage d'une unité neuve non vérifié.
  - Bloc hydraulique ABS → conseil : neuf ou reconditionné (non vérifié en détail).
  - Capteur d'angle de braquage et capteur d'embardée → conseil : étalonnage selon constructeur
    (non vérifié).
  - Calculateur d'airbag → conseil : constructeur ; règle après déclenchement non vérifiée.
  - Capteurs de choc → constructeur.
  - Crémaillère de direction assistée électrique avec calculateur → conseil : neuve ou
    calculateur réparé ; réglage après pose non vérifié. À coordonner avec le thème `direction`, qui n'a
    pas de moteur d'assistance (`motorisations.md` §7).
  - Sur l'électrique, le bloc de freinage intégré reste dans `commande_frein_ve`.
- **`instruments_multimedia`** (toutes) :
  - Combiné d'instruments → conseil : neuf, réparé ou d'occasion ; report du kilométrage et
    codage ; protection des composants chez certains constructeurs.
  - Écran tactile central → conseil : neuf ou réparé (ReparLab cite les défauts d'affichage).
  - Unité multimédia et navigation / autoradio → conseil : neuve, réparée ou d'occasion à coder.
  - Module télématique et eCall → conseil : constructeur ; obligatoire sur les nouveaux types depuis
    2018 ; procédure de remplacement non vérifiée.
  - Antenne de toit (GPS, téléphonie) → canal non vérifié.
- **`aides_conduite`** (toutes) :
  - Radar avant → conseil : constructeur ; calibrage après remplacement ou dépose du pare-chocs.
  - Caméra de pare-brise → conseil : constructeur ; calibrage statique ou dynamique après
    remplacement du pare-brise.
  - Capteurs de stationnement à ultrasons → conseil : équipementier (Valeo) ; à peindre à la teinte
    (usage courant, non sourcé).
  - Caméra de recul → conseil : constructeur (offre indépendante non vérifiée).
  - Radars d'angle mort → conseil : constructeur ; calibrage selon constructeur.

À ne pas créer : un thème « faisceaux et capteurs » séparé. Les capteurs sont déjà dans les thèmes
d'organes ; les kits de réparation de câbles peuvent s'ajouter, par organe, dans ces mêmes thèmes.

### 5.4 Priorités

1. Corriger `recharge` (canal réseau pour les pièces HT, filtre d'entrée, sous-familles du
   chargeur) : le manifeste existe et affiche aujourd'hui tout comme également disponible.
2. Peupler `gestion_thermique_ve` et `climatisation_ve` : c'est ce que le marché indépendant vend
   vraiment pour le VE.
3. Peupler `batterie_traction` et `moteur_electrique` avec le canal et le reconditionné explicites,
   et ajouter les kits de réparation ZF.
4. Créer la rubrique « Électronique et calculateurs », en commençant par `aides_conduite` et
   `instruments_multimedia`, où le message après-vente (calibrage, codage) est le plus utile.

## 6. Ce qui varie selon les constructeurs et ce qui n'a pas pu être vérifié

- **Varie selon les constructeurs** : réparabilité du pack (modules ou « cell-to-pack ») ; nombre
  de centres de réparation batterie ; liquide de refroidissement ; présence d'un chauffage HT ;
  chimie de la 12 V ; servofrein électrique ou bloc intégré ; règle de l'airbag après choc ;
  protection des composants ; méthode de calibrage ADAS.
- **Non vérifié** :
  - les arborescences des catalogues TecDoc, Autodoc, Oscaro, Mister-Auto (pages refusées ou non
    trouvées) ;
  - la vente en rechange indépendante de contacteurs, fusibles HT, pyrofusibles, câbles HT, prises
    de recharge, trappes, résolveurs, radars et caméras ADAS, servofreins électriques ;
  - le besoin de codage après pose d'un chargeur embarqué Mahle ;
  - l'état du projet d'acte délégué sur le remplacement des batteries ;
  - le texte officiel des articles 61 (2018/858) et 14 (2023/1542) et du règlement 2026/699 : seuls
    des commentaires et une version britannique ont été lus ;
  - la procédure de remplacement d'un module eCall ; la règle française de report du kilométrage ;
  - les titres d'habilitation B1VL, B2VL, BCL dans l'ED 6313 de l'INRS ;
  - l'existence d'« ordinateurs centraux » vendus en rechange.

## Annexe — statut des sources

- **Pages lues** : Bosch (offre VE), Hella (e-mobilité), Valeo (offre thermique VE), Garage Talk
  (Valeo compresseurs), Mahle (communiqué OBC, page e-mobilité), ZF (e-mobilité), electrive (ZF 2026,
  Stellantis 2026), elektroauto-news (Renault), febi, L'argus (batteries), LKQ Europe, Noerr,
  Digidentity, legislation.gov.uk (annexe X britannique), Actronics, FORVIA, fiches-auto.fr.
- **Extraits de recherche seulement** : toutes les autres sources citées « extrait ».
- **Refusées (403)** : Mister-Auto (page VE), Autodoc (câble de charge), piecesauto-pro, auto-infos
  (Revolte, ReparLab), brochure SUSTAINera batterie de traction, Aftermarket News (Hella lithium),
  presse Stellantis France ; EUR-Lex a renvoyé des pages vides.
- **Sources américaines ou britanniques**, citées comme illustration : cars.com, Fender Bender,
  I-CAR, Jalopnik, gov.uk, Garage Talk, S&P Global (Amérique du Nord).
