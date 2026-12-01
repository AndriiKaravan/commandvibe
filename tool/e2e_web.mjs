// Web join flow in headless Chrome against a test-mode server.
// Run: (server) PORT=3000 npm run start:test; (app) flutter build web --dart-define=API=http://localhost:3000; then
//   NODE_PATH=<dir with puppeteer-core> node tool/e2e_web.mjs   (serves app/build/web on :8080 itself)
import { createReadStream, existsSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';

const photoFixture = fileURLToPath(new URL('./fixtures/e2e-photo.jpg', import.meta.url));

const require = createRequire(import.meta.url);
const puppeteer = require('puppeteer-core');

const app = process.env.APP ?? 'http://localhost:8080/';
const api = process.env.API ?? 'http://localhost:3000';
const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

async function post(path, body) {
  const response = await fetch(`${api}${path}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(body),
  });
  if (response.status !== 201) throw new Error(`${path} → ${response.status} ${await response.text()}`);
  return response.json();
}

const onScreen = (page, text) =>
  page.evaluate(
    (t) => [...document.querySelectorAll('[aria-label], flt-semantics')].some((e) =>
      (e.getAttribute('aria-label') ?? e.textContent ?? '').includes(t)),
    text,
  );

// Flutter only puts what is in the viewport into the semantics tree, so a long tab is scrolled while waiting.
async function waitText(page, text, timeout = 20000) {
  try {
    const until = Date.now() + timeout;
    // Down a few steps, then up a few, and again: the text may sit on either side of the viewport.
    for (let step = 0; !(await onScreen(page, text)); step++) {
      if (Date.now() > until) throw new Error('timeout');
      const view = page.viewport();
      await page.mouse.move(view.width / 2, view.height / 2);
      await page.mouse.wheel({ deltaY: Math.floor(step / 6) % 2 === 0 ? 300 : -300 });
      await new Promise((resolve) => setTimeout(resolve, 250));
    }
  } catch (error) {
    const labels = await page.evaluate(() =>
      [...document.querySelectorAll('flt-semantics')].map((e) => e.getAttribute('aria-label') ?? e.textContent ?? '').filter(Boolean));
    throw new Error(`no "${text}" on screen; labels: ${JSON.stringify(labels)}`, { cause: error });
  }
}

// Each step of the flow has one text field; locale-independent.
async function fill(page, value) {
  await page.waitForSelector('input', { timeout: 20000 });
  // During a page transition the previous screen's field is still in the DOM; the new one comes last.
  const inputs = await page.$$('input');
  await inputs[inputs.length - 1].click();
  // Flutter re-attaches its text editing host on focus; keys typed at once can land nowhere.
  await new Promise((resolve) => setTimeout(resolve, 500));
  await page.keyboard.type(value, { delay: 30 });
}

// The frontmost visible node labelled exactly [t]; runs in the page.
const exactNode = (t) => {
  const label = (e) => e.getAttribute('aria-label') ?? e.textContent ?? '';
  const visible = (e) => { const b = e.getBoundingClientRect(); return b.width > 0 && b.height > 0; };
  return [...document.querySelectorAll('flt-semantics')].filter((e) => label(e) === t && visible(e)).pop() ?? false;
};

// Taps the first semantics node whose label contains [text]; a real click, so the browser allows a file chooser.
async function tap(page, text) {
  // A rebuild can move the list between finding the text and tapping it, so look again a few times.
  for (let attempt = 0; attempt < 3; attempt++) {
    await waitText(page, text);
    const handle = await page
      .waitForFunction(exactNode, { timeout: 3000 }, text)
      .catch(() => undefined);
    if (handle) {
      await handle.asElement().click();
      return;
    }
  }
  let handle;
  try {
    handle = await page.waitForFunction(
      (t) => {
        const nodes = [...document.querySelectorAll('flt-semantics')];
        const label = (e) => e.getAttribute('aria-label') ?? e.textContent ?? '';
        // A container's label contains its children's; the exact label is the button itself.
        const visible = (e) => { const b = e.getBoundingClientRect(); return b.width > 0 && b.height > 0; };
        // The frontmost (last) visible exact match: tabs keep other screens mounted behind it.
        return nodes.filter((e) => label(e) === t && visible(e)).pop() ?? nodes.find((e) => label(e).includes(t)) ?? false;
      },
      { timeout: 20000 },
      text,
    );
  } catch (error) {
    const labels = await page.evaluate(() =>
      [...document.querySelectorAll('flt-semantics')].map((e) => e.getAttribute('aria-label') ?? e.textContent ?? '').filter(Boolean));
    throw new Error(`no "${text}" on screen; labels: ${JSON.stringify(labels)}`, { cause: error });
  }
  await handle.asElement().click();
}

async function sendPhoto(page, source) {
  await tap(page, 'Виконати');
  const [chooser] = await Promise.all([page.waitForFileChooser(), tap(page, source)]);
  await chooser.accept([photoFixture]);
  await waitText(page, 'Виконано');
}

// The same send, but the photo is dragged onto the page like a file from the desktop.
async function dropPhoto(page) {
  await tap(page, 'Виконати');
  await waitText(page, 'Або перетягни фото сюди');
  const bytes = readFileSync(photoFixture).toString('base64');
  await page.evaluate((base64) => {
    const data = Uint8Array.from(atob(base64), (c) => c.charCodeAt(0));
    const transfer = new DataTransfer();
    transfer.items.add(new File([data], 'dropped.jpg', { type: 'image/jpeg' }));
    window.__transfer = transfer;
    window.dispatchEvent(new DragEvent('dragenter', { dataTransfer: transfer, bubbles: true, cancelable: true }));
  }, bytes);
  await waitText(page, 'Відпусти, щоб завантажити');
  const fire = (type) => page.evaluate((t) => window.dispatchEvent(
    new DragEvent(t, { dataTransfer: window.__transfer, bubbles: true, cancelable: true })), type);
  // A child element's enter/leave pair inside the page does not end the drag.
  await fire('dragenter');
  await fire('dragleave');
  await new Promise((r) => setTimeout(r, 300));
  await waitText(page, 'Відпусти, щоб завантажити');
  // The file leaves the window: the highlight goes out.
  await fire('dragleave');
  await waitText(page, 'Або перетягни фото сюди');
  // A drag that ends without a dragleave (Safari, Esc): the highlight goes out once the dragging stops.
  await fire('dragenter');
  await waitText(page, 'Відпусти, щоб завантажити');
  await waitText(page, 'Або перетягни фото сюди');
  await fire('dragenter');
  await waitText(page, 'Відпусти, щоб завантажити');
  await page.evaluate(() => {
    for (const type of ['dragover', 'drop']) {
      window.dispatchEvent(new DragEvent(type, { dataTransfer: window.__transfer, bubbles: true, cancelable: true }));
    }
  });
  await waitText(page, 'Виконано');
}

// The whole join flow: invite page, name, PIN, group home.
async function joinAs(page, token, name, groupName) {
  await page.goto(`${app}join?t=${token}`, { waitUntil: 'load' });
  await page.waitForSelector('flt-semantics-placeholder', { timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await waitText(page, groupName);
  // The editing host now spans the whole card, so a click on it would hit the consent row; tap the field itself.
  const host = await (await page.$('input')).boundingBox();
  await page.mouse.click(host.x + host.width / 2, host.y + 148);
  await new Promise((resolve) => setTimeout(resolve, 500));
  await page.keyboard.type(name, { delay: 30 });
  // Joining needs the consent ticked; Enter alone would be refused.
  await tap(page, 'Я погоджуюсь');
  await tap(page, 'Увійти в гру');
  await waitText(page, 'PIN');
  // The PIN field is autofocused; a click would move focus away from Flutter's editing host.
  await new Promise((resolve) => setTimeout(resolve, 800));
  await page.keyboard.type('1357', { delay: 30 });
  await page.keyboard.press('Enter');
  await waitText(page, 'Завдання дня');
}

const webRoot = fileURLToPath(new URL('../app/build/web/', import.meta.url));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.otf': 'font/otf', '.ttf': 'font/ttf' };
// Hosting rewrites every unknown path to index.html; so does this server.
const server = createServer((req, res) => {
  const path = normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname)).replace(/^([.][.][/\\])+/, '');
  let file = join(webRoot, path);
  if (!file.startsWith(webRoot) || !existsSync(file) || statSync(file).isDirectory()) file = join(webRoot, 'index.html');
  res.setHeader('content-type', types[extname(file)] ?? 'application/octet-stream');
  createReadStream(file).pipe(res);
}).listen(8080);

// A game that started today, so the home screen has a task of the day to show.
const { token } = await post('/test/seed-group', { name: 'Web group', game: { mode: 'auto' } });
const browser = await puppeteer.launch({ executablePath: chrome, headless: true });
try {
  const page = await browser.newPage();
  await page.setViewport({ width: 400, height: 860 });
  // Pre-answer the analytics banner (shared_preferences web storage) so it cannot steal focus.
  await page.evaluateOnNewDocument(() => localStorage.setItem('flutter.analytics_consent', JSON.stringify('denied')));
  await joinAs(page, token, 'Webby', 'Web group');
  console.log('joined, set a PIN and landed on the Today tab with the task of the day');
  if (await page.$('#splash')) throw new Error('the loading splash is still in the page after the app started');

  await post('/join', { consent: { version: 'test' }, token, displayName: 'Other' });
  await tap(page, 'Я');
  await waitText(page, 'Other');
  console.log('new member arrived live on the Me tab');
  await tap(page, 'Сьогодні');

  // Photos: Webby sends one; a second member sees it blurred until they send their own.
  await sendPhoto(page, 'Обрати з галереї');
  console.log('Webby submitted a photo from the gallery');
  const second = await (await browser.createBrowserContext()).newPage();
  await second.setViewport({ width: 400, height: 860 });
  await joinAs(second, token, 'Bella', 'Web group');
  await waitText(second, 'Виконай завдання — і побач одразу');
  console.log('Bella sees the other photo blurred, with the invitation');
  await dropPhoto(second);
  console.log('Bella dropped a photo onto the page');
  await second.waitForFunction(
    () => ![...document.querySelectorAll('[aria-label], flt-semantics')].some((e) =>
      (e.getAttribute('aria-label') ?? e.textContent ?? '').includes('Виконай завдання — і побач одразу')),
    { timeout: 20000 },
  );
  console.log('after her own photo, Bella sees the other one in full');

  // The tabs: Today blocks, Feed, Rating, Calendar.
  await tap(second, 'Сьогодні');
  await waitText(second, 'уже виконали');
  await waitText(second, 'Рейтинг команди');
  console.log('Today shows the day progress and the leaders');
  await tap(second, 'Стрічка');
  await waitText(second, 'Webby');
  await waitText(second, 'День 1');
  console.log('Feed lists the photos with their day');
  // Bella's own photo comes first (newest), Webby's second; the last visible heart is Webby's.
  await tap(second, 'Вподобати');
  await waitText(second, 'Прибрати вподобання');
  console.log('Bella liked Webby photo');
  await tap(second, 'Рейтинг');
  // Webby: 10 done + 5 first + 2 sympathy (one like among two others); Bella: 10 + 3.
  await waitText(second, '17 б.');
  await waitText(second, '13 б.');
  await waitText(second, 'Bella');
  console.log('Rating shows the points with the like counted');
  await tap(second, 'Календар');
  await waitText(second, 'День 1, Виконано');
  console.log('Calendar marks day 1 as done');

  // An avatar chosen through the API shows up for the others without a reload of the page.
  const cara = await post('/join', { consent: { version: 'test' }, token, displayName: 'Cara' });
  const groupId = cara.member.groupId;
  const avatarResponse = await fetch(`${api}/groups/${groupId}/me/avatar`, {
    method: 'PUT',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${cara.accessToken}` },
    body: JSON.stringify({ avatar: 'av05' }),
  });
  if (avatarResponse.status !== 204) throw new Error(`avatar → ${avatarResponse.status}`);
  await tap(second, 'Рейтинг');
  await waitText(second, 'Cara');
  console.log('a member with a chosen avatar is listed in the rating');
  await tap(second, 'Я');
  await tap(second, 'Журнал балів');
  await waitText(second, 'Швидкість · 2-й');
  await waitText(second, 'Разом: 13 б.');
  console.log('the points journal says where Bella points come from');

  // Notifications: Bella's like reached Webby's bell, and the settings sit under "Me".
  await tap(page, 'Я');
  await waitText(page, 'Завдання: новий день');
  console.log('Me shows the notification settings');
  await tap(page, 'Сповіщення\n2');
  await waitText(page, 'Твоє фото вподобали: 1');
  console.log('the bell lists the like on Webby photo');
  await tap(page, 'Твоє фото вподобали: 1');
  await waitText(page, 'Стрічка');
  console.log('opening the entry leads to the feed');

  // Vote mode: a player of another group picks one of the three closed cards.
  // The vote ends at 10:00 group time, but at least an hour after the day opens: open the day a minute ago.
  const openedAt = new Intl.DateTimeFormat('en-GB', { timeZone: 'Europe/Kyiv', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(new Date(Date.now() - 60000));
  const voteGroup = await post('/test/seed-group', { name: 'Vote group', game: { mode: 'vote', openTime: openedAt } });
  const voter = await (await browser.createBrowserContext()).newPage();
  await voter.setViewport({ width: 400, height: 860 });
  await voter.evaluateOnNewDocument(() => localStorage.setItem('flutter.analytics_consent', JSON.stringify('denied')));
  await joinAs(voter, voteGroup.token, 'Voter', 'Vote group');
  await waitText(voter, 'Голосування за завдання');
  await tap(voter, 'Картка 2');
  await waitText(voter, 'Твій вибір');
  await waitText(voter, 'Проголосували: 1');
  console.log('a player of a vote group voted for a closed card');

  // "Delete my data": Bella erases herself and lands on the welcome screen; she leaves the rating.
  await tap(second, 'Назад');
  await tap(second, 'Я');
  await tap(second, 'Видалити мої дані');
  await waitText(second, 'Видалити мої дані?');
  await fill(second, 'ВИДАЛИТИ');
  // Keyboard on the web: Enter in the typed field confirms, no mouse needed.
  await second.keyboard.press('Enter');
  await waitText(second, 'Я організатор');
  console.log('Bella deleted her data with the keyboard and left the game');
  await tap(page, 'Рейтинг');
  await page.waitForFunction(
    () => ![...document.querySelectorAll('flt-semantics')].some((e) => (e.getAttribute('aria-label') ?? '').includes('Bella')),
    { timeout: 20000 },
  );
  console.log('Bella is gone from the rating');

  // The organizer's side: delete the group (24 h grace, members see it, can be cancelled), then the account.
  async function organizerPage(seed) {
    const context = await browser.createBrowserContext();
    const org = await context.newPage();
    await org.setViewport({ width: 400, height: 860 });
    await org.evaluateOnNewDocument(
      (session) => {
        localStorage.setItem('flutter.analytics_consent', JSON.stringify('denied'));
        // The organizer's first-visit bubbles would cover the buttons this script taps.
        localStorage.setItem('flutter.ks_tutorial_done_organizer_welcome', '1');
        localStorage.setItem('flutter.cv_session', JSON.stringify(JSON.stringify(session)));
      },
      { ...seed.organizer, kind: 'organizer' },
    );
    return org;
  }
  async function openFlutter(page, url) {
    await page.goto(url, { waitUntil: 'load' });
    await page.waitForSelector('flt-semantics-placeholder', { timeout: 60000 });
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  }
  const seeded = await post('/test/seed-group', { name: 'Doomed', game: { mode: 'auto' }, organizerSession: true });
  // The organizer scans the QR of their own group on the phone they are signed in on: no way into "new group".
  const ownLink = await organizerPage(seeded);
  await openFlutter(ownLink, `${app}join?t=${seeded.token}`);
  await waitText(ownLink, 'Ти вже увійшов на цьому пристрої як організатор');
  await tap(ownLink, 'До групи');
  await waitText(ownLink, 'Завдання дня');
  if (ownLink.url().includes('/org/new')) throw new Error('the own invite link led to a new group');
  console.log('the organizer who opens their own invite link is led to their group, not to a new group');
  // An organizer with two groups opens the link of the first: that group, not the list.
  const pair = await post('/test/seed-group', { name: 'First', game: { mode: 'auto' }, organizerSession: true });
  await post('/test/seed-group', { name: 'Second', game: { mode: 'auto' }, organizerUid: pair.organizerUid });
  const twoGroups = await organizerPage(pair);
  await openFlutter(twoGroups, `${app}join?t=${pair.token}`);
  await waitText(twoGroups, 'Ти вже увійшов на цьому пристрої як організатор');
  await tap(twoGroups, 'До групи');
  await waitText(twoGroups, 'Завдання дня');
  if (!twoGroups.url().includes(`/g/${pair.groupId}`)) throw new Error(`the link of the first group opened ${twoGroups.url()}`);
  console.log('an organizer with two groups opens the group of the link');
  const org = await organizerPage(seeded);
  // Deleting the group sits in the panel's game settings, the account in "Me".
  await openFlutter(org, `${app}g/${seeded.groupId}/panel`);
  await tap(org, 'Налаштування гри');
  // The button stays off until the group's name is read (the name is typed back to confirm).
  await new Promise((resolve) => setTimeout(resolve, 2000));
  await tap(org, 'Видалити групу');
  await waitText(org, 'Видалити групу?');
  await fill(org, 'Doomed');
  await tap(org, 'Видалити через 24 години');
  await waitText(org, 'Групу буде видалено');
  console.log('the organizer asked to delete the group and sees the notice');

  const member = await post('/join', { consent: { version: 'test' }, token: seeded.token, displayName: 'Witness' });
  const memberContext = await browser.createBrowserContext();
  const witness = await memberContext.newPage();
  await witness.setViewport({ width: 400, height: 860 });
  await witness.evaluateOnNewDocument(
    (session) => {
      localStorage.setItem('flutter.analytics_consent', JSON.stringify('denied'));
        // The organizer's first-visit bubbles would cover the buttons this script taps.
        localStorage.setItem('flutter.ks_tutorial_done_organizer_welcome', '1');
      localStorage.setItem('flutter.cv_session', JSON.stringify(JSON.stringify(session)));
    },
    { accessToken: member.accessToken, refreshToken: member.refreshToken, expiresAt: member.expiresAt, kind: 'member', groupId: seeded.groupId },
  );
  await openFlutter(witness, `${app}g/${seeded.groupId}/me`);
  await waitText(witness, 'Групу буде видалено');
  console.log('a member sees that the group will be deleted');
  await waitText(witness, 'Політика конфіденційності');
  await tap(org, 'Я');
  await waitText(org, 'Політика конфіденційності');
  console.log('both the member and the organizer find the policy links in the app');

  await tap(org, 'Скасувати видалення');
  await org.waitForFunction(
    () => ![...document.querySelectorAll('flt-semantics')].some((e) => (e.getAttribute('aria-label') ?? '').includes('Групу буде видалено')),
    { timeout: 20000 },
  );
  console.log('the organizer cancelled the deletion');

  await tap(org, 'Видалити акаунт');
  await waitText(org, 'Видалити акаунт?');
  await waitText(org, '• Doomed');
  console.log('the account dialog lists the groups that will disappear');
  await fill(org, 'ВИДАЛИТИ');
  await tap(org, 'Видалити акаунт');
  await waitText(org, 'Я організатор');
  const gone = await fetch(`${api}/groups/${seeded.groupId}`, { headers: { authorization: `Bearer ${member.accessToken}` } });
  if (gone.status !== 401 && gone.status !== 404) throw new Error(`group still readable: ${gone.status}`);
  console.log('the account and its group are gone');
} finally {
  await browser.close();
  server.close();
}
