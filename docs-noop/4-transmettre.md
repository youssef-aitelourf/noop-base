# Ce qu'il faut transmettre

## 1. Préparer le Mac distant

Youssef a choisi un Mac. Il peut tout faire : serveur, app, simulateur et Maestro.

1. Installer **Xcode 26** ou plus récent, l'ouvrir une fois, accepter sa licence et installer un simulateur iOS avec l'iPhone 17 Pro.
2. Installer [Homebrew](https://brew.sh), puis les outils :

```bash
brew install gh xcodegen openjdk@17 uv mobile-dev-inc/tap/maestro
```

3. Installer Grok Build :

```bash
curl -fsSL https://x.ai/cli/unified/install.sh | bash
```

4. Cloner les dépôts **hors de Documents et du Bureau**, par exemple dans `~/noop` : macOS y bloque certains tests.
5. Prévoir 16 Go de mémoire au moins, et une seule construction à la fois.

## 2. Donner accès au code

| Quoi | Comment |
| --- | --- |
| Compte Grok | `grok login --device-auth`, tu valides depuis ton téléphone |
| GitHub | `gh auth login`, avec accès à `noop-base` (privé) et `noop-whoop` |

```bash
gh repo clone youssef-aitelourf/noop-base -- -b feat/comptes
```

```bash
gh repo clone youssef-aitelourf/noop-whoop -- -b feat/comptes-invitation
```

Ces commandes prennent directement les bonnes branches. La documentation n'est pas encore sur `main`.

## 3. Ce qui n'est pas dans GitHub

À copier toi-même, par une connexion sûre, **jamais dans la conversation avec Grok**.

| Quoi | Où c'est aujourd'hui | Quand il le faut |
| --- | --- | --- |
| Nom de ton serveur | Réglages de l'app actuelle | App avec le vrai serveur : `Config/BundleIdSecrets.xcconfig` |
| Base d'aliments, 206 Mo | `noop-whoop/server/build/foods.db` | Étape 2, pour les tests en local |
| Sources des aliments | `server/build/ciqual2025/` et `off-fr.parquet` | Seulement pour refaire la base |
| Clé OpenRouter | `noop-whoop/.env` | Essayer les repas décrits et le coach en local. Mieux : une clé à part, avec une petite limite de dépense |
| Accès au VPS | Clé SSH de ce Mac | Déployer. Créer une **nouvelle** clé sur l'autre machine et l'ajouter au VPS, avec l'alias `contabo-user` dans `~/.ssh/config` |
| E-mail de ton compte Noop | Toi | Une fois, pour la commande `make-owner` |

`scp`, depuis ce Mac, pour la base d'aliments (remplacer `MACHINE`) :

```bash
scp ~/Documents/Projets/noop-whoop/server/build/foods.db MACHINE:noop/noop-whoop/server/build/
```

Créer d'abord le dossier `~/noop/noop-whoop/server/build` sur l'autre machine.

## 4. Ce qu'il ne faut pas transmettre

- Le mot de passe de ton VPS et celui de ton compte Noop.
- `~/.config/noop/age.key`, qui ouvre les sauvegardes. Garde-la sur ce Mac et fais-en une copie sûre. Elle ne sert qu'à restaurer.
- Ton compte Apple, sauf pour l'étape Apple Santé, que tu fais toi-même sur ton Mac actuel.
- Tes vraies données de santé.

Le mot de passe de ton VPS a été écrit dans une ancienne conversation : change-le.

## 5. Vérifier

Dans `noop-base` :

```bash
grok inspect
```

`AGENTS.md` doit apparaître. Puis coller le premier message.

## 6. Le premier message

```text
Tu reprends le projet Noop. Les dépôts noop-base et noop-whoop sont clonés côte à côte.

1. Lis noop-base/AGENTS.md, puis docs-noop/LISEZ-MOI.md, 1-etat.md, 2-plan.md, 3-consignes.md et 5-commandes.md. Lis aussi noop-whoop/AGENTS.md.
2. Dis-moi ce que cette machine peut construire et tester, et ce qui manque.
3. Lance les tests possibles ici, sans rien modifier.
4. Prépare l'étape 2, la nutrition : crée la branche feat/nutrition depuis feat/comptes, montre-moi les croquis et le plan, puis attends mon accord avant de coder.

Réponds en français simple, avec « tu ». Ne fusionne, ne publie et ne déploie rien sans mon accord. À la fin de l'étape 2, arrête-toi : on décide ensemble de la suite.
```

## 7. À décider

| Question | Avant |
| --- | --- |
| Mettre les comptes en ligne | L'essai de l'app avec ton vrai compte |
| Qui paie l'IA du coach | L'étape 3 |
| Copier les mesures brutes du bracelet | L'étape 4 |
| Les onglets de la barre | L'étape 6 |
