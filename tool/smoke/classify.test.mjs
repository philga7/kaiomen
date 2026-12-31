import assert from 'node:assert/strict';
import test from 'node:test';

import {
  isForbiddenFirebaseRequest,
  isGuestSignUp,
  isGuestSignUpBody,
} from './classify.mjs';

test('allows Firebase startup and ignores the app origin', () => {
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://firebaseinstallations.googleapis.com/v1/projects/kindling/installations',
    ),
    false,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://identitytoolkit.googleapis.com/v2/projects/kindling/identityToolkit:getProjectConfig',
    ),
    false,
  );
  assert.equal(
    isForbiddenFirebaseRequest('http://127.0.0.1:9/main.dart.js'),
    false,
  );
});

test('rejects every Firestore request, reads too', () => {
  for (const path of [
    'v1/projects/p/databases/(default)/documents/users/a',
    'google.firestore.v1.Firestore/Listen/channel?TYPE=xmlhttp',
    'google.firestore.v1.Firestore/Listen/channel',
    'v1/projects/p/databases/(default)/documents:batchGet',
  ]) {
    assert.equal(
      isForbiddenFirebaseRequest(`https://firestore.googleapis.com/${path}`),
      true,
      path,
    );
  }
});

test('rejects Auth sign-in and Firestore writes', () => {
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://securetoken.googleapis.com/v1/token',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://firestore.googleapis.com/v1/projects/p/databases/(default)/documents:commit',
    ),
    true,
  );
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://firestore.googleapis.com/v1/projects/p/databases/(default)/documents/users/a',
    ),
    true,
  );
});

test('expects the guest sign-up, and only that Auth call', () => {
  const signUp =
    'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=k';
  assert.equal(isGuestSignUp(signUp), true);
  assert.equal(isForbiddenFirebaseRequest(signUp), false);

  for (const other of [
    'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',
    'https://identitytoolkit.googleapis.com/v1/accounts:signInWithIdp',
    'https://identitytoolkit.googleapis.com/v1/accounts:lookup',
    'https://securetoken.googleapis.com/v1/token',
    'https://example.com/?next=identitytoolkit.googleapis.com/v1/accounts:signUp',
    'not a url',
  ]) {
    assert.equal(isGuestSignUp(other), false, other);
  }
});

test('rejects a sign-up the smoke would not block', () => {
  assert.equal(
    isForbiddenFirebaseRequest(
      'https://staging-identitytoolkit.googleapis.com/v1/accounts:signUp',
    ),
    true,
  );
});

test('tells a guest sign-up from an email one by its body', () => {
  assert.equal(isGuestSignUpBody('{"returnSecureToken":true}'), true);
  assert.equal(isGuestSignUpBody(null), true);
  for (const body of [
    '{"email":"a@example.com","password":"x","returnSecureToken":true}',
    '{"idToken":"t","returnSecureToken":true}',
    'not json',
  ]) {
    assert.equal(isGuestSignUpBody(body), false, body);
  }
});
