import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';

import { chromium, webkit } from 'playwright';
import pngjs from 'pngjs';

import {
  isForbiddenFirebaseRequest,
  isGuestSignUp,
  isGuestSignUpBody,
} from './classify.mjs';
import { fetchFollowing } from './fetch.mjs';
import { startStaticServer } from './server.mjs';

const { PNG } = pngjs;

const root = path.resolve(import.meta.dirname, '../..');
const artifactsDir =
  process.env.SMOKE_ARTIFACT_DIR ?? path.join(root, 'tool/smoke/artifacts');
const bookPath = '/assets/assets/content/discipline/books/genesis.json';
const storiesPath = '/assets/assets/content/big_story/index.json';
const lightParchment = [0xf7, 0xf6, 0xf2];
const darkParchment = [0x17, 0x16, 0x14];

function expectedSha() {
  if (process.env.SMOKE_EXPECT_SHA) return process.env.SMOKE_EXPECT_SHA;
  return execFileSync('git', ['rev-parse', 'HEAD'], {
    cwd: root,
    encoding: 'utf8',
  }).trim();
}

// KIN-155: previews sit behind Cloudflare Access. The CI service token
// (kaiomen-ci-smoke) is sent as two headers, only to the preview's own origin,
// never in a URL and never printed.
function accessHeaders() {
  const id = process.env.CF_ACCESS_CLIENT_ID ?? '';
  const secret = process.env.CF_ACCESS_CLIENT_SECRET ?? '';
  if (!id || !secret) return {};
  return { 'CF-Access-Client-Id': id, 'CF-Access-Client-Secret': secret };
}

function hasAccessToken() {
  return Object.keys(accessHeaders()).length > 0;
}

function sameOrigin(url, origin) {
  try {
    return new URL(url).origin === origin;
  } catch {
    return false;
  }
}

function isLocal(base) {
  const host = new URL(base).hostname;
  return host === '127.0.0.1' || host === 'localhost';
}

// Pages are fetched as a browser navigates to them. Cloudflare Previews run a
// no-op Worker script, and with a script the SPA fallback (index.html for a
// route) answers only navigation requests; production has no script.
const NAVIGATE = { 'Sec-Fetch-Mode': 'navigate', 'Sec-Fetch-Dest': 'document' };
const PAGES = new Set(['/', '/profile']);

function fetchResource(base, pathname) {
  const headers = PAGES.has(pathname)
    ? { ...NAVIGATE, ...accessHeaders() }
    : accessHeaders();
  return fetchFollowing(new URL(pathname, base).toString(), headers);
}

// Adds the Access headers to requests for the preview's own origin only.
// Sending them to gstatic (canvaskit) or font hosts would fail those hosts'
// CORS checks, and Flutter would never draw.
async function grantAccess(context, base) {
  if (!hasAccessToken() || isLocal(base)) return;
  const origin = new URL(base).origin;
  const headers = accessHeaders();
  await context.route('**/*', (route) => {
    const request = route.request();
    if (!sameOrigin(request.url(), origin)) return route.continue();
    return route.continue({ headers: { ...request.headers(), ...headers } });
  });
}

// Aborts the silent guest sign-in (KIN-26), so CI never creates a real account.
// Call it after grantAccess: Playwright runs the last registered route first.
async function blockGuestSignUp(context) {
  let onboarded = false;
  let early = 0;
  let late = 0;
  let notGuest = 0;
  await context.route(
    (url) => isGuestSignUp(url.href),
    (route) => {
      if (!isGuestSignUpBody(route.request().postData())) notGuest += 1;
      else if (onboarded) late += 1;
      else early += 1;
      return route.abort();
    },
  );
  return {
    // Call it just before pressing Get Started.
    allow() {
      onboarded = true;
    },
    async expectAfterOnboarding() {
      if (early > 0) {
        throw new Error('guest sign-in was tried before onboarding finished');
      }
      for (let waited = 0; late === 0 && waited < 20000; waited += 250) {
        await new Promise((resolve) => setTimeout(resolve, 250));
      }
      if (late === 0) {
        throw new Error('guest sign-in was never tried after onboarding');
      }
      if (notGuest > 0) {
        throw new Error('a sign-up that was not a guest one was tried');
      }
    },
  };
}

async function confirmBuild(base) {
  const version = await fetchResource(base, '/version.json');
  if (version.status !== 200) {
    throw new Error(`version.json returned ${version.status}`);
  }
  if (version.contentType.includes('text/html')) {
    throw new Error('version.json was served as HTML');
  }
  let sha;
  try {
    sha = JSON.parse(version.body).sha;
  } catch {
    throw new Error('version.json was not JSON');
  }
  const expected = expectedSha();
  if (sha !== expected) {
    throw new Error(
      `This URL serves ${sha ?? 'no sha'}, expected ${expected}. Refusing to smoke a different build.`,
    );
  }
}

// The live Big Stories, as the build under test lists them.
async function liveStories(base) {
  const index = await fetchResource(base, storiesPath);
  if (index.status !== 200) {
    throw new Error(`${storiesPath} returned ${index.status}`);
  }
  let stories;
  try {
    stories = JSON.parse(index.body).stories;
  } catch {
    throw new Error(`${storiesPath} was not JSON`);
  }
  if (!Array.isArray(stories) || stories.length === 0) {
    throw new Error(`${storiesPath} lists no stories`);
  }
  return { first: stories[0].title, count: Math.min(stories.length, 50) };
}

async function hostChecks(base) {
  const paths = ['/', '/main.dart.js', bookPath, '/profile', '/assets/nope.json'];
  const recorded = {};
  for (const pathname of paths) {
    recorded[pathname] = await fetchResource(base, pathname);
  }

  const shell = recorded['/profile'];
  if (shell.status !== 200 || !shell.contentType.includes('text/html')) {
    throw new Error(
      `/profile returned ${shell.status} ${shell.contentType}, expected the app shell`,
    );
  }
  if (!shell.body.includes('flutter') && !shell.body.includes('<html')) {
    throw new Error('/profile did not return the Flutter shell');
  }

  const script = recorded['/main.dart.js'];
  if (script.status !== 200 || !/javascript/i.test(script.contentType)) {
    throw new Error(
      `main.dart.js returned ${script.status} ${script.contentType}`,
    );
  }
  if (script.body.trimStart().startsWith('<')) {
    throw new Error('main.dart.js body is HTML');
  }

  const book = recorded[bookPath];
  if (book.status !== 200 || !book.contentType.includes('json')) {
    throw new Error(
      `${bookPath} returned ${book.status} ${book.contentType}`,
    );
  }
  if (book.body.trimStart().startsWith('<')) {
    throw new Error(`${bookPath} body is HTML`);
  }

  // A missing file must never come back as if it were that file. The local
  // server and a Cloudflare Preview (no-op script, non-navigation request)
  // answer 404. Production, which has no script, answers with the app shell
  // (200, text/html), which the app cannot mistake for JSON.
  const missing = recorded['/assets/nope.json'];
  const missingIs404 = missing.status === 404;
  const missingIsShell =
    missing.status === 200 &&
    missing.contentType.includes('text/html') &&
    missing.body.includes('<html');
  if (!missingIs404 && !missingIsShell) {
    throw new Error(
      `/assets/nope.json returned ${missing.status} ${missing.contentType}`,
    );
  }

  fs.mkdirSync(artifactsDir, { recursive: true });
  const headers = {};
  for (const pathname of ['/', '/main.dart.js', bookPath]) {
    headers[pathname] = {
      status: recorded[pathname].status,
      'content-type': recorded[pathname].contentType,
      'cache-control': recorded[pathname].cacheControl,
    };
  }
  fs.writeFileSync(
    path.join(artifactsDir, 'headers.json'),
    `${JSON.stringify(headers, null, 2)}\n`,
  );
}

async function enableSemantics(page, readyButton) {
  const placeholder = page.locator('flt-semantics-placeholder');
  await placeholder.waitFor({ state: 'attached', timeout: 90000 });
  // The placeholder is parked off-screen. A normal click never reaches it.
  await placeholder.dispatchEvent('click');
  await page
    .getByRole('button', {
      name: readyButton ?? /CONTINUE|Continue|Get Started|Light|Dark|Back to home/,
    })
    .first()
    .waitFor({ state: 'visible', timeout: 30000 });
}

async function openFresh(page, base, pathname, readyButton) {
  await page.goto(new URL(pathname, base).toString(), {
    waitUntil: 'load',
    timeout: 120000,
  });
  await enableSemantics(page, readyButton);
}

function distance(a, b) {
  return Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
}

async function sampleGutter(page) {
  const buffer = await page.screenshot({ type: 'png' });
  const png = PNG.sync.read(buffer);
  const x = Math.max(0, png.width - 24);
  const y = 120;
  const index = (png.width * y + x) << 2;
  return [png.data[index], png.data[index + 1], png.data[index + 2]];
}

async function expectGutter(page, mode) {
  const want = mode === 'light' ? lightParchment : darkParchment;
  const other = mode === 'light' ? darkParchment : lightParchment;
  let last = null;
  for (let attempt = 0; attempt < 20; attempt += 1) {
    last = await sampleGutter(page);
    if (distance(last, want) <= 24 && distance(last, want) < distance(last, other)) {
      return;
    }
    await page.waitForTimeout(250);
  }
  throw new Error(`gutter looked like ${last?.join(',')} in ${mode}`);
}

async function expectVisible(page, text) {
  const all = page.getByText(text, { exact: false });
  await all.first().waitFor({ state: 'attached', timeout: 30000 });
  const count = await all.count();
  for (let i = 0; i < count; i += 1) {
    const item = all.nth(i);
    try {
      await item.scrollIntoViewIfNeeded({ timeout: 2000 });
    } catch {
      // Another copy of this text may be the one on screen.
    }
    if (await item.isVisible()) return;
  }
  throw new Error(`missing visible text: ${text}`);
}

async function expectAbsent(page, text) {
  if ((await page.getByText(text, { exact: true }).count()) > 0) {
    throw new Error(`expected ${text} to be absent`);
  }
}

async function expectGuestZero(page, { streak }) {
  await expectVisible(page, 'Guest');
  await expectVisible(page, 'Seeker');
  await expectVisible(page, '0 XP');
  await expectVisible(page, '500 XP to Sojourner');
  await expectVisible(page, streak);
  await expectAbsent(page, 'Active');
  await expectAbsent(page, 'Alex S.');
  await expectAbsent(page, 'Milestones');
  await expectAbsent(page, 'First Spark');
  await expectAbsent(page, 'Lvl 14');
}

// Home in the Ledger look (KIN-173): no name, the XP line over the gold bar,
// and the streak count beside "days in a row".
async function expectHomeZero(page) {
  await expectVisible(page, 'Seeker');
  await expectVisible(page, '0 XP · Seeker');
  await expectVisible(page, '500 to Sojourner');
  await expectVisible(page, 'days in a row');
  await expectAbsent(page, 'Active');
  await expectAbsent(page, 'Alex S.');
  await expectAbsent(page, 'Lvl 14');
}

async function openFirstStoryFromHome(page, stories) {
  await expectHomeZero(page);
  await expectVisible(page, stories.first);
  await expectVisible(page, `Story 1 of ${stories.count}`);
  const startButton = page.getByRole('button', { name: 'Start', exact: true });
  await startButton.scrollIntoViewIfNeeded();
  await startButton.focus();
  await page.keyboard.press('Enter');
  await page.waitForURL(/\/story\/1\/?$/, { timeout: 30000 });
  await expectVisible(page, stories.first.toUpperCase());
  await expectVisible(page, `Story 1 of ${stories.count}`);
  await page.getByRole('button', { name: 'Back' }).click();
  await page.waitForURL(/\/home\/?$/, { timeout: 30000 });
}

async function finishQuizForXp(browser, base, stories) {
  const context = await browser.newContext({
    locale: 'en-US',
    viewport: { width: 390, height: 844 },
    serviceWorkers: 'block',
  });
  await grantAccess(context, base);
  const guest = await blockGuestSignUp(context);
  const violations = [];
  context.on('request', (request) => {
    let pathname = '';
    try {
      pathname = new URL(request.url()).pathname;
    } catch {
      pathname = '';
    }
    if (isForbiddenFirebaseRequest(request.url(), request.method())) {
      let host = 'unknown';
      try {
        host = new URL(request.url()).host;
      } catch {
        host = 'unknown';
      }
      violations.push(`${request.method()} ${host}${pathname}`);
    }
  });
  const page = await context.newPage();
  try {
    await openFresh(page, base, '/');
    await page.waitForURL(/\/onboarding\/welcome\/?$/, { timeout: 60000 });
    await page.getByRole('button', { name: /CONTINUE/ }).click();
    await page.getByRole('button', { name: /^Continue$/ }).click();
    guest.allow();
    await page.getByRole('button', { name: /Get Started/ }).click();
    await page.waitForURL(/\/home\/?$/, { timeout: 30000 });
    await expectVisible(page, '0 XP');
    await expectVisible(page, 'Start');

    await openFresh(page, base, '/quiz/1', /like a dove/);
    await page.waitForURL(/\/quiz\/1\/?$/, { timeout: 30000 });

    await page.getByRole('button', { name: /like a dove/ }).click();
    await page.getByRole('button', { name: 'Next question' }).click();
    await page.getByRole('button', { name: /Left their nets/ }).click();
    await page.getByRole('button', { name: 'Finish quiz' }).click();
    await page.waitForURL(/\/completion\/1\/?$/, { timeout: 30000 });
    if (new URL(page.url()).searchParams.has('perfect')) {
      throw new Error(`completion URL still carries a perfect flag: ${page.url()}`);
    }
    await expectVisible(page, '+25 bonus for perfect score');
    if (stories.count > 1) {
      await page
        .getByRole('button', { name: 'Next story' })
        .waitFor({ timeout: 30000 });
    } else {
      await expectVisible(page, "You're all caught up.");
    }
    await page.getByRole('button', { name: 'Return Home' }).click();
    await page.waitForURL(/\/home\/?$/, { timeout: 30000 });
    await expectVisible(page, '75 XP');
    // Finishing the quiz finishes the story (KIN-127), and Home moves on.
    if (stories.count > 1) {
      await expectVisible(page, 'Continue');
      await expectVisible(page, `Story 2 of ${stories.count}`);
    } else {
      await expectVisible(page, "You're all caught up.");
    }
    await guest.expectAfterOnboarding();
    if (violations.length > 0) {
      throw new Error(`Firebase sign-in or write: ${violations.join(', ')}`);
    }
  } catch (error) {
    fs.mkdirSync(artifactsDir, { recursive: true });
    await page
      .screenshot({ path: path.join(artifactsDir, 'quiz-xp-failed.png') })
      .catch(() => {});
    const buttons = await page
      .getByRole('button')
      .allInnerTexts()
      .catch(() => []);
    fs.writeFileSync(
      path.join(artifactsDir, 'quiz-xp-failure.txt'),
      `${page.url()}\n${buttons.join(' | ')}\n${error}\n`,
    );
    throw error;
  } finally {
    await context.close();
  }
}

// The app must open when the Firebase scripts can't load (KIN-181).
async function openWithoutFirebase(browser, base) {
  const context = await browser.newContext({
    locale: 'en-US',
    viewport: { width: 390, height: 844 },
    serviceWorkers: 'block',
  });
  await grantAccess(context, base);
  let blocked = 0;
  await context.route('https://www.gstatic.com/firebasejs/**', (route) => {
    blocked += 1;
    return route.abort();
  });
  const page = await context.newPage();
  try {
    await openFresh(page, base, '/', /CONTINUE/);
    await page.waitForURL(/\/onboarding\/welcome\/?$/, { timeout: 60000 });
    if (blocked === 0) {
      throw new Error('no Firebase script was requested, so none was blocked');
    }
  } catch (error) {
    fs.mkdirSync(artifactsDir, { recursive: true });
    await page
      .screenshot({ path: path.join(artifactsDir, 'no-firebase-failed.png') })
      .catch(() => {});
    const message = error instanceof Error ? error.message : String(error);
    throw new Error(`with the Firebase scripts blocked: ${message}`);
  } finally {
    await context.close();
  }
}

async function runPass(browser, base, label) {
  const context = await browser.newContext({
    // GitHub runners report locale "C", which Flutter rejects at boot.
    locale: 'en-US',
    viewport: { width: 390, height: 844 },
    // grantAccess adds the Access headers to same-origin requests only.
    serviceWorkers: 'block',
  });
  await grantAccess(context, base);
  const guest = await blockGuestSignUp(context);
  const violations = [];
  let genesisFetches = 0;
  context.on('request', (request) => {
    let pathname = '';
    try {
      const url = new URL(request.url());
      pathname = url.pathname;
      if (pathname.includes('/books/genesis.json')) genesisFetches += 1;
    } catch {
      pathname = '';
    }
    if (isForbiddenFirebaseRequest(request.url(), request.method())) {
      let host = 'unknown';
      try {
        host = new URL(request.url()).host;
      } catch {
        host = 'unknown';
      }
      violations.push(`${request.method()} ${host}${pathname}`);
    }
  });
  const page = await context.newPage();
  const notes = [];
  page.on('console', (message) => {
    if (message.type() !== 'error' && message.type() !== 'warning') return;
    notes.push(`${message.type()}: ${message.text().slice(0, 300)}`);
  });
  page.on('pageerror', (error) => {
    notes.push(`pageerror: ${error.message.slice(0, 300)}`);
  });
  page.on('response', (response) => {
    if (response.status() < 400) return;
    try {
      notes.push(`${response.status()} ${new URL(response.url()).pathname}`);
    } catch {
      notes.push(`${response.status()} response`);
    }
  });
  try {
    await hostChecks(base);
    const stories = await liveStories(base);

    await openFresh(page, base, '/');
    await page.waitForURL(/\/onboarding\/welcome\/?$/, { timeout: 60000 });
    if (label.endsWith('-1')) {
      await page.screenshot({
        path: path.join(artifactsDir, `${label}-welcome.png`),
      });
    }

    await openFresh(page, base, '/profile');
    await page.waitForURL(/\/onboarding\/welcome\?/, { timeout: 60000 });
    const from = new URL(page.url()).searchParams.get('from');
    if (from !== '/profile') {
      throw new Error(`deep link from was ${from ?? 'missing'}`);
    }

    await page.getByRole('button', { name: /CONTINUE/ }).click();
    await page.getByRole('button', { name: /^Continue$/ }).click();
    guest.allow();
    await page.getByRole('button', { name: /Get Started/ }).click();
    await page.waitForURL(/\/profile\/?(\?|$)/, { timeout: 30000 });
    await expectGuestZero(page, { streak: '0 Days' });

    await page.setViewportSize({ width: 390, height: 844 });
    await page.getByRole('tab', { name: 'Discipline' }).click();
    await page.waitForURL(/\/chapter\/genesis\/1\/?$/, { timeout: 60000 });
    await page.getByText('In the beginning', { exact: false }).first().waitFor({
      timeout: 60000,
    });
    const coldFetches = genesisFetches;
    if (coldFetches < 1) {
      throw new Error('opening Genesis did not request the book file');
    }
    if (label.endsWith('-1')) {
      await page.screenshot({
        path: path.join(artifactsDir, `${label}-chapter.png`),
      });
    }

    await page.getByRole('tab', { name: 'Big Story' }).click();
    await page.waitForURL(/\/home\/?$/, { timeout: 30000 });
    await openFirstStoryFromHome(page, stories);
    await page.getByRole('tab', { name: 'Discipline' }).click();
    await page.waitForURL(/\/chapter\/genesis\/1\/?$/, { timeout: 60000 });
    await page.getByText('In the beginning', { exact: false }).first().waitFor({
      timeout: 30000,
    });
    if (genesisFetches !== coldFetches) {
      throw new Error(
        `warm open requested Genesis again (${genesisFetches} total, ${coldFetches} after the cold open)`,
      );
    }

    await page.setViewportSize({ width: 1440, height: 900 });
    await openFresh(page, base, '/profile/settings');
    await page.getByRole('button', { name: /^Light$/ }).click();
    await expectGutter(page, 'light');
    if (label.endsWith('-1')) {
      await page.screenshot({
        path: path.join(artifactsDir, `${label}-gutter-light.png`),
      });
    }
    await page.getByRole('button', { name: /^Dark$/ }).click();
    await expectGutter(page, 'dark');

    const railTabs = page.getByRole('tab');
    const railTabCount = await railTabs.count();
    if (railTabCount !== 3) {
      throw new Error(`expected 3 rail tabs at 1440, found ${railTabCount}`);
    }
    const focused = [];
    for (const name of ['Big Story', 'Discipline', 'Profile']) {
      const named = page.getByRole('tab', { name, exact: true });
      if ((await named.count()) !== 1) {
        throw new Error(`rail is missing the ${name} tab`);
      }
      await named.focus();
      await page.keyboard.press('Enter');
      focused.push(name);
    }
    if (focused.join(',') !== 'Big Story,Discipline,Profile') {
      throw new Error(`keyboard did not reach the rail tabs: ${focused.join(',')}`);
    }

    // A story that isn't there, or isn't open yet, goes Home (KIN-199).
    const closed = ['/story/999'];
    if (stories.count > 1) closed.push('/quiz/2');
    for (const pathname of closed) {
      await openFresh(page, base, pathname, /^Start$/);
      await page.waitForURL(/\/home\/?$/, { timeout: 30000 });
    }
    if (label.endsWith('-1')) {
      await page.screenshot({
        path: path.join(artifactsDir, `${label}-gutter-dark.png`),
      });
    }

    await finishQuizForXp(browser, base, stories);

    await guest.expectAfterOnboarding();
    if (violations.length > 0) {
      throw new Error(
        `Firebase sign-in or write: ${violations.join(', ')}`,
      );
    }
  } catch (error) {
    fs.mkdirSync(artifactsDir, { recursive: true });
    await page
      .screenshot({ path: path.join(artifactsDir, `${label}-failed.png`) })
      .catch(() => {});
    const detail = [
      `url: ${page.url()}`,
      ...notes.slice(0, 40),
    ].join('\n');
    fs.writeFileSync(
      path.join(artifactsDir, `${label}-failure.txt`),
      `${detail}\n`,
    );
    throw error;
  } finally {
    await context.close();
  }
}

async function runBrowser(browserType, name, base, { passes }) {
  const args = ['--disable-dev-shm-usage'];
  if (name === 'chromium') {
    // GitHub-hosted runners have no GPU. CanvasKit stays on the HTML splash
    // until software WebGL is allowed.
    args.push(
      '--enable-unsafe-swiftshader',
      '--use-gl=angle',
      '--use-angle=swiftshader',
    );
  }
  const browser = await browserType.launch({ args });
  try {
    for (let pass = 1; pass <= passes; pass += 1) {
      console.log(`${name} pass ${pass}`);
      await runPass(browser, base, `${name}-${pass}`);
    }
    if (name === 'chromium') {
      console.log('chromium without Firebase');
      await openWithoutFirebase(browser, base);
    }
  } finally {
    await browser.close();
  }
}

async function main() {
  fs.rmSync(artifactsDir, { recursive: true, force: true });
  fs.mkdirSync(artifactsDir, { recursive: true });
  let base = process.env.SMOKE_BASE_URL;
  let server;
  if (!base) {
    server = await startStaticServer(path.join(root, 'build/web'));
    base = server.url;
  } else if (!isLocal(base) && !hasAccessToken()) {
    throw new Error(
      'A remote URL needs CF_ACCESS_CLIENT_ID and CF_ACCESS_CLIENT_SECRET. Smoke the local build instead.',
    );
  }
  try {
    await confirmBuild(base);
    await runBrowser(chromium, 'chromium', base, { passes: 2 });
    let webkitNote = 'WebKit pass 1 completed';
    try {
      await runBrowser(webkit, 'webkit', base, { passes: 1 });
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      webkitNote = `WebKit best-effort skipped: ${message}`;
      console.log(webkitNote);
    }
    fs.writeFileSync(path.join(artifactsDir, 'webkit.txt'), `${webkitNote}\n`);
  } finally {
    if (server) await server.close();
  }
}

main().catch((error) => {
  const message = error instanceof Error ? error.message : String(error);
  console.error(message);
  process.exit(1);
});
