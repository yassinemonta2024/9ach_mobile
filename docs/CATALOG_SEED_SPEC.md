# Catalog seed: French campus marketplace

## Objective

Populate the `nineeach26` Firestore database with a realistic, explicitly
synthetic French-language catalogue for the 9ach demonstration. The seed creates
180 listings, 12 fictional Tunisian publisher profiles that are real Firebase
Authentication accounts, mapped categories, French reviews, and one additional
Firebase Auth demo account.

## Source boundary

`amazon-products.csv` is used only to select product references and remote image
URLs. The seed does not retain source seller names, customer reviews, delivery
claims, URLs, or source prices. Every selected image URL must answer with HTTP
200 and an `image/*` content type at seed time.

## Data model

```text
categories/{id}              French category label and source-category mapping
publicProfiles/{authUid}     Fictional publisher display profile
listings/{listingId}         French listing with source ASIN reference and image URL
reviews/{reviewId}           Synthetic French seller review
users/{authUid}              Private profile for each Firebase Auth account
```

Public seed documents include `isSeedData: true`. Each publisher uses the same
Firebase Auth `uid` in `users`, `publicProfiles`, and the `sellerId` of its
listings, so the account can sign in and access its own profile. The requested
`@gmail.com` values are fictional, unverified demo identities: the application
must not send them verification or password-reset e-mails.

## Category mapping

- `Tech`: Electronics, Cell Phones & Accessories, Video Games, Appliances
- `Mode`: Clothing, Shoes & Jewelry, Beauty, Beauty & Personal Care
- `Logement`: Home & Kitchen, Patio/Lawn/Garden, Tools & Home Improvement
- `Fournitures`: Office Products, Arts/Crafts/Sewing
- `Autres`: Sports, Automotive, and other appropriate campus-use items

## Commands

```powershell
cd tools/catalog-seed
npm install
npm test
node seed.mjs --source 'C:\path\amazon-products.csv' --count 180 --dry-run

$env:GOOGLE_APPLICATION_CREDENTIALS='C:\safe\firebase-admin.json'
$env:NINEACH_DEMO_PASSWORD='choose-a-strong-local-demo-password'
$env:NINEACH_PUBLISHER_PASSWORD='choose-a-different-strong-local-demo-password'
node seed.mjs --source 'C:\path\amazon-products.csv' --count 180 --apply
```

## Boundaries

- Never commit the service-account key or demo password.
- Do not claim that a generated Gmail-formatted identity belongs to a person or
  that its mailbox exists. Do not use it for e-mail delivery.
- Do not present generated reviews as source customer reviews.
- The admin script is the only component allowed to create fictional publisher
  records; normal Flutter clients remain restricted by Firestore Rules.

## Acceptance criteria

- Exactly 180 listings are selected from distinct ASINs with verified images.
- Listings have French copy, a deterministic TND demo price, a mapped category,
  and a fictional Tunisian publisher.
- Seed reviews are French, synthetic, and reference a seeded listing.
- `demo@nineach.test` and all 12 publisher accounts can sign in once the Auth
  UI is wired. Their passwords exist only in the importer environment, never in
  Firestore or the repository.
- The script is repeatable and does not create duplicate listing/review/profile
  documents when rerun.
