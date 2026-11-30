/**
 * Fills two demo groups for the owner's preview of wave 2–3 on the live API; nobody real takes part.
 * Locally: STORAGE=memory PORT=3000 DEMO_KEEP_RUNNING=1 npx ts-node -T scripts/demo-preview.ts (data lives in memory).
 * Run: PUBLIC_APP_URL=<preview url> npx ts-node scripts/demo-preview.ts (application default credentials).
 * The demo organizer has no sign-in; its groups are erased by retention 30 days after the game ends.
 */
import { NestFactory } from '@nestjs/core';
import sharp from 'sharp';
import { AppModule } from '../src/app.module';
import { SessionService } from '../src/auth/session.service';
import {
  CELLS,
  CellRepository,
  GROUPS,
  GroupRepository,
  ORGANIZERS,
  OrganizerRepository,
} from '../src/data/repositories';
import { configureApp } from '../src/main';

const organizerUid = 'demo-preview-wave2';
const dayMs = 24 * 60 * 60 * 1000;
const kyivToday = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Kyiv' }).format(new Date());
const names = ['Олена', 'Тарас', 'Марта', 'Ігор', 'Соломія', 'Андрій', 'Ліна', 'Богдан'];
const colours = ['#c33dd6', '#2fb8c9', '#f2a33a', '#4a7bd8', '#e2556f', '#3fb27f', '#8a5cf6', '#d9a441'];

async function photo(index: number): Promise<Buffer> {
  const [a, b] = [colours[index % colours.length], colours[(index + 3) % colours.length]];
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="900">
    <defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient></defs>
    <rect width="1200" height="900" fill="url(#g)"/>
    <circle cx="${300 + index * 90}" cy="${300 + (index % 3) * 120}" r="160" fill="#ffffff" fill-opacity="0.35"/>
    <rect x="${650 - index * 30}" y="520" width="360" height="220" rx="40" fill="#ffffff" fill-opacity="0.25"/>
  </svg>`;
  return sharp(Buffer.from(svg)).jpeg({ quality: 85 }).toBuffer();
}

// The port and the keep-running switch only apply to the throwaway in-memory server.
const local = process.env.STORAGE === 'memory';

async function main(): Promise<void> {
  const app = await NestFactory.create(AppModule.forRoot({ storage: local ? 'memory' : 'firestore' }), {
    logger: ['error', 'warn'],
  });
  configureApp(app);
  await app.listen(local ? Number(process.env.PORT ?? 0) : 0, '127.0.0.1');
  const base = await app.getUrl();
  const call = async (method: string, path: string, auth?: string, body?: unknown, type = 'application/json') => {
    const response = await fetch(`${base.replace('[::1]', '127.0.0.1')}${path}`, {
      method,
      headers: {
        ...(auth ? { authorization: auth } : {}),
        ...(body !== undefined ? { 'content-type': type } : {}),
        'user-agent': 'demo-preview',
      },
      body: body === undefined ? undefined : Buffer.isBuffer(body) ? body : JSON.stringify(body),
    });
    const text = await response.text();
    if (!response.ok) {
      throw new Error(`${method} ${path} → ${response.status} ${text}`);
    }
    return text ? JSON.parse(text) : undefined;
  };

  await app.get<OrganizerRepository>(ORGANIZERS).upsert({
    uid: organizerUid,
    email: 'demo-preview@commandvibe.invalid',
    displayName: 'Демо',
    createdAt: new Date(),
  });
  const issued = await app.get(SessionService).issue({ kind: 'organizer', id: organizerUid }, 'demo-preview');
  const owner = `Bearer ${issued.accessToken}`;

  async function group(name: string, pack: string) {
    const created = await call('POST', '/groups', owner, { name, timezone: 'Europe/Kyiv', playsToo: false });
    const groupId = created.group.id as string;
    await call('PUT', `/groups/${groupId}/game`, owner, {
      startDate: kyivToday,
      days: 7,
      openTime: '00:00',
      mode: 'auto',
      categories: ['home', 'office', 'team'],
      pack,
    });
    await call('GET', `/groups/${groupId}/today`, owner);
    const token = (created.inviteUrl as string).split('/j/')[1];
    const players: { auth: string; memberId: string }[] = [];
    for (const displayName of names) {
      const joined = await call('POST', '/join', undefined, { token, displayName, consent: { version: 'demo' } });
      players.push({ auth: `Bearer ${joined.accessToken}`, memberId: joined.member.id });
    }
    return { groupId, token, inviteUrl: created.inviteUrl as string, players };
  }

  async function playDay(groupId: string, players: { auth: string; memberId: string }[], day: number) {
    const doers = players.slice(0, 6 - (day % 3));
    for (const [index, player] of doers.entries()) {
      await call(
        'POST',
        `/groups/${groupId}/days/${day}/submission`,
        player.auth,
        await photo(index + day),
        'image/jpeg',
      );
    }
    for (const [index, fan] of doers.entries()) {
      const author = doers[(index + 1) % doers.length];
      await call('PUT', `/groups/${groupId}/days/${day}/submissions/${author.memberId}/like`, fan.auth);
      await call('POST', `/groups/${groupId}/days/${day}/submissions/${author.memberId}/view`, fan.auth);
    }
    await call('POST', `/groups/${groupId}/days/${day}/submissions/${doers[0].memberId}/comments`, doers[1].auth, {
      text: 'Класно вийшло!',
    });
  }

  // An active game: today's photos, likes and comments, prizes on show and Santa waiting for its draw.
  const active = await group('Демо · Офіс (гра йде)', 'teambuilding');
  await playDay(active.groupId, active.players, 0);
  await call('PUT', `/groups/${active.groupId}/prizes`, owner, {
    places: ['Сертифікат у книгарню', 'Квиток у кіно', 'Пакунок кави'],
    sympathy: 'Торт для команди',
    showNow: true,
  });
  await call('PUT', `/groups/${active.groupId}/santa`, owner, {
    drawAt: new Date(Date.now() + 5 * dayMs).toISOString(),
    budget: 'до 500 грн',
  });
  for (const [index, player] of active.players.slice(0, 5).entries()) {
    await call('PUT', `/groups/${active.groupId}/santa/me`, player.auth, {
      wishlist: ['Книжка', 'Теплі шкарпетки', 'Чай', 'Пазл', 'Свічка'][index],
    });
  }

  // A finished game: seven days played, then the final with its top three, nominations and collage.
  const finished = await group('Демо · Фінал (гра завершена)', 'newyear');
  const cells = app.get<CellRepository>(CELLS);
  const shifted = (await cells.list(finished.groupId)).map((cell) => {
    const opensAt = new Date(cell.opensAt.getTime() - 6 * dayMs);
    return { ...cell, opensAt, state: 'open' as const, openedAt: opensAt };
  });
  await cells.replaceAll(finished.groupId, shifted);
  for (let day = 0; day < 7; day++) {
    await playDay(finished.groupId, finished.players, day);
  }
  await call('PUT', `/groups/${finished.groupId}/prizes`, owner, {
    places: ['Сертифікат', 'Кіно', 'Кава'],
    showNow: false,
  });
  // Three more days back, so the last day's photos are revealed and the engine itself ends the game
  // (which also sets the retention date that erases this demo group later).
  const older = (await cells.list(finished.groupId)).map((cell) => ({
    ...cell,
    opensAt: new Date(cell.opensAt.getTime() - 3 * dayMs),
    openedAt: new Date((cell.openedAt ?? cell.opensAt).getTime() - 3 * dayMs),
    revealedAt: undefined,
  }));
  await cells.replaceAll(finished.groupId, older);
  await call('GET', `/groups/${finished.groupId}/today`, owner);
  const status = (await app.get<GroupRepository>(GROUPS).get(finished.groupId))?.status;
  if (status !== 'finished') {
    throw new Error(`the demo game did not finish: ${status}`);
  }

  // The server's /j/ page sends people to the live site; the preview's own join page keeps them on the preview.
  const preview = process.env.PUBLIC_APP_URL ?? '';
  console.log(`Game in progress: ${preview}/join?t=${active.token}`);
  console.log(`Finished game:    ${preview}/join?t=${finished.token}`);
  if (local) {
    // For screenshots of the organizer's tabs: the stored-session shape the app reads.
    const session = {
      accessToken: issued.accessToken,
      refreshToken: issued.refreshToken,
      expiresAt: issued.expiresAt,
      kind: 'organizer',
    };
    console.log(`Organizer (active game): ${JSON.stringify({ ...session, groupId: active.groupId })}`);
  }
  // Local screenshots: STORAGE=memory DEMO_KEEP_RUNNING=1 keeps the server and its demo data up.
  if (!(local && process.env.DEMO_KEEP_RUNNING)) {
    await app.close();
  }
}

main().catch((error: unknown) => {
  console.error(error);
  process.exit(1);
});
