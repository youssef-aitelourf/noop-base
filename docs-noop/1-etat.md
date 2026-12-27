# État du projet au 26 décembre 2026

## En bref

- **L'app actuelle est en service** : version 0.1.70 dans SideStore, avec son serveur en ligne. Elle reste en place jusqu'à l'étape 7.
- **La nouvelle app part de NOOP 12** (`ryanbr/noop`, v12.0.0). Les étapes 0 et 1 sont codées et testées sur Mac.
- **Les comptes ne sont pas en ligne** : le serveur du VPS tourne encore avec l'ancienne version.
- **Rien n'a été testé sur un vrai iPhone** pour la nouvelle app, **ni avec un vrai bracelet** pour les deux.

## Où est le code

| Quoi | Dépôt | Branche |
| --- | --- | --- |
| App actuelle, publiée | `noop-whoop` | `main` |
| Serveur avec les comptes (étape 1) | `noop-whoop` | `feat/comptes-invitation`, pas fusionnée, pas déployée |
| Base de la nouvelle app (étape 0) | `noop-base` | `main` |
| Nouvelle app avec les comptes (étape 1) | `noop-base` | `feat/comptes`, pas fusionnée |

Les autres branches de `noop-whoop` sont d'anciens travaux déjà repris dans `main`. Ne pas repartir d'elles.

## Étape 0 : la base NOOP, faite

- NOOP se construit pour le simulateur et pour l'iPhone, avec ses widgets, sans l'app de montre.
- L'app d'essai a son propre identifiant et s'installe à côté de l'app actuelle.
- Pas, poids, pouls au repos, sommeil et séances d'Apple Santé sont lus avec les bonnes valeurs sur 7 jours. Une deuxième synchronisation ne crée pas de doublon.
- Tests de NOOP : 6 613 lancés, 6 échecs dus à la langue du Mac ou aux tests eux-mêmes.
- **Pas fait** : l'essai sur iPhone avec SideStore (Apple Santé, widgets, rafraîchissement). Youssef l'a repoussé.

## Étape 1 : les comptes, codée et testée

**Serveur** (`noop-whoop/server`)

| Pour qui | Routes |
| --- | --- |
| Public | `POST /v1/auth/login`, `register`, `recover`, `logout` |
| Son compte | `GET /v1/account` ; `POST /v1/account/password`, `recovery-code`, `delete` ; `DELETE /v1/account/devices/{id}` |
| Propriétaire | `GET` et `POST /v1/invitations`, `DELETE /v1/invitations/{code}`, `GET /v1/people`, `POST /v1/people/{id}/disable`, `enable`, `recovery-code` |

- Une invitation sert à une personne et expire après 7 jours.
- Le code de secours s'affiche une seule fois ; le serveur n'en garde qu'une empreinte. L'utiliser change le mot de passe, déconnecte les autres appareils et crée un nouveau code.
- Mot de passe : 12 caractères au moins. C'est le seul écart avec les croquis.
- Supprimer un compte efface ses données tout de suite. Elles restent dans les sauvegardes chiffrées 14 jours au plus.

**App** (`noop-base`)

- `Packages/NoopCloud` : appels au serveur, jeton dans le trousseau.
- `StrandiOS/Account` : écrans de connexion, inscription, secours, compte et invitations. On y accède par « Plus » puis « Mon compte ».
- « Continuer sans compte » laisse NOOP utilisable seul.
- L'adresse du serveur vient de `NOOP_SERVER`, dans un fichier ignoré par Git. Vide, l'app la demande.
- Les écrans sont dans le style de NOOP. Notre style arrive à l'étape 6.

Captures : [clair](croquis/comptes-resultat-clair.png), [sombre](croquis/comptes-resultat-sombre.png), [final](croquis/comptes-resultat-final.png).

**Vérifié**

| Vérification | Résultat |
| --- | --- |
| Tests du serveur | 359 réussis, 1 ignoré |
| Tests de `NoopCloud` | 6 réussis |
| Parcours Maestro des comptes (4) | Réussis, chacun au moins une fois sur la version finale |
| Parcours Maestro de l'étape 0 (5) | Réussis |
| Construction iPhone, version finale | Réussie |
| Outils Python de NOOP | 120 réussis |

**Pas vérifié** : les tests de l'app Mac de NOOP (`StrandTests`) depuis l'ajout des comptes, le parcours « sécurité » en thème clair, un vrai iPhone, le vrai serveur.

**Reste pour finir l'étape 1**, avec l'accord de Youssef :

1. Fusionner `feat/comptes-invitation` dans `main` de `noop-whoop`. Cela publie aussi une nouvelle version de l'app actuelle dans SideStore.
2. Déployer le serveur, puis lancer `make-owner` pour le compte de Youssef (voir [5-commandes.md](5-commandes.md)).
3. Vérifier que le compte existant se connecte et que toutes ses données sont là.
4. Fusionner `feat/comptes` dans `main` de `noop-base`.

## Étape 3 : le coach, prêt pour revue (`cursor/feat-coach-m1-2782` → `feat/comptes`)

- UI Noop Coach (fil, markdown/cartes, dictation, réglages **Coach du serveur** vs **clé personnelle** Keychain).
- Cartes proposition **Accepter / Modifier / Refuser** (8 types) ; historique par compte + reset journalier.
- Sur iPhone, **six onglets ne tiennent pas dans la barre** : le Coach est dans **Plus → Coach** (onglet dédié conservé quand la barre a la place).
- Maestro `Tests-E2E/coach.sh` : **3/3** ; nutrition **6/6** ; comptes **3/4** (échec intermittent `1-inscription` à rejouer).
- Unités : `NoopCore` **220+** (revue PR #2, lots A–B : pont journal, caféine, charge/stress, dette) ; `NoopCloud` **6**.
- **Revue PR #2 (lot A, fait sur la branche)** : consentement coach avant envoi ; clé Custom sans fuite OpenAI ; poids/séances conservés à la déconnexion (effacés seulement à la suppression du compte) ; transcript coach supprimé avec le compte ; pas de 0 inventés côté coach ; swipe d’onglets sans page vide.
- **Revue PR #2 (lot B, fait sur la branche)** : carte repas acceptée après ajout ; mémoire coach persistée ; anciens messages affichés sans entrer dans l’historique live ; dette/séances/entraînements/charge dans le prompt ; éditeur de cartes (séances, aliments, journal) ; journal NOOP ↔ habitudes ; caféine à l’heure du message ; brief matinal via serveur dans le fil ; tendances en graphiques.
- **Revue PR #2 (lot B, correctifs post-`0c2a892`)** : jour caféine en fuseau local ; un seul brief dans le fil ; séances WHOOP sans champs inventés ; dette comme l’écran Sommeil ; `NoopNutritionAppState` dans la feuille éditeur de séance.
- **Revue PR #2 (lot C, fait sur la branche)** : nuits Apple Santé coupées (clés et temps au lit) ; nuits sans stades sans JSON 0 min ; nutrition/coach via `Nutrition.xcstrings` / `Coach.xcstrings` (`sourceLanguage` fr, anglais réel, chaînes format `%@` / `%lld`) ; rechargement activité à l’activation **et** quand les données protégées redeviennent disponibles ; page Compte = `AccountView` (sans export factice) ; `coachReply` serveur entièrement dans `AccountStore.perform` ; test catalogue EN ≠ clé FR.
- Captures : `/opt/cursor/artifacts/noop-step3-screenshots/coach-*.png`.

**Point d'arrêt** : pas d'étape 4 (sync), pas de merge, pas SideStore/VPS.

## Étape 2 : la nutrition, sur `feat/comptes`

- `Packages/NoopCore` réduit (nutrition, dépense, coach) + `NoopCloud` unifié ; écrans sous `StrandiOS/Nutrition/`.
- Onglet Nutrition, cartes Repas / Macros sur Aujourd'hui, dépense branchée sur le dépôt NOOP (`RepositoryNutritionHost`).
- Écriture Apple Santé nutrition : **désactivée par défaut** (étape 7).
- Permissions : micro, caméra et reconnaissance vocale déclarées dans `project.yml`.

**Vérifié (simulateur, 26 déc. 2026)**

| Vérification | Résultat |
| --- | --- |
| `swift test` `NoopCore` | 200 réussis |
| `swift test` `NoopCloud` | 6 réussis |
| `swift test` `StrandImport` | 200 réussis |
| Totaux sur 7 jours (fixture partagée) | `NutritionSevenDayTotalsTests` |
| Maestro comptes (4) | 4/4 sur la branche |
| Maestro nutrition (`Tests-E2E/nutrition.sh`, base 838k + serveur local) | 6/6 (sans compte, recherche, code-barres, phrase, CRUD/annulation, isolation 2 comptes) |
| Maestro nutrition après la revue d'isolation | 6/6 (26 déc. 2026, après vidage mémoire et rejet des réponses tardives) |
| Maestro comptes + nutrition sur la même branche | 4/4 + 6/6 (26 déc. 2026) |
| Construction iOS staging (`Tests-E2E/build.sh`) | Réussie |
| Captures simulateur nutrition (FR clair/sombre, grand texte, EN clair) | `/opt/cursor/artifacts/noop-step2-screenshots/nutrition-*.png` |

**Pas fini / pas vérifié**

- Captures **Aujourd'hui** (cartes Repas/Macros) dans la même grille : l’onglet Nutrition est couvert ; Aujourd’hui demande un réglage Maestro (barre d’onglets réduite après scroll).
- `StrandTests` macOS : `SleepCarriedStampTests` et `SkinTempAbsoluteDisplayTests` échouaient déjà sur `origin/feat/comptes` (fuseau UTC sur les clés `yyyy-MM-dd`) — corrigés sur cette branche (parse en zone locale, parité Kotlin).
- iPhone réel, caméra / micro.

## Les données en ligne

Le serveur garde un compte, avec les aliments notés, objectifs, aliments personnels, profil, lignes du coach, poids et séances. Un test automatique prouve que la mise à jour des comptes garde tout. Une sauvegarde chiffrée part chaque nuit, 14 sont gardées.

L'app actuelle copie ses données vers le serveur. **La nouvelle app ne copie encore rien** : c'est l'étape 4.

## Défauts connus

| Défaut | Quand le corriger |
| --- | --- |
| Page Sommeil de NOOP vide quand le sommeil vient seulement d'Apple Santé | Étape 2 |
| Sommeil d'avant minuit compté la veille (lu dans le code, à prouver par un test) | Étape 2 |
| Traduction française incomplète, « vous » au lieu de « tu » | Étape 6 |
| D'autres langues disent encore qu'il n'y a pas de cloud | Étape 6 |
| L'audit de traduction de NOOP signale 21 lignes : nos textes sont dans leur propre fichier `Account.xcstrings` | Attendu |
| iOS propose d'enregistrer le mot de passe même après une connexion ratée | Étape 6, à revoir |
| Un écran noir vu une fois au premier lancement de l'app actuelle, au simulateur | À surveiller |

## Le bracelet

Attendu le lundi 28 ou le mardi 29 décembre 2026.

Dans l'app actuelle, six défauts ont été corrigés dans la 0.1.68 par comparaison avec NOOP 12 : réponses lues au mauvais endroit, mesures inconnues perdues, heure jamais réglée, mémoire lue trop rarement, appairage refusé non signalé, températures inventées. La 0.1.70 a retiré la VFC estimée. Rien n'a servi sur un vrai bracelet.

Dans la nouvelle app, c'est la liaison de NOOP qui sert. Nos corrections n'ont pas à y être reportées.

À savoir : un bracelet qui enregistre en version 25 ne donne pas le pouls dans sa mémoire. Il faut alors le pouls en direct la nuit.
