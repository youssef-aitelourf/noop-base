# Ce qu'il faut transmettre

## 1. Choisir macOS chez Grok

Le projet se poursuit sur les machines de Grok. **Par défaut, elles sont sous Linux** : là, impossible de construire l'app ou de voir un écran. macOS existe aussi, en version bêta, avec Xcode et le simulateur iPhone. Il faut le choisir.

1. Dans Grok, connecter GitHub et donner accès à `noop-base` et `noop-whoop`.
2. Ouvrir le [tableau de bord Cloud Agents](https://grok.com/dashboard/cloud-agents), puis **New environment**.
3. Choisir **les deux dépôts**, et nommer l'environnement « Noop ».
4. Mettre **Platform** sur **macOS**. Si le réglage n'apparaît pas, mettre d'abord `environment.json location` sur `None`.
5. Choisir **Skip & save**, puis coller le contenu de `Tests-E2E/cloud-setup.sh` dans **Install script**. Il installe les outils, prépare l'identifiant de l'app et reconstruit la base d'aliments.
6. Enregistrer et attendre que le **Build** réussisse.
7. Lancer l'agent sur cet environnement, avec la branche `feat/comptes` pour `noop-base`.

La machine a macOS 26 et Xcode 27.2. Sur le Mac de Youssef, l'app a été construite avec Xcode 27.3. Pour comparer avec GitHub, Xcode 26.6 est aussi installé.

À savoir :

- Une machine macOS vit **7 jours au plus**. Pousser le travail sur GitHub à chaque étape : ce qui n'est pas poussé peut être perdu.
- Le service est en bêta : il peut manquer de place. Il est inclus dans les abonnements qui ont les Cloud Agents, sans supplément pendant la bêta.
- Il ne marche pas avec le mode confidentialité (Privacy Mode) d'une équipe.
- Pas de Docker sur macOS. Le serveur se teste sans Docker ; Docker ne sert que sur le VPS.

Documentation : [macOS chez Grok](https://docs.grok.com/build/agents-window/cloud-agent/macos), [préparer un environnement](https://docs.grok.com/build/agents-window/cloud-agent/setup).

## 2. Les bonnes branches

| Dépôt | Branche |
| --- | --- |
| `noop-base` | `feat/comptes` |
| `noop-whoop` | `feat/comptes-invitation` |

La documentation n'est pas encore sur `main`.

## 3. Les secrets

Rien n'est obligatoire pour commencer la nutrition. Les secrets s'ajoutent dans le tableau de bord de l'environnement, **jamais dans la conversation**.

| Nom | Quand | Remarque |
| --- | --- | --- |
| `OPENROUTER_API_KEY` | Repas décrits et coach en local | Une clé à part, avec une petite limite de dépense |
| `NOOP_SERVER` | App reliée au vrai serveur | Nom du serveur, sans `https://`. Pas utile pour les tests, qui ont leur serveur local |

La base d'aliments n'est pas à copier : elle est reconstruite depuis Ciqual et Open Food Facts.

**Le déploiement reste sur ton Mac actuel.** Ne donne pas l'accès au VPS à une machine en ligne : quand une version est prête, lance le déploiement d'ici, ou demande-le à Claude.

## 4. Ce qu'il ne faut pas transmettre

- Le mot de passe de ton VPS et celui de ton compte Noop.
- `~/.config/noop/age.key`, qui ouvre les sauvegardes. Garde-la sur ton Mac et fais-en une copie sûre. Elle ne sert qu'à restaurer.
- Ton compte Apple, sauf pour l'étape Apple Santé, que tu fais toi-même sur ton Mac.
- Tes vraies données de santé.

Le mot de passe de ton VPS a été écrit dans une ancienne conversation : change-le.

## 5. Vérifier

Le premier message demande à Grok de confirmer qu'il est sous macOS. S'il répond Linux, arrêter et revoir le réglage **Platform**.

## 6. Le premier message

```text
Tu reprends le projet Noop. Les dépôts noop-base et noop-whoop sont clonés côte à côte.

0. Lance sw_vers et xcodebuild -version. Si tu n'es pas sous macOS avec Xcode, arrête-toi et dis-le-moi. Passe noop-base sur la branche feat/comptes et noop-whoop sur feat/comptes-invitation.
1. Lis noop-base/AGENTS.md, puis docs-noop/LISEZ-MOI.md, 1-etat.md, 2-plan.md, 3-consignes.md et 5-commandes.md. Lis aussi noop-whoop/AGENTS.md.
2. Dis-moi ce que cette machine peut construire et tester, et ce qui manque.
3. Lance Tests-E2E/build.sh et les tests, sans rien modifier.
4. Prépare l'étape 2, la nutrition : crée la branche feat/nutrition depuis feat/comptes, montre-moi les croquis et le plan, puis attends mon accord avant de coder.
5. Pousse ta branche sur GitHub à la fin de chaque étape : la machine est temporaire.

Réponds en français simple, avec « tu ». Ne fusionne, ne publie et ne déploie rien sans mon accord. À la fin de l'étape 2, arrête-toi : on décide ensemble de la suite.
```

## 7. À décider

| Question | Avant |
| --- | --- |
| Mettre les comptes en ligne | L'essai de l'app avec ton vrai compte |
| Qui paie l'IA du coach | L'étape 3 |
| Copier les mesures brutes du bracelet | L'étape 4 |
| Les onglets de la barre | L'étape 6 |
