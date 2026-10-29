const signIn = /identitytoolkit\.googleapis\.com\/.*accounts:(signIn|signUp)/i;
const secureToken = /securetoken\.googleapis\.com\/.*\/token/i;
const firestoreHost = /(^|\.)firestore\.googleapis\.com$/i;

export function isForbiddenFirebaseRequest(rawUrl, method) {
  let url;
  try {
    url = new URL(rawUrl);
  } catch {
    return false;
  }
  const verb = (method || 'GET').toUpperCase();
  if (signIn.test(url.href) || secureToken.test(url.href)) return true;
  if (!firestoreHost.test(url.hostname)) return false;
  if (verb !== 'GET' && verb !== 'HEAD') return true;
  return /:(commit|write|batchWrite)/i.test(url.pathname);
}
