const categoryRules = [
  ['Tech', ['Electronics', 'Cell Phones', 'Video Games', 'Appliances']],
  ['Mode', ['Clothing', 'Beauty', 'Women', 'Men']],
  ['Logement', ['Home & Kitchen', 'Patio', 'Tools & Home Improvement', 'Kitchen']],
  ['Fournitures', ['Office Products', 'Arts, Crafts']],
];

export const categoryQuotas = {
  Tech: 35,
  Mode: 45,
  Logement: 45,
  Fournitures: 30,
  Autres: 25,
};

export const publishers = [
  ['seed-yasmine-ben-salem', 'Yasmine Ben Salem', 'yasmine.bensalem.9ach@gmail.com', 'Architecture', 'El Manar'],
  ['seed-amir-trabelsi', 'Amir Trabelsi', 'amir.trabelsi.9ach@gmail.com', 'Informatique', 'La Manouba'],
  ['seed-mariem-ghannem', 'Mariem Ghannem', 'mariem.ghannem.9ach@gmail.com', 'Médecine', 'La Rabta'],
  ['seed-aziz-jebali', 'Aziz Jebali', 'aziz.jebali.9ach@gmail.com', 'Génie civil', 'El Mourouj'],
  ['seed-sarra-ben-romdhane', 'Sarra Ben Romdhane', 'sarra.benromdhane.9ach@gmail.com', 'Droit', 'El Manar'],
  ['seed-oussema-kefi', 'Oussema Kefi', 'oussema.kefi.9ach@gmail.com', 'Électronique', 'Ariana'],
  ['seed-aya-mejri', 'Aya Mejri', 'aya.mejri.9ach@gmail.com', 'Économie', 'Montfleury'],
  ['seed-hamza-chouchene', 'Hamza Chouchene', 'hamza.chouchene.9ach@gmail.com', 'Design', 'La Marsa'],
  ['seed-inès-ayari', 'Inès Ayari', 'ines.ayari.9ach@gmail.com', 'Lettres', 'Manouba'],
  ['seed-riad-haddad', 'Riad Haddad', 'riad.haddad.9ach@gmail.com', 'Mathématiques', 'El Manar'],
  ['seed-nour-bouslama', 'Nour Bouslama', 'nour.bouslama.9ach@gmail.com', 'Pharmacie', 'Monastir'],
  ['seed-fares-gharbi', 'Fares Gharbi', 'fares.gharbi.9ach@gmail.com', 'Réseaux', 'Charguia'],
];

const reviewTexts = [
  'Article conforme à la description et retrait facile sur le campus.',
  'Vendeur ponctuel, produit propre et bien entretenu.',
  'Échange simple et sérieux. Je recommande ce vendeur.',
  'Réponse rapide et article en très bon état.',
  'Tout s’est bien passé lors de la remise en main propre.',
];

export function sourceCategory(row) {
  try {
    const values = JSON.parse(row.categories);
    return Array.isArray(values) ? String(values[0] ?? '') : '';
  } catch {
    return '';
  }
}

export function categoryFor(row) {
  const source = sourceCategory(row);
  for (const [category, fragments] of categoryRules) {
    if (fragments.some((fragment) => source.includes(fragment))) return category;
  }
  return 'Autres';
}

export function hash(value) {
  return [...value].reduce((total, char) => ((total * 31) + char.charCodeAt(0)) >>> 0, 7);
}

export function cleanTitle(value) {
  const normalized = String(value).replace(/\s+/g, ' ').trim();
  return normalized.length <= 120 ? normalized : `${normalized.slice(0, 117).trimEnd()}…`;
}

export function isCandidate(row) {
  const price = Number.parseFloat(String(row.final_price).replaceAll('"', ''));
  return Boolean(
    row.asin && row.title && row.image_url?.startsWith('https://') && Number.isFinite(price),
  );
}

export function demoPriceTnd(row) {
  const base = 12 + (hash(row.asin) % 240);
  const multiplier = categoryFor(row) === 'Tech' ? 2.8 : categoryFor(row) === 'Logement' ? 1.5 : 1;
  return Math.round(base * multiplier * 2) / 2;
}

export function listingDraft(row, index) {
  const [id, name, email, field, location] = publishers[index % publishers.length];
  const category = categoryFor(row);
  return {
    id: `seed-listing-${row.asin}`,
    data: {
      title: cleanTitle(row.title),
      description: `Article sélectionné pour une remise en main propre. Disponible près du campus et vérifié avant publication.`,
      imageUrl: row.image_url,
      priceTnd: demoPriceTnd(row),
      category,
      condition: ['Très bon état', 'Bon état', 'Comme neuf'][hash(row.asin) % 3],
      sellerId: id,
      seedPublisherId: id,
      sellerName: name,
      sellerEmail: email,
      sellerField: field,
      location,
      sourceRef: { provider: 'amazon', asin: row.asin },
      status: 'active',
      isSeedData: true,
    },
  };
}

export function bindListingToPublisher(listing, publisher) {
  if (!publisher?.uid || !publisher.displayName || !publisher.email || !publisher.field || !publisher.location) {
    throw new Error('A complete Firebase Auth publisher is required.');
  }
  const { seedPublisherId, ...listingData } = listing.data;
  return {
    id: listing.id,
    data: {
      ...listingData,
      sellerId: publisher.uid,
      sellerName: publisher.displayName,
      sellerEmail: publisher.email,
      sellerField: publisher.field,
      location: publisher.location,
    },
  };
}

export function reviewDraft(listing, index) {
  return {
    id: `seed-review-${listing.data.sourceRef.asin}`,
    data: {
      listingId: listing.id,
      sellerId: listing.data.sellerId,
      authorName: ['Lina', 'Mehdi', 'Rania', 'Walid', 'Sonia'][index % 5],
      rating: 4 + (index % 2),
      comment: reviewTexts[index % reviewTexts.length],
      isSeedData: true,
    },
  };
}
