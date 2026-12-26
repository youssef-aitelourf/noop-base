# Noop : documentation et suivi

Dec 26, 2026 · @Youssef AIT ELOURF

## En bref

Noop est une app iPhone de suivi du corps : activité, sommeil, nutrition et coach IA, prête pour le bracelet WHOOP 4.0.

- **Disponible :** version 0.1.70 dans SideStore, sortie le 26 décembre 2026, avec les jalons 1 à 5, tes cinq retours, les corrections du bracelet et les lots A, B et C du jalon 6.
- **Tests :** neuf parcours Maestro rejouent l’app sur le Mac avant chaque sortie.
- **Ensuite :** l’analyse d’une nuit ou d’une séance, puis les graphiques, le Coach et les réglages en couleur.

## Avancement

| Jalon | Contenu | État |
| --- | --- | --- |
| 1 | Nutrition en couleur | Terminé |
| 2 | Quatre pages, coach partout, menu latéral | Terminé |
| 3 | Aliments et propositions en couleur | Terminé |
| 4 | Accueil et Activité en couleur | Terminé |
| 5 | Page Sommeil | Terminé |
| 6 | Insights IA | En cours |
| 7 | Pages de détail et graphiques en couleur | Prévu |
| 8 | Coach, menu et réglages en couleur | Prévu |

## À faire de ton côté

- [x] Essayer le scan d’un code-barres avec l’appareil photo, sur la 0.1.56.
- [x] Essayer la dictée d’un repas dans « Décrire ».
- [x] Regarder les captures des jalons 2 à 5, dans l’onglet Écrans, puis dire oui ou non pour la sortie.
- [ ] Sur la 0.1.62 : dicter au coach après avoir commencé à écrire.
- [ ] Sur la 0.1.62 : ajouter un aliment avec Scanner et avec Décrire depuis le + d’un repas.
- [ ] Sur la 0.1.64 : écrire au coach en anglais, puis en français.
- [ ] Sur la 0.1.66 : lire la phrase du check-in après un repas ou une séance, et vérifier l’heure de l’objectif de pas.

Ces essais demandent ton iPhone : le simulateur n’a ni appareil photo ni dictée réelle.

## Où trouver quoi

| Onglet | Contenu |
| --- | --- |
| Écrans | Les pages actuelles, celles en construction et les couleurs |
| Fonctionnalités | Chaque fonction avec son état |
| Jalons | Le détail des huit étapes et ce qui les termine |
| Technique | Les parties de l’app, les données, le bracelet, la sortie d’une version |
| Historique | Ce qui a été livré et les choix faits |
| Retours utilisateur | Tes critiques, notées avant d’être traitées |

Les états changent à chaque étape. Pour une correction, laisse un commentaire directement sur le passage.

# Écrans

Depuis la 0.1.58, Noop a quatre pages. Depuis la 0.1.66, un bouton + rond, au milieu de la barre du bas, reste sur chacune : il ajoute un aliment ou une activité et ouvre le coach.

## Les quatre pages

| Page | Ce qu’on y trouve | Remplace |
| --- | --- | --- |
| Accueil | Check-in, récupération, sommeil, pas, repas ; cartes au choix | L’onglet Vitals |
| Activité | Calories dépensées, séances, pas, strain, poids | Des cartes rangées dans Vitals |
| Sommeil | La nuit et ses phases, récupération, VFC, cœur au repos, tendance | La page de détail du sommeil |
| Nutrition | Repas teintés avec leur propre +, macros, objectif du jour | Déjà en place depuis la 0.1.56 |

Le coach s’ouvre dans un panneau par-dessus la page et sait laquelle est ouverte. La conversation est la même partout. Le menu latéral s’ouvre avec ton initiale, en haut à gauche de l’Accueil : Journal, Objectifs, Bracelet, Apple Santé, Langue, puis Réglages tout en bas.

La barre, son menu et la page Nutrition, avec des données de test :

*Image: La barre avec son bouton +, le menu ouvert et le bas de la page Nutrition*

L’Accueil se compose librement parmi 16 cartes : un appui long déplace une carte, change sa taille ou la retire, et « Organiser » agit sur toutes à la fois.

*Image: L’appui long sur une carte, deux cartes côte à côte, le menu d’Organiser et les nouvelles cartes La nuit et Macros*

Chaque carte existe en petit, carrée (un chiffre, 3 jours au plus), et en grand (7 jours et le détail) :

*Image: Accueil en cartes carrées, en thème sombre et avec le plus grand texte*

Le check-in suit la journée : au réveil, après un repas ou une séance, à l’objectif de pas et le soir. Chaque moment a sa couleur, et les précédents se relisent dessous :

*Image: Le check-in après le déjeuner, après une séance et en fin de journée, avec des données de test*

## Les autres écrans

| Écran | Rôle |
| --- | --- |
| Détail d’une mesure | Graphique par semaine, mois, 3 mois, 6 mois ou année ; un jour ou une barre se touche |
| Calories dépensées | Détail du calcul, séances du jour, calibrage avec le poids |
| Séances | Historique par semaine, ajout et modification |
| Pas et poids | Historique, saisie du poids |
| Nutrition | Quatre repas avec leur propre +, macros, objectif |
| Recherche et fiche d’un aliment | Portion, quantité, valeurs ; création d’un produit |
| Décrire | Une phrase ou la voix devient une liste d’aliments à vérifier |
| Coach | Conversation, propositions à accepter, historique, mémoire |
| Réglages | Compte, bracelet, Apple Santé, objectifs, coach, affichage, langue |
| Journal | Habitudes du jour et leurs effets ; désactivé par défaut |

## Règles de couleur

La couleur indique la famille d’une carte, jamais une information à elle seule : l’icône et le texte la disent aussi.

| Famille | Couleur |
| --- | --- |
| Petit déjeuner, déjeuner, dîner, collations | Orange, vert, bleu nuit, prune |
| Activité | Bleu |
| Sommeil | Violet |
| Récupération | Vert, ambre ou rouge selon le niveau |
| Poids | Brun |
| Boutons et actions | Noir ou blanc, selon le thème |

Une carte sans donnée reste grise. Le rouge est réservé à une récupération basse et aux suppressions.

# Fonctionnalités

« À essayer » veut dire que le code est dans l’app mais n’a pas encore servi avec le vrai matériel.

## Nutrition

| Fonction | État |
| --- | --- |
| Recherche d’aliments (Ciqual et Open Food Facts), récents et favoris | Disponible |
| Macros et calories par repas et par jour, objectif | Disponible |
| Décrire un repas par écrit | Disponible |
| Décrire un repas à la voix | Disponible |
| Scanner un code-barres | Disponible |
| Macros visibles dans la recherche et les propositions | Disponible |
| Menu flottant sur le + de chaque repas | Disponible |
| Résumé du jour toujours visible en descendant, sauf en très grand texte | Disponible |

## Activité et corps

| Fonction | État |
| --- | --- |
| Calories dépensées, avec calibrage par le poids | Disponible |
| Séances : ajout, modification, historique | Disponible |
| Pas de l’iPhone et poids | Disponible |
| Graphiques jusqu’à une année, glissement d’une période à l’autre | Disponible |
| Page Activité | Disponible |
| Objectif de pas | Disponible |

## Sommeil et récupération

| Fonction | État |
| --- | --- |
| Durée et phases depuis Apple Santé | Disponible |
| Page Sommeil | Disponible |
| Liaison avec le bracelet WHOOP 4.0 | À essayer |
| Récupération, VFC et strain depuis le bracelet | À essayer |

## Coach et insights

| Fonction | État |
| --- | --- |
| Conversation, tableaux et graphiques dans les réponses | Disponible |
| Propositions à accepter : repas, séances, poids, objectifs | Disponible |
| Bouton + au milieu de la barre, sur chaque page : aliment, activité, coach | Disponible |
| Coach vide chaque matin, messages plus anciens à la demande | Disponible |
| Check-in naturel : au réveil, après un repas ou une séance, à l’objectif de pas, le soir | Disponible |
| Coach qui répond dans la langue de ton message | À essayer |
| Insights après une nuit ou une séance | Prévu |

## Confort

| Fonction | État |
| --- | --- |
| Clair, sombre, contraste élevé, très grand texte, main gauche | Disponible |
| Français et anglais, au choix dans le menu | Disponible |
| Copie des données sur ton serveur | Disponible |
| Menu latéral, réglages rangés tout en bas | Disponible |
| Accueil personnalisable : 16 cartes à déplacer, redimensionner ou retirer | Disponible |
| Deux tailles pour chaque carte, la petite étant carrée, chacune avec ses données | Disponible |
| « Revenir à aujourd’hui » sous la date | Disponible |

# Jalons

Les jalons 1 à 5 sont terminés. Les croquis de départ sont dans [le plan en images](https://claude.ai/artifact/Qirva4iZd9CVAeAb6dbvrJ).

**Au 26 décembre 2026 :** les jalons 2 à 5 sont validés et sortis ensemble dans la 0.1.58.

## Jalon 1 : Nutrition Terminé

Cartes teintées par repas, macros visibles, un seul bouton + avec Chercher, Scanner et Décrire, clavier qui ne cache plus le micro. Sorti dans la 0.1.56.

## Jalon 2 : quatre pages, coach et menu Terminé

Accueil, Activité, Sommeil et Nutrition. **Terminé quand** on passe d’une page à l’autre, on ouvre le coach depuis n’importe laquelle et on trouve les réglages dans le menu. Le choix de cartes déjà fait est gardé.

Le bouton du coach porte un logo, les anneaux de l’icône de Noop, et le mot « Coach » à la place des étoiles.

## Jalon 3 : aliments et propositions Terminé

**Terminé quand** les macros se lisent partout où l’on choisit un aliment : recherche, fiche, proposition d’une phrase et proposition du coach.

## Jalon 4 : Accueil et Activité en couleur Terminé

**Terminé quand** chaque carte porte la couleur de sa famille et que l’Accueil se compose librement : ajouter, retirer, déplacer.

Ajouté à ta demande : un appui long sur une carte la déplace, change sa largeur ou la retire. « Organiser » permet aussi de tout afficher, tout retirer ou revenir à l’accueil d’origine. Deux cartes s’ajoutent, La nuit et Macros, soit 16 au choix.

## Jalon 5 : page Sommeil Terminé

**Terminé quand** la nuit et ses phases s’affichent depuis Apple Santé et que la page accueille la récupération, la VFC et le cœur au repos dès que le bracelet en donne.

## Jalon 6 : insights IA En cours

**Plan validé le 26 décembre. Le lot A est sorti dans la 0.1.62, les lots B et C dans la 0.1.64.** Il reprend tes retours sur la 0.1.60 et remplace l’ancien plan des insights.

*Image: Croquis : le menu flottant du déjeuner, le retour à aujourd’hui et les deux tailles de carte, le coach du jour, le point de 17 h*

*Image: Croquis : la carte réduite de Nutrition, barres empilées, en haut de la page, en descendant, puis cachée pendant un ajout*

| Lot | Contenu |
| --- | --- |
| A. Corrections rapides | Le + d’un repas ouvre un petit menu flottant à côté de lui (Chercher, Scanner, Décrire) et enregistre dans ce repas. La carte du haut de Nutrition est plus petite et reste affichée quand on descend. « Revenir à aujourd’hui » sous la date. Micro du coach toujours visible. Coach vide chaque matin, messages plus anciens sans limite de jours. |
| B. Deux tailles de carte | En petit, un chiffre et 3 jours au plus. En grand, 7 jours et le détail. Le contenu est séparé de l’affichage, pour servir aux widgets plus tard. |
| C. Quatre points du jour | À 9 h 30, 12 h 30, 17 h et 22 h : une phrase, puis les pas, calories et protéines restants. Chaque point est gardé, pour apprendre ta routine plus tard. |

L’iPhone calcule les chiffres, l’IA les met en mots. Sans IA, une phrase calculée sur l’iPhone prend sa place.

Ajoutés dans la même version : un objectif de pas (sans objectif, tes pas habituels servent de repère), un rappel facultatif à chaque point, sans chiffre sur l’écran verrouillé, la langue dans le menu et un coach qui répond dans la langue de ton message.

**Depuis la 0.1.66 :** le check-in naturel remplace les quatre points à heure fixe du lot C, et les rappels sont retirés. Les anciens points restent lisibles sur leurs jours.

Plus tard : les widgets, l’apprentissage de la routine et les essais du bracelet. L’analyse d’une nuit ou d’une séance est la suite de ce jalon.

## Jalon 7 : détails et graphiques en couleur Prévu

Les pages de détail des calories, pas, poids, séances et récupération prennent la couleur de leur carte.

## Jalon 8 : coach et réglages en couleur Prévu

Les mesures du coach, ses tableaux et ses propositions, puis une icône par ligne dans le menu, les réglages et le journal.

## Tests automatiques avec Maestro Terminé

Neuf parcours du quotidien sont rejoués dans le simulateur avant chaque version, avec des captures comparées à des images validées.

**Terminé quand** les parcours passent en clair, en sombre et en très grand texte, avec des données de test fixes. L’appareil photo, la dictée et le bracelet restent à essayer sur l’iPhone.

# Technique

Noop a trois parties : l’app iPhone, un paquet de calcul testé à part et un petit serveur privé. L’app calcule les scores et les calories ; le serveur garde les comptes, les repas et une copie des données.

*Diagram: Le bracelet et Apple Santé alimentent l’app iPhone ; l’app échange avec le serveur Noop, qui interroge le modèle d’IA. (L'app calcule ; le serveur garde les repas et parle au modèle d'IA.)*

Bracelet WHOOP 4.0 · jamais essayé en réel\
Apple Santé · sommeil, poids, séances\
App iPhone · calcule et affiche\
Serveur Noop · repas, aliments, copie\
Modèle d’IA · coach, phrases, voix

## Les parties

| Partie | Où | Rôle |
| --- | --- | --- |
| App | `Noop/` | Écrans SwiftUI, iOS 17 et plus, Bluetooth, Apple Santé, dictée |
| Calculs | `Packages/NoopCore/` | Scores, calories, tendances, règles du coach ; tests avec `swift test` |
| Serveur | `server/` | FastAPI et SQLite : aliments, repas, objectifs, coach, copie des données |
| Documents | `docs/` | Fiches de conception, SideStore, Apple Santé, bracelet |

## D’où viennent les données

| Donnée | Source |
| --- | --- |
| Aliments | Table Ciqual 2025 et Open Food Facts, sur le serveur |
| Repas et objectifs | Saisis dans l’app, gardés sur le serveur |
| Pas | iPhone |
| Sommeil, poids et séances | Apple Santé et saisie |
| Récupération et strain | Bracelet, calculés sur l’iPhone |
| Réponses du coach, phrases et voix | Modèle d’IA choisi, par le serveur via OpenRouter |

Le modèle ne donne jamais une valeur nutritionnelle : il choisit parmi les aliments de la base.

## Le bracelet

> La liaison n’a jamais servi avec un vrai WHOOP 4.0. Six défauts ont été corrigés dans la 0.1.68 ; les réglages d’économie de batterie attendent les premiers enregistrements du bracelet.

Noop confirme la réception au bracelet seulement après avoir enregistré les données. Une seule app doit être connectée au bracelet à la fois : Noop ou l’app WHOOP. Les WHOOP 5.0 et MG ne sont pas pris en charge.

- **Copie brute :** chaque mesure lue dans la mémoire du bracelet est gardée 14 jours telle que reçue, même si Noop ne sait pas encore la lire.
- **Heure :** réglée à chaque connexion.
- **Mémoire :** relue toutes les 15 minutes et à l’ouverture de l’app, puis toutes les heures après trois lectures vides.
- **Appairage refusé :** un message s’affiche, et les essais s’espacent puis s’arrêtent.
- **Température, oxygène et respiration :** pas de chiffre tiré du bracelet, car ses valeurs brutes ne sont pas étalonnées.

## Sécurité

- Les clés et mots de passe restent dans le trousseau de l’iPhone, jamais dans le code.
- Le dépôt est public, car SideStore doit y lire l’app : ni secret, ni adresse du serveur, ni donnée personnelle.
- Le serveur garde 14 copies chiffrées de sa base, une par nuit.
- L’audio dicté et les phrases ne sont pas enregistrés.

## Sortir une version

1. Créer une branche neuve depuis `main`.
2. Lancer les tests, puis essayer dans le simulateur.
3. Montrer de vraies captures et attendre ton accord.
4. Fusionner : GitHub construit l’app et met à jour SideStore.
5. Déployer le serveur, seulement s’il a changé.

Le numéro de version est celui de la construction GitHub : la 56e donne 0.1.56.

# Historique

La version la plus récente est en haut. Chaque ligne renvoie à la modification sur GitHub.

## Livraisons

| Date | Ce qui a changé | GitHub |
| --- | --- | --- |
| 26 déc. 2026 | VFC : plus d’estimation, « Pas de donnée » quand elle n’est pas mesurée (0.1.70) | 30 |
| 26 déc. 2026 | Bracelet : copie brute avant de confirmer, heure réglée, vraie batterie, mémoire relue toutes les 15 minutes, appairage refusé signalé (0.1.68) | 29 |
| 26 déc. 2026 | Bouton + incrusté dans la barre, cartes vraiment carrées, check-in naturel et en couleur, haut des pages opaque (0.1.66) | 28 |
| 26 déc. 2026 | Deux tailles de carte, quatre points du jour, objectif de pas, langue dans le menu et pour le coach (0.1.64) | 27 |
| 26 déc. 2026 | Menu flottant des repas, résumé Nutrition fixe, retour à aujourd’hui, coach du jour (0.1.62) | [26](https://github.com/youssef-aitelourf/noop-whoop/pull/26) |
| 26 déc. 2026 | Huit parcours de test Maestro, sans changement dans l’app (0.1.60) | 25 |
| 26 déc. 2026 | Quatre pages, accueil personnalisable, bouton Coach, menu latéral, page Sommeil (0.1.58) | [24](https://github.com/youssef-aitelourf/noop-whoop/pull/24) |
| 26 déc. 2026 | Nutrition en couleur, macros, bouton + (0.1.56) | [23](https://github.com/youssef-aitelourf/noop-whoop/pull/23) |
| 25 déc. 2026 | Périodes de 3 mois, 6 mois et 1 an, glissement, carte sommeil | [22](https://github.com/youssef-aitelourf/noop-whoop/pull/22) |
| 25 déc. 2026 | Jours à toucher, graphique des séances, styles de chiffres | [21](https://github.com/youssef-aitelourf/noop-whoop/pull/21) |
| 24 déc. 2026 | Repas sans heure | [20](https://github.com/youssef-aitelourf/noop-whoop/pull/20) |
| 23 déc. 2026 | Calibrage des calories avec le poids | [19](https://github.com/youssef-aitelourf/noop-whoop/pull/19) |
| 23 déc. 2026 | Calories plus justes, avec et sans bracelet | [18](https://github.com/youssef-aitelourf/noop-whoop/pull/18) |
| 23 déc. 2026 | Séances de la semaine, voix, onglets en bas | [17](https://github.com/youssef-aitelourf/noop-whoop/pull/17) |
| 23 déc. 2026 | Actions et historique du coach | [14](https://github.com/youssef-aitelourf/noop-whoop/pull/14) |
| 23 déc. 2026 | Coach par le serveur, Apple Santé avec SideStore | [11](https://github.com/youssef-aitelourf/noop-whoop/pull/11) |
| 22 déc. 2026 | Suivi des repas avec le serveur privé | [6](https://github.com/youssef-aitelourf/noop-whoop/pull/6) |
| 15 déc. 2026 | Liaison Bluetooth avec le WHOOP 4.0 | [3](https://github.com/youssef-aitelourf/noop-whoop/pull/3) |
| 15 déc. 2026 | Première version | [1](https://github.com/youssef-aitelourf/noop-whoop/pull/1) |

## Décisions du 26 décembre 2026

| Sujet | Choix | Pourquoi |
| --- | --- | --- |
| Ajout d’un repas | Un seul bouton + et un menu en tuiles | Le clavier cachait le micro et les entrées se dispersaient |
| Couleur | Cartes teintées, actions en noir | Repérer une famille d’un coup d’œil en restant sobre |
| Pages | Quatre pages, coach sur chacune | Le coach sert partout ; le sommeil mérite sa page |
| Réglages | Au fond d’un menu latéral | Tu n’y touches presque jamais |
| Insights | À l’ouverture, seulement s’il y a du nouveau | Pas d’appel inutile à l’IA |
| Accueil | Toutes les cartes se déplacent et se retirent, depuis la page | Tu veux composer ta page comme tu le souhaites |
| Suivi | Ce document remplace le plan en images | Il se commente et se met à jour petit à petit |
| Check-in | Il suit la journée, sans heure fixe ni notification | Tu le veux naturel, pas programmé |
| Bracelet | Six défauts corrigés avant son arrivée | La comparaison avec NOOP 12 a montré que des nuits pouvaient être perdues |
| VFC | Aucune valeur estimée | Sans mesure, la récupération se calcule avec le pouls au repos et le sommeil |

# Retours utilisateur

Les critiques de Youssef sont notées ici au fur et à mesure. Aucune modification ne démarre avant son feu vert.

## Sur la version 0.1.64

| N° | Sujet | Retour | À prévoir | État |
| --- | --- | --- | --- | --- |
| 1 | Check-in | Il faut des couleurs. | Proposer des croquis en couleur | Fait |
| 2 | Check-in | Il ne doit pas être programmé, il doit être naturel. | Étudier comment font les autres applis, puis proposer des pistes | Fait |
| 3 | Petites cartes | Les cartes carrées ne sont pas vraiment carrées. | Donner à toutes les petites cartes la même hauteur que leur largeur | Fait |
| 4 | Haut des pages | Le haut de l’app est en Liquid Glass ; il ne doit pas être transparent. | Mettre un fond plein derrière l’heure et le titre, sur toutes les pages, en clair et en sombre | Fait |
| 5 | Bouton + | Le + va au milieu de la barre du bas, rond et incrusté dans un arc parfait, et reste d’une page à l’autre. Son menu permet aussi d’ajouter une activité et d’ouvrir le coach. | Valider le croquis, puis décider si le bouton Coach reste en haut des pages | Fait |

Les cinq retours sont sortis dans la 0.1.66, le 26 décembre 2026. « Check-in » désigne la carte du coach sur l’Accueil.

## Plan d’implémentation

Trois lots, validés par Youssef puis sortis ensemble dans la 0.1.66. Le plan est gardé ici pour mémoire.

### Lot 1 : barre du bas, menu + et haut des pages

Couvre les retours 4 et 5.

*Image: Croquis : la barre symétrique avec le + incrusté, puis son menu ouvert*

1. **Barre.** Une barre dessinée pour Noop remplace celle d’Apple : fond plein, demi-cercle parfait au centre, + rond dedans. Tout est calculé depuis le milieu de l’écran : deux onglets de chaque côté, aux mêmes distances.
2. **Gestes gardés.** Toucher l’onglet déjà ouvert remonte en haut de la page. La barre s’efface derrière le clavier. VoiceOver et le très grand texte continuent de marcher.
3. **Menu.** Chercher, Scanner, Décrire, Activité et Coach. L’ajout se fait au jour affiché, et le menu rappelle ce jour s’il est passé.
4. **Nutrition.** Le + flottant disparaît. Le petit + de chaque repas reste.
5. **Haut des pages.** Un fond plein derrière l’heure et le titre, sur toutes les pages.

### Lot 2 : petites cartes vraiment carrées

Couvre le retour 3.

1. La hauteur d’une petite carte est égale à sa largeur, pour toutes les cartes.
2. Le contenu est resserré pour tenir : un titre, un chiffre, puis des barres ou deux lignes au plus.
3. En grand texte, une carte peut dépasser le carré : mieux vaut une carte plus haute qu’un texte coupé.

### Lot 3 : check-in naturel et en couleur

Couvre les retours 1 et 2.

*Image: Croquis : le check-in au réveil et après une séance, avec des cartes carrées*

Le check-in suit ce qui se passe dans la journée, plus l’horloge. Il prend la couleur de son sujet.

| Moment | Ce qui le déclenche | Couleur |
| --- | --- | --- |
| Au réveil | La nuit est connue, ou la première ouverture du matin | Violet |
| Après un repas | Un repas noté, une fois l’ajout terminé | Celle du repas |
| Après une séance | Une séance ajoutée ou reçue d’Apple Santé | Bleu |
| Objectif de pas atteint | Le compteur de pas | Bleu |
| Fin de journée | L’approche de l’heure de coucher habituelle ; sans sommeil connu, après le dîner | Bleu nuit |

1. **Relire sa journée.** Les quatre heures fixes disparaissent. Dessous, une ligne montre seulement les moments qui ont eu lieu.
2. **Rien de neuf.** La carte garde le dernier moment et ses chiffres restent à jour.
3. **IA.** Une phrase par moment, quatre par jour au plus, comme aujourd’hui.
4. **Rappels.** Ceux à heure fixe sont retirés, et annulés sur l’iPhone à la mise à jour.
5. **Anciens points.** Ils restent lisibles sur les jours passés.

### Ce que font les autres applis

| Appli | Quand elle parle | Ce que Noop reprend |
| --- | --- | --- |
| [Oura](https://ouraring.com/blog/new-oura-app-experience/) | Du réveil au coucher, le message change selon le moment et tes mesures ; une ligne du temps montre la journée | Un seul message à la fois, et la journée à relire |
| [Garmin, matin](https://www8.garmin.com/manuals/webhelp/GUID-FABAD210-C716-48B1-AB1D-A09097F1CED4/EN-US/GUID-60D956CF-594D-4FA1-909F-D181BA7D5B92.html) et [soir](https://www8.garmin.com/manuals/webhelp/GUID-025D75CF-3445-49E1-8D81-1AA74AB4E00F/EN-US/GUID-4F0239D5-32FF-4E79-8828-4617A6C0C23F.html) | Selon l’heure de réveil habituelle, puis avant le coucher | Le réveil et la fin de journée calés sur tes habitudes |
| [WHOOP](https://www.whoop.com/us/en/thelocker/new-ai-guidance-from-whoop/) | Des conseils le matin, un bilan en fin de journée | Un ton de conseil, court |

Étude faite le 26 décembre 2026 à partir de résumés de recherche, sans essayer ces applis.

### Vérifications avant la sortie

- Tests des règles : quel moment s’affiche, dans quel ordre, et jamais deux fois le même.
- Symétrie de la barre mesurée sur une capture, en miroir, sur un petit et un grand iPhone.
- Clair, sombre, très grand texte, français et anglais.
- Les neuf parcours Maestro, adaptés à la nouvelle barre.
- Captures envoyées à Youssef, puis son accord avant de sortir.

### Décidé avec Youssef

1. **Bouton Coach en haut des pages.** Enlevé, puisqu’il est dans le menu +. Le coach s’ouvre en deux gestes au lieu d’un.
2. **Rappels.** Aucune notification dans cette version. L’app ne peut pas repérer de façon fiable un réveil ou une séance quand elle est fermée.
