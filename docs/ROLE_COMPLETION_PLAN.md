# Plan d’implémentation : rôles et fonctionnalités complètes

## Vue d’ensemble

Cette séquence complète les parcours étudiant et modérateur par tranches
verticales. Chaque étape garde les comptes et les flux actuels fonctionnels.
Le statut du premier modérateur est volontairement séparé : il requiert une
désignation explicite de la personne responsable.

## Décisions d’architecture

- `member` et `moderator` sont des autorisations, pas deux applications.
- Le statut de compte et le rôle sont écrits par l’outil Admin, jamais par
  Flutter.
- Une annonce retirée est masquée de la découverte mais conservée pour audit.
- Les offres sont validées avec une transaction et les règles exigent que
  l’annonce soit encore active au moment de l’acceptation.
- La moyenne d’un profil est calculée depuis les avis autorisés; aucun client
  ne peut modifier un compteur ou une moyenne.

## Phase 1 — Fondations d’autorisation

### Tâche 1 : contrat de rôle et migration compatible

**Description :** définir `member`, `moderator`, `active` et `suspended`, sans
exclure les anciens documents.

**Acceptation :**
- [ ] les comptes actuels conservent l’accès normal ;
- [ ] un document suspendu ne peut plus publier, offrir, discuter ou modifier ;
- [ ] aucun client ne peut écrire `role` ou `accountStatus`.

**Vérification :** tests de règles + `flutter test`.

**Fichiers :** `firestore.rules`, contrat de rôle, tests.

### Tâche 2 : outil local d’administration et attribution contrôlée

**Description :** créer un outil Admin SDK documenté pour promouvoir,
suspendre et réactiver par UID, sans secret en source.

**Acceptation :**
- [ ] l’outil refuse une opération incomplète ;
- [ ] il ne révèle ni clé ni mot de passe ;
- [ ] sa sortie indique uniquement l’UID et l’action accomplie.

**Vérification :** test Node de validation à blanc.

**Dépendance :** Tâche 1; promotion réelle après désignation humaine.

### Point de contrôle — Autorisation

- [ ] tests et analyse verts ;
- [ ] tentative client de promotion/suspension refusée ;
- [ ] aucune donnée existante devenue inaccessible.

## Phase 2 — Parcours vendeur transactionnel

### Tâche 3 : modifier, retirer et marquer vendue une annonce

**Acceptation :**
- [ ] le propriétaire peut modifier les champs permis ;
- [ ] il peut supprimer son annonce et la marquer vendue ;
- [ ] les annonces `sold`/`removed` ne paraissent plus dans le feed actif.

**Vérification :** tests de dépôt et manuel avec compte vendeur.

**Dépendance :** Tâche 1.

### Tâche 4 : accepter une seule offre active

**Acceptation :**
- [ ] l’acceptation atomique passe l’offre à `accepted` et l’annonce à
  `reserved` ;
- [ ] une deuxième offre ne peut pas être acceptée ;
- [ ] une offre refusée ou périmée ne modifie pas l’annonce.

**Vérification :** tests de transaction/règles et deux comptes de démonstration.

**Dépendance :** Tâche 3.

### Point de contrôle — Vendeur

- [ ] offre, messagerie et annonces existantes restent fonctionnelles ;
- [ ] le vendeur voit clairement les états disponible, réservée, vendue et
  retirée.

## Phase 3 — Parcours acheteur persistant

### Tâche 5 : favoris, offres et achats visibles

**Acceptation :**
- [ ] les favoris persistent par utilisateur ;
- [ ] les offres envoyées sont visibles sans fouiller le profil ;
- [ ] le statut mis à jour apparaît en temps réel.

**Vérification :** tests Firestore et widget.

**Dépendance :** Tâche 1.

### Tâche 6 : avis après vente

**Acceptation :**
- [ ] seul l’acheteur d’une offre acceptée sur une annonce vendue peut noter ;
- [ ] un seul avis est possible par transaction ;
- [ ] les avis et la moyenne apparaissent sur le profil.

**Vérification :** tests de règles et profil.

**Dépendance :** Tâche 4.

### Point de contrôle — Acheteur

- [ ] recherche, offre, chat, suivi et avis fonctionnent pour deux comptes ;
- [ ] les données d’essai existantes sont toujours visibles.

## Phase 4 — Modération

### Tâche 7 : signalement d’annonce et de profil

**Acceptation :**
- [ ] un étudiant crée un signalement français, borné et traçable ;
- [ ] le signalement ne rend pas de données privées publiques ;
- [ ] le déclarant voit son propre état.

**Vérification :** test de validation et règle Firestore.

**Dépendance :** Tâche 1.

### Tâche 8 : tableau modérateur, retrait et suspension

**Acceptation :**
- [ ] seul un modérateur désigné voit le tableau ;
- [ ] il peut résoudre un signalement, masquer/restaurer une annonce et
  suspendre/réactiver un compte ;
- [ ] ces actions produisent un motif et une date d’audit.

**Vérification :** deux sessions membre + une session modérateur.

**Dépendance :** Tâches 2 et 7.

### Tâche 9 : catégories gérées par le modérateur

**Acceptation :**
- [x] les catégories visibles sont lues depuis Firestore avec repli sûr ;
- [x] le modérateur peut créer, renommer et archiver ;
- [x] une catégorie archivée ne peut plus être choisie pour une nouvelle
  annonce sans invalider les anciennes.

**Implémentation :** `MarketplaceCategoryRepository`, écran de gestion réservé
aux modérateurs, sélection dans la publication, la modification et la recherche,
et contrôle d’accès dans `firestore.rules`. Une catégorie renommée est archivée
sous son ancien nom afin de conserver les annonces existantes.

**Vérification :** `flutter analyze` et `flutter test` passent. Le Firestore
Emulator démarre et charge les règles; les scénarios Auth membre/modérateur
restent à vérifier avec deux comptes de test.

**Dépendance :** Tâche 8.

## Phase 5 — Livraison

### Tâche 10 : tests de non-régression et guide opératoire

**Acceptation :**
- [ ] `flutter analyze`, `flutter test` et APK debug réussissent ;
- [ ] les règles/indexes sont déployés seulement après vérification Emulator ;
- [ ] le guide explique la désignation et la révocation d’un modérateur.

**Dépendance :** phases 1 à 4.

## Risques et protections

| Risque | Impact | Protection |
| --- | --- | --- |
| promotion accidentelle | élevé | UID explicite, outil local, aucune UI de promotion membre |
| offre doublement acceptée | élevé | transaction + règle vérifiant l’annonce active |
| données seed bloquées | élevé | compatibilité des champs absents et tests avec données existantes |
| Storage non activé | moyen | pas de fausse promesse d’import photo ; décision séparée |
| règles trop permissives | élevé | Emulator Suite et défaut-refus |

## Approbation requise

Approuver ce plan et fournir l’e-mail de démonstration ou l’UID du premier
modérateur. Ensuite l’implémentation démarre à la Tâche 1 et reste testée à
chaque point de contrôle.
