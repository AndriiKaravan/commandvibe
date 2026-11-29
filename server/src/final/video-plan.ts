/** The final video's length (design 14): long enough to watch, short enough to share. */
export const minVideoSeconds = 30;
export const maxVideoSeconds = 60;

const titleSeconds = 3;
const topSeconds = 4;
const endSeconds = 3;
const shortestDay = 2;
/** Characters of a caption that fit one line of the 1280 px frame. */
export const maxCaption = 46;
const usualDay = 3;

export interface VideoPhoto {
  dayIndex: number;
  memberId: string;
  likes: number;
  submittedAt: Date;
  path: string;
}

export type VideoSlide =
  | { kind: 'title'; seconds: number; groupName: string }
  | { kind: 'day'; seconds: number; dayIndex: number; caption: string; photoPath: string }
  | { kind: 'top'; seconds: number; heading: string; names: string[] }
  | { kind: 'end'; seconds: number };

/** What the video shows and for how long; pure, so the rendering only draws it. */
export function planVideo(input: {
  groupName: string;
  days: { dayIndex: number; title: string }[];
  /** Photos that may be shown: visible, by active players, not taken out of the final by their author. */
  photos: VideoPhoto[];
  top: string[];
  language?: 'uk' | 'en';
}): VideoSlide[] {
  const dayWord = input.language === 'en' ? 'Day' : 'День';
  const fixed = titleSeconds + (input.top.length > 0 ? topSeconds : 0) + endSeconds;
  const best = input.days.flatMap((day) => {
    const photo = input.photos
      .filter((item) => item.dayIndex === day.dayIndex)
      .sort((a, b) => b.likes - a.likes || a.submittedAt.getTime() - b.submittedAt.getTime())[0];
    return photo ? [{ day, photo }] : [];
  });
  const room = Math.floor((maxVideoSeconds - fixed) / shortestDay);
  const kept = [...best]
    .sort((a, b) => b.photo.likes - a.photo.likes || a.day.dayIndex - b.day.dayIndex)
    .slice(0, room)
    .sort((a, b) => a.day.dayIndex - b.day.dayIndex);
  const count = Math.max(1, kept.length);
  const perDay = Math.min((maxVideoSeconds - fixed) / count, Math.max(usualDay, (minVideoSeconds - fixed) / count));
  // Tenths of a second: rounded up when stretching to the minimum, down when trimming to the maximum.
  const stretched = Math.ceil(perDay * 10) / 10;
  const seconds = fixed + stretched * count > maxVideoSeconds ? Math.floor(perDay * 10) / 10 : stretched;
  // A game without a single photo still gets its full title and end cards.
  const pad = kept.length === 0 ? minVideoSeconds - fixed : 0;
  return [
    { kind: 'title', seconds: titleSeconds + pad / 2, groupName: input.groupName },
    ...kept.map(({ day, photo }) => ({
      kind: 'day' as const,
      seconds,
      dayIndex: day.dayIndex,
      caption: fit(`${dayWord} ${day.dayIndex + 1} · ${day.title}`),
      photoPath: photo.path,
    })),
    ...(input.top.length > 0
      ? [
          {
            kind: 'top' as const,
            seconds: topSeconds,
            heading: input.language === 'en' ? 'Top 3' : 'Топ-3',
            names: input.top.slice(0, 3),
          },
        ]
      : []),
    { kind: 'end', seconds: endSeconds + pad / 2 },
  ];
}

function fit(caption: string): string {
  return caption.length <= maxCaption ? caption : `${caption.slice(0, maxCaption - 1).trimEnd()}…`;
}
