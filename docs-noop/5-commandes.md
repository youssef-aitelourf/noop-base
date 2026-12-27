# Commandes

`noop-base` et `noop-whoop` sont supposés clonés côte à côte.

## Ce que chaque machine sait faire

| Travail | Linux | Mac avec Xcode 26 ou plus |
| --- | --- | --- |
| Serveur : code, tests, déploiement | Oui | Oui |
| Écrire du Swift | Oui, sans pouvoir le construire | Oui |
| Construire l'app iPhone | Par GitHub Actions | Oui |
| Simulateur, captures, Maestro | Non | Oui |
| Autorisation Apple Santé | Non | Oui, avec le compte Apple de SideStore |

Tout se fait sur le Mac de Youssef (16 Go de mémoire, Xcode 27.3).

## App (`noop-base`, sur Mac)

Une fois :

```bash
brew install xcodegen openjdk@17 mobile-dev-inc/tap/maestro uv
cp Config/BundleIdSecrets.example.xcconfig Config/BundleIdSecrets.xcconfig
```

Dans ce fichier, ignoré par Git, mettre `BUNDLE_ID_PREFIX = com.youssefaitelourf.essai` et `NOOP_SERVER =` suivi du nom du serveur, sans `https://`. Les scripts de test attendent ce préfixe.

```bash
swift test --package-path Packages/NoopCloud
```

```bash
swift test --package-path Packages/NoopCore
```

```bash
swift test --package-path Packages/StrandImport
```

```bash
Tests-E2E/build.sh
```

```bash
Tests-E2E/run.sh
```

```bash
NOOP_SERVER_DIR="$PWD/../noop-whoop/server" Tests-E2E/accounts.sh
```

- `DARK=1` devant `accounts.sh` joue les parcours en sombre. `KEEP=1` laisse le simulateur allumé.
- Les parcours utilisent leur propre simulateur, « Noop Essai », et un serveur local avec des comptes inventés.
- Les captures vont dans `build/`, qui n'est pas dans Git.
- `Tests-E2E/nutrition.sh` et `coach.sh` se lancent comme `accounts.sh`, après `build.sh`. La nutrition demande aussi `FOODS_PATH="$PWD/../noop-whoop/server/build/foods.db"`.
- Les tests `StrandTests` tournent sur Mac, et se bloquent si le dépôt est dans Documents, à cause d'une autorisation macOS. Les lancer depuis une copie hors de Documents (ci-dessous). Un test entouré de `#if os(iOS)` n'y est jamais lancé.

```bash
Tests-E2E/strand-tests.sh
```

- Ce script fait la copie, sans les fichiers ignorés par Git, et lance tout `StrandTests` en anglais : en français, environ 90 vérifications de NOOP échouent pour rien. En anglais, `AppLanguageTests` échoue à cause de cette option : c'est normal. Ajouter `NutritionCoachLocalizationTests` pour une seule classe.
- Dans cette copie, l'app n'ouvre pas le Bluetooth. **Ne pas lancer `xcodebuild test` sur `Strand` sans ce script** : macOS redemanderait l'accès à Youssef après chaque construction.
- Avec `gh`, toujours ajouter `--repo youssef-aitelourf/noop-base` : sinon il prend le projet d'origine, `ryanbr/noop`.
- Les autres contrôles de NOOP sont dans son `AGENTS.md`, section « Build, test & CI ».

## App, par GitHub Actions

```bash
gh workflow run app-build.yml --repo youssef-aitelourf/noop-base --ref NOM_DE_LA_BRANCHE
```

Sur `noop-base`, seuls `app-build` et `swift-packages` sont actifs. Les autres automatismes de NOOP sont coupés, dont celui qui supprime les vieilles branches. **Le dépôt est privé : les minutes de Mac y sont limitées et comptent dix fois.** Les utiliser pour vérifier un lot, pas chaque commit. Ce passage par GitHub n'a pas encore été essayé.

## Serveur (`noop-whoop/server`)

```bash
uv run --no-project --python 3.12 --with-requirements requirements-dev.txt pytest -q
```

```bash
./scripts/dev.sh
```

Le deuxième lance un serveur local sur le port 8765, avec un compte de test. Il lui faut `server/build/foods.db`.

### Déployer

**Rien à déployer pour l'instant.** Le serveur en ligne est Noop 1 : ne pas y toucher. `deploy.sh` vise `/opt/noop`, donc Noop 1. Sur `main`, il refuse sans confirmation ; **sur `feat/comptes-invitation`, il n'a pas cette protection : ne pas le lancer.**

Le serveur Noop 2 aura son propre dossier et son propre script, à écrire avec l'accord de Youssef. Après son premier déploiement, `python -m app.admin make-owner --email ADRESSE_DE_YOUSSEF` dans son conteneur donne à Youssef le rôle de propriétaire.

Sauvegardes, restauration et lecture de l'historique du coach : `noop-whoop/server/README.md`.

## App actuelle (`noop-whoop`)

- `swift test --package-path Packages/NoopCore`, `./scripts/build-ipa.sh`, `maestro/run.sh`.
- `build-ipa.sh` supprime le dossier `build/` de la racine, pas `server/build/`.
- Une fusion dans `main` publie toute seule dans SideStore.
- **C'est Noop 1 : ne plus la modifier.** Une correction urgente se fait seulement si Youssef la demande.

## Apple Santé avec SideStore

Une seule fois, sur un Mac connecté dans Xcode au même compte Apple que SideStore : `noop-whoop/scripts/enable-healthkit.sh`. Puis **mettre à jour** l'app dans SideStore, pas seulement la rafraîchir. Explications dans `noop-whoop/docs/healthkit-sidestore.md`.

Le script vise l'app actuelle. Pour la version d'essai, il faut l'adapter à son identifiant et y ajouter la lecture en arrière-plan : pas encore fait.

## Reprendre une nouvelle version de NOOP

```bash
git remote add upstream https://github.com/ryanbr/noop.git
git fetch upstream --tags
```

Puis fusionner le tag choisi sur une branche neuve, seulement si Youssef le demande, et rejouer tous les tests. Ne jamais pousser vers `upstream`.
