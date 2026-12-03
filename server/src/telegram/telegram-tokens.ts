export const TELEGRAM_API = Symbol('TELEGRAM_API');
/** The Telegram chat as one destination of the group news. */
export const TELEGRAM_ANNOUNCER = Symbol('TELEGRAM_ANNOUNCER');
export const TELEGRAM_WEBHOOK_SECRET = Symbol('TELEGRAM_WEBHOOK_SECRET');
/** The bot's @username without the @ (not a secret); unset accepts any `/connect@…`. */
export const TELEGRAM_BOT_USERNAME = Symbol('TELEGRAM_BOT_USERNAME');

/** The Mini App's short name under the bot (`t.me/<bot>/<name>`); `TELEGRAM_MINI_APP` overrides the registered `play`. */
export const miniAppName = process.env.TELEGRAM_MINI_APP || 'play';
