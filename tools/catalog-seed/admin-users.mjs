import process from 'node:process';
import { applicationDefault, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { normalizeAdminCommand } from './admin-lib.mjs';

function flags(argv) {
  const values = {};
  for (let index = 0; index < argv.length; index++) {
    const token = argv[index];
    if (!token.startsWith('--')) continue;
    const key = token.slice(2);
    const next = argv[index + 1];
    values[key] = next?.startsWith('--') || next == null ? true : next;
  }
  return values;
}

const args = flags(process.argv.slice(2));
const command = normalizeAdminCommand({
  email: args.email,
  uid: args.uid,
  promote: args.promote === true,
  suspend: args.suspend === true,
  reactivate: args.reactivate === true,
});
const apply = args.apply === true;

const app = getApps()[0] ?? initializeApp({
  credential: applicationDefault(),
  projectId: 'nineach-dev',
});
const auth = getAuth(app);
const db = getFirestore(app, 'nineeach26');
const user = command.target.kind === 'email'
  ? await auth.getUserByEmail(command.target.value)
  : await auth.getUser(command.target.value);

if (!apply) {
  console.log(`Checked ${user.uid}. Re-run with --apply to ${command.action}.`);
  process.exit(0);
}

switch (command.action) {
  case 'promote':
    await db.collection('users').doc(user.uid).set({
      role: 'moderator',
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    break;
  case 'suspend':
    await auth.updateUser(user.uid, { disabled: true });
    await db.collection('users').doc(user.uid).set({
      accountStatus: 'suspended',
      moderatedAt: FieldValue.serverTimestamp(),
      moderatedBy: 'admin-tool',
    }, { merge: true });
    break;
  case 'reactivate':
    await auth.updateUser(user.uid, { disabled: false });
    await db.collection('users').doc(user.uid).set({
      accountStatus: 'active',
      moderatedAt: FieldValue.serverTimestamp(),
      moderatedBy: 'admin-tool',
    }, { merge: true });
    break;
}

console.log(`Applied ${command.action} to ${user.uid}.`);
