import fs from 'node:fs';
import process from 'node:process';
import { parse } from 'csv-parse/sync';
import { applicationDefault, getApps, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import {
  bindListingToPublisher,
  categoryQuotas,
  isCandidate,
  listingDraft,
  publishers,
  reviewDraft,
} from './seed-lib.mjs';

const args = new Map(process.argv.slice(2).map((value, index, all) =>
  value.startsWith('--') ? [value.slice(2), all[index + 1]] : null,
).filter(Boolean));
const source = args.get('source');
const count = Number(args.get('count') ?? 180);
const apply = process.argv.includes('--apply');

if (!source || !Number.isInteger(count) || count !== 180) {
  throw new Error('Usage: node seed.mjs --source <amazon-products.csv> --count 180 [--dry-run|--apply]');
}

const rows = parse(fs.readFileSync(source, 'utf8'), { columns: true, skip_empty_lines: true });
const candidates = rows.filter(isCandidate);

async function isWorkingImage(url) {
  const attempt = async (method) => {
    const response = await fetch(url, {
      method,
      redirect: 'follow',
      headers: method === 'GET' ? { Range: 'bytes=0-0' } : undefined,
      signal: AbortSignal.timeout(15000),
    });
    return response.ok && response.headers.get('content-type')?.startsWith('image/');
  };
  try {
    return await attempt('HEAD') || await attempt('GET');
  } catch {
    return false;
  }
}

async function selectListings() {
  const selected = [];
  for (const [category, quota] of Object.entries(categoryQuotas)) {
    let accepted = 0;
    for (const row of candidates.filter((candidate) => listingDraft(candidate, 0).data.category === category)) {
      if (accepted === quota) break;
      if (await isWorkingImage(row.image_url)) {
        selected.push(listingDraft(row, selected.length));
        accepted++;
      }
    }
    if (accepted !== quota) throw new Error(`Only ${accepted}/${quota} working-image records found for ${category}.`);
  }
  return selected;
}

const listings = await selectListings();
if (listings.length !== count) throw new Error(`Expected ${count} listings, received ${listings.length}.`);
console.log(`Validated ${listings.length} image URLs from ${candidates.length} candidates.`);

if (!apply) {
  console.log('Dry run succeeded. Re-run with --apply and local Admin credentials to write Firestore.');
  process.exit(0);
}

const password = process.env.NINEACH_DEMO_PASSWORD;
if (!password || password.length < 12) throw new Error('Set NINEACH_DEMO_PASSWORD to at least 12 characters.');
const publisherPassword = process.env.NINEACH_PUBLISHER_PASSWORD;
if (!publisherPassword || publisherPassword.length < 12) {
  throw new Error('Set NINEACH_PUBLISHER_PASSWORD to at least 12 characters.');
}
const { getAuth } = await import('firebase-admin/auth');
const app = getApps()[0] ?? initializeApp({ credential: applicationDefault(), projectId: 'nineach-dev' });
const auth = getAuth(app);
const db = getFirestore(app, 'nineeach26');

async function getOrCreateUser({ email, password, displayName }) {
  try {
    return await auth.getUserByEmail(email);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
    return auth.createUser({ email, password, displayName, emailVerified: false, disabled: false });
  }
}

const demoUser = await getOrCreateUser({
  email: 'demo@nineach.test',
  password,
  displayName: 'Compte démo 9ach',
});

const authenticatedPublishers = [];
for (const [seedId, displayName, email, field, location] of publishers) {
  const user = await getOrCreateUser({ email, password: publisherPassword, displayName });
  authenticatedPublishers.push({ seedId, uid: user.uid, displayName, email, field, location });
}
const publisherBySeedId = new Map(authenticatedPublishers.map((publisher) => [publisher.seedId, publisher]));
const boundListings = listings.map((listing) => {
  const publisher = publisherBySeedId.get(listing.data.seedPublisherId);
  if (!publisher) throw new Error(`Missing publisher for ${listing.id}.`);
  return bindListingToPublisher(listing, publisher);
});

const write = db.batch();
for (const [id, label] of Object.entries({ Tech: 'Tech', Mode: 'Mode', Logement: 'Logement', Fournitures: 'Fournitures', Autres: 'Autres' })) {
  write.set(db.collection('categories').doc(id.toLowerCase()), { id, label, isSeedData: true });
}
for (const publisher of authenticatedPublishers) {
  write.set(db.collection('publicProfiles').doc(publisher.uid), {
    id: publisher.uid,
    displayName: publisher.displayName,
    email: publisher.email,
    field: publisher.field,
    location: publisher.location,
    ratingAverage: 4.7,
    reviewCount: 8,
    isSeedData: true,
  });
  write.set(db.collection('users').doc(publisher.uid), {
    displayName: publisher.displayName,
    school: 'Université de Tunis',
    field: publisher.field,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
  }, { merge: true });
}
for (const [index, listing] of boundListings.entries()) {
  write.set(db.collection('listings').doc(listing.id), { ...listing.data, publishedAt: FieldValue.serverTimestamp() });
  write.set(db.collection('reviews').doc(reviewDraft(listing, index).id), { ...reviewDraft(listing, index).data, createdAt: FieldValue.serverTimestamp() });
}
write.set(db.collection('users').doc(demoUser.uid), {
  displayName: 'Compte démo 9ach', school: 'Université de Tunis', field: 'Informatique',
  createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp(),
}, { merge: true });
await write.commit();
console.log(`Seeded ${boundListings.length} listings, ${authenticatedPublishers.length} Firebase Auth publishers, ${boundListings.length} reviews, and demo@nineach.test.`);
