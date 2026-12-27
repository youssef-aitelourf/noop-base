# Travailler avec Antigravity

Depuis le 27 décembre 2026, le développement se fait avec Antigravity, sur le Mac de Youssef. Grok est arrêté. Un seul agent modifie le code à la fois ; Claude relit dans la PR.

## 1. Ouvrir le projet

**D'abord `../PLAN.md`** : cette page servira quand la PR 2 reprendra.

1. Ouvrir le dossier `~/Documents/Projets/Noop` dans Antigravity. Il contient `noop-base` et `noop-whoop`.
2. Rester sur la branche `cursor/feat-coach-m1-2782`. **Ne pas jeter les 8 fichiers modifiés.**
3. Coller le premier message ci-dessous.

Antigravity lit tout seul `.agents/rules/noop.md`, qui contient les règles essentielles et renvoie au reste. `AGENTS.md` dépasse sa limite de 24 000 octets par fichier : il peut n'en charger qu'un lien. D'où ce petit fichier, à garder court. Source : [règles d'Antigravity](https://antigravity.google/docs/rules-workflows).

## 2. Le premier message

```text
Tu reprends le projet Noop, dans ce dossier. Lis en entier .agents/rules/noop.md, HANDOFF.md, la partie 1 de AGENTS.md, puis docs-noop/LISEZ-MOI.md, 1-etat.md, 2-plan.md, 3-consignes.md et 5-commandes.md.

Vérifie l'état avec git status et git log. Reste sur la branche cursor/feat-coach-m1-2782 et garde les fichiers modifiés.

Fais ensuite la liste « À faire » de HANDOFF.md, dans l'ordre, un commit par correction, avec un test chaque fois que c'est possible. Après chaque correction, lance seulement les tests concernés. Dis-moi les vrais résultats, échecs compris.

Ne fusionne, ne publie et ne déploie rien. Ne touche jamais au serveur Noop 1. Ne commence pas l'étape 4. Réponds en français simple, avec « tu ».
```

## 3. Les secrets

Rien n'est nécessaire pour finir l'étape 3 : les tests ont leur serveur local et des comptes inventés. **Jamais de secret dans la conversation.**

Ne pas donner à un agent :

- le mot de passe du VPS et celui du compte Noop ;
- `~/.config/noop/age.key`, qui ouvre les sauvegardes ;
- le fichier `.env` du serveur ;
- de vraies données de santé.

Une clé SSH avait été préparée pour Grok, `~/.ssh/noop-grok-deploy`. Elle n'a jamais été installée sur le VPS et ne sert plus.

## 4. À décider avec Youssef

| Question | Avant |
| --- | --- |
| L'adresse et la mise en place du serveur Noop 2 | L'essai de l'app avec un vrai compte |
| Qui paie l'IA du coach | La mise en ligne du coach |
| Les onglets de la barre | L'étape 6 |
