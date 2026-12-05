import test from 'node:test';
import assert from 'node:assert/strict';
import { normalizeAdminCommand } from './admin-lib.mjs';

test('normalizes an email target without allowing an ambiguous UID', () => {
  assert.deepEqual(
    normalizeAdminCommand({ email: ' Admin@9ach.com ', promote: true }),
    { target: { kind: 'email', value: 'admin@9ach.com' }, action: 'promote' },
  );
});

test('requires exactly one target and one privileged action', () => {
  assert.throws(
    () => normalizeAdminCommand({ email: 'admin@9ach.com', uid: 'uid-1', promote: true }),
    /exactly one target/i,
  );
  assert.throws(
    () => normalizeAdminCommand({ email: 'admin@9ach.com', promote: true, suspend: true }),
    /exactly one action/i,
  );
});

test('accepts suspension and reactivation by UID', () => {
  assert.deepEqual(
    normalizeAdminCommand({ uid: 'firebase-uid-1', suspend: true }),
    { target: { kind: 'uid', value: 'firebase-uid-1' }, action: 'suspend' },
  );
  assert.deepEqual(
    normalizeAdminCommand({ uid: 'firebase-uid-1', reactivate: true }),
    { target: { kind: 'uid', value: 'firebase-uid-1' }, action: 'reactivate' },
  );
});
