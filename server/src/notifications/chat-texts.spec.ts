import { chatTexts, telegramLine } from './chat-texts';

const app = 'https://app.test';

describe('chatTexts', () => {
  it('should give Telegram the very lines it had', () => {
    expect(telegramLine(chatTexts.dayOpened('uk', 2, app))).toBe(
      `🎯 День 3: відкрито нове завдання! Заходь: ${app}`,
    );
    expect(telegramLine(chatTexts.dayOpened('en', 2, app))).toBe(`🎯 Day 3: a new task is open! Join in: ${app}`);
    expect(telegramLine(chatTexts.photosRevealed('uk', 0, app))).toBe(
      `📸 День 1: фото розкрито — дивись у стрічці: ${app}`,
    );
    expect(telegramLine(chatTexts.photosRevealed('en', 0, app))).toBe(
      `📸 Day 1: the photos are revealed — see them in the feed: ${app}`,
    );
    expect(telegramLine(chatTexts.retentionWarning('uk', 1, app))).toBe(
      '🗑 Дані цієї гри завтра буде видалено: фото, коментарі й бали.',
    );
    expect(telegramLine(chatTexts.retentionWarning('uk', 7, app))).toBe(
      '🗑 Дані цієї гри через 7 днів буде видалено: фото, коментарі й бали.',
    );
    expect(telegramLine(chatTexts.retentionWarning('en', 1, app))).toBe(
      "🗑 This game's data will be deleted tomorrow: photos, comments and points.",
    );
    expect(telegramLine(chatTexts.retentionWarning('en', 7, app))).toBe(
      "🗑 This game's data will be deleted in 7 days: photos, comments and points.",
    );
    expect(telegramLine(chatTexts.newGame('uk', 'Весна', 'https://j.test/x'))).toBe(
      '🔁 Нова гра з цією командою: «Весна». Приєднуйся: https://j.test/x',
    );
    expect(telegramLine(chatTexts.newGame('en', 'Spring', 'https://j.test/x'))).toBe(
      '🔁 A new game with this team: «Spring». Join in one tap: https://j.test/x',
    );
  });

  it('should give a card its words without the link, and the link to open', () => {
    expect(chatTexts.dayOpened('uk', 0, app)).toMatchObject({ text: '🎯 День 1: відкрито нове завдання!', url: app });
    expect(chatTexts.retentionWarning('en', 1, app).url).toBe(app);
    expect(chatTexts.newGame('en', 'Spring', 'https://j.test/x').url).toBe('https://j.test/x');
  });
});
