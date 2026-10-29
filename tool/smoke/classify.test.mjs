import assert from 'node:assert/strict';
import test from 'node:test';

import { isForbiddenFirebaseRequest } from './classify.mjs';

test('allows Firebase startup and ignores the app origin', () => {
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://firebaseinstallations.googleapis.com/v1/projects/kindling/installations',
      'POST',
    ),
    false,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://identitytoolkit.googleapis.com/v2/projects/kindling/identityToolkit:getProjectConfig',
      'GET',
    ),
    false,
  );
  assert.equal(
    isForbiddenFirebaseRequest('http://127.0.0.1:9/main.dart.js', 'GET'),
    false,
  );
});

test('rejects Auth sign-in and Firestore writes', () => {
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',
      'POST',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://identitytoolkit.googleapis.com/v1/accounts:signUp',
      'POST',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://securetoken.googleapis.com/v1/token',
      'POST',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://firestore.googleapis.com/v1/projects/p/databases/(default)/documents:commit',
      'POST',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://firestore.googleapis.com/v1/projects/p/databases/(default)/documents/users/a',
      'PATCH',
    ),
    true,
  );
});
