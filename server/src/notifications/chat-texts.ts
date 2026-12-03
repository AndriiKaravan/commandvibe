import { Language } from '../data/models';

/** One piece of group news for a chat: its words, and where its button or link leads. */
export interface ChatNews {
  text: string;
  url: string;
  /** Telegram writes the link inline after these words; a card shows a button instead. */
  call?: string;
}

/** The group news every chat gets, in the group's language. */
export const chatTexts = {
  dayOpened: (language: Language, dayIndex: number, url: string): ChatNews =>
    language === 'en'
      ? { text: `🎯 Day ${dayIndex + 1}: a new task is open!`, call: 'Join in', url }
      : { text: `🎯 День ${dayIndex + 1}: відкрито нове завдання!`, call: 'Заходь', url },

  photosRevealed: (language: Language, dayIndex: number, url: string): ChatNews =>
    language === 'en'
      ? { text: `📸 Day ${dayIndex + 1}: the photos are revealed`, call: '— see them in the feed', url }
      : { text: `📸 День ${dayIndex + 1}: фото розкрито`, call: '— дивись у стрічці', url },

  retentionWarning: (language: Language, daysLeft: number, url: string): ChatNews => {
    if (language === 'en') {
      const when = daysLeft === 1 ? 'tomorrow' : `in ${daysLeft} days`;
      return { text: `🗑 This game's data will be deleted ${when}: photos, comments and points.`, url };
    }
    const when = daysLeft === 1 ? 'завтра' : `через ${daysLeft} днів`;
    return { text: `🗑 Дані цієї гри ${when} буде видалено: фото, коментарі й бали.`, url };
  },

  newGame: (language: Language, name: string, inviteUrl: string): ChatNews =>
    language === 'en'
      ? { text: `🔁 A new game with this team: «${name}».`, call: 'Join in one tap', url: inviteUrl }
      : { text: `🔁 Нова гра з цією командою: «${name}».`, call: 'Приєднуйся', url: inviteUrl },
};

/** The news as one Telegram message, the link written into it. */
export function telegramLine(news: ChatNews): string {
  return news.call ? `${news.text} ${news.call}: ${news.url}` : news.text;
}
