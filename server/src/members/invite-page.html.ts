export function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

interface InvitePageInput {
  appUrl: string;
  token: string;
  /** Undefined when the link no longer works. */
  group?: { name: string; memberCount: number };
  /** The group's language; an expired link has no group, so it speaks Ukrainian. */
  language?: 'uk' | 'en';
}

const pageTexts = {
  uk: {
    invited: (name: string) => `Вас запросили в гру «${name}»`,
    gone: 'Посилання більше не діє',
    members: (count: number) => `${count} учасників · CommandVibe`,
    askNew: 'Попросіть організатора надіслати нове посилання · CommandVibe',
    open: 'Відкрити',
  },
  en: {
    invited: (name: string) => `You're invited to the game “${name}”`,
    gone: 'This link no longer works',
    members: (count: number) => `${count} players · CommandVibe`,
    askNew: 'Ask the organizer for a new link · CommandVibe',
    open: 'Open',
  },
};

/** Light page for link previews in messengers; sends the visitor straight to the app. */
export function invitePageHtml({ appUrl, token, group, language = 'uk' }: InvitePageInput): string {
  const say = pageTexts[language];
  const target = `${appUrl}/join?t=${encodeURIComponent(token)}`;
  const title = group ? say.invited(escapeHtml(group.name)) : say.gone;
  const description = group ? say.members(group.memberCount) : say.askNew;
  const redirect = group ? `<script>location.replace(${JSON.stringify(target)});</script>` : '';
  const action = group ? `<a class="button" href="${escapeHtml(target)}">${say.open}</a>` : '';
  return `<!doctype html>
<html lang="${language}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex">
<title>${title}</title>
<meta property="og:type" content="website">
<meta property="og:site_name" content="CommandVibe">
<meta property="og:title" content="${title}">
<meta property="og:description" content="${escapeHtml(description)}">
<meta property="og:image" content="${escapeHtml(appUrl)}/og/invite.png">
<style>
body{margin:0;min-height:100vh;display:grid;place-items:center;background:#0e0d1a;color:#f4f2ff;font:16px/1.4 system-ui,sans-serif}
main{max-width:22rem;padding:2rem;text-align:center}
.button{display:inline-block;margin-top:1rem;padding:.8rem 1.6rem;border-radius:999px;background:#7c5cff;color:#fff;text-decoration:none;font-weight:600}
</style>
</head>
<body>
<main>
<h1>${title}</h1>
<p>${escapeHtml(description)}</p>
${action}
</main>
${redirect}
</body>
</html>`;
}
