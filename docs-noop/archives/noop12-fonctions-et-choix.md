# NOOP 12 : toutes les fonctions, à trier

Dec 26, 2026 · @Youssef AIT ELOURF

## En bref

NOOP compte 123 fonctions utiles à comparer : notre app en a déjà 17, 26 sont là en partie et 80 manquent.

- **Faisable sans bracelet** : les widgets, le bilan de la semaine, la dette de sommeil, le calendrier de couleurs et le carnet de musculation.
- **À garder pour l’arrivée du bracelet** : le réveil par vibration, la respiration guidée, le stress et l’alerte de maladie.
- **Ce que NOOP n’a pas** : notre recherche d’aliments, le scan de codes-barres et les repas décrits à la voix. NOOP importe seulement les repas d’autres apps.

## Comment lire la liste

Change la pastille « Ton choix » sur chaque ligne : « Je le veux », « Plus tard » ou « Non ». Je partirai de tes choix pour écrire le plan.

- **Version étudiée** : [NOOP 12.0.0](https://github.com/ryanbr/noop/tree/v12.0.0), du 5 octobre 2026. Elle contient tout ce que la V8 a apporté, et la suite.
- **Méthode** : liste tirée du code, de la documentation et des notes de version. Je n’ai pas lancé leur app. Les petites variantes d’une même fonction sont sur une seule ligne.
- **Photos** : le dépôt en contient peu. Elles viennent de ses images V7 et V8 et de sa vidéo, donc certains écrans ont changé depuis. Les familles sans photo n’en ont aucune dans le dépôt.
- **Droits** : images de NoopApp, sous [licence PolyForm Noncommercial](https://github.com/ryanbr/noop/blob/v12.0.0/LICENSE). On reprend les idées et on écrit notre propre code.

## Toutes les fonctions, par famille

Chaque famille a son tableau, et sa photo quand le dépôt de NOOP en contient une.

### Accueil et scores

*Image: Trois écrans de NOOP : accueil en bulles, accueil en anneaux et page Intelligence*

Accueil en bulles (V8), accueil en anneaux avec ciel animé (V7), et page qui explique le calcul des scores (V8). Images : NoopApp.

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Trois scores du jour** : récupération, effort et sommeil, en bulles qui se remplissent ou en anneaux | Oui, en cartes teintées | Bracelet | Déjà là |
| **Cartes à choisir et à ranger** | Oui, 16 cartes en deux tailles | Rien | Déjà là |
| **Phrase de synthèse du jour** | Oui, avec les points du coach | Rien | Déjà là |
| **Petite courbe des derniers jours dans les cartes** | Oui | Rien | Déjà là |
| **État de forme en un mot** : prêt, équilibré, fatigué, épuisé | En partie : « Charge et vigilance » dans la page effort | Bracelet | Je le veux |
| **Prévision de la récupération de demain**, avec sa marge d’erreur, calculée le soir | Non | Bracelet | Je le veux |
| **Vitalité** : note sur 100 et âge du corps, une fois par semaine | Non | Bracelet | Je le veux |
| **Âge de forme** : comparé à ton âge réel | Non | Bracelet | Je le veux |
| **Fiabilité du score** : « solide » ou « en calibrage » | Non | Bracelet | Je le veux |
| **Glisser du doigt pour changer de jour**, ou toucher la date pour ouvrir un calendrier | En partie : flèches, retour à aujourd’hui, glissement sur les graphiques | Rien | Je le veux |
| **Série de jours d’affilée** | Non | Rien | Je le veux |
| **Boîte des nouveautés** : versions, données arrivées, cartes masquées à remettre | Non | Rien | Je le veux |
| **Ciel animé selon l’heure**, image de fond et couleur au choix | Non : seulement clair ou sombre | Rien | Je le veux |
| **Vue classique** : trois chiffres à la façon WHOOP, effort sur 21 | En partie : l’effort est déjà sur 21 | Bracelet | Je le veux |

### Cœur en direct, respiration et vibrations

*Image: Pouls en direct à 62 battements par minute avec son tracé*

Pouls en direct, tiré de la vidéo de présentation : c’est une illustration, pas une capture. Image : NoopApp.

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Pouls en direct** sur l’accueil, battement par battement | En partie : pouls affiché, pas encore testé sur ton bracelet | Bracelet | Je le veux |
| **Courbe du pouls sur 24 h**, à agrandir du doigt | Non | Bracelet | Je le veux |
| **Mesure de VFC à la demande** | Non | Bracelet | Je le veux |
| **Respiration guidée par vibrations**, avec VFC avant et après | Non | Bracelet pour les vibrations | Je le veux |
| **Catalogue de respirations** : carré, 4-7-8, Buteyko, Wim Hof et d’autres | Non | Rien | Je le veux |
| **Rythme de résonance** : trouve la cadence de souffle qui te calme le plus | Non | Bracelet | Je le veux |
| **Calme-moi** : le bracelet vibre un peu plus lentement que ton cœur | Non | Bracelet | Plus tard |
| **Minuteur d’intervalles** : effort et repos signalés au poignet | Non | Bracelet pour les vibrations | Je le veux |
| **Séance surveillée** : vibration si tu forces trop, ou pas assez, pour ton état du jour | Non | Bracelet | Je le veux |
| **Alerte de zone cardiaque** au poignet | Non | Bracelet | Non |
| **Faire vibrer le bracelet**, pour le retrouver ou le tester | Non | Bracelet | Je le veux |
| **Double tape sur le bracelet** : lance une action choisie, comme marquer un moment | Non | Bracelet | Je le veux |
| **Diffuser le pouls en Bluetooth** vers un vélo ou une autre app | Non | Bracelet | Je le veux |
| **Régularité des battements** : nuage de points expérimental | Non | Bracelet | Je le veux |
| **Électrocardiogramme**, expérimental | Non | WHOOP MG, pas le 4.0 | À décider |

### Sommeil

*Image: Détail de la nuit avec une courbe par mesure, et dette de sommeil de 2 h 23*

Détail de la nuit, dette de sommeil sur 14 nuits et phases comparées à l’habitude (V7). Images : NoopApp.

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Page sommeil** : temps dormi, besoin, historique | Oui | Bracelet ou Apple Santé | Déjà là |
| **Dessin de la nuit par phases**, en quatre styles, avec l’heure sous le doigt | En partie : phases en barre, sans déroulé heure par heure | Bracelet | Je le veux |
| **Phases comparées à ton habitude** | Non | Bracelet | Je le veux |
| **Détail de la nuit** : efficacité, régularité, sommeil réparateur, chacun avec sa courbe | En partie | Bracelet | Je le veux |
| **Dette de sommeil sur 14 nuits**, avec un objectif pour ce soir | En partie : calculée pour le coach, sans carte dédiée | Bracelet ou Apple Santé | Je le veux |
| **Siestes** comptées à part | En partie : reconnues par le calcul, pas affichées | Bracelet | Je le veux |
| **Horloge du corps** : cadran de 24 h, plutôt du matin ou du soir | Non | Bracelet | Je le veux |
| **Réveil par vibration**, avec une heure par jour de la semaine | Non | Bracelet | Je le veux |
| **Corriger les heures d’une nuit** | Non | Rien | Je le veux |
| **Nuits coupées recollées**, et avertissement si la nuit est incomplète | En partie : petites coupures recollées, sans avertissement | Bracelet | Je le veux |
| **Mouvements de la nuit** en bande | Non | Bracelet | Je le veux |
| **Pouls endormi comparé au pouls éveillé** | Non | Bracelet | Je le veux |
| **Pouls avant le coucher**, avec un retour le matin | Non | Bracelet | Je le veux |
| **Sommeil détecté par le pouls seul**, quand le mouvement manque | Non | Bracelet | Je le veux |

### Tendances et analyses

*Image: Courbe d'effort, calendrier de couleurs de l'année et graphique de vitalité*

Courbe d’effort et calendrier de couleurs sur iPhone (V7), puis le graphique d’une mesure sur Android. Images : NoopApp.

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Graphiques de la semaine à l’année** pour chaque mesure | Oui | Rien | Déjà là |
| **Calendrier de couleurs** : une case par jour sur l’année | Non | Rien | Je le veux |
| **Comparer 2 à 4 mesures** sur le même graphique | Non | Rien | Je le veux |
| **Liens entre tes mesures** : ce qui bouge ensemble | En partie : effet de tes habitudes sur la récupération | Rien | Je le veux |
| **Bilan de la semaine**, comparé à la précédente | Non | Rien | Je le veux |
| **Rapport PDF d’une page** à partager | Non | Rien | Je le veux |
| **Fatigue, forme et charge** : trois courbes d’entraînement | En partie : rapport entre 7 et 28 jours | Bracelet | Je le veux |
| **VO₂max estimée**, avec la méthode utilisée | Non | Bracelet | Je le veux |
| **Ce que chaque sport te coûte** en récupération le lendemain | Non | Bracelet | Je le veux |
| **Frise détaillée** : toutes les mesures d’une journée, au plus fin | Non | Bracelet | Je le veux |
| **Dépense réelle estimée** à partir du poids et des repas | En partie : calibrage de la dépense | Rien | Je le veux |

### Séances et musculation

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Liste, saisie à la main et modification** | Oui, aussi en parlant au coach | Rien | Déjà là |
| **Carnet de musculation** : programmes, séries, charges, séance suivie pas à pas | En partie : exercices notés dans la séance | Rien | Je le veux |
| **Série suivante d’une double tape** sur le bracelet | Non | Bracelet | Je le veux |
| **Importer un programme** depuis un tableur, ou l’historique de Hevy | Non | Rien | Je le veux |
| **Séance en direct** avec pause et reprise | Non | Bracelet | Je le veux |
| **Séance détectée**, à confirmer avant de l’enregistrer | En partie : détection prête, pas testée sur ton bracelet | Bracelet | Je le veux |
| **Type de séance deviné** : marche, course, musculation, vélo | Non | Bracelet | Je le veux |
| **Courbe du pouls et zones** dans le détail d’une séance | En partie : temps par zone, sans courbe | Bracelet | Je le veux |
| **Retour au calme** : baisse du pouls après l’effort | Non | Bracelet | Je le veux |
| **Parcours GPS**, distance et allure en direct | Non | iPhone | Je le veux |
| **Importer et exporter un parcours** en GPX ou FIT | Non | Rien | Je le veux |
| **Carte des calories actives** sur 13 semaines | Non | Rien | Je le veux |
| **Une quarantaine de sports en plus**, chacun son icône | En partie : liste plus courte | Rien | Je le veux |
| **Archiver les vieilles séances** | Non | Rien | Je le veux |

### Santé, stress et journal

*Image: Cartes de stress, pouls au repos, VFC et temps calme, puis vitalité de 80 sur 100*

Page stress et ses repères, puis vitalité et âge du corps (V7). Images : NoopApp.

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Mesures au repos** : VFC, pouls, respiration, oxygène, température | Oui | Bracelet ou Apple Santé | Déjà là |
| **Alerte précoce de maladie**, sur plusieurs signaux | En partie : signaux dans « Charge et vigilance », sans alerte | Bracelet | Je le veux |
| **Stress de 0 à 3**, heure par heure, avec temps calme | Non | Bracelet | Je le veux |
| **Question au bon moment** quand un pic de stress est détecté | Non | Bracelet | Je le veux |
| **Humeur du jour**, et ce qui l’influence | Non | Rien | Je le veux |
| **Journal et effet de chaque habitude**, jours « oui » contre jours « non » | Oui | Rien | Déjà là |
| **Dose des habitudes** : effet de chaque verre ou café en plus | Non | Rien | Je le veux |
| **Rappel du journal** | Non | Rien | Je le veux |
| **Eau** : objectif du jour et verre qui se remplit | Non | Rien | Je le veux |
| **Caféine** : heure, dose, et fenêtre avant le coucher | Non | Rien | Je le veux |
| **Carnet de santé** : prises de sang, tension, mensurations | Non : seulement le poids | Rien | Je le veux |
| **Température de peau** en degrés ou en écart à ton habitude | En partie : la valeur seule | Bracelet | Je le veux |
| **Suivi du cycle** par la température de la nuit | Non | Bracelet | Je le veux |

### Coach

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Discussion avec ta propre clé** | Oui, avec tableaux, graphiques et changements proposés | Rien | Déjà là |
| **Dictée et réponse lue à voix haute** | Oui | Rien | Déjà là |
| **Résumé du matin** | Oui : 9 h 30, 12 h 30, 17 h et 22 h | Rien | Déjà là |
| **Résumé en widget** sur l’écran d’accueil | Non | iPhone | Je le veux |
| **Question au coach par Siri** | Non | iPhone | Je le veux |
| **Interrupteur général** qui coupe tout le coach et ses envois | Non | Rien | Je le veux |
| **Modèle qui tourne chez toi**, sans service extérieur | En partie : réponses simples sans clé | Rien | Je le veux |

### Appareils, imports et sauvegarde

*Image: Page des appareils avec un WHOOP actif et le bouton Ajouter un appareil*

Page des appareils : ce que chaque capteur sait mesurer (V7). Image : NoopApp.

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Liaison directe avec le WHOOP 4.0**, sans abonnement | Oui, pas encore testée sur ton bracelet | Bracelet | Déjà là |
| **Lecture d’Apple Santé** | Oui, quand la signature de l’app le permet | iPhone | Déjà là |
| **Sauvegarde complète** | Oui, sur ton serveur privé | Rien | Déjà là |
| **Fichier de sauvegarde** à garder et à restaurer soi-même | Non | Rien | Je le veux |
| **Écriture dans Apple Santé** : séances, sommeil, mesures | En partie : poids et repas | iPhone | Je le veux |
| **Import de l’export WHOOP** en CSV | Non : par le compte WHOOP à la place | Rien | Je le veux |
| **Import de repas** depuis Cronometer ou MacroFactor | Non : nos repas se saisissent dans l’app | Rien | Non |
| **Import Garmin, Fitbit, Oura et Xiaomi** | Non | Rien | Je le veux |
| **Autres capteurs** : ceinture cardiaque, bague Oura, WHOOP 5.0 | Non | Un autre appareil | Je le veux |
| **Apple Watch comme source**, sans bracelet | En partie : par Apple Santé | Montre | Je le veux |
| **Plusieurs appareils réunis** : la meilleure source est gardée pour chaque mesure | En partie : bracelet d’abord, Apple Santé ensuite | Rien | Je le veux |
| **Export des données brutes** du bracelet | En partie : export technique pour les tests | Bracelet | Je le veux |

### Alertes et automatismes

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Notifications du téléphone au poignet**, app par app, avec heures calmes | Non | Android surtout : iOS ne donne pas cet accès | Je le veux |
| **Rappel d’inactivité** : vibration après trop de temps assis | Non | Bracelet | Je le veux |
| **Alerte de batterie** du bracelet, avec autonomie estimée | En partie : batterie affichée, sans alerte | Bracelet | Je le veux |
| **Bracelet mis ou retiré** : déclenche une action | Non | Bracelet | Je le veux |
| **Minuteur et alarme du téléphone au poignet** | Non | Bracelet | Je le veux |
| **Raccourcis Siri** : synchroniser, faire vibrer, marquer un moment | Non | iPhone | Je le veux |

### Widgets, montre et Mac

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Widget des trois scores**, avec pouls et batterie | Non | iPhone | Je le veux |
| **Widget du pouls** sur trois heures | Non | Bracelet | Je le veux |
| **Widget du stress** heure par heure | Non | Bracelet | Je le veux |
| **Widgets d’écran verrouillé** | Non | iPhone | Je le veux |
| **Activité en direct** : pouls, synchronisation, musculation dans la Dynamic Island | Non | iPhone | Je le veux |
| **App Apple Watch** : scores, respiration, intervalles, séance | Non | Montre | Je le veux |
| **Score sur le cadran** de la montre | Non | Montre | Je le veux |
| **App Mac et Android** | Non | Un autre appareil | Je le veux |

### Réglages et aide

| Fonction | Chez nous | Il faut | Ton choix |
| --- | --- | --- | --- |
| **Langue de l’app** séparée de celle du téléphone | Oui, français et anglais ; NOOP en a dix | Rien | Déjà là |
| **Parcours de premier lancement** | Oui | Rien | Déjà là |
| **Unités et format de l’heure** au choix | Non | Rien | Je le veux |
| **Photo de profil** | Non | Rien | Je le veux |
| **Guide des scores** : comment chaque chiffre est calculé | En partie : explications dans les pages de détail | Rien | Je le veux |
| **Page des limites** : ce que le bracelet sait lire ou non | Non | Rien | Je le veux |
| **Économie d’énergie** : synchronisation toutes les heures | Non | Bracelet | Je le veux |
| **Place occupée** par les données | Non | Rien | Je le veux |
| **Centre de test** : journal du bracelet et captures guidées | En partie : page de liaison du bracelet | Bracelet | Je le veux |

## Ma sélection, dans l’ordre

Je commencerais par les cinq fonctions qui marchent sans bracelet, puis cinq autres une fois la liaison testée.

### Maintenant, sans bracelet

1. **Widgets** de l’écran d’accueil et de l’écran verrouillé : tu vois tes chiffres sans ouvrir l’app. À vérifier d’abord : que SideStore accepte de les installer.
2. **Bilan de la semaine** : complète les points du coach, avec des données que tu as déjà.
3. **Dette de sommeil** en carte : le calcul existe, il manque l’affichage.
4. **Calendrier de couleurs** : une année de régularité en un coup d’œil.
5. **Carnet de musculation** : utile si tu notes tes charges à la salle.

### Quand le bracelet est là

1. **Déroulé de la nuit** heure par heure : le plus gros manque de notre page sommeil.
2. **Réveil par vibration**.
3. **Alerte de maladie** : nos signaux existent, il manque l’avertissement.
4. **Respiration guidée** au poignet.
5. **Stress de la journée**.

### Ce que je laisserais de côté

Les autres appareils (Oura, Fitbit, Xiaomi), l’électrocardiogramme, les apps Mac et Android : beaucoup de travail pour du matériel que tu n’utilises pas.
