import test from 'node:test';
import assert from 'node:assert/strict';
import {
  bindListingToPublisher,
  categoryFor,
  cleanTitle,
  isCandidate,
  listingDraft,
} from './seed-lib.mjs';

const row = {
  asin: 'B012345678',
  title: '  Casque audio compact pour les cours et les appels  ',
  image_url: 'https://m.media-amazon.com/images/I/example.jpg',
  final_price: '29.99',
  categories: '["Electronics", "Audio"]',
};

test('maps a source category to the French marketplace category', () => {
  assert.equal(categoryFor(row), 'Tech');
});

test('keeps a seed listing referenceable without copying source copy', () => {
  const listing = listingDraft(row, 0);
  assert.equal(listing.id, 'seed-listing-B012345678');
  assert.equal(listing.data.sourceRef.asin, 'B012345678');
  assert.equal(listing.data.category, 'Tech');
  assert.match(listing.data.description, /remise en main propre/);
});

test('binds every seeded listing to the publisher Firebase Auth uid', () => {
  const listing = listingDraft(row, 0);
  const bound = bindListingToPublisher(listing, {
    uid: 'firebase-auth-uid-yasmine',
    displayName: 'Yasmine Ben Salem',
    email: 'yasmine.bensalem.9ach@gmail.com',
    field: 'Architecture',
    location: 'El Manar',
  });

  assert.equal(bound.data.sellerId, 'firebase-auth-uid-yasmine');
  assert.equal(bound.data.sellerName, 'Yasmine Ben Salem');
  assert.equal('seedPublisherId' in bound.data, false);
});

test('rejects records without an HTTPS image URL or numeric price', () => {
  assert.equal(isCandidate({...row, image_url: ''}), false);
  assert.equal(isCandidate({...row, final_price: 'null'}), false);
  assert.ok(cleanTitle('a'.repeat(121)).length <= 120);
});
