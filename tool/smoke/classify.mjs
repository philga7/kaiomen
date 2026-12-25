const signIn = /identitytoolkit\.googleapis\.com\/.*accounts:(signIn|signUp)/i;
const secureToken = /securetoken\.googleapis\.com\/.*\/token/i;
const firestoreHost = /(^|\.)firestore\.googleapis\.com$/i;

// The silent guest sign-in after onboarding (KIN-26). The smoke blocks it, so
// CI never creates an account.
export function isGuestSignUp(rawUrl) {
  let url;
  try {
    url = new URL(rawUrl);
  } catch {
    return false;
  }
  return (
    url.hostname === 'identitytoolkit.googleapis.com' &&
    url.pathname.endsWith('/accounts:signUp')
  );
}

// Email sign-up and linking post to the same address, with these fields.
export function isGuestSignUpBody(body) {
  if (!body) return true;
  try {
    const fields = JSON.parse(body);
    return !('email' in fields || 'password' in fields || 'idToken' in fields);
  } catch {
    return false;
  }
}

export function isForbiddenFirebaseRequest(rawUrl, method) {
  let url;
  try {
    url = new URL(rawUrl);
  } catch {
    return false;
  }
  if (isGuestSignUp(rawUrl)) return false;
  const verb = (method || 'GET').toUpperCase();
  if (signIn.test(url.href) || secureToken.test(url.href)) return true;
  if (!firestoreHost.test(url.hostname)) return false;
  if (verb !== 'GET' && verb !== 'HEAD') return true;
  return /:(commit|write|batchWrite)/i.test(url.pathname);
}
