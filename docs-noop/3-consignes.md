# Consignes de Youssef

Tout ce que Youssef a demandé et qui reste valable, rangé par sujet. Quand il change d'avis, corriger ce fichier.

## Travailler avec lui

- Répondre en français simple, avec « tu », sans jargon. Répondre dans la langue de son dernier message s'il écrit en anglais.
- Dire ce qui va être touché **avant** de modifier quoi que ce soit.
- **Croquis d'abord** pour tout nouvel écran, puis un plan, puis son accord, puis le code.
- Un croquis demandé doit lui être montré : une image, pas une description.
- Quand il donne ses critiques petit à petit, les noter sans rien coder. Il dit quand lancer.
- Une branche neuve à chaque lot, en lui disant laquelle.
- Envoyer de vraies captures de l'app, avec des données de test.
- Il est très exigeant sur l'expérience : symétrie, espacements, alignements, lisibilité.
- Dire clairement ce qui n'est pas testé ou pas fait.
- Après une correction, retester seulement ce qui a été corrigé.
- **À la fin de l'étape 3, s'arrêter et faire le point avec lui.**
- Réponses courtes. Pas de longs messages qu'il n'a pas demandés.
- Bien documenter : un autre agent doit pouvoir reprendre avec les fichiers seuls.

## Accords

| Action | Règle |
| --- | --- |
| Coder un plan validé | Pas d'autre accord à demander |
| Pousser une branche | Autorisé le 26 décembre pour la reprise |
| Toucher à Noop 1 (app, API, base, serveur) | **Non.** Seulement s'il le demande lui-même |
| Fusionner dans `main`, publier dans SideStore, déployer le serveur | Demander. Une fois l'accord donné, tout faire jusqu'au bout |
| Caddy, opération destructive sur le serveur | Toujours demander |
| Message public, par exemple à SideStore | Toujours demander |

Une règle plus ancienne disait de fusionner et déployer seul quand la CI est verte. Depuis, Youssef valide chaque sortie. En cas de doute, demander.

**L'app et le serveur sortent ensemble.** Si la nouvelle app a besoin d'une nouvelle route, le serveur compatible est déployé juste avant. Le produit doit rester entièrement utilisable.

## Rôles des modèles

Avec Claude, l'organisation était : le modèle le plus fort organise et relit, un modèle moyen code, un petit modèle teste dans le simulateur. À garder avec Antigravity si plusieurs modèles sont disponibles. Pas de sous-agents pour une petite tâche. Deux agents ne modifient jamais le même fichier.

## L'app

- **Une seule app iPhone.** SideStore limite le nombre d'apps.
- iPhone 17 Pro, portrait. Français et anglais, au choix dans l'app.
- **Aucune donnée inventée.** Pas de mode avec données synthétiques. Une donnée absente est dite absente, comme Google Health sans bracelet.
- L'accueil ne doit pas noyer d'informations : l'essentiel, puis le détail au toucher.
- L'accueil se compose librement : ajouter, retirer, déplacer, agrandir chaque carte.
- Journal en option, désactivé par défaut.
- Réglages cachés au fond d'un menu : il n'y touche presque jamais.
- Graphiques sur semaine, mois, 3 mois, 6 mois et un an, avec glissement d'une période à l'autre. Un jour se touche et montre son détail.
- « Revenir à aujourd'hui » sur chaque page qui change de jour.

## Design

- Cartes teintées par famille : petit-déjeuner orange, déjeuner vert, dîner bleu nuit, collations prune, activité bleu, sommeil violet, récupération vert, poids brun. La couleur n'est jamais la seule information.
- Actions en noir ou blanc selon le thème. Rouge réservé aux suppressions et à une récupération basse.
- Deux tailles de carte : la petite est **vraiment carrée**, avec un chiffre et 3 jours au plus ; la grande montre 7 jours et le détail.
- Un seul bouton +, rond, au milieu de la barre, incrusté dans un arc **parfaitement symétrique**. Il ouvre : Chercher, Scanner, Décrire, Activité, Coach.
- Haut des pages **opaque**, pas transparent.
- Coach avec un vrai logo, pas des étoiles.
- Barres de macros empilées ; carte de résumé Nutrition compacte et toujours visible en descendant, cachée quand un menu s'ouvre.
- Chiffres sobres. Trois styles au choix, avec un bon espacement.
- Quatre apparences : clair, sombre, système, contraste élevé. Le sombre est gris foncé, pas noir pur. Le contraste élevé n'a pas de couleurs agressives.
- Pas de contours durs. Séparer par la couleur de fond.
- Coins concentriques, zones à toucher de 44 points au moins, espaces de 16 à 24 points.
- Panneaux en bas de l'écran plutôt que fenêtres au centre.
- Léger retour visuel à l'appui, animations souples, squelettes au chargement, états vides avec une action claire.
- Chiffres à largeur fixe.
- Toucher hors d'un champ ferme le clavier. Le clavier ne cache jamais le micro ni le bouton d'envoi.
- Avant de finir : assez d'air ? icônes alignées et de même trait ? sombre aussi soigné que clair ? très grand texte lisible ?

Références de Youssef : Cronometer, MyFitnessPal, l'app WHOOP, Google Health, Apple Santé.

Croquis validés : [bouton +](croquis/bouton-plus.png), [check-in et cartes](croquis/check-in-et-cartes.png), [menus et cartes](croquis/jalon-6-menus-et-cartes.png), [comptes](croquis/comptes.html). Les six planches numérotées datent du 23 décembre : les sketchs 03, 06, 08, 09, 13, 14, 15 et 16 ont été choisis.

## Nutrition

- Tout en grammes ou millilitres. Protéines, glucides nets, lipides.
- Bases : Ciqual et Open Food Facts France. **Les valeurs viennent toujours de la base, jamais de l'IA.**
- Quatre repas : petit-déjeuner, déjeuner, dîner, collations. Chacun a son +, qui ajoute directement dans ce repas.
- Un repas décrit par écrit ou à la voix devient une liste. Il accepte, corrige ou refuse.
- Code-barres, photo d'étiquette, produit personnel.
- Viande pesée crue par défaut.
- Ne pas mal arrondir les calories.
- Pas d'heure de repas. L'heure d'ajout peut rester.
- Objectif en macros ; les calories suivent en direct (protéines et glucides 4 kcal/g, lipides 9). Modifiable par lui et par le coach.
- Les macros se voient sur chaque repas, dans la recherche et dans les propositions.
- Premier lancement : profil et objectifs.

## Calories dépensées et santé

- Calcul fait par nous : poids, taille, âge, sexe, pas, séances. Question sur le mode de vie, et calibrage avec l'évolution du poids.
- D'Apple Santé : pas, poids, sommeil, séances. **Jamais les calories d'Apple.**
- Le bracelet passe en premier quand il est porté, l'iPhone prend le relais sinon.
- Ajouter, modifier et supprimer une séance ; carte des séances et historique.
- Apple Santé doit marcher avec SideStore : voir [5-commandes.md](5-commandes.md). C'est un sujet sur lequel il a dû insister trois fois.

## Coach

- Il voit toutes les données et peut proposer tout ce que l'app sait modifier.
- **Rien ne change sans son accord** : Accepter, Modifier, Refuser.
- Réponses courtes et visuelles : tableaux, graphiques, chiffres. Pas de blocs de texte.
- Il répond dans la langue du message.
- La conversation se vide chaque jour. Les anciens messages reviennent à la demande.
- Tout est gardé dans un historique : messages, propositions, réponses, anciennes valeurs, sur l'iPhone et le serveur.
- **Check-in naturel** : au réveil, après un repas, après une séance, à l'objectif de pas, le soir. Pas d'heure fixe, pas de notification.
- Analyses IA après une nuit et une séance, seulement s'il y a du nouveau.
- Dictée à la voix. Modèle demandé pour la voix : Gemini 3.8 Flash. Pour les repas : DeepSeek V4.1 Flash du 14 décembre. Les deux passent par OpenRouter.

## Comptes et serveur

- **Deux serveurs séparés : Noop 1, à ne pas toucher, et Noop 2 pour la nouvelle app.**
- **Toutes les données du bracelet sont gardées, brutes ou non**, pour pouvoir les importer plus tard.
- À la déconnexion, les repas, poids et séances du compte restent sur l'iPhone, cachés aux autres comptes. Ils partent seulement quand le compte est supprimé.
- Tout sur son VPS, dans Docker. Le serveur garde la clé OpenRouter et choisit les modèles.
- Comptes sur invitation. **Son compte et ses données doivent être conservés**, surtout la nutrition.
- Il tape lui-même son mot de passe.

## Sécurité

- `noop-whoop` est public : ni secret, ni adresse du serveur, ni e-mail, ni donnée de santé, ni base d'aliments. Exemple à utiliser : `noop.example.com`.
- `noop-base` est privé, mais les mêmes règles s'y appliquent.
- Clés et jetons dans le trousseau de l'iPhone, jamais dans le code, les réglages ou l'IPA.
- Ne jamais demander, écrire ni garder un mot de passe de Youssef.
- Tests avec des données inventées seulement.
- Ne jamais noter dans un journal les trames brutes du bracelet, son numéro de série ou ses clés.
- Ajouter les fichiers un par un. Jamais `git add -A`, de push forcé ni de réécriture de l'historique.
- Ne jamais supprimer `server/build/`.
- Un nouveau champ enregistré est toujours optionnel, sinon les anciennes données sont perdues.

## Tests

- Unitaires et Maestro pour l'instant. Les essais sur iPhone viennent plus tard, quand il le dit.
- Une seule construction Xcode à la fois. Pas de Maestro pendant une construction.
- Éteindre le simulateur après les tests.
