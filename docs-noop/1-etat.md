# État du projet au 27 décembre 2026

## En bref

- **Noop 1, l'app actuelle, est en service** : version 0.1.72 dans SideStore, avec son serveur. Depuis le 27 décembre, elle enregistre toutes les données brutes du bracelet et les copie sur le VPS. **On n'y touche plus.** Elle reste en place jusqu'à l'étape 7.
- **Noop 2, la nouvelle app, part de NOOP 12** (`ryanbr/noop`, v12.0.0). Étapes 0, 1 et 2 faites, étape 3 en correction.
- **Noop 2 n'a pas encore de serveur en ligne.** Il aura le sien, séparé de Noop 1.
- **Rien n'a été testé sur un vrai iPhone** pour Noop 2, **ni avec un vrai bracelet** pour les deux.
- Ce qu'il faut faire maintenant : [HANDOFF.md](../HANDOFF.md).

## Où est le code

| Quoi | Dépôt | Branche |
| --- | --- | --- |
| Noop 1 : app et serveur publiés | `noop-whoop` | `main`, étiquette `noop-1`. À ne pas toucher |
| Serveur avec les comptes (étape 1) | `noop-whoop` | `feat/comptes-invitation`, pas fusionnée, pas déployée |
| Base de la nouvelle app (étape 0) | `noop-base` | `main` |
| Nouvelle app : comptes et nutrition (étapes 1 et 2) | `noop-base` | `feat/comptes`, pas fusionnée dans `main` |
| Nouvelle app : coach (étape 3) | `noop-base` | `cursor/feat-coach-m1-2782`, PR 2 ouverte vers `feat/comptes` |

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

**Reste pour finir l'étape 1**, avec l'accord de Youssef. L'ancien plan mettait à jour le serveur en place : **c'est annulé**, ce serveur est Noop 1.

1. Préparer le serveur Noop 2 : son dossier, son conteneur, sa base, son adresse. Plan d'abord.
2. Y mettre le code de `feat/comptes-invitation`, puis lancer `make-owner` pour le compte de Youssef.
3. Y importer une **copie** des données de Noop 1, et vérifier que tout est là.
4. Fusionner `feat/comptes` dans `main` de `noop-base`.

## Étape 3 : le coach, en correction (PR 2)

**Codé**

- Fil du coach, cartes, dictée. Deux modes : coach du serveur, ou clé personnelle dans le trousseau.
- Cartes avec Accepter, Modifier, Refuser. Conversation et mémoire séparées par compte, remise à zéro chaque jour.
- Six onglets ne tiennent pas dans la barre de l'iPhone : le coach est dans **Plus → Coach**.
- Données de NOOP données au coach : récupération, effort, stress, dette de sommeil, séances, journal. Tendances en graphiques.

**Revue du 27 décembre, 22 points** : lots A, B et C codés, avec des défauts trouvés à la vérification. Lot D pas commencé. Détail et liste à faire dans [HANDOFF.md](../HANDOFF.md).

**Vérifié le 27 décembre par Claude**

Sur `970e8d2d` avec les 8 fichiers non enregistrés.

| Vérification | Résultat |
| --- | --- |
| Construction de l'app iPhone (simulateur) | Réussie |
| Tests `NoopCore` | 219 réussis |
| Tests `NoopCloud` | 6 réussis |
| Tests `StrandImport` | 333 lancés, 1 ignoré, **1 test en échec** : `testSleepStageMinuteSums` |
| Tests `StrandTests`, en anglais | 2 273 lancés, 2 ignorés, **1 vrai échec** : `testEfficiencyUsesNightSpanNotOverlappingInBedMinutes`. `AppLanguageTests` échoue aussi, mais seulement à cause de l'option qui force l'anglais |
| Traductions (`NutritionCoachLocalizationTests`) | Réussis |
| Maestro, vrai iPhone, vrai serveur | **Pas lancés** |

**Pas vérifié** : Maestro n'a pas été relancé depuis les corrections. Le dernier passage complet annoncé (13 sur 13) date de `420228b2`, avant elles, et les parcours du coach ouvrent seulement la page et ses réglages. Aucune capture n'est disponible : elles étaient sur la machine en ligne.

**Point d'arrêt** : pas d'étape 4, pas de fusion, pas de publication, pas de déploiement.

## Étape 2 : la nutrition, sur `feat/comptes`

- `Packages/NoopCore` réduit (nutrition, dépense, coach) + `NoopCloud` unifié ; écrans sous `StrandiOS/Nutrition/`.
- Onglet Nutrition, cartes Repas / Macros sur Aujourd'hui, dépense branchée sur le dépôt NOOP (`RepositoryNutritionHost`).
- Écriture Apple Santé nutrition : **désactivée par défaut** (étape 7).
- Permissions : micro, caméra et reconnaissance vocale déclarées dans `project.yml`.

**Annoncé par Grok (simulateur, 26 déc. 2026)**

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
| Captures simulateur nutrition | À refaire : elles étaient sur la machine en ligne, perdues |

**Pas fini / pas vérifié**

- Captures **Aujourd'hui** (cartes Repas/Macros) dans la même grille : l’onglet Nutrition est couvert ; Aujourd’hui demande un réglage Maestro (barre d’onglets réduite après scroll).
- `StrandTests` macOS : `SleepCarriedStampTests` et `SkinTempAbsoluteDisplayTests` échouaient déjà sur `origin/feat/comptes` (fuseau UTC sur les clés `yyyy-MM-dd`) — corrigés sur cette branche (parse en zone locale, parité Kotlin).
- iPhone réel, caméra / micro.

## Les données en ligne

Le serveur garde un compte, avec les aliments notés, objectifs, aliments personnels, profil, lignes du coach, poids et séances. Un test automatique prouve que la mise à jour des comptes garde tout. Une sauvegarde chiffrée part chaque nuit, 14 sont gardées.

Ce serveur est **Noop 1**. Depuis le 27 décembre, il garde aussi les fichiers bruts du bracelet, dans `/opt/noop/data/raw`. Leur format est décrit dans `noop-whoop/docs/raw-format.md`, et `server/scripts/read_raw.py` les relit. Le décodeur de NOOP 12 a relu des paquets d'essai avec les bonnes valeurs.

**La nouvelle app ne copie encore rien** : c'est l'étape 4.

## Défauts connus

| Défaut | Quand le corriger |
| --- | --- |
| Sommeil d'Apple Santé : temps au lit perdu, efficacité à 100 % (deux tests en échec) | Maintenant, voir HANDOFF |
| Conversation du coach réécrite après la suppression du compte | Maintenant, voir HANDOFF |
| Mémoire du coach envoyée sans accord | Maintenant, voir HANDOFF |
| Traduction française incomplète, « vous » au lieu de « tu » | Étape 6 |
| D'autres langues disent encore qu'il n'y a pas de cloud | Étape 6 |
| L'audit de traduction de NOOP signale 21 lignes : nos textes sont dans leur propre fichier `Account.xcstrings` | Attendu |
| iOS propose d'enregistrer le mot de passe même après une connexion ratée | Étape 6, à revoir |
| Un écran noir vu une fois au premier lancement de l'app actuelle, au simulateur | À surveiller |

## Le bracelet

Attendu le lundi 28 décembre 2026. Il sera d'abord relié à **Noop 1**, qui enregistre tout. Un bracelet n'accepte qu'une app à la fois : ne pas le relier à Noop 2 sans l'accord de Youssef, cela couperait l'enregistrement.

Dans l'app actuelle, six défauts ont été corrigés dans la 0.1.68 par comparaison avec NOOP 12 : réponses lues au mauvais endroit, mesures inconnues perdues, heure jamais réglée, mémoire lue trop rarement, appairage refusé non signalé, températures inventées. La 0.1.70 a retiré la VFC estimée. La 0.1.72 enregistre toutes les données brutes. Rien n'a servi sur un vrai bracelet.

Dans la nouvelle app, c'est la liaison de NOOP qui sert. Nos corrections n'ont pas à y être reportées.

À savoir : un bracelet qui enregistre en version 25 ne donne pas le pouls dans sa mémoire. Il faut alors le pouls en direct la nuit.
