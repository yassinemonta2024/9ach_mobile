# Spec: finalisation des rôles et des parcours marketplace

## Objectif

Terminer les rôles exigés par le cahier des charges sans casser les flux
Firebase déjà livrés. Un même étudiant est à la fois acheteur et vendeur ; les
personas « nouvel étudiant » et « étudiant en fin de cycle » restent donc des
profils de démonstration, et non des rôles techniques distincts. Un modérateur
est le seul rôle élevé.

La livraison est réussie lorsque :

- un étudiant actif peut publier, modifier, supprimer, marquer vendu et suivre
  ses annonces ;
- un étudiant actif peut rechercher, faire une offre, suivre son statut,
  discuter et laisser un avis après une vente ;
- un modérateur désigné peut traiter un signalement, masquer une annonce,
  suspendre un compte et gérer les catégories ;
- aucune application cliente ne peut s’attribuer un rôle, suspendre un autre
  compte ou modifier une note ;
- les 180 annonces, les comptes de démonstration et les offres/messages déjà
  stockés restent lisibles et fonctionnels.

## Hypothèses à valider

1. Le rôle élevé sera `moderator`; tous les autres comptes sont `member`.
2. Une suspension bloque les opérations marketplace tout en laissant le compte
   lire son propre état pour afficher un écran explicatif.
3. La suppression modérateur est un masquage auditable (`removed`) plutôt
   qu’une suppression définitive de l’annonce.
4. L’application reste en français et conserve le modèle Firebase Auth +
   Cloud Firestore actuel, base nommée `nineeach26`.
5. L’import de photos depuis la caméra/galerie demeure bloqué tant que Firebase
   Storage/Blaze n’est pas explicitement autorisé. Le produit n’affichera pas
   cette capacité comme si elle était disponible.

## Pile technique

- Flutter / Dart, Provider
- Firebase Authentication (e-mail/mot de passe)
- Cloud Firestore, base `nineeach26`
- Firebase Admin SDK uniquement dans un outil local d’administration, avec la
  clé déjà conservée hors du dépôt

## Commandes

```powershell
flutter pub get
flutter analyze
flutter test
firebase deploy --only firestore:nineeach26:rules,firestore:nineeach26:indexes
flutter build apk --debug
```

Les opérations d’attribution ou de suspension utilisent un outil local et des
variables d’environnement; elles ne doivent jamais être lancées avec une clé ou
un mot de passe inscrit dans le dépôt.

## Structure concernée

```text
firestore.rules                         autorisation côté serveur
firestore.indexes.json                  index des nouvelles requêtes
lib/core/                               contrat de rôle et session
lib/data/                               accès Firestore transactionnels
lib/features/profile/                   annonces et profil personnel
lib/features/activity/                  offres envoyées et reçues
lib/features/report/                    création d’un signalement
lib/features/moderation/                tableau modérateur
tools/catalog-seed/                     outil local privilégié d’administration
test/                                   contrats, règles et widgets
docs/                                   décisions et mode opératoire
```

## Contrat de données et droits

| Donnée | Étudiant actif | Modérateur | Écriture privilégiée |
| --- | --- | --- | --- |
| `users/{uid}` | lit/modifie son profil usuel | lit l’état ciblé, suspend/réactive | `role` et `accountStatus` seulement via outil Admin |
| `publicProfiles/{uid}` | lit tous, modifie le sien sans note | lit tous | notes calculées à la lecture des avis |
| `listings/{id}` | crée/modifie/supprime les siennes, marque vendue | masque/restaure avec motif | aucune attribution client de vendeur |
| `offers/{id}` | crée pour une annonce active tierce, voit les siennes | lecture si nécessaire au traitement | vendeur seul : `pending → accepted/refused` |
| `reviews/{id}` | un avis après une transaction vendue éligible | lecture | pas de note agrégée client |
| `reports/{id}` | crée/lit son signalement | lit et résout | statut/modération uniquement modérateur |
| `categories/{id}` | lecture | crée/modifie/archive | modérateur uniquement |

Les documents historiques sans `role` ou `accountStatus` sont considérés comme
des comptes actifs de type `member` pour préserver le catalogue et les comptes
déjà créés. Seul `accountStatus == 'suspended'` retire les autorisations.

## Style de code

Les widgets ne contiennent pas de règles d’autorisation. Les écritures vont
dans un dépôt, valident les entrées et retournent une erreur française
actionnable. L’autorisation définitive reste dans les règles Firestore.

```dart
Future<void> markListingSold(String listingId) async {
  final user = _requireUser();
  await _firestore.collection('listings').doc(listingId).update({
    'status': 'sold',
    'updatedAt': FieldValue.serverTimestamp(),
  });
}
```

## Stratégie de tests

- Tests unitaires : transitions de statut, validation et mappage Firestore.
- Tests de widgets : actions vendeur/acheteur, états vides et retours visuels.
- Tests de règles dans l’Emulator Suite : absence de privilège client,
  propriété d’annonce, une seule offre acceptée et droits du modérateur.
- Vérification manuelle avec deux comptes Auth distincts et un modérateur
  explicitement désigné.

## Limites

Toujours : valider les entrées, conserver les règles en défaut-refus, préserver
la compatibilité des données existantes et tester après chaque tranche.

Demander avant : activer Firebase Storage/Blaze, Cloud Functions/FCM, ajouter
une dépendance, ou désigner/promouvoir un compte modérateur réel.

Jamais : stocker une clé Admin ou un mot de passe dans le dépôt, faire confiance
au rôle/statut envoyé par le client, ni assouplir les règles pour débloquer une
interface.

## Question ouverte bloquante

Quel compte Firebase Auth existant doit devenir le premier modérateur ? Il faut
un e-mail de démonstration ou un UID précis. Aucune promotion ne sera exécutée
avant cette désignation explicite.
