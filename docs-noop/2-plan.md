# Plan complet

Le but : NOOP 12 pour le corps et le bracelet, notre nutrition et notre coach, et un compte dont les données sont gardées sur le VPS. Une seule app iPhone.

| Étape | Contenu | État |
| --- | --- | --- |
| 0 | Essai de la base NOOP | Faite, sans l'essai sur iPhone |
| 1 | Comptes sur invitation | Codée et testée. Attend le serveur Noop 2 |
| **2** | **Nutrition** | Terminée sur `feat/comptes` |
| **3** | **Coach** | **Revue PR #2 en cours** — lots A–C codés, défauts à corriger ; lot D à faire ; liste dans [HANDOFF.md](../HANDOFF.md) ; **pas de merge / pas d'étape 4** |
| — | **Arrêt : on fait le point avec Youssef** | Obligatoire avant étape 4 |
| 4 | Synchronisation | À faire |
| 5 | Bracelet | Dès qu'il arrive, même si 2 à 4 ne sont pas finies |
| 6 | Design et accueil | À faire |
| 7 | Bascule | À faire |

## Noop 1 et Noop 2, décidé le 27 décembre

- **Noop 1** : l'app publiée et son serveur. Elle enregistre toutes les données brutes du bracelet. On ne la modifie plus, ni elle, ni son API, ni sa base.
- **Noop 2** : la nouvelle app, avec **son propre serveur**, à côté sur le même VPS. Il n'existe pas encore : plan, puis accord, puis mise en place.
- Les données passent de Noop 1 à Noop 2 par une **copie**, jamais en écrivant dans Noop 1.

Ce choix gagne sur tout ce qui suit.

## Méthode, à chaque étape

1. Créer une branche neuve depuis `main` et dire son nom.
2. Lire le code concerné dans les deux dépôts. Dire ce qui sera touché.
3. Montrer les croquis de chaque nouvel écran et le plan de l'étape. **Attendre l'accord.**
4. Coder, avec les tests unitaires.
5. Passer les tests et les parcours Maestro. Corriger, puis retester seulement ce qui a été corrigé.
6. Envoyer de vraies captures : clair, sombre, très grand texte, français, anglais.
7. Mettre à jour `1-etat.md` et ce fichier.
8. Demander l'accord avant de fusionner, publier ou déployer.

## Ce qu'on prend de chaque app

| Partie | On prend | Pourquoi |
| --- | --- | --- |
| Bracelet, scores, sommeil, stress | NOOP | Déjà utilisé sur de vrais WHOOP 4.0 |
| Séances et musculation | NOOP | Plus complet, avec carnet et GPS |
| Widgets, Siri, activités en direct | NOOP | Rien d'équivalent chez nous |
| Lecture d'Apple Santé | NOOP, avec nos repas et l'écriture du poids | NOOP lit plus de données, mais ignore les repas |
| Nutrition | Nous | NOOP n'en a pas |
| Calories dépensées et calibrage | Nous, comparé au calcul de NOOP | Tient compte des repas et du poids |
| Coach | Notre moteur, avec les données de NOOP | Le leur ne modifie rien et ignore les repas |
| Comptes et serveur | Nous | NOOP n'en a pas |
| Design | Le nôtre, à l'étape 6 | D'abord que tout marche |

**Règle de code** : nos ajouts vivent dans leurs propres dossiers et paquets. On touche le moins possible aux fichiers de NOOP, sinon chaque nouvelle version de NOOP crée des conflits.

## Étape 2 : la nutrition

**But** : retrouver toute notre page Nutrition dans NOOP.

### Travail

1. Croquis : onglet Nutrition, cartes Calories et Macros sur l'accueil de NOOP, page de dépense. Accord de Youssef.
2. Ajouter un paquet `NoopCore` réduit, copié depuis `noop-whoop/Packages/NoopCore`. Garder `Nutrition/`, `Input/`, et ce que le coach utilisera à l'étape 3. Laisser `BLE/`, `WHOOP/`, `Synthetic/`, `Storage/` et `Vitals/`, que NOOP remplace. Reprendre les tests.
3. Unifier l'accès au serveur : `NoopServerClient` (notre app) et `NoopCloud` (étape 1) ne doivent faire qu'un, avec un seul jeton, celui du compte.
4. Déplacer les écrans depuis `noop-whoop/Noop` vers `StrandiOS/Nutrition/` :

   | Dossier d'origine | Contenu |
   | --- | --- |
   | `Views/Nutrition` | Journal du jour, quatre repas, macros, annulation |
   | `Views/Food` | Recherche, fiche, portions |
   | `Views/Product` | Code-barres, photo d'étiquette, produit personnel |
   | `Views/Sentence`, `Views/Voice` | Repas décrit par écrit ou à la voix |
   | `Views/Energy` | Dépense, calibrage, séances du jour |
   | `Views/Setup` | Profil et objectifs de macros |
   | `Nutrition/NutritionStore.swift`, `Services/Dictation.swift`, `Services/VoiceRecorder.swift` | Données et micro |
   | `Theme/` | Seulement ce que ces écrans utilisent |

5. Remplacer `AppState` par une petite interface. Ces écrans lui demandent surtout : la nutrition, les poids, les pas et mètres par jour, les séances, l'énergie dépensée et sa correction, un message d'état. Brancher chaque point sur les données de NOOP.
6. Ajouter l'onglet Nutrition, puis les cartes Calories et Macros sur l'accueil.
7. Écrire les repas et le poids dans Apple Santé, sans relire nos propres écritures. **Laisser cette écriture coupée dans la version d'essai jusqu'à l'étape 7**, sinon les repas seront en double avec l'app actuelle.
8. Reprendre la dépense et son calibrage, avec l'effort mesuré par NOOP. Une même séance ne doit jamais compter deux fois.
9. Corriger la page Sommeil vide sans bracelet, puis les nuits coupées à minuit, avec un test qui prouve le défaut d'abord.
10. Sans compte : la page Nutrition explique qu'il faut se connecter. Le reste de NOOP marche.
11. Hors réseau : les jours déjà ouverts se lisent ; un ajout demande le réseau et le dit.

### Fini quand

- Les repas existants donnent les mêmes totaux que l'app actuelle, sur sept jours comparés.
- Recherche, code-barres saisi à la main, repas décrit par écrit, ajout, modification, suppression et annulation passent dans des parcours Maestro.
- Un deuxième compte ne voit aucun repas du premier.
- Caméra et micro restent à essayer sur iPhone.

### Ensuite : arrêt obligatoire

Youssef a demandé un point à la fin de cette étape. Montrer le résultat, dire ce qui manque, et décider ensemble de la suite. Ne pas commencer l'étape 3 avant.

## Étape 3 : le coach

**But** : un seul coach, qui connaît tout et peut agir avec l'accord de Youssef.

**À décider avant** : qui paie l'IA. Conseil : la clé du serveur avec une limite par compte, ou la clé de chacun.

1. Brancher notre moteur (`noop-whoop/Packages/NoopCore/Sources/NoopCore/Coach`) à la place du leur. Garder leur onglet, leur widget, Siri et leur interrupteur général.
2. Lui donner les données de NOOP : récupération, effort, stress, dette de sommeil, charge, musculation, journal.
3. Garder nos acquis : repas et macros, tableaux, graphiques, dictée, réponse dans la langue du message, check-in naturel, conversation vidée chaque jour avec les anciens messages à la demande, historique complet.
4. Garder les changements proposés, toujours avec Accepter, Modifier ou Refuser : repas, séance, poids, objectifs. Ajouter eau, caféine, journal et musculation.
5. Passer notre effort sur 21 à l'échelle de NOOP, sur 100, partout.
6. Garder deux modes : le coach du serveur, ou sa propre clé.
7. Limiter l'IA par compte.

**Fini quand** : sur une série de questions types, chaque chiffre donné se retrouve dans l'app, une donnée absente est dite absente, et aucun changement ne passe sans accord.

## Étape 4 : la synchronisation

**But** : changer d'iPhone sans rien perdre.

**Décidé** : toutes les mesures brutes sont gardées. Noop 1 le fait déjà. Noop 2 doit relire ces fichiers (`noop-whoop/docs/raw-format.md`) et garder les siens de la même façon.

Les routes ci-dessous vont dans le serveur **Noop 2**.

1. App : une table à part note chaque ligne créée, modifiée ou supprimée dans la base de NOOP, sans modifier ses tables.
2. Serveur : `POST /v1/sync` reçoit les changements par lots, `GET /v1/sync` les renvoie à partir d'un numéro.
3. Serveur : une route séparée reçoit les fichiers bruts, avec une limite de place par compte.
4. App : premier envoi en arrière-plan, puis seulement les changements.
5. App : une page montre la dernière synchronisation, ce qui attend, et les erreurs en clair.
6. Restauration complète à la première connexion sur un téléphone vide.
7. Copie chiffrée hors du VPS, et essai de restauration automatique.

Règles :

- **À chaque changement** : scores, nuits, séances, musculation, journal, humeur, eau, caféine, poids, carnet de santé, coach, réglages.
- **Une fois par jour** : les mesures brutes, en fichiers compressés. Le pouls seul peut faire 86 400 mesures par jour.
- **Jamais** : les clés d'IA, le mot de passe, les clés du bracelet.
- Le téléphone fait foi pour les mesures du bracelet. Pour la saisie, la modification la plus récente gagne.
- Une suppression est transmise ; l'élément ne revient pas.
- Un envoi coupé se refait sans doublon.
- Chaque requête vérifie à qui est la donnée.

**Fini quand** : un simulateur vide se connecte et retrouve les mêmes totaux, réseau coupé en plein envoi compris, sans doublon ni retour d'un élément supprimé.

## Étape 5 : le bracelet

Le bracelet est d'abord relié à **Noop 1**, pour ne perdre aucune donnée. Les essais avec Noop 2 demandent l'accord de Youssef à chaque fois : le bracelet n'accepte qu'une app à la fois, et ce qui est lu par Noop 2 ne va plus dans Noop 1. En attendant, travailler sur les fichiers bruts déjà enregistrés.

1. Fermer l'app WHOOP officielle : le bracelet n'accepte qu'une app à la fois.
2. Installer la version d'essai par SideStore. Vérifier aussi ce qui manque à l'étape 0 : Apple Santé, widgets, rafraîchissement.
3. Vérifier le pouls en direct, la batterie, l'heure et une vibration.
4. Porter le bracelet une nuit, puis contrôler phases, VFC et récupération.
5. Tester le réveil par vibration en journée avant de compter dessus.
6. Suivre la batterie du bracelet et de l'iPhone plusieurs jours.
7. Passer en revue les 52 fonctions qui demandent le bracelet.

**Fini quand** : trois nuits de suite arrivent complètes, dont une passée loin du téléphone.

## Étape 6 : le design et l'accueil

**À décider avant** : les onglets. Conseil : Accueil, Nutrition, bouton +, Sommeil, Tendances ; le coach en haut de chaque page.

1. Croquis de l'accueil, de la barre et des pages. Accord.
2. Remettre nos cartes teintées en deux tailles (petite vraiment carrée), le bouton + rond dans son arc, le check-in naturel, les thèmes clair, sombre et contraste élevé.
3. Limiter la barre à l'essentiel, ranger le reste dans un menu, réglages tout en bas.
4. Masquer par défaut les cartes avancées.
5. Relire tout le français : simple, avec « tu ». Vérifier l'anglais.
6. Contrôler chaque page avec la liste de design de `3-consignes.md`.

**Fini quand** : Youssef a validé chaque page sur son iPhone, en clair, en sombre et en grand texte.

## Étape 7 : la bascule

1. Dernière sauvegarde de l'app actuelle sur le serveur, plus un fichier d'export.
2. Importer depuis une copie de Noop 1 : repas, objectifs, poids, pas, séances, journal, mémoire du coach et données brutes du bracelet.
3. Comparer les totaux jour par jour entre les deux apps.
4. Donner à la nouvelle app l'identifiant `com.youssefaitelourf.noop`, pour garder Apple Santé et la même source SideStore. Activer alors l'écriture dans Apple Santé.
5. Décider comment publier : SideStore lit les fichiers depuis un dépôt public. L'app peut être construite ici et publiée dans la source de `noop-whoop`.
6. Garder l'ancienne version prête pendant un mois.

**Fini quand** : une semaine d'utilisation sans écart ni donnée manquante.

## Les 102 choix de Youssef

La liste est dans [archives/noop12-fonctions-et-choix.md](archives/noop12-fonctions-et-choix.md). Presque tous sont déjà dans NOOP.

- **52** se vérifient avec le bracelet, à l'étape 5.
- **44** se vérifient sans lui.
- **6** sont à part : notifications des autres apps au poignet (impossible sur iPhone), Apple Watch, autres capteurs, apps Mac et Android. Après la bascule, si besoin.

## Risques

| Risque | Ce qu'on fait |
| --- | --- |
| Widgets ou Apple Santé ne marchent pas avec SideStore | À tester dès que possible sur iPhone. En cas d'échec, revenir à notre app et reprendre par lots |
| Une nouvelle version de NOOP casse nos ajouts | On choisit quand la reprendre, sur une branche, avec tous les tests |
| Perte des données brutes du bracelet | Noop 1 jamais modifiée ; copie sur le Mac en plus du VPS, à mettre en route |
| Données en double entre les deux apps | Écriture dans Apple Santé coupée jusqu'à la bascule |
| Fuite de données de santé | Test entre comptes, sauvegardes chiffrées, invitations |
| Licence de NOOP : aucun usage commercial | Usage personnel, licence et mention conservées |
| App trop chargée | Cartes avancées masquées |

## Plus tard

- Analyse IA après une nuit ou une séance ; routine apprise au fil des jours.
- Proposer à SideStore de gérer HealthKit. Accord de Youssef avant tout envoi public. Détails dans [les tâches du 22 décembre](archives/taches-2026-12-22.md).
- Sketch 17 (contraste élevé avec motifs) : pas décidé.
- Youssef doit changer le mot de passe de son VPS.
