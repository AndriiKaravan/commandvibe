// Store screenshots of a seeded test group, every size Google Play and the App Store ask for, UA and EN.
// Run: (server) PORT=3000 npm run start:test; (app) flutter build web --release --dart-define=API=http://localhost:3000; then
//   NODE_PATH=<dir with puppeteer-core> node tool/store_screenshots.mjs [out dir, default build/store-screenshots]
// Serves the app on :8080, the origin the test server allows. Only made-up people and generated photos appear; nothing reaches a real server.
import { createReadStream, existsSync, mkdirSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';

const require = createRequire(import.meta.url);
const puppeteer = require('puppeteer-core');

const api = process.env.API ?? 'http://localhost:3000';
const chrome = process.env.CHROME ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const out = process.argv[2] ?? fileURLToPath(new URL('../build/store-screenshots/', import.meta.url));
const photo = readFileSync(fileURLToPath(new URL('./fixtures/e2e-photo.jpg', import.meta.url)));

/** CSS size × scale = the pixels each store asks for. */
const devices = [
  { name: 'play-phone', width: 360, height: 640, scale: 3 }, // 1080×1920
  { name: 'play-tablet-7', width: 600, height: 960, scale: 2 }, // 1200×1920
  { name: 'play-tablet-10', width: 800, height: 1280, scale: 2 }, // 1600×2560
  { name: 'iphone-6.9', width: 440, height: 956, scale: 3 }, // 1320×2868
  { name: 'ipad-13', width: 1032, height: 1376, scale: 2 }, // 2064×2752
];
const tabs = ['today', 'feed', 'rating', 'days'];

async function call(method, path, body, auth, type = 'application/json') {
  const response = await fetch(`${api}${path}`, {
    method,
    headers: { ...(auth ? { authorization: `Bearer ${auth}` } : {}), ...(body ? { 'content-type': type } : {}) },
    body: body === undefined ? undefined : type === 'application/json' ? JSON.stringify(body) : body,
  });
  if (!response.ok) throw new Error(`${method} ${path} → ${response.status} ${await response.text()}`);
  const text = await response.text();
  return text ? JSON.parse(text) : undefined;
}

async function seed(language) {
  const names = language === 'en' ? ['Emma', 'Liam', 'Olivia', 'Noah', 'Ava'] : ['Олена', 'Тарас', 'Марта', 'Ігор', 'Соломія'];
  const group = await call('POST', '/test/seed-group', {
    name: language === 'en' ? 'Marketing team' : 'Команда маркетингу',
    game: { mode: 'auto' },
  });
  const players = [];
  for (const displayName of names) {
    players.push(await call('POST', '/join', { consent: { version: 'store' }, token: group.token, displayName }));
  }
  for (const player of players.slice(0, 4)) {
    await call('POST', `/groups/${group.groupId}/days/0/submission?source=camera`, photo, player.accessToken, 'image/jpeg');
  }
  for (const [index, fan] of players.slice(0, 4).entries()) {
    const author = players[(index + 1) % 4];
    await call('PUT', `/groups/${group.groupId}/days/0/submissions/${author.member.id}/like`, undefined, fan.accessToken);
  }
  return { groupId: group.groupId, viewer: players[0], names };
}

const webRoot = fileURLToPath(new URL('../app/build/web/', import.meta.url));
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.otf': 'font/otf', '.ttf': 'font/ttf' };
const server = createServer((req, res) => {
  const path = normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname)).replace(/^([.][.][/\\])+/, '');
  let file = join(webRoot, path);
  if (!file.startsWith(webRoot) || !existsSync(file) || statSync(file).isDirectory()) file = join(webRoot, 'index.html');
  res.setHeader('content-type', types[extname(file)] ?? 'application/octet-stream');
  createReadStream(file).pipe(res);
}).listen(8080);

mkdirSync(out, { recursive: true });
const browser = await puppeteer.launch({ executablePath: chrome, headless: true });
try {
  for (const language of ['uk', 'en']) {
    const { groupId, viewer, names } = await seed(language);
    // A text on each tab that appears only once its data has loaded.
    const ready = {
      today: language === 'en' ? 'Photos of the day' : 'Фото дня',
      feed: names[2],
      rating: names[1],
      days: language === 'en' ? 'Day 1' : 'День 1',
    };
    const session = { accessToken: viewer.accessToken, refreshToken: viewer.refreshToken, expiresAt: viewer.expiresAt, kind: 'member', groupId };
    for (const device of devices) {
      const page = await (await browser.createBrowserContext()).newPage();
      await page.setViewport({ width: device.width, height: device.height, deviceScaleFactor: device.scale });
      await page.evaluateOnNewDocument(
        (stored, lang) => {
          localStorage.setItem('flutter.analytics_consent', JSON.stringify('denied'));
          localStorage.setItem('flutter.app_language', JSON.stringify(lang === 'en' ? 'english' : 'ukrainian'));
          localStorage.setItem('flutter.cv_session', JSON.stringify(JSON.stringify(stored)));
        },
        session,
        language,
      );
      for (const tab of tabs) {
        await page.goto(`http://localhost:8080/g/${groupId}/${tab}`, { waitUntil: 'load' });
        await page.waitForSelector('flt-semantics-placeholder', { timeout: 60000 });
        // The semantics tree lets the script see the texts on screen; it draws nothing itself.
        await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
        await page.waitForFunction(
          (text) =>
            [...document.querySelectorAll('flt-semantics')].some((e) =>
              (e.getAttribute('aria-label') ?? e.textContent ?? '').includes(text),
            ),
          { timeout: 30000 },
          ready[tab],
        );
        // Network images arrive after the texts.
        await new Promise((resolve) => setTimeout(resolve, 1500));
        const file = join(out, `${language}-${device.name}-${tab}.png`);
        await page.screenshot({ path: file });
        console.log(file);
      }
      await page.close();
    }
  }
} finally {
  await browser.close();
  server.close();
}
