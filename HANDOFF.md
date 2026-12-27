# Reprise du projet Noop

> **En pause depuis le 27 décembre 2026 au soir.** Le travail en cours est décrit dans `../PLAN.md`, à la racine du dossier `Noop`. Cette liste reprendra après, avec les notes de Youssef.

Vérifié par Claude le 27 décembre 2026 au soir, dans le code et par des tests. Ce fichier dit **où on en est et quoi faire maintenant**. L'état complet est dans [docs-noop/1-etat.md](docs-noop/1-etat.md).

## En deux lignes

La nutrition est finie et fusionnée dans `feat/comptes`. Le coach est codé sur `cursor/feat-coach-m1-2782` ([PR 2](https://github.com/youssef-aitelourf/noop-base/pull/2), ouverte). Il reste des corrections de la revue, puis les tests de bout en bout. **Ne pas fusionner, ne pas commencer l'étape 4.**

## Où est le travail

| Quoi | Où |
| --- | --- |
| Branche de travail | `cursor/feat-coach-m1-2782`, à continuer. Pas de nouvelle PR |
| Code relu ici | `970e8d2d`, poussé, plus 8 fichiers **pas encore enregistrés** dans Git |
| La revue en 22 points | [commentaire de la PR 2](https://github.com/youssef-aitelourf/noop-base/pull/2#issuecomment-8124239871) |
| Serveur avec les comptes | `../noop-whoop`, branche `feat/comptes-invitation`, jamais déployée |

Les 8 fichiers sont les dernières traductions du lot C, laissées par Grok : `git diff` les montre. Résultat de leur test : voir « Vérifié » plus bas.

## Ce que Grok annonçait, et ce que la vérification a trouvé

| Lot | Annoncé | Constaté |
| --- | --- | --- |
| A, points 1 à 6 | Fini | 3 et 6 corrects à la lecture. **1, 4 et 5 : voir ci-dessous.** 2 correct à la lecture |
| B, points 7 à 15 | Fini | Présent dans le code. Seuls 7, 8, 9, 12, 13 et 14 ont été relus en détail. Aucun n'a été essayé dans l'app |
| C, points 16 à 21 | Presque fini | **16 a cassé deux tests de sommeil.** 17, 19 et 21 corrects à la lecture. 18 attend les 8 fichiers, dont le test passe. 20 laisse un écran mort |
| D, point 22 | Pas commencé | Confirmé |

## À faire, dans cet ordre

### 1. Corriger les défauts trouvés

- [ ] **Sommeil : le temps éveillé après le dernier sommeil disparaît** [test en échec]. `Packages/StrandImport/Sources/StrandImport/AppleHealthSleep.swift`, `session(from:)`. `sessionEnd` s'arrête à la fin du dernier sommeil, donc « éveillé » et « au lit » qui suivent sont coupés à 0. Attendu 5 et 10 min, obtenu 0 et 0. Le test `AppleHealthAggregatorTests.testSleepStageMinuteSums` est celui de NOOP : corriger le code, pas le test. Les deux cas du point 16 doivent rester justes.
- [ ] **Sommeil : l'efficacité affiche 100 % au lieu de 96 %** [test en échec]. Même fichier : la nuit commence maintenant au premier sommeil, donc le temps au lit avant de s'endormir ne compte plus. Le calcul est dans `AppleHealthImport.sleepSessions`. Test : `AppleHealthImportSleepTests.testEfficiencyUsesNightSpanNotOverlappingInBedMinutes`.
- [ ] **La conversation du coach revient après la suppression du compte** [lu]. `AccountStore.delete` efface les fichiers, puis `forget()` signale un changement de compte. `NoopCoachRuntime.observeAccountChanges` appelle alors `persistTranscript(accountKey: last)`, qui réécrit la conversation encore en mémoire. Vider la mémoire du coach avant, ou ne pas enregistrer pour un compte supprimé. Écrire le test : supprimer le compte, puis vérifier que le fichier n'existe plus.
- [ ] **La mémoire du coach part même sans accord** [lu]. `NoopCoachRuntime.send` : quand `dataConsent` est coupé, `athleteMemory: coachMemory` est quand même envoyé. Cette mémoire peut contenir une blessure. Envoyer une liste vide.
- [ ] **Le texte de suppression du compte est faux** [lu]. `StrandiOS/Account/AccountView.swift`, message de `deletion` : « What is on this phone stays on it. » Or les repas, poids, séances et messages du coach de ce compte sont effacés du téléphone. Le texte de déconnexion, lui, est juste.
- [ ] **Un écran mort dit le contraire** [lu]. `NoopConnectedAccount.swift` n'est plus appelé nulle part. Son message de déconnexion, traduit dans les 8 fichiers, dit que les poids et séances sont effacés : c'est faux depuis le point 3. Supprimer cet écran et ses textes.
- [ ] **Deux tests ne prouvent rien** [lu]. `StrandTests/AccountStorePerformTests.swift` est réservé à iOS, alors que `StrandTests` tourne sur Mac : il n'est jamais lancé. `CoachMilestone1Tests` teste `NoopNutritionAppStateAccountKey`, une copie de la fonction qui ne lui ressemble plus : la vraie garde la clé quand la session expire.

### 2. Enregistrer les 8 fichiers de traduction

Relire `git diff`, enlever ce qui concerne l'écran mort, relancer `NutritionCoachLocalizationTests`, puis faire un commit.

### 3. Lot D : les tests de bout en bout du coach

- [ ] Un faux serveur d'IA qui renvoie des cartes, pour ne dépendre d'aucune clé.
- [ ] Parcours Maestro : envoyer un message, puis accepter, modifier et refuser une carte. Vérifier que la donnée a changé, ou pas.
- [ ] `Tests-E2E/coach/3-two-accounts.yaml` : déconnecter A avant de connecter B, puis vérifier que B ne voit pas les messages de A. Aujourd'hui le parcours ne le vérifie pas.
- [ ] Les scripts `Tests-E2E/capture-step*.sh` écrivent dans `/opt/cursor/artifacts`, qui n'existe pas sur ce Mac. Écrire dans `build/captures/`.
- [ ] Captures : clair, sombre, très grand texte, français, anglais. Les montrer à Youssef.
- [ ] Une seule passe Maestro complète à la fin, coach activé : `accounts.sh`, `nutrition.sh`, `coach.sh`.

### 4. Rendre compte

Répondre aux 22 points dans la PR 2, chacun avec son commit et ce qui a été lancé. Mettre à jour ce fichier et `1-etat.md`. Quand tout est poussé, écrire un commentaire avec la ligne `CORRECTIONS TERMINEES` et prévenir Youssef : il demande la relecture à Claude. La relecture automatique est en pause. Puis **s'arrêter** : on fait le point avec Youssef avant l'étape 4.

## Vérifié le 27 décembre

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

## À ne jamais faire

- **Toucher à Noop 1** : l'app publiée, son serveur, `/opt/noop` sur le VPS. Elle enregistre les données brutes du bracelet, qui n'existent nulle part ailleurs.
- **Lancer `deploy.sh` depuis `feat/comptes-invitation`** : cette branche n'a pas la protection de Noop 1 et remplacerait son serveur.
- Fusionner, publier ou déployer sans l'accord de Youssef.
