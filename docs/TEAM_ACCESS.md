# Accès équipe — 9ach!

Ce document permet à l’équipe de savoir quels comptes utiliser, sans jamais
placer de mot de passe, clé Firebase Admin, jeton ou fichier de service dans
Git.

## Projet Firebase

- Projet : `nineach-dev`
- Base Cloud Firestore : `nineeach26`
- Console : <https://console.firebase.google.com/project/nineach-dev/overview>

## Comptes applicatifs

| Usage | Adresse de connexion |
| --- | --- |
| Modération | `admin@9ach.com` |
| Compte acheteur de démonstration | `demo@nineach.test` |
| Vendeur de démonstration | `mariem.ghannem.9ach@gmail.com` |
| Vendeur de démonstration | `yasmine.bensalem.9ach@gmail.com` |
| Vendeur de démonstration | `amir.trabelsi.9ach@gmail.com` |

Les autres comptes fictifs sont définis dans
`tools/catalog-seed/seed-lib.mjs`. Ils sont des identités de démonstration
utilisées uniquement dans Firebase Auth et dans l’application 9ach.

## Transmission des secrets

Les mots de passe de ces comptes et le fichier de compte de service Firebase
Admin doivent être transmis par le propriétaire du projet dans un gestionnaire
de mots de passe ou une conversation privée chiffrée. Ils ne doivent jamais
être ajoutés à GitHub, aux issues, aux captures d’écran, aux journaux CI ou aux
variables écrites en clair dans le dépôt.

Pour exécuter l’outil Admin localement, demandez au propriétaire :

1. le fichier de compte de service Firebase Admin, conservé hors du dépôt ;
2. les identifiants du compte de démonstration dont vous avez besoin ;
3. l’autorisation avant toute promotion, suspension ou réactivation de compte.

## Règle de sécurité

Ne réutilisez pas ces mots de passe pour un compte personnel. En cas de doute,
révoquez ou changez le mot de passe depuis Firebase Authentication et avertissez
l’équipe.
