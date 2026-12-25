# Bornes de recharge — étude documentaire pour le démonstrateur et l'offre B2B

## 0. Objet, méthode et niveau de preuve

Ce document prépare deux choses : les vues éclatées 3D d'une borne de recharge (borne murale AC,
borne sur pied AC à deux points, vue « raccordement ») et la compréhension de ce qu'un distributeur
de pièces peut vendre en B2B autour des bornes (garages, flottes, parkings d'entreprise,
copropriétés).

Il complète deux documents sans les répéter :

- `docs/motorisations.md` §5.2 et §5.3 décrit la prise du véhicule (Type 2 à sept broches, Combo 2
  avec deux broches DC, verrouillage par actionneur côté véhicule) et le chargeur embarqué ;
- `docs/pieces_electrique_et_electronique.md` §2.3 décrit les câbles de recharge vendus en
  après-vente automobile (Vemo, Delphi, Hella), la présence de bornes murales chez des
  distributeurs de pièces en ligne et la règle des 3,7 kW. Ce document y renvoie au lieu de les
  redire.

Recherche faite le 2026-12-14, uniquement sur des sources publiques. Les niveaux de preuve sont
ceux du document voisin :

- **page lue** : la page ou le PDF a été ouvert et lu ;
- **extrait** : seul le résumé d'un moteur de recherche a été vu ;
- **refusée** : le site a refusé la lecture automatique (Légifrance, Phoenix Contact, EDF
  Entreprises, catalogue Sonepar trop lourd).

Les marques citées le sont **comme source d'un fait** (une fiche technique, un manuel de pose),
plusieurs par sujet, sans classement ni recommandation. Aucune image n'est reprise : les schémas
des fabricants sont décrits en mots et le schéma de raccordement du §5.4 est dessiné ici.

## 1. Réponse courte

1. **Trois familles de produits.** La recharge « normale » en courant alternatif (AC), jusqu'à
   22 kW, se fait par une borne murale ou une borne sur pied, souvent double ; la recharge
   « rapide » en courant continu (DC) commence vers 20-24 kW en borne murale et dépasse 150 kW en
   station. Le décret de 2017 fixe la frontière à 22 kW
   ([décret n° 2017-26, art. 2](https://www.avere-france.org/wp-content/uploads/site/documents/1484301390127028aba2d887752417e4abecaf02e5-DecretIRVE12janvier2017.pdf), page lue, texte initial).
2. **Une borne AC n'est pas un chargeur.** Elle coupe et protège le courant, dialogue avec le
   véhicule par le fil pilote et compte l'énergie ; la conversion en continu se fait dans le
   chargeur embarqué. Une borne DC contient au contraire des modules redresseurs de puissance
   (cinq modules de 30 kW pour une borne Schneider de 150 kW).
3. **La protection différentielle est le point technique qui change le plus.** La grille de
   contrôle du Consuel vérifie en mode 3 un différentiel de type B, ou un « équivalent » : type A
   ou F avec un dispositif de détection du courant continu conforme à l'IEC 62955
   ([Consuel, grille DRE 148-3, novembre 2025](https://www.consuel.com/wp-content/uploads/2025/11/DRE148_3.pdf), page lue).
   Les fabricants annoncent cette détection à 6 mA ; selon le modèle, elle est dans la borne ou
   absente, et le différentiel amont doit alors être de type B.
4. **L'installateur doit être qualifié IRVE au-delà de 3,7 kW**, et une attestation Consuel est
   obligatoire dans certains cas seulement : toute nouvelle borne en immeuble collectif, et
   ailleurs au-delà de 36 kW ou en cas de changement de puissance du point de livraison
   ([Consuel, rappel de la réglementation IRVE](https://www.consuel.com/wp-content/uploads/2026/04/Newsletter-IRVE-MAJ-AVRIL2026.pdf),
   extrait de l'Info Consuel de janvier 2022 mis en ligne en avril 2026, page lue).
5. **Copropriétés et entreprises sont poussées par la loi.** Droit à la prise (art. L113-16 du code
   de la construction), infrastructure collective préfinancée par le gestionnaire de réseau,
   pré-équipement des parkings neufs, et un point de charge par tranche de 20 places dans les
   parkings non résidentiels existants de plus de 20 places depuis le 1er janvier 2025. La
   directive européenne 2024/1275 durcit encore ces règles ; sa transposition française n'a pas été
   vérifiée.
6. **Les aides ADVENIR visent aujourd'hui le résidentiel collectif, la voirie et les poids
   lourds** : 50 % plafonné à 1 000 € HT par point individuel en copropriété. Aucune prime pour
   les parkings privés d'entreprise en véhicules légers n'apparaît sur la page officielle
   ([Advenir, montants](https://advenir.mobi/primes-et-montants-daides/), page lue).
7. **Ce qui se vend en B2B dépasse la borne** : pieds, kits de scellement, socles béton,
   protections modulaires, câbles d'alimentation, compteurs MID, badges RFID, contrôleur de
   gestion de charge, abonnements de supervision, et des services (installation sous-traitée à
   un électricien IRVE, mise en service, maintenance).
8. **Pour la 3D**, deux architectures réelles coexistent : la borne murale compacte dont les
   protections sont au tableau (manuel ABB Terra AC) et la borne en coffret métallique dont les
   protections sont montées sur rail DIN à l'intérieur (catalogue Legrand Green'up Control). La
   liste générique demandée (différentiel, compteur et contacteur dans la borne) correspond à la
   seconde.

## 2. Ce qui existe (point 1 de la demande)

### 2.1 Les produits

| Produit | Puissance usuelle | Alimentation | Sortie | Exemples de fiches lues | Remarque |
|---|---|---|---|---|---|
| Prise renforcée (mode 2) | 3,2 à 3,7 kW | Monophasé, circuit dédié | Prise 2P+T (type E) renforcée | Legrand Green'up Access : 16 A, obturateurs à éclips, IP 66/IK 08 ([CCTP Legrand, 2018](https://assets.legrand.com/pim/DOCUMENT/legrand-cctp-irve-3.0.pdf), page lue) | Promotelec situe la prise renforcée entre 3,2 et 3,7 kW ([Promotelec, avril 2026](https://www.promotelec.com/particuliers/fiche/prise-renforcee-ou-borne-de-recharge-que-choisir-a-domicile/), page lue) |
| Borne murale AC (wallbox) monophasée | 3,7 / 7,4 kW (16 / 32 A) | 230 V | Socle Type 2 (avec ou sans obturateurs) ou câble Type 2 attaché | ABB Terra AC jusqu'à 7,4 kW ([manuel ABB, 2020](https://library.e.abb.com/public/d40d5f94b1e04c1283e88c06b18b117a/Terra%20AC_Manuel%20d'Installation_FRBCM.V3Y01.0-FR_RevA.pdf), page lue) | Cas le plus courant en maison individuelle (Promotelec) |
| Borne murale AC triphasée | 11 / 22 kW (16 / 32 A) | 400 V | Idem | ABB Terra AC jusqu'à 22 kW ; Schneider EVlink Pro AC 7,4 ou 22 kW, socle T2S ou câble attaché ([Schneider, fiches](https://www.se.com/au/en/product/EVB3S07N40M/charging-station-evlink-pro-ac-7-4kw-32a-1p+n-t2s-socketoutlet-rdcdd-6ma-mnx-aux-mid-meter), extrait) | La voiture ne prend que ce que son chargeur embarqué accepte |
| Borne mixte mode 2 + mode 3 | 7,4 ou 22 kW + prise E | Mono ou tri | Socle T2S + prise 2P+T | Legrand Green'up Control 0 580 28/29 ([catalogue Legrand](https://assets.legrand.com/pim/DOCUMENT/legrand-pages-cat-green-up-control.pdf), page lue) | Permet aussi de brancher un câble mode 2 |
| Borne AC sur pied à 1 ou 2 points | 2 × 7,4 ou 2 × 22 kW | Mono ou tri, une ligne par point ou une ligne commune | 2 socles T2S | Legrand Green'up Control 0 580 93 / 0 580 94, 1 369 × 430 × 238 mm (catalogue Legrand, page lue) ; pied Hager XEVA135 pour deux bornes ([Hager](https://hager.com/fr/catalogue/produits/xeva135-pied-rond-pour-une-borne-de-charge-izi), page lue) | Parkings d'entreprise, copropriétés, voie publique |
| Borne rapide DC murale ou sur socle | 20 à 50 kW | Triphasé 400 V | Câble CCS Combo 2 (et parfois CHAdeMO) | Schneider EVlink 24 kW : 1 225 × 507 × 250 mm, 85 kg, entrée 38-45 A ([fiche EVD1S24THB](https://res.cloudinary.com/sonepar-fr/raw/upload/s--MaVaslOD--/v1/documents/1887/EVD1S24THB_FICHE_1.pdf), page lue) ; Gewiss murale 30 kW, environ 80-88 kg selon le document ([Gewiss](https://www.gewiss.com/content/gewiss/ww/fr/products/product.datasheet.1007390.1008766.GWJ9011W.pdf), extrait) | Garages, flottes à rotation rapide |
| Borne rapide DC sur socle | 150 kW et plus | Triphasé, 242-268 A en entrée pour 150 kW | 2 câbles CCS2 de 7,5 m | Schneider EVlink Pro DC 150 kW : 2 103 × 833 × 963 mm, 451 kg sans modules, 526 kg avec ([fiche EVD1S150TBBC7](https://res.cloudinary.com/sonepar-fr/raw/upload/s--D4kO-VZ0--/v1/documents/1887/EVD1S150TBBC7_document.pdf), page lue) | Stations, axes routiers ; souvent un projet plus qu'un article de catalogue |
| Câble mode 2 | Environ 2 à 3,7 kW | Prise domestique ou renforcée | Boîtier de contrôle sur le câble | Voir `pieces_electrique_et_electronique.md` §2.3 | Sur une prise E ordinaire, la charge est limitée à 8 A par le véhicule ou le dispositif ([décret 2017-26, art. 3](https://www.avere-france.org/wp-content/uploads/site/documents/1484301390127028aba2d887752417e4abecaf02e5-DecretIRVE12janvier2017.pdf), page lue) |
| Câble mode 3 | 3,7 à 22 kW | Borne à socle | Type 2 vers Type 2 | Voir le document voisin §2.3 | Inutile avec une borne à câble attaché |

**Obturateurs.** Le décret de 2017 impose des obturateurs de sécurité au socle Type 2 quand le
point de recharge est rattaché au point de livraison d'un bâtiment (art. 3), et la grille Consuel de
novembre 2025 contrôle encore ce point pour la recharge normale (≤ 22 kW). C'est pourquoi les
fiches françaises parlent de « T2S » (Type 2 à obturateurs) ; ABB propose sa prise Type 2 « avec ou
sans obturateur » (manuel ABB, §2.6.3).

### 2.2 Les usages typiques

| Lieu | Solution la plus fréquente d'après les sources | Contraintes propres | Sources |
|---|---|---|---|
| Maison individuelle | Prise renforcée ou borne 7,4 kW monophasée, pilotable par le compteur (TIC Linky) pour ne pas dépasser l'abonnement | Qualification IRVE au-delà de 3,7 kW ; Consuel non obligatoire en raccordement indirect ≤ 36 kW | CCTP Legrand résidentiel ([2025](https://assets.legrand.com/pim/DOCUMENT/legrand-CCTP-IRVE-résidentiel-individuel.pdf), page lue) ; Promotelec ; Consuel |
| Copropriété | Borne individuelle sur le compteur du logement, point partagé, ou infrastructure collective avec un branchement par place | Droit à la prise ; vote en assemblée générale ; Consuel obligatoire pour toute nouvelle IRVE en immeuble collectif | §4.6 |
| Parking d'entreprise (salariés, visiteurs) | Bornes AC 7,4 à 22 kW, souvent doubles sur pied, badge RFID, compteur MID, gestion de charge | Pré-équipement et quota de points (§4.7) ; supervision et refacturation | Catalogue Legrand (« recommandées pour les bâtiments tertiaires […] les flottes ») |
| Flotte d'entreprise | AC la nuit ; DC 20-50 kW si les véhicules tournent dans la journée ; recharge au domicile des salariés avec refacturation | Supervision OCPP ; refacturation | Offres de refacturation au domicile ([Beev](https://www.beev.co/bornes-de-recharge/professionnels-entreprises/supervision-borne-de-recharge), extrait) |
| Garage, atelier | Bornes AC, parfois une DC 20-24 kW ; un point dans un atelier fermé au public n'est pas « ouvert au public » au sens du décret | Le décret exclut de la recharge « ouverte au public » le point installé dans un atelier de maintenance non accessible au public (art. 2) | Décret 2017-26 ; gamme d'un groupe de distribution automobile comprenant une DC 20 kW ([L'argus, 2021](https://www.largus.fr/pros/actualite-automobile/bornes-de-recharge-une-marque-pour-les-groupes-de-distribution-auto-10793401.html), page lue) |
| Voie publique, parkings ouverts au public | Bornes AC doubles 22 kW sur pied ; DC 50 kW et plus | Supervision, paiement à l'acte, inspection annuelle (décret, art. 11, 20, 24) ; paiement par carte bancaire au-delà de 50 kW (AFIR, §4.8) | Décret 2017-26 ; AFIR |

## 3. Conception et composants (point 2 de la demande)

### 3.1 Borne AC : ce qu'il y a dedans

Le manuel ABB Terra AC donne un schéma fonctionnel de la borne murale. Dans l'ordre du courant :
entrée AC, parasurtenseur, compteur d'entrée, relais d'isolation AC (le contacteur), sortie vers le
câble ou le socle. Autour : une protection contre les défauts à la terre, le pilote de commande
(fil pilote vers le véhicule), une unité centrale, une alimentation AC/DC interne et les
interfaces (LED, Ethernet, Wi-Fi, 3G/4G, RFID, Bluetooth) (manuel ABB, §2.4, page lue).

| Composant | Rôle | Où il se trouve | Ce qui varie | Sources |
|---|---|---|---|---|
| Enveloppe | Protège et isole ; indices IP et IK | Coque plastique (wallbox) ou coffret acier (bornes tertiaires) | ABB : IK10 (IK8 entre -35 et -30 °C), IP indiqué sur la plaque ; Legrand Green'up Control : IP55, IK10 ; Schneider EVlink Pro AC : IP55 avec socle T2S ou câble, IP54 avec prise domestique (extrait) | Manuel ABB §11.5 ; catalogue Legrand ; fiches Schneider |
| Carte de contrôle (pilote) | Génère le signal du fil pilote (CP), lit la résistance de proximité (PP), autorise la fermeture du contacteur | Dans l'enveloppe, derrière un cache de maintenance chez ABB | Intégrée à une carte unique ou séparée : non vérifié | Manuel ABB ; §3.3 |
| Contacteur (relais d'isolation) | Met sous tension le socle ou le câble seulement quand le véhicule est prêt | Sur la ligne de puissance | Détection de soudure du contacteur : « non » sur la fiche Legrand 0 580 94 ([page produit](https://www.legrand.fr/pro/catalogue/borne-de-recharge-sur-pied-greenup-control-2x22-kw-3p-mode-3-dlmrfidgsmwi-filan-ip55-ik10-protections-integrees), page lue) ; présence sur d'autres modèles **non vérifiée** | Manuel ABB ; page Legrand |
| Protection différentielle | Coupe en cas de fuite à la terre | **Au tableau** (ABB : différentiel type A 30 mA en amont) **ou dans la borne** (Legrand version complète : un disjoncteur différentiel 40 A 30 mA type F par point) | Voir §4.2 pour les types exigés | Manuel ABB §11.3 ; catalogue Legrand p. 19-21 |
| Détection du courant continu de fuite 6 mA (RDC-DD) | Permet un différentiel amont de type A ou F au lieu d'un type B | Dans la borne | ABB : surveillance interne > 6 mA ; Legrand : « protection DC 6 mA » ; Schneider : « RDC-DD 6 mA » | Manuel ABB ; catalogue Legrand ; fiches Schneider (extrait) |
| Compteur | Mesure l'énergie ; compteur certifié MID pour refacturer | Interne (ABB « compteur d'entrée », Legrand « compteurs MID ») ou externe relié en Modbus RTU par RS485 (ABB) | Version « mesure non certifiée » possible chez ABB ; MID en option chez Schneider | Manuel ABB §2.3, §11.12 ; catalogue Legrand |
| Lecteur RFID | Identifie l'utilisateur (badge) | Face avant | ABB : MIFARE ISO/IEC 14443A ; Legrand : badge Mifare 13,56 MHz réf. 0 767 11 ; Schneider : ISO 14443 A et B, NFC. Le décret de 2017 exige au minimum la compatibilité CEN/TS 16794 si un lecteur équipe une infrastructure (art. 21) | Manuel ABB §11.12 ; catalogue Legrand ; décret |
| Afficheur, LED | État de charge, défauts | Face avant | ABB : afficheur en option, LED sur le côté ; Legrand : LED vert / bleu / rouge | Manuel ABB §2.6.1 ; catalogue Legrand |
| Communication | Supervision, mises à jour, gestion de charge | Carte de communication | ABB : nano-SIM (GSM, 4G), deux ports Ethernet RJ45 (dont un en guirlande), Wi-Fi 2,4 GHz, Bluetooth BLE 5.0 ; Legrand : 4G, LAN, Wi-Fi | Manuel ABB §11.12 ; catalogue Legrand |
| Contacts secs | Délestage ou ordre heures creuses depuis le tableau | Bornier interne | ABB : une entrée et une sortie à contacts secs ; Legrand (CCTP 2018) : entrées « contacts secs » pour un pilotage heures pleines / heures creuses | Manuel ABB §11.13.5-6 ; CCTP Legrand 2018 |
| Socle Type 2 ou câble attaché | Interface vers le véhicule | Face avant ou côté | Socle avec ou sans obturateurs ; câble attaché raccordé sur un bornier interne et remplaçable (ABB §7.5) | Manuel ABB §2.6 |
| Verrouillage de la fiche | Empêche le débranchement en charge | Sur le socle | Les fiches Type 2 ont des ouvertures latérales qui permettent à la voiture et à la borne de verrouiller la fiche ([Wikipedia, Type 2](https://en.wikipedia.org/wiki/Type_2_connector), page lue) ; l'actionneur de verrouillage côté borne n'a été décrit par **aucune fiche lue** | Wikipedia |
| Presse-étoupes ou membranes | Passage étanche des câbles | Dessous de la borne | ABB : **membranes à percer** (entrée AC, Ethernet, compteur externe) et **bride anti-traction** à deux vis, pas de presse-étoupe | Manuel ABB §7.2-7.4 |
| Bornier d'arrivée | Raccorde L1, L2, L3, N, PE | Bas de la borne | ABB : bornier à vis, 2,5 à 10 mm², dénudage 10 mm, couple 1,2 N·m | Manuel ABB §7.3, §11.13, §11.16 |
| Support mural | Accroche la borne au mur | Dos | ABB : **pas de platine**, la borne s'accroche sur deux vis supérieures M6 × 60 puis se fixe par deux vis inférieures M6 × 120 ; Legrand Green'up Control : kit de fixation murale avec façade métal (0 590 53) | Manuel ABB §6, §11.4 ; catalogue Legrand |
| Pied et socle béton | Pose au sol | Sous la borne | §3.5 | Catalogue Legrand ; Hager ; fiche Cahors |

### 3.2 Gestion de charge dynamique et délestage

- **Principe.** La borne lit la consommation du bâtiment (capteur de courant, compteur externe ou
  sortie TIC du compteur Linky) et baisse ou suspend la charge pour ne pas dépasser l'abonnement.
  ABB : « si parfois la demande de courant est élevée, la Terra AC met la session de recharge en
  pause » (manuel ABB §2.6.6) ; le compteur externe se raccorde en Modbus RTU sur RS485. Le CCTP
  Legrand pour maison individuelle demande un point de charge « pilotable », délestable « en
  fonctionnement ON/OFF » ou « sous forme d'une modulation de charge », et un câble de pilotage
  vers la TIC (CCTP Legrand résidentiel, page lue).
- **À l'échelle d'un parking.** Le catalogue Legrand annonce une gestion de charge « jusqu'à
  200 bornes » en maître / esclave ; la page produit distingue gestion statique et dynamique.
- **Obligation.** Le décret de 2017 impose aux professionnels qui installent un point non ouvert au
  public de **proposer** un système de mesure et de contrôle de la charge (art. 8).

### 3.3 Dialogue borne-véhicule (IEC 61851-1) et supervision (OCPP)

- **Fil pilote (CP).** Signal ±12 V à 1 kHz. La tension lue indique l'état : A, 12 V, rien de
  branché ; B, 9 V, véhicule branché ; C, 6 V, charge ; D, 3 V, charge avec ventilation ; E, 0 V ;
  F, -12 V, erreur. Le rapport cyclique annonce le courant disponible : en dessous de 85 %, courant
  = rapport cyclique × 0,6 A (50 % donne 30 A)
  ([Wikipedia, SAE J1772](https://en.wikipedia.org/wiki/SAE_J1772), page lue). Le même article
  indique que ce protocole a été repris dans l'IEC 61851-1. **Le texte de l'IEC 61851-1 n'a pas
  été consulté** (norme payante).
- **Proximité (PP).** Une résistance entre PP et la terre, dans la fiche, indique le courant
  admissible du câble. Les valeurs les plus citées sont 1,5 kΩ pour 13 A, 680 Ω pour 20 A, 220 Ω
  pour 32 A et 100 Ω pour 63 A ([manuel Gossen Metrawatt M525A](https://manualmachine.com/gossenmetrawatt/m525a/27445532-user-manual), extrait ;
  [fiche Harting](https://harting.com/BR/es/document/9198) pour 680 Ω et 220 Ω, extrait). Une autre source donne une table différente (6 A, 10 A, 16 A, 32 A)
  ([Morek](https://morek.freshdesk.com/en/support/solutions/articles/204000046254-about-type-2-ac-ev-charging), page lue).
  **Les sources ne concordent pas** ; la table de la norme n'a pas été lue. Le câble DC refroidi
  Phoenix Contact affiche 1 500 Ω entre PE et PP (§3.4).
- **OCPP** relie la borne au logiciel de supervision (CSMS). Versions : 1.6 (2015, encore très
  répandue), 2.0.1 (2020, non compatible avec 1.6, ajoute la sécurité et l'ISO 15118), 2.1 (2025,
  ajoute la recharge bidirectionnelle). OCPP 2.0.1 a été approuvé comme norme IEC 63584 en 2024
  ([Open Charge Alliance](https://openchargealliance.org/protocols/open-charge-point-protocol/), page lue).
  Les fiches lues annoncent OCPP 1.6 (Schneider AC et DC, Legrand, ce dernier « évolutif vers
  2.0.1 »). Une borne compatible OCPP peut changer d'opérateur de supervision sans changer de
  matériel si la version est la même (Beev, extrait).
- **ISO 15118.** Legrand écrit que l'ISO 15118-20 s'applique aux points de recharge mode 3 et
  mode 4, publics et privés, installés ou rénovés à partir du 1er janvier 2027, au titre du
  règlement européen AFIR
  ([Legrand, 26 novembre 2026](https://www.legrand.fr/pro/normes-et-reglementations/irve/norme-iso-15118-20-ce-qui-change-pour-la-recharge-des-vehicules-electriques), page lue).
  **Source unique, non recoupée avec le texte du règlement.**

### 3.4 Borne DC : ce qui change

| Composant | Ce que disent les sources | Sources |
|---|---|---|
| Modules de puissance (redresseurs AC/DC) | Blocs enfichables de 30 kW. Schneider : 5 modules de 30 kW pour 150 kW. Phoenix Contact CHARX : module AC/DC 30 kW, entrée triphasée, sortie 150 à 1 000 V DC, format rack 19 pouces, cinq modules pour 150 kW | Fiche EVD1S150TBBC7 (page lue) ; [Phoenix Contact, CHARX power](https://www.phoenixcontact.com/en-in/products/charging-technology-for-e-mobility/dc-power-electronics) (extrait) |
| Rendement, facteur de puissance | 94,5 % et 0,99 (Schneider 150 kW) ; 95 % et 0,99 (Schneider 24 kW) | Fiches Schneider (page lue) |
| Refroidissement de l'armoire | Ventilateurs et filtres à air à contrôler et nettoyer (manuel de maintenance Siemens) ; un filtre encrassé met la borne en défaut thermique (bulletin de 2013) | [Siemens, manuel VersiCharge Ultra](https://assets.new.siemens.com/siemens/assets/api/uuid:d7fb0835-9d8c-41b5-b6d0-efa3829de096/sidst40088004auslores.pdf) (extrait) ; [NHTSA, bulletin MC-10192230](https://static.nhtsa.gov/odi/tsbs/2013/MC-10192230-9999.pdf) (extrait, source américaine). **Non vérifié** pour les modèles Schneider ou ABB cités |
| Câble et connecteur CCS Combo 2 | Câble non refroidi courant : Schneider 24 kW, 65 A au plus, 3,25 m ; Schneider 150 kW, 300 A au plus, 7,5 m (la fiche ne dit pas si le câble est refroidi) ; ABB Terra 360, câble refroidi par air, 4,7 m (datasheet UL, extrait, source américaine aux données « préliminaires ») | Fiches Schneider ; [ABB, datasheet Terra 360 UL](https://library.e.abb.com/public/e7c2402c24c049198ea653c93aea21f0/ABB_Emobility_Terra-360_UL_Data-Sheet_A.pdf) (extrait) |
| Câble refroidi par liquide | Phoenix Contact 1148234 : 500 A permanents jusqu'à 40 °C, 1 000 V DC, jusqu'à 700 A en mode « boost » ; liquide eau-glycol 50/50, 2 l/min, 1 à 2 bar, 600 W de refroidissement pour 3 m et 1 050 W pour 6 m ; capteurs de température NTC sur les contacts DC, les fils et la carte, coupure à 90 °C ; contacts DC remplaçables sans vidanger ; 16,85 kg pour 3 m ; connecteur 72 × 181 × 285 mm | [Fiche Phoenix Contact 1148234](https://res.cloudinary.com/sonepar-fr/raw/upload/s--pIOrOELu--/v1/documents/126/phoenix-contact-1148234-FR.pdf) (page lue) |
| Interface et paiement | Écran tactile 10 pouces, RFID et NFC, bouton d'arrêt (Schneider 150 kW) ; arrêt d'urgence (Schneider 24 kW) ; terminal de carte bancaire exigé au-delà de 50 kW sur les points publics (§4.8) | Fiches Schneider ; AFIR |
| Protocoles véhicule | DIN 70121 et ISO 15118 (Schneider 150 kW) ; IEC 61851-23 pour la partie DC | Fiche EVD1S150TBBC7 |
| Socle | Massif béton préfabriqué : exemple Alpitronic 80 × 80 × 102 cm, 770 kg armatures comprises, ancrages M16, passage de câble Ø 201 mm, rayon de courbure du câble d'alimentation 730 mm, point de terre M16 inox | [Plan de fondation Alpitronic HYC 150-300](https://res.cloudinary.com/sonepar-fr/raw/upload/s--if2f1dxt--/v1/documents/8021/Gabarit_socle_beton_Foundation_EN.pdf) (page lue, plan de 2019) |

### 3.5 Pied, socle et fixation au sol (AC)

- **Pied Legrand Green'up Control** : borne double sur pied de 1 369 × 430 × 238 mm ; fixation au
  sol par quatre trous de Ø 11,5 mm sur un entraxe de 270 × 120 mm ; le pied « version à équiper »
  peut recevoir les protections sur platine ou châssis à rails DIN (catalogue Legrand p. 18 et 22,
  page lue). Le pied de la gamme Green'up Control Light accepte une ou deux bornes et contient un
  conduit de Ø 60 mm pour les câbles ([page produit](https://www.legrand.fr/pro/catalogue/pied-de-fixation-au-sol-pour-1-ou-2-bornes-de-recharge-greenup-control-light), page lue).
- **Pied Hager XEVA135** : tube inox pour deux bornes, 1 300 × 200 × 200 mm, charge 20 kg,
  compatible avec un kit de scellement (XEVA150), un kit de mise à la terre (XEVA116) et un gabarit
  de perçage (XEVA160) (page Hager, page lue).
- **Socle enterré pour copropriété** : socle métallique 600 × 450 × 300 mm, 12,64 kg, pour une ou
  deux bornes, scellé dans une ceinture de béton par des pattes ; fourreaux et circuit de terre
  passent dessous ; chapeaux de fermeture en attente de borne ; référence Enedis 69.10.193, domaine
  NF C 14-100 ([fiche Cahors 0460367R13](https://res.cloudinary.com/sonepar-fr/raw/upload/s--74zgYkIP--/v1/documents/111/0460367R13_FP-Socle_double_enterre.pdf), page lue).
- **Dalle** : ChargePoint demande pour une borne sur pied une dalle d'au moins 600 × 600 mm
  ([guide de site CP4000](https://docs.chargepoint.com/ref-docs/content/pdfs/2-ac/cp4000/lang/french-fr/cp4000_sdg.pdf), extrait).

## 4. Raccordement électrique en France (point 3 de la demande)

### 4.1 Ce que le texte réglementaire impose

Le décret n° 2017-26 (texte initial lu dans la copie publiée par l'Avere-France ; **la version
consolidée après le décret n° 2021-546 n'a pas été lue**, Légifrance refuse la lecture
automatique) impose :

- un **circuit spécialisé pour chaque point de recharge** et un **différentiel ≤ 30 mA dédié à ce
  circuit** (art. 23) ;
- une **qualification** de l'installateur, sauf pour un dispositif ≤ 3,7 kW installé dans une
  habitation privée ou sa dépendance, non accessible au public (art. 22) ;
- un **socle ou connecteur Type 2**, avec obturateurs s'il est rattaché au point de livraison d'un
  bâtiment ; dérogation pour la prise E ≤ 3,7 kW en habitation privée, charge alors limitée à 8 A
  (art. 3) ;
- pour le DC ouvert au public, au minimum un connecteur **Combo 2** (art. 5).

### 4.2 Protections au tableau : ce que contrôle le Consuel

La grille d'examen IRVE du Consuel (DRE 148-3, novembre 2025, page lue) contrôle notamment :

- un **disjoncteur par point de connexion** sur le circuit terminal (fusible admis en NF C 17-200) ;
- l'adéquation du calibre au câble et du pouvoir de coupure au courant de court-circuit ;
- un **différentiel ≤ 30 mA individuel par point de recharge AC**, sans réenclenchement
  automatique ;
- le **type de différentiel**, avec deux lignes distinctes :
  - au titre de la NF C 15-100-7-722 : mode 2 monophasé type A ou F ; mode 2 triphasé type B ;
    mode 3 type B ou équivalent (type A ou F avec un dispositif de détection du courant continu
    conforme à l'IEC 62955) ;
  - au titre de la NF C 17-200 (installations extérieures) : monophasé type A ; triphasé type B ou
    le même équivalent ;
- les indices IP et IK minimaux, un IP2X ou IPXXB quand la porte d'un coffret extérieur est
  ouverte, la coupure et le sectionnement omnipolaires à l'origine du circuit, la continuité des
  conducteurs de protection, la prise de terre en schéma TT, les obturateurs (≤ 22 kW) ;
- pour une borne bidirectionnelle (V2X), une protection de découplage conforme à la NF EN 50549.

**Ce qui varie selon la date et le fabricant.** Le CCTP Legrand de 2018 (page lue) prévoyait en
mode 3 monophasé un disjoncteur différentiel type F seul, et en triphasé un interrupteur
différentiel type B. Le catalogue Legrand récent associe un différentiel type F 30 mA à une borne
qui détecte elle-même le courant continu de 6 mA, ce qui correspond à l'« équivalent » de la grille
2025. ABB demande un différentiel au moins de type A en amont, la borne surveillant le courant
continu au-delà de 6 mA. Legrand (CCTP et catalogue) recommande aussi un **parafoudre** de type 2
et prévoit un **déclencheur à émission de tension** au tableau, commandé par le signal de sécurité
de la borne ; la grille Consuel ne les cite pas.

### 4.3 Sections de câble et calibres : exemples datés

Les sections ci-dessous sont des **minimums donnés par les fabricants à titre indicatif** ; toutes
les sources précisent que la longueur (chute de tension) et le mode de pose peuvent imposer plus.
Aucun calcul n'a été fait ici.

| Puissance | Courant | Disjoncteur (courbe C) | Section minimale citée | Différentiel cité | Source |
|---|---|---|---|---|---|
| 3,7 kW mono | 16 A | 20 A | 2,5 mm² (3G2,5) | 30 mA type F | Catalogue Legrand récent, p. 20 ; CCTP Legrand résidentiel |
| 7,4 kW mono | 32 A | 40 A | 10 mm² (3G10) | 30 mA type F | Catalogue Legrand récent, p. 20-21 ; CCTP Legrand résidentiel |
| 7,4 kW mono | 32 A | 40 A | 6 mm² recommandé (bornier 2,5 à 10 mm²) | type A minimum | Manuel ABB §11.3, §11.13 |
| 11 kW tri | 16 A | 20 A | 2,5 mm² (5G2,5) | 30 mA type F (catalogue récent) ; type B (CCTP 2018) | Catalogue Legrand ; CCTP Legrand 2018 |
| 11 kW tri | 16 A | — | 6 mm² | — | [Engie](https://particuliers.engie.fr/electricite/conseils-electricite/conseils-mobilite-electrique/section-cable-borne-recharge-conseil.html), extrait |
| 22 kW tri | 32 A | 40 A | 10 mm² (5G10) | 30 mA type F (catalogue récent) ; type B (CCTP 2018) | Catalogue Legrand ; CCTP Legrand 2018 |
| 22 kW tri | 32 A | — | 10 à 16 mm² selon la longueur | — | Engie, extrait |
| 2 × 22 kW sur pied | 2 × 32 A | 40 A par point dans la borne + interrupteur-sectionneur 4 × 100 A | 10 à 50 mm² admis au bornier | 30 mA type F intégré par point | Page produit Legrand 0 580 94 |

**Écart à signaler.** Pour 11 kW, Legrand donne 2,5 mm² et Engie 6 mm². Les deux valeurs sont des
minimums de principe ; seule une note de calcul tranche.

### 4.4 Mise à la terre

- Le conducteur de protection (vert et jaune) doit avoir une section adaptée et la continuité des
  masses est contrôlée ; en schéma TT, la valeur de la prise de terre est relevée quand la borne est
  raccordée directement (grille Consuel).
- ABB demande un conducteur PE de même section que les phases et accepte les schémas TT, TN-S,
  TN-C-S et IT (manuel ABB §11.11, §11.13).
- Pour une borne sur pied extérieure, le CCTP Legrand prévoit de raccorder le pied métallique à une
  terre spécifique par un connecteur d'équipotentialité ; Hager vend un kit de mise à la terre pour
  son pied ; le socle enterré Cahors fait passer le circuit de terre sous le socle ; le distributeur
  Frans Bonhomme liste piquet de terre et câblette cuivre dans son offre IRVE
  ([Frans Bonhomme, « L'IRVE et son environnement »](https://www.capeb.fr/www/capeb/media/document/la-gamme-irve.pdf), page lue).

### 4.5 Monophasé, triphasé, abonnement et délestage

- Une borne de 11 ou 22 kW s'alimente en triphasé 400 V avec neutre (manuel ABB §11.11). Les bornes
  tertiaires lues se câblent au choix en monophasé (7,4 kW au plus) ou en triphasé (22 kW au plus)
  (catalogue Legrand).
- La puissance du compteur est à vérifier avant pose (Promotelec). Le pilotage par la TIC du
  compteur Linky ou par contacts secs évite de dépasser l'abonnement (§3.2).
- Le seuil de **36 kVA** au point de livraison sépare la « puissance limitée » de la « puissance
  surveillée » ; il change les pièces à fournir au Consuel (dossier technique de court-circuit
  au-delà). Le raccordement est dit **indirect** quand la borne est alimentée depuis un point de
  livraison existant et **direct** quand elle a son propre point de livraison (Consuel).
- **Valeurs d'abonnement usuelles (6, 9, 12 kVA…) : non sourcées ici**, volontairement omises.

### 4.6 Copropriété

- **Droit à la prise.** Un locataire ou un copropriétaire peut faire équiper sa place d'une
  recharge avec comptage individuel ; le syndicat ne peut s'y opposer que pour un « motif sérieux
  et légitime », notamment s'il décide de réaliser lui-même l'installation. Le support actuel est
  l'article L113-16 du code de la construction, issu de la recodification de 2020 qui a remplacé
  l'ancien article L111-3-8, celui que vise le décret n° 2020-1720 ([question écrite à l'Assemblée nationale](https://www.assemblee-nationale.fr/dyn/16/questions/QANR5L16QE120.pdf), extrait).
  La procédure (notification par recommandé avec descriptif, plan et schéma ; saisine du tribunal
  par le propriétaire dans les trois mois s'il s'oppose ; convention avec le prestataire) est
  décrite par l'ANIL, dans une fiche à jour au 31 décembre 2020 qui cite encore l'ancienne
  numérotation ([ANIL](https://www.anil.org/aj-vehicules-electriques-velos-immeuble-borne-recharge/), page lue).
  La directive 2024/1275 reprend le même principe au niveau européen (art. 14 §8).
- **Infrastructure collective.** Le gestionnaire de réseau peut préfinancer une infrastructure
  collective dans le parking ; chaque résident qui se raccorde paie une quote-part et son
  branchement individuel, pour un reste à charge nul pour la copropriété
  ([Bevolt, 2022-2023](https://www.bevolt.com/fr-fr/automobile/actualites/actualites-recharge/158967-installation-de-bornes-de-recharge-la-copropriete-naura-plus-rien-a-depenser/), page lue ;
  [Enedis, dossier de presse](https://www.enedis.fr/sites/default/files/documents/pdf/dp-enedis-sengage-pour-accompagner-lessor-de-la-mobilite-electrique-en-immeuble.pdf) et
  [CRE, communiqué de février 2023](https://www.cre.fr/content/download/26823/file/230207_CP_2023-02_Deploiement-Recharge-raccordement.pdf), extraits). Le montant de la quote-part et son article de loi **n'ont pas
  été vérifiés** sur une source officielle.
- **Suivi.** Le baromètre Avere-France, AFOR et Enedis compte 37 664 points de recharge en
  résidentiel collectif fin 2025 ([Avere-France, baromètre T4 2025](https://www.avere-france.org/wp-content/uploads/2026/01/Barometre-des-infrastructures-de-recharge-en-residentiel-collectif_T42025_VFEA.pdf), extrait).
  L'Avere-France publie un guide d'installation en copropriété (édition 2023)
  ([guide](https://www.avere-france.org/wp-content/uploads/2023/10/AVERE_guide-2023_A4_WEB_4.pdf), extrait).
- **Aides ADVENIR** (page officielle lue) : solution individuelle 50 %, plafond 1 000 € HT par
  point ; solution partagée 50 %, 1 660 € HT par point ; infrastructure collective 50 %, plafond
  12 500 € par copropriété (+ 125 € par place au-delà de 100). Les nouveaux plafonds valent pour
  les dossiers signés à partir du 1er avril 2026 ([Advenir, 23 mars 2026](https://advenir.mobi/2026/03/23/evolution-des-baremes-des-primes-pour-la-recharge-dans-le-residentiel-collectif-afin-de-mieux-repondre-aux-besoins-des-parkings-exterieurs/), extrait).
  Le programme annonce un budget de 520 M€ et une fin en 2027 ([Advenir](https://advenir.mobi/), page lue).
  Des sites secondaires donnent encore d'anciens plafonds (600 € ou 960 €).

### 4.7 Parking d'entreprise et pré-équipement des bâtiments

- **Parkings non résidentiels existants de plus de 20 places** : depuis le 1er janvier 2025, au
  moins un point accessible aux personnes à mobilité réduite et un point par tranche de
  20 emplacements, sauf travaux d'adaptation importants (art. L113-13 du code de la construction,
  d'après [Frans Bonhomme](https://www.capeb.fr/www/capeb/media/document/la-gamme-irve.pdf), page lue).
- **Bâtiments neufs ou rénovés** : Promotelec résume, au 17 mars 2025, les règles en vigueur
  ([Promotelec, pré-équipement](https://www.promotelec.com/professionnels/fiche/pre-equipement-irve-les-regles-a-suivre/), page lue) :
  en résidentiel de plus de 10 places, toutes les places pré-équipées (fourreaux d'au moins
  100 mm, tableau dimensionné pour au moins 20 % des places) ; en tertiaire de plus de 10 places,
  une place sur cinq pré-équipée et au moins un point en service ; au-delà de 200 places, au moins
  deux points. Promotelec cite aussi des puissances de référence par point (7,4 kW en résidentiel,
  22 kW en tertiaire) **non vérifiées** sur l'arrêté.
- **Directive 2024/1275, article 14** ([texte reproduit par LawPlayer d'après EUR-Lex](https://lawplayer.com/eu/article/32024L1275/art_14), page lue) :
  tertiaire neuf ou rénové de plus de 5 places, un point pour 5 places (un pour 2 en bureaux) et
  pré-câblage de 50 % des places ; tertiaire existant de plus de 20 places, un point pour 10 places
  ou des conduits pour 50 % des places au 1er janvier 2027 ; résidentiel neuf de plus de 3 places,
  pré-câblage de 50 % et au moins un point. **La transposition française n'a pas été vérifiée** :
  un seul site non officiel affirme qu'elle n'était pas votée au 11 décembre 2026
  ([Tesla Mag](https://www.tesla-mag.com/parking-entreprise-bornes-recharge-2027-loi-directive/), extrait).

### 4.8 Qualification, Consuel, LOM et règles pour le public

- **Qualification IRVE** : délivrée à l'entreprise par un organisme accrédité (Qualifelec ou
  AFNOR), sur la base de formations P1 (bornes non communicantes), P2 (bornes communicantes, en
  grappe, avec pilotage) et P3 (DC, selon les organismes) (Frans Bonhomme, page lue ;
  [Hager, qualifications IRVE](https://hager.com/fr/actualites/certifications-irve), extrait).
  Le contenu exact de P3 varie selon les organismes de formation.
- **Attestation Consuel** (décret n° 2021-546, d'après le Consuel, page lue) :
  - obligatoire pour **toute nouvelle IRVE dans un bâtiment collectif d'habitation**, quel que soit
    son raccordement ; pour une IRVE existante dans ce cas, obligatoire seulement si l'ajout d'un
    point fait passer le point de connexion de C5 (≤ 36 kVA) à C4 ;
  - **ailleurs** (maison individuelle, établissement recevant du public ou des travailleurs, voie
    publique) : obligatoire au-delà de 36 kW ou en cas de changement de puissance du point de
    livraison ; **non obligatoire pour une maison individuelle en raccordement indirect
    ≤ 36 kW** ;
  - attestation jaune en habitation, verte pour les ERP, les lieux de travail et la voie publique
    (l'attestation verte est accompagnée d'un rapport d'organisme d'inspection).
- **LOM** (loi n° 2019-1428) : elle a étendu le droit à la prise et fixé le pré-équipement
  (Promotelec cite son article 64). Le texte de la loi n'a pas été lu.
- **Points ouverts au public** (décret de 2017, texte initial) : supervision obligatoire sauf
  station isolée ≤ 36 kVA (art. 11), paiement à l'acte sans abonnement (art. 20), inspection au
  moins annuelle (art. 24). Le règlement européen AFIR impose depuis le 13 avril 2024 le paiement
  par carte sur les nouveaux points publics de 50 kW et plus, et l'étend au 1er janvier 2027 à des
  points existants (sur le réseau transeuropéen d'après certaines sources)
  ([Journal de l'Automobile](https://journalauto.com/services/bornes-de-recharge-rapide-lheure-du-paiement-par-carte-bancaire-a-sonne/), extrait ;
  [Commission européenne, questions-réponses](https://alternative-fuels-observatory.ec.europa.eu/general-information/news/questions-and-answers-regulation-deployment-alternative-fuels), extrait).
  Le texte du règlement n'a pas été lu.

## 5. Ce qui se vend en B2B (point 4 de la demande)

### 5.1 Familles et sous-familles (style catalogue)

Aucune arborescence complète de distributeur de matériel électrique n'a pu être lue (Rexel France
ne montre que le nœud « IRVE » ; les catalogues Sonepar et CGED dépassent la taille de lecture). Le
tableau est **reconstitué** à partir des rubriques vues : « Supports et pieds », « Cordons de
recharge », « Câble d'alimentation des bornes » (Sonepar, extrait) ; « Pieds pour points de
charge », badges RFID, « Câbles de charge » (CGED, extrait) ; « Bornes de recharge, logiciel,
dispositifs de protection spécialisés, accessoires » (Rexel Belgique, extrait) ; catalogue Legrand
et offre Frans Bonhomme (pages lues). Les intitulés sont au style catalogue, **pas des intitulés
vérifiés d'un distributeur**.

| Famille | Sous-familles | Remarque comptoir |
|---|---|---|
| Bornes AC murales | Monophasée 3,7 / 7,4 kW ; triphasée 11 / 22 kW ; à socle T2S ; à câble attaché ; mixte T2S + prise E | Préciser socle ou câble, obturateurs, compteur MID, détection 6 mA intégrée ou non |
| Bornes AC sur pied | Simple ; double 2 × 7,4 ou 2 × 22 kW ; « version complète » (protections intégrées) ou « à équiper » | La version à équiper oblige à vendre les protections |
| Bornes DC | Murale 20-50 kW ; sur socle 50-150 kW ; station haute puissance | Souvent sur devis ; socle béton et génie civil à prévoir |
| Points de recharge mode 2 | Prise renforcée ; prise E « reconnaissance VE » | ≤ 3,7 kW, seule pose possible sans qualification IRVE en habitation privée |
| Câbles de recharge | Mode 2 ; mode 3 Type 2-Type 2 mono 16/32 A, tri 16/32 A ; longueurs | Déjà décrit dans le document voisin §2.3 |
| Supports, pieds, fixations | Pied 1 ou 2 bornes ; kit de fixation murale ; façade ; kit de scellement ; gabarit de perçage ; support de câble | Les pieds sont propres à une gamme |
| Génie civil et pose | Socle béton ou massif préfabriqué ; socle enterré ; fourreaux (gaine TPC rouge) ; grillage avertisseur ; potelets ou butées anti-collision ; marquage au sol | Offre vue chez un distributeur de travaux publics (Frans Bonhomme) |
| Protection électrique | Disjoncteurs courbe C ; différentiels 30 mA type A, F, B ; disjoncteurs différentiels ; parafoudres type 2 ; déclencheurs à émission de tension ; interrupteurs-sectionneurs ; coffrets IRVE | Le type de différentiel dépend de la borne (§4.2) |
| Câbles d'alimentation et de communication | 3G et 5G de 2,5 à 16 mm² ; câble de terre ; Ethernet catégorie 6A ; câble blindé pour RS485 | Section selon la note de calcul |
| Comptage et gestion d'énergie | Compteur MID ; capteur de courant ou module TIC ; contrôleur de gestion de charge ; passerelle | Indispensable pour refacturer |
| Identification | Badges RFID Mifare 13,56 MHz ; porte-badges | Exemple : badge Mifare 1 Ko, format ISO 50 × 80 mm (Legrand 0 767 11) |
| Logiciels et abonnements | Supervision OCPP ; refacturation de la recharge au domicile des salariés ; carte SIM et données ; licence de gestion de charge | Prix par point et par mois (§5.3) |
| Pièces de rechange | Câble de recharge attaché ; socle T2S ; capot ; module de puissance DC ; câble DC refroidi, contacts DC | ABB prévoit le remplacement du câble attaché (§7.5) ; Phoenix Contact annonce des contacts DC remplaçables. Disponibilité des cartes électroniques **non vérifiée** |

### 5.2 Canaux de vente

- **Distributeurs de matériel électrique** (Rexel, Sonepar, CGED) : bornes, protections, câbles,
  accessoires, et formation IRVE des installateurs
  ([formations IRVE CGED, 2021](https://res.cloudinary.com/sonepar-fr/image/upload/v1635148103/CGED/PDF/Formations-IRVE-CGED-oct-2021.pdf), extrait).
  Rexel affiche une expertise « IRVE - Freshmile » sur son site (page lue).
- **Distributeurs de travaux publics** : génie civil, socles, fourreaux, terre (Frans Bonhomme,
  page lue, qui cible aussi « garage automobile » et « flotte »).
- **Fabricants associés à des groupes de distribution automobile** : une marque de bornes créée en
  2021 par un groupe de concessions vend des bornes AC doubles de 2 × 7 à 2 × 22 kW, une DC 20 kW et
  des DC de 120 à 360 kW, l'installation étant sous-traitée à des électriciens IRVE et coordonnée
  par les concessions (L'argus, page lue).
- **Distributeurs de pièces auto en ligne** : catégorie « wallbox » (document voisin §2.3).
- **Opérateurs et prestataires « tout compris »** : abonnement mensuel comprenant matériel,
  installation, maintenance et supervision (comparatifs cités en extrait).

### 5.3 Services associés

- **Installation** : toujours par une entreprise qualifiée IRVE au-delà de 3,7 kW ; un distributeur
  la sous-traite ou la coordonne (L'argus). Elle comprend la note de calcul, la pose, la mise en
  service et, selon le cas, l'attestation Consuel (§4.8) et le dossier ADVENIR.
- **Maintenance** : obligatoire pour les points publics (inspection annuelle, délai d'intervention,
  art. 24 du décret). Les fabricants vendent des « plans de services », une mise en service, une
  extension de garantie jusqu'à 5 ans et un service de réparation (fiche Schneider 150 kW).
- **Supervision** : par OCPP. Exemples de prix publics, **non comparables entre eux** car leur
  périmètre diffère : 12 à 15 € HT par mois et par borne pour la refacturation au domicile (Beev,
  extrait) ; 69 € HT par mois et par point dans une offre comprenant le matériel
  ([e-Totem, d'après Automobile Propre](https://www.automobile-propre.com/articles/e-serenity-une-nouvelle-offre-de-recharge-a-destination-des-flottes/), extrait).
  Au domicile d'un salarié, la supervision n'est pas une obligation (Beev, extrait).
- **Prix publics indicatifs vus** : borne double sur pied 2 × 22 kW protections intégrées
  10 950 € HT (page produit Legrand) ; pied tubulaire pour deux bornes 498,38 € HT (page Hager).

## 6. Pour la 3D (point 5 de la demande)

### 6.1 Repère et principes

- Repère du démonstrateur (`BRIEF.md`) : millimètres, **Z vers le haut**. Proposition : origine au
  sol, au droit du milieu de la borne ; **X vers la droite** quand on regarde la borne ; **Y vers
  l'arrière** (vers le mur). C'est aussi la convention du manuel ABB (§1.15 : X positif vers la
  droite, Y positif vers l'arrière, Z positif vers le haut). L'avant de la borne regarde donc
  vers **-Y**.
- Une pièce par famille vendue ; les pièces de contexte (mur, sol, massif béton) en
  `vendable: false`.
- Le statut de chaque ligne reprend celui de `motorisations.md` §9 : **sourcé** (lu dans une
  notice), **usuel** (pratique courante non lue dans une notice), **déduit** (tiré d'un schéma).

### 6.2 Vue A — borne murale AC (modèle : ABB Terra AC)

Dimensions de référence : 195 mm (X) × 320 mm (Z) × 110 mm (Y), plus 33 mm pour le socle Type 2 ;
centre du socle à 70 mm du bas ; 2 kg avec socle, 3,5 kg avec câble (manuel ABB §11.2, §11.10).
Dégagements : plus de 200 mm au-dessus ; plus de 457 mm (intérieur) ou 635 mm (extérieur)
au-dessous. Hauteur de pose : environ 1,20 m, prises entre 0,90 et 1,20 m (CCTP Legrand 2018).

Ordre de démontage (`num`) = ordre inverse du montage. Le montage suit le manuel : vis supérieures,
accrochage, vis inférieures, retrait du cache, câble d'arrivée, Ethernet, compteur externe,
nano-SIM, câble de recharge, cache, protection frontale.

| `num` | Pièce (libellé style catalogue) | Fixation | Étanchéité | Axe de démontage | Implantation | Statut |
|---|---|---|---|---|---|---|
| 1 | Capot avant (protection frontale), avec fenêtre RFID et LED | 2 vis par le dessous | Joint périphérique (**non vérifié**) | Vis vers -Z, capot vers -Y | Face avant | Sourcé (manuel §9.1) |
| 2 | Cache de maintenance | 6 vis environ | — | -Y | Sous le capot, couvre l'électronique | Sourcé (§9.3) ; nombre de vis déduit du schéma |
| 3 | Câble de recharge Type 2 attaché, ou socle Type 2 avec ou sans obturateurs et son couvercle | Bornier dédié (1,2 N·m) ; socle vissé en face avant | Joint de socle (**non vérifié**) | Câble vers -Z (sortie basse) ; socle vers -Y | Bas de la face avant | Sourcé (§2.6, §7.5) ; axes déduits |
| 4 | Carte de contrôle et de communication (pilote, unité centrale, Wi-Fi, Bluetooth, logement nano-SIM, RJ45) | Vis sur le fond (**non vérifié**) | — | -Y | Haut de l'enveloppe | Fonctions sourcées (§2.4, §2.5.3) ; découpage en cartes **non vérifié** |
| 5 | Relais d'isolation AC (contacteur) et détection 6 mA DC | Sur carte de puissance (**non vérifié**) | — | -Y | Sur la ligne de puissance | Fonctions sourcées (§2.4) ; forme et position déduites |
| 6 | Compteur d'énergie (MID ou non) | Interne | — | -Y | Sur la ligne de puissance | Sourcé (§2.3, §2.4) |
| 7 | Bornier d'arrivée AC (L, N, PE ou L1-L3, N, PE) | Bornier à vis, 1,2 N·m | — | -Y | Bas droit de l'enveloppe | Sourcé (§2.5.3, §7.3) |
| 8 | Bornier compteur externe (RS485) et contacts secs | Fiche débrochable, 0,5 N·m | — | -Y | À côté du bornier d'arrivée | Sourcé (§7.4.4) |
| 9 | Bride anti-traction | 2 vis | — | -Y | Sous les borniers | Sourcé (§7.3.4) |
| 10 | Membranes d'entrée de câble (à la place des presse-étoupes) | Emboîtées, percées au centre | Oui (rôle de la membrane) | -Z | Face inférieure : entrée AC, Ethernet, compteur | Sourcé (§7.2, §7.4) |
| 11 | Enveloppe (fond et coque) | Accrochée sur 2 vis supérieures, 2 vis inférieures 4,4 N·m | — | Vis inférieures vers -Y ; enveloppe +Z puis -Y pour la décrocher | Mur | Fixation sourcée (§6.3) ; geste de décrochage déduit |
| 12 | Kit de fixation (vis M6 × 60 et M6 × 120, chevilles 8 × 60 et 10 × 60, gabarit) | Chevilles dans le mur | — | -Y | Mur | Sourcé (§11.4) |
| 13 | Mur (contexte) | — | — | — | — | `vendable: false` |

**Ce qui varie et que la vue doit signaler.** Beaucoup de bornes ont une **platine murale** séparée
(Legrand : kit de fixation murale 0 590 53) au lieu de l'accrochage direct d'ABB, et des
**presse-étoupes** vissés au lieu de membranes. Le différentiel n'est pas dans la borne ABB : il est
au tableau (vue C). Si l'équipe veut montrer un différentiel et un compteur MID dans une borne
murale, il faut prendre le modèle de la vue B en version murale (Legrand 740 × 430 × 243 mm).

### 6.3 Vue B — borne AC sur pied à deux points (modèle : Legrand Green'up Control version complète)

Dimensions de référence : 1 369 mm (Z) × 430 mm (X) × 238 mm (Y) ; fixation au sol par 4 trous
Ø 11,5 mm, entraxe 270 × 120 mm (catalogue Legrand p. 22). Contenu sourcé de la version complète
double 22 kW : deux socles T2S à obturateurs, deux disjoncteurs différentiels 40 A 30 mA type F,
un interrupteur-sectionneur 4 × 100 A pré-câblé, déclencheurs à émission de tension, compteurs MID,
détection 6 mA DC, lecteur RFID, LED, modem 4G / Wi-Fi / LAN avec carte SIM (catalogue p. 19 et 21 ;
page produit 0 580 94). Le contacteur n'est pas cité sur la fiche, mais la ligne « détection de
soudure du contacteur : non » montre qu'il existe.

Ordre de montage (usuel, **aucune notice de pose de pied n'a été lue**) : massif béton et
fourreaux, kit de scellement posé au gabarit, pied boulonné, raccordement de la terre, câble
d'alimentation remonté dans le pied, platine et protections (version « à équiper ») ou bornier
(version complète), réglages et mise en service, façade. Le numéro `num` ci-dessous suit l'ordre
inverse (démontage).

| `num` | Pièce (libellé style catalogue) | Fixation | Étanchéité | Axe de démontage | Implantation | Statut |
|---|---|---|---|---|---|---|
| 1 | Façade métal (capot avant) | Vis (**non vérifié**) | Joint (IP55 annoncé) | -Y | Face avant, haut du pied | Façade sourcée (catalogue) ; fixation non vérifiée |
| 2 | Socle Type 2 à obturateurs (×2) avec couvercle | Vissé sur l'enveloppe | Joint de socle | Selon la face qui le porte | Sur le schéma Legrand, socle visible en vue de côté : un par face latérale pour la version double, **déduit, non confirmé** | Présence sourcée ; position déduite |
| 3 | Lecteur RFID et voyants LED | Derrière la façade | — | -Y | Haut de la face avant | Sourcé (catalogue) ; position déduite des photos |
| 4 | Carte de contrôle et modem (CP / PP, détection 6 mA, gestion de charge, OCPP, SIM) | Sur platine | — | -Y | Coffret haut | Fonctions sourcées ; forme usuelle |
| 5 | Contacteur (×2) | Rail DIN | — | -Y | Platine | Existence déduite de la fiche ; forme usuelle |
| 6 | Compteur d'énergie MID (×2) | Rail DIN (**usuel**) | — | -Y | Platine | Présence sourcée |
| 7 | Disjoncteur différentiel 40 A 30 mA type F (×2) | Rail DIN | — | -Y | Platine | Sourcé |
| 8 | Interrupteur-sectionneur 4 × 100 A | Rail DIN | — | -Y | Platine, en tête de ligne | Sourcé (catalogue p. 21) |
| 9 | Déclencheur à émission de tension | Rail DIN | — | -Y | Accolé aux différentiels | Sourcé |
| 10 | Platine ou châssis à rails DIN | Vis dans le pied | — | -Y | Intérieur du pied | Sourcé (« possibilité d'intégrer les protections sur platines ou châssis avec rails DIN ») |
| 11 | Bornier d'arrivée (10 à 50 mm²) | Vis | — | -Y | Bas de la platine | Section sourcée (page produit) ; position usuelle |
| 12 | Presse-étoupe ou passage de câble par le dessous | — | Oui | -Z | Base du pied | Usuel ; le pied Green'up Control Light a un conduit Ø 60 mm (sourcé) |
| 13 | Pied (enveloppe acier) | 4 trous Ø 11,5 mm (entraxe 270 × 120 mm) | — | +Z après dépose des écrous | Sol | Sourcé (catalogue p. 22) |
| 14 | Kit de scellement (tiges filetées, écrous) et gabarit | Scellées dans le massif | — | +Z | Massif | Usuel ; kits vendus chez Hager (XEVA150, XEVA160) |
| 15 | Kit de mise à la terre du pied | Cosse sur le pied | — | -Y | Base | Usuel ; kit vendu chez Hager (XEVA116) |
| 16 | Câble d'alimentation 5G10 (contexte de raccordement) | — | — | -Z | Remonte du fourreau | Section sourcée (catalogue) |
| 17 | Massif ou socle béton avec fourreaux (contexte) | — | — | — | Sous le pied | `vendable: false` si coulé sur place ; vendable si préfabriqué (§3.5) |
| 18 | Butées ou potelets anti-collision (contexte) | Scellés | — | +Z | Devant la borne | Proposés par un distributeur TP ; usage non sourcé dans une notice |

### 6.4 Vue C — raccordement

Schéma dessiné pour ce document (pas une reprise) :

```
  Réseau ── Compteur (PDL) ── Disjoncteur de branchement ── Tableau du bâtiment
                                                                 │
                         départ dédié, un par point de recharge  │
                 ┌───────────────────────────────────────────────┘
                 │
          [Disjoncteur courbe C, 20 ou 40 A]
          [Différentiel 30 mA : type B, ou A/F si la borne détecte 6 mA DC]
          [Parafoudre type 2 (recommandé)]   [Déclencheur à émission ◄── signal de sécurité]
                 │                                                          ▲
                 │  câble 3G ou 5G (2,5 à 16 mm² selon puissance et longueur)│ 2 × 1,5 mm²
                 │  dans un fourreau (gaine TPC rouge + grillage avertisseur │
                 │  si enterré)                                              │
                 ▼                                                          │
          ┌──────────────┐  bornier L-N-PE ou L1-L2-L3-N-PE                 │
          │    BORNE     │──────────────────────────────────────────────────┘
          │  (+ RFID,    │◄── capteur de courant ou TIC Linky (délestage)
          │  OCPP, MID)  │◄── Ethernet ou 4G (supervision)
          └──────┬───────┘
                 │ PE
        barrette de terre ── câblette cuivre ── piquet de terre (si borne isolée)
```

| `num` | Pièce | Implantation | Rôle | Statut |
|---|---|---|---|---|
| 1 | Borne (vue A ou B en bloc) | Mur ou sol | — | — |
| 2 | Câble d'alimentation | Du tableau à la borne | Section selon §4.3 | Sourcé (fabricants) |
| 3 | Fourreau, gaine TPC, grillage avertisseur | Tranchée ou chemin de câble | Protection mécanique (contrôlée par le Consuel) | Sourcé (grille Consuel, offre Frans Bonhomme) |
| 4 | Disjoncteur courbe C | Tableau, départ dédié | Surintensités | Sourcé |
| 5 | Différentiel 30 mA (type selon borne) | Tableau | Contacts indirects | Sourcé (§4.2) |
| 6 | Parafoudre type 2 | Tableau | Surtensions | Recommandé par Legrand |
| 7 | Déclencheur à émission de tension | Tableau | Coupure commandée par la borne | Sourcé (catalogue Legrand) |
| 8 | Capteur de courant ou module TIC | Tableau ou arrivée | Délestage | Sourcé (CCTP Legrand, manuel ABB) |
| 9 | Câble de communication (Ethernet, RS485) | Tableau ou box vers borne | Supervision, compteur externe | Sourcé (CCTP Legrand, manuel ABB) |
| 10 | Conducteur de terre, barrette, câblette, piquet | Tableau, pied, sol | Mise à la terre | Sourcé (Consuel, CCTP Legrand, Frans Bonhomme) |
| 11 | Compteur du réseau et disjoncteur de branchement (contexte) | Arrivée | Point de livraison | `vendable: false` |

### 6.5 Recommandation de découpage pour le site

Le document voisin propose de mettre la borne dans un thème « accessoires de recharge » plutôt que
dans le véhicule. Ce document suggère trois thèmes : borne murale AC, borne sur pied AC double,
raccordement IRVE. La borne DC n'est pas proposée en vue éclatée : ses fiches lues donnent les
grandes masses (modules, câbles, écran, socle) mais aucune notice de démontage n'a été lue.

## 7. Ce qui varie et ce qui n'a pas pu être vérifié

**Ce qui varie selon le fabricant ou la date**

- Emplacement de la protection différentielle (tableau ou borne) et type exigé (B, ou A/F avec
  détection 6 mA DC).
- Accrochage mural direct ou platine ; membranes ou presse-étoupes ; socle ou câble attaché ;
  obturateurs ou non.
- Sections de câble minimales selon la source (11 kW : 2,5 ou 6 mm²).
- Indice IP selon la configuration (Schneider : IP55 ou IP54).
- Câble DC refroidi par air ou par liquide selon la puissance et le fabricant.

**Non vérifié**

- Texte de l'IEC 61851-1, de l'IEC 62196, de la NF C 15-100-7-722 (normes payantes) ; la table
  des résistances de proximité est contradictoire selon les sources.
- Version consolidée du décret 2017-26 après 2021 (notamment le maintien de l'article 4 sur la
  prise E dans les stations publiques).
- Textes de la LOM, de l'arrêté du 23 décembre 2020 (puissances de pré-équipement) et du
  règlement AFIR.
- Transposition française de la directive 2024/1275.
- Article de loi et montant de la quote-part de l'infrastructure collective en copropriété.
- Présence d'une détection de soudure du contacteur et d'un actionneur de verrouillage du socle
  sur les bornes lues (seule la fiche Legrand dit « non » pour la soudure).
- Refroidissement de l'armoire des bornes DC citées.
- Découpage interne des cartes électroniques et fixation des capots (vis, joints) hors ABB.
- Ordre de montage de la borne sur pied : aucune notice de pose de pied n'a été lue ; l'ordre de
  la vue B est usuel.
- Arborescence réelle des catalogues Rexel, Sonepar et CGED.
- Valeurs d'abonnement électrique usuelles.
- Promotelec : aucun guide technique propre n'a été lu ; seules ses fiches pour le public et les
  professionnels l'ont été.

## Annexe — sources

**Textes et organismes**

- [Décret n° 2017-26, texte initial (copie Avere-France)](https://www.avere-france.org/wp-content/uploads/site/documents/1484301390127028aba2d887752417e4abecaf02e5-DecretIRVE12janvier2017.pdf) — page lue
- [Légifrance, décret n° 2017-26](https://www.legifrance.gouv.fr/jorf/id/JORFSCTA000033860627) — refusée
- [Consuel, grille DRE 148-3, novembre 2025](https://www.consuel.com/wp-content/uploads/2025/11/DRE148_3.pdf) — page lue
- [Consuel, rappel de la réglementation IRVE](https://www.consuel.com/wp-content/uploads/2026/04/Newsletter-IRVE-MAJ-AVRIL2026.pdf) — page lue (contenu de janvier 2022, fichier d'avril 2026)
- [Advenir, montants d'aides](https://advenir.mobi/primes-et-montants-daides/) et [accueil](https://advenir.mobi/) — pages lues
- [Avere-France, baromètre T4 2025](https://www.avere-france.org/wp-content/uploads/2026/01/Barometre-des-infrastructures-de-recharge-en-residentiel-collectif_T42025_VFEA.pdf) et [guide copropriété 2023](https://www.avere-france.org/wp-content/uploads/2023/10/AVERE_guide-2023_A4_WEB_4.pdf) — extraits
- [Promotelec, prise renforcée ou borne](https://www.promotelec.com/particuliers/fiche/prise-renforcee-ou-borne-de-recharge-que-choisir-a-domicile/) et [pré-équipement](https://www.promotelec.com/professionnels/fiche/pre-equipement-irve-les-regles-a-suivre/) — pages lues
- [ANIL, véhicules électriques dans les immeubles](https://www.anil.org/aj-vehicules-electriques-velos-immeuble-borne-recharge/) — page lue (à jour au 31/12/2020)
- [Directive 2024/1275, art. 14 (LawPlayer)](https://lawplayer.com/eu/article/32024L1275/art_14) — page lue ; [EUR-Lex](https://eur-lex.europa.eu/eli/dir/2024/1275/oj/fra) — non ouvert
- [Open Charge Alliance, OCPP](https://openchargealliance.org/protocols/open-charge-point-protocol/) — page lue
- [Wikipedia, SAE J1772](https://en.wikipedia.org/wiki/SAE_J1772) et [Type 2](https://en.wikipedia.org/wiki/Type_2_connector) — pages lues
- [Question écrite AN, droit à la prise](https://www.assemblee-nationale.fr/dyn/16/questions/QANR5L16QE120.pdf) — extrait

**Fabricants (sources de faits, sans recommandation)**

- [ABB, manuel d'installation Terra AC (2020)](https://library.e.abb.com/public/d40d5f94b1e04c1283e88c06b18b117a/Terra%20AC_Manuel%20d'Installation_FRBCM.V3Y01.0-FR_RevA.pdf) — page lue
- [Legrand, catalogue Green'up Control](https://assets.legrand.com/pim/DOCUMENT/legrand-pages-cat-green-up-control.pdf), [CCTP résidentiel individuel](https://assets.legrand.com/pim/DOCUMENT/legrand-CCTP-IRVE-résidentiel-individuel.pdf), [CCTP 2018](https://assets.legrand.com/pim/DOCUMENT/legrand-cctp-irve-3.0.pdf), [page 0 580 94](https://www.legrand.fr/pro/catalogue/borne-de-recharge-sur-pied-greenup-control-2x22-kw-3p-mode-3-dlmrfidgsmwi-filan-ip55-ik10-protections-integrees), [pied Control Light](https://www.legrand.fr/pro/catalogue/pied-de-fixation-au-sol-pour-1-ou-2-bornes-de-recharge-greenup-control-light), [ISO 15118-20](https://www.legrand.fr/pro/normes-et-reglementations/irve/norme-iso-15118-20-ce-qui-change-pour-la-recharge-des-vehicules-electriques) — pages lues
- [Schneider, EVlink 24 kW DC](https://res.cloudinary.com/sonepar-fr/raw/upload/s--MaVaslOD--/v1/documents/1887/EVD1S24THB_FICHE_1.pdf) et [EVlink Pro DC 150 kW](https://res.cloudinary.com/sonepar-fr/raw/upload/s--D4kO-VZ0--/v1/documents/1887/EVD1S150TBBC7_document.pdf) — pages lues ; fiches EVlink Pro AC — extraits
- [Hager, pied XEVA135](https://hager.com/fr/catalogue/produits/xeva135-pied-rond-pour-une-borne-de-charge-izi) — page lue
- [Phoenix Contact, câble DC refroidi 1148234](https://res.cloudinary.com/sonepar-fr/raw/upload/s--pIOrOELu--/v1/documents/126/phoenix-contact-1148234-FR.pdf) — page lue ; [CHARX power](https://www.phoenixcontact.com/en-in/products/charging-technology-for-e-mobility/dc-power-electronics) — extrait
- [Alpitronic, plan de fondation HYC 150-300](https://res.cloudinary.com/sonepar-fr/raw/upload/s--if2f1dxt--/v1/documents/8021/Gabarit_socle_beton_Foundation_EN.pdf) — page lue
- [Cahors, socle double enterré](https://res.cloudinary.com/sonepar-fr/raw/upload/s--74zgYkIP--/v1/documents/111/0460367R13_FP-Socle_double_enterre.pdf) — page lue
- [ABB, Terra 360 UL](https://library.e.abb.com/public/e7c2402c24c049198ea653c93aea21f0/ABB_Emobility_Terra-360_UL_Data-Sheet_A.pdf), [Gewiss 30 kW](https://www.gewiss.com/content/gewiss/ww/fr/products/product.datasheet.1007390.1008766.GWJ9011W.pdf), [ChargePoint CP4000](https://docs.chargepoint.com/ref-docs/content/pdfs/2-ac/cp4000/lang/french-fr/cp4000_sdg.pdf), [Siemens VersiCharge](https://assets.new.siemens.com/siemens/assets/api/uuid:d7fb0835-9d8c-41b5-b6d0-efa3829de096/sidst40088004auslores.pdf) — extraits

**Distribution et marché**

- [Frans Bonhomme, « L'IRVE et son environnement »](https://www.capeb.fr/www/capeb/media/document/la-gamme-irve.pdf) — page lue
- [L'argus, marque de bornes pour groupes de distribution (2021)](https://www.largus.fr/pros/actualite-automobile/bornes-de-recharge-une-marque-pour-les-groupes-de-distribution-auto-10793401.html) — page lue
- [Bevolt, infrastructure collective en copropriété](https://www.bevolt.com/fr-fr/automobile/actualites/actualites-recharge/158967-installation-de-bornes-de-recharge-la-copropriete-naura-plus-rien-a-depenser/) — page lue
- [Rexel France, catégorie IRVE](https://www.rexel.fr/frx/Cat%C3%A9gorie/Borne-de-recharge-pour-v%C3%A9hicule-%C3%A9lectrique/c/IRVE) — page lue (nœud seul) ; [Sonepar, catalogue IRVE 2023](https://res.cloudinary.com/sonepar-fr/image/upload/v1686901019/CMS/documentations/guide-irve-2023/Catalogue_IRVE_Sonepar-2023.pdf) et [CGED](https://res.cloudinary.com/sonepar-fr/image/upload/v1655993918/CGED/Conseils/IRVE/Catalogue_IRVE_CGED-Interactif.pdf) — trop lourds, extraits ; [Rexel Belgique](https://rexel.be/wp-content/uploads/2026/07/Rexel_RCS-Catalogus_2024_online.pdf) — extrait
- [Beev, supervision](https://www.beev.co/bornes-de-recharge/professionnels-entreprises/supervision-borne-de-recharge), [Engie, section de câble](https://particuliers.engie.fr/electricite/conseils-electricite/conseils-mobilite-electrique/section-cable-borne-recharge-conseil.html), [Journal de l'Automobile, AFIR](https://journalauto.com/services/bornes-de-recharge-rapide-lheure-du-paiement-par-carte-bancaire-a-sonne/), [Tesla Mag, directive 2024/1275](https://www.tesla-mag.com/parking-entreprise-bornes-recharge-2027-loi-directive/) — extraits
