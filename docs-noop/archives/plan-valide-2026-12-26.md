# Noop sur la base de NOOP 12 : plan d’implémentation

Dec 26, 2026 · @Youssef AIT ELOURF

## En bref

On part de NOOP 12, on y ajoute notre nutrition et notre coach, et chaque compte garde ses données sur ton VPS.

- **Première étape : un essai.** On construit NOOP, on vérifie Apple Santé et les widgets sur ton iPhone. Si ça bloque, on s’arrête avant d’avoir trop investi.
- **Notre app actuelle reste en service** jusqu’à la bascule, à l’étape 7. Rien n’est supprimé avant.
- **On ne part pas de zéro pour les comptes** : le serveur sait déjà connecter un utilisateur et séparer ses données. Il manque l’inscription, la gestion du compte et la synchronisation complète.
- **Le bracelet arrive lundi 28 ou mardi 29 décembre.** Les étapes 0 à 4 avancent sans lui.

Cinq décisions t’attendent à la fin du document. J’ai mis mon choix conseillé pour chacune.

## Ce qu’on garde de chaque app

NOOP apporte le corps et le bracelet ; notre app apporte la nourriture, le coach et le serveur.

| Partie | On prend | Pourquoi |
| --- | --- | --- |
| Bracelet, scores, sommeil, stress | NOOP | Déjà utilisé sur de vrais WHOOP 4.0 |
| Séances et musculation | NOOP | Plus complet, avec carnet et GPS |
| Widgets, Siri, activités en direct | NOOP | Rien d’équivalent chez nous |
| Lecture d’Apple Santé | NOOP, plus nos repas et l’écriture du poids | NOOP lit plus de données mais ignore les repas |
| Nutrition | Nous | NOOP n’en a pas |
| Calories dépensées et calibrage | Nous, comparé au calcul de NOOP | Le nôtre tient déjà compte de tes repas et de ton poids |
| Coach | Notre moteur, avec les données de NOOP | Le leur ne modifie rien et ignore les repas |
| Comptes et serveur | Nous | NOOP n’a ni compte ni serveur |
| Design | Le nôtre, à l’étape 6 | D’abord que tout marche, ensuite l’habillage |

**Retiré de notre version** : les apps Mac et Android, l’app de montre au départ, Oura et les autres bagues. Leur code reste dans le dépôt sans être construit, ce qui facilite la reprise des mises à jour de NOOP.

**Règle de code** : nos ajouts vivent dans leurs propres dossiers et paquets. On touche le moins possible aux fichiers de NOOP, sinon chaque nouvelle version de NOOP créera des conflits.

## Comptes et cloud sur le VPS

L’app marche toujours sans réseau. Un compte ajoute la nutrition, le coach et une copie de tes données que tu retrouves en changeant d’iPhone.

*Diagram: Le téléphone garde tout, le serveur en tient une copie par compte (iPhone et serveur · synchronisation par compte)*

iPhone · Base locale de NOOP · Nuits, scores, séances, journal · Marche sans réseau ni compte · File d'envoi · Note chaque changement · Attend le réseau si besoin\
Serveur sur ton VPS · Comptes et appareils connectés · Aliments, repas et objectifs · Coach et sa mémoire · Copie des données de NOOP · Fichiers bruts du bracelet · Chaque ligne appartient à un compte\
Sauvegarde chiffrée, hors du VPS\
envoi en HTTPS\
restauration\
chaque nuit

### Le compte

| Fonction | Aujourd’hui | À faire |
| --- | --- | --- |
| Connexion par e-mail et mot de passe | Oui | Garder |
| Limite du nombre d’essais | Oui | L’étendre à l’inscription |
| Création de compte | En ligne de commande sur le VPS | Écran dans l’app, avec un code d’invitation |
| Mot de passe oublié | En ligne de commande | Code de secours donné à l’inscription |
| Changer de mot de passe | Non | Oui, et déconnexion des autres appareils |
| Voir et couper ses appareils | Non | Oui |
| Exporter ses données | Export partiel | Export complet |
| Supprimer son compte | Non | Oui, avec toutes ses données |

« Se connecter avec Apple » demande un compte développeur Apple payant. On reste donc sur l’e-mail et le mot de passe.

### Ce qui est synchronisé

- **À chaque changement** : scores du jour, nuits, séances, musculation, journal, humeur, eau, caféine, poids, carnet de santé, coach et réglages.
- **Une fois par jour, en Wi-Fi** : les mesures brutes du bracelet, en fichiers compressés. Elles sont trop nombreuses pour être envoyées une par une : le pouls seul peut faire 86 400 mesures par jour.
- **Jamais** : les clés d’IA, le mot de passe et les clés du bracelet.

### Les règles

- La base du téléphone fait foi pour les mesures du bracelet. Pour ce que tu saisis, la modification la plus récente gagne.
- Une suppression est transmise aussi. Un élément supprimé ne doit pas revenir.
- Un envoi coupé peut être refait sans créer de doublon.
- Chaque requête du serveur vérifie le propriétaire de la donnée. Un test automatique tente de lire les données d’un autre compte et doit échouer.

### Sécurité et place

- Le mot de passe et les jetons ne sont jamais enregistrés en clair, comme aujourd’hui.
- La base est sauvegardée et chiffrée chaque nuit. J’ajoute une copie hors du VPS et un essai de restauration.
- Le serveur doit pouvoir lire tes données pour que le coach fonctionne. Toute personne qui administre le VPS pourrait donc les lire.
- Le VPS a 182 Go libres et environ 8 Go de mémoire disponible : largement assez pour démarrer.

## Étapes détaillées

Huit étapes, chacune sur sa propre branche, avec des croquis validés avant tout nouvel écran. Chaque étape finit par une preuve, pas par une impression.

### Étape 0 : l’essai de la base NOOP

**But** : savoir vite si NOOP marche avec ta façon d’installer les apps.

1. Créer un dépôt séparé à partir de NOOP 12.0.0, avec sa licence et sa mention obligatoire.
2. Relire les scripts de construction et les trois bibliothèques externes avant de lancer quoi que ce soit.
3. Construire l’app iPhone et ses widgets, puis lancer les tests existants de NOOP.
4. Donner à l’essai son propre identifiant, pour l’installer à côté de notre app.
5. Adapter `enable-healthkit.sh` à cet identifiant, et y ajouter la lecture en arrière-plan.
6. Produire l’IPA et l’installer avec SideStore.

**Fini quand**, sur ton iPhone : les pas, le sommeil et le poids arrivent d’Apple Santé, un widget affiche une valeur, et l’app s’ouvre encore après un rafraîchissement SideStore.

#### Résultat dans le simulateur, le 26 décembre

La base est bonne : rien ne bloque pour ajouter la nutrition. Les essais sur ton iPhone, avec SideStore, sont remis à plus tard à ta demande.

| Vérification | Résultat |
| --- | --- |
| Construction pour le simulateur et pour l’iPhone, widgets compris | Réussie, sans l’app de montre |
| Tests unitaires de NOOP | 6 613 lancés. 6 échecs, tous dus à la langue du Mac ou des tests |
| Lecture d’Apple Santé : pas, poids, pouls de repos, sommeil, séances | Valeurs exactes sur 7 jours |
| Deuxième synchronisation | Aucun doublon |
| Widget des trois scores | Mêmes chiffres que dans l’app |
| Installation et accès à Apple Santé avec SideStore | Pas encore testés |

**Trois points à corriger dans NOOP**

- **Page Sommeil vide sans bracelet** : NOOP lit le sommeil d’Apple Santé, mais ne l’affiche que dans la page Apple Santé. À corriger avec l’étape 2.
- **Nuits coupées à minuit** : d’après le code, le sommeil d’avant minuit est compté la veille. À confirmer par un test, puis à corriger avec l’étape 2.
- **Traduction incomplète** : des titres du menu, des résumés et le texte d’autorisation d’Apple Santé restent en anglais. À corriger à l’étape 6.

### Étape 1 : les comptes

**But** : créer et gérer un compte sans passer par le VPS.

1. Serveur : tables `invitations`, `recovery_codes` et `devices`, ajoutées par une nouvelle migration.
2. Serveur : inscription, changement de mot de passe, code de secours, liste et coupure des appareils, suppression du compte.
3. Serveur : limite d’essais sur chaque route publique, et quota d’IA par compte.
4. App : écrans de connexion, d’inscription et de gestion du compte. Le jeton va dans le trousseau de l’iPhone.
5. App : un bouton « Continuer sans compte ». NOOP reste alors utilisable seul.
6. Corriger les textes de NOOP qui disent que rien ne quitte l’appareil : ce ne sera plus vrai avec un compte.

**Fini quand** : ton compte actuel se connecte sans rien changer, un deuxième compte de test ne voit aucune de tes données, et la suppression efface bien tout ce qui lui appartient.

**Décidé le 26 décembre** : les comptes se créent uniquement sur invitation. Les croquis des six écrans attendent ta validation ; ils proposent ces règles :

- Un code d’invitation sert à une seule personne et expire après 7 jours.
- Toi seul peux inviter, couper un accès ou donner un nouveau code de secours.
- Le code de secours s’affiche une seule fois. L’utiliser déconnecte les autres appareils et en crée un nouveau.

### Étape 2 : la nutrition

**But** : retrouver toute notre page Nutrition dans NOOP.

1. Ajouter notre paquet `NoopCore` au projet, réduit à la nutrition, à l’énergie et au coach.
2. Déplacer les écrans : journal des repas, recherche, scan, phrase, voix, fiche produit, objectifs de macros.
3. Remplacer leurs liens vers notre `AppState` par une petite interface, branchée sur les données de NOOP.
4. Ajouter un onglet Nutrition et des cartes Calories et Macros sur l’accueil.
5. Écrire les repas et le poids dans Apple Santé, sans relire nos propres écritures.
6. Reprendre la dépense et son calibrage, avec l’effort mesuré par NOOP.

**Fini quand** : tes repas existants s’affichent avec les mêmes totaux que dans l’app actuelle, sur sept jours comparés, et nos parcours de test Nutrition passent.

### Étape 3 : le coach

**But** : un seul coach, qui connaît tout et peut agir avec ton accord.

1. Brancher notre moteur à la place du leur, en gardant leur onglet, leur widget, Siri et leur interrupteur général.
2. Lui donner les données de NOOP : récupération, effort, stress, dette de sommeil, charge d’entraînement, musculation et journal.
3. Garder nos acquis : repas et macros, tableaux, graphiques, dictée, réponse dans ta langue, quatre points du jour.
4. Garder les changements proposés, toujours avec ta validation : repas, séance, poids. Y ajouter eau, caféine, journal et musculation.
5. Passer notre effort sur 21 à l’échelle de NOOP, sur 100, partout.
6. Garder les deux modes : coach du serveur, ou ta propre clé.

**Fini quand** : une série de questions types donne des réponses dont chaque chiffre se retrouve dans l’app, une donnée absente est dite absente, et aucun changement ne passe sans ton accord.

### Étape 4 : la synchronisation

**But** : changer d’iPhone sans rien perdre.

1. App : une table à part note chaque ligne créée, modifiée ou supprimée dans la base de NOOP, sans modifier ses tables.
2. Serveur : `POST /v1/sync` reçoit les changements par lots, `GET /v1/sync` les renvoie à partir d’un numéro.
3. Serveur : une route séparée reçoit les fichiers bruts du bracelet, avec une limite de place par compte.
4. App : premier envoi de l’historique en arrière-plan, puis seulement les changements.
5. App : une page montre la dernière synchronisation, ce qui attend, et les erreurs en clair.
6. Restauration complète à la première connexion sur un téléphone vide.
7. Copie chiffrée hors du VPS, et essai de restauration automatique.

**Fini quand** : un simulateur vide se connecte et retrouve les mêmes totaux, réseau coupé en plein envoi compris, sans doublon ni retour d’un élément supprimé.

### Étape 5 : le bracelet

**But** : vérifier la liaison réelle. Elle commence dès son arrivée, même si les étapes précédentes ne sont pas finies.

1. Fermer l’app WHOOP officielle, puis associer le bracelet à la version d’essai.
2. Vérifier le pouls en direct, la batterie, l’heure et une vibration.
3. Porter le bracelet une nuit, puis contrôler les phases, la VFC et la récupération.
4. Tester le réveil par vibration en journée avant de compter dessus.
5. Suivre la consommation du bracelet et de l’iPhone sur plusieurs jours.

**Fini quand** : trois nuits de suite arrivent complètes, y compris après une nuit passée loin du téléphone.

### Étape 6 : le design et l’accueil

**But** : retrouver le style de notre app.

1. Te montrer des croquis de l’accueil, de la barre et des pages avant de coder.
2. Remettre nos cartes teintées en deux tailles, le bouton + dans la barre, le check-in naturel et les thèmes clair et sombre.
3. Limiter la barre à l’essentiel et ranger le reste dans un menu.
4. Masquer par défaut les cartes avancées : tu ajoutes seulement celles que tu veux.
5. Relire le français de NOOP et le rendre plus simple.

**Fini quand** : tu as validé chaque page sur ton iPhone, en clair et en sombre, avec les grands textes.

### Étape 7 : la bascule

**But** : remplacer l’app actuelle sans perte.

1. Faire une dernière sauvegarde de l’app actuelle sur le serveur, plus un fichier d’export.
2. Importer poids, pas, séances, journal et mémoire du coach dans la nouvelle base. Repas et objectifs sont déjà sur le serveur.
3. Comparer les totaux jour par jour entre les deux apps.
4. Redonner à la nouvelle app l’identifiant actuel, pour garder l’accès à Apple Santé et la même source SideStore.
5. Garder l’ancienne version prête à réinstaller pendant un mois.

**Fini quand** : une semaine d’utilisation sans écart ni donnée manquante.

### Tes 102 choix

Presque tous sont déjà dans NOOP : ils arrivent avec la base, sans être recodés.

- **À vérifier avec le bracelet** : 52 fonctions, à l’étape 5.
- **Vérifiables sans lui** : 44 fonctions, à partir de l’étape 0.
- **À part** : 6 fonctions. Les notifications des autres apps au poignet sont impossibles sur iPhone, car iOS l’interdit. L’Apple Watch, les autres capteurs et les apps Mac et Android viennent après la bascule, si tu en as besoin.

## Risques et points d’arrêt

Le plus gros risque se vérifie à l’étape 0 : si l’app ne marche pas bien avec SideStore, on revient à notre app et à des lots.

| Risque | Ce qu’on fait |
| --- | --- |
| Les widgets ou Apple Santé ne marchent pas avec SideStore | Test dès l’étape 0, avant de déplacer la nutrition |
| Le code de NOOP est très gros, environ 200 000 lignes | Nos ajouts restent à part, et on ne construit que l’iPhone |
| Une nouvelle version de NOOP casse nos ajouts | On choisit quand la reprendre, sur une branche, avec tous les tests |
| Des données en double entre les deux apps par Apple Santé | L’écriture reste coupée dans la version d’essai jusqu’à la bascule |
| Une fuite de données de santé | Test entre comptes, sauvegardes chiffrées, inscriptions sur invitation |
| La licence interdit tout usage commercial | Usage personnel seulement, licence et mention conservées |
| L’app devient trop chargée | Cartes avancées masquées par défaut |

Si d’autres personnes utilisent ton serveur, tu deviens responsable de leurs données de santé. C’est une raison de plus de rester sur invitation.

## Décisions à prendre

Seul l’accord pour l’étape 0 est nécessaire maintenant. Les autres peuvent attendre l’étape indiquée.

| Décision | Mon conseil | Avant l’étape |
| --- | --- | --- |
| Faire tourner le code de NOOP sur ton Mac | Oui, dans un dossier séparé, après relecture des scripts | 0 |
| Qui peut créer un compte | Toi et les personnes que tu invites par un code | 1 |
| Qui paie l’IA du coach | Ta clé du serveur avec un quota par compte, ou la clé de chacun | 3 |
| Envoyer les mesures brutes du bracelet | Oui, une fois par jour en Wi-Fi | 4 |
| Les onglets de la barre | Accueil, Nutrition, le bouton +, Sommeil, Tendances ; le coach en haut de chaque page | 6 |

Commente directement une ligne si tu veux autre chose.
