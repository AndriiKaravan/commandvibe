import { maxCaption, maxVideoSeconds, minVideoSeconds, planVideo } from './video-plan';

const photo = (dayIndex: number, likes: number, memberId = `m${dayIndex}`) => ({
  dayIndex,
  memberId,
  likes,
  submittedAt: new Date(Date.UTC(2026, 11, 1 + dayIndex, 8)),
  path: `p/${dayIndex}/${memberId}`,
});
const days = (count: number) =>
  Array.from({ length: count }, (_, index) => ({ dayIndex: index, title: `Task ${index}` }));
const total = (plan: ReturnType<typeof planVideo>) => plan.reduce((sum, slide) => sum + slide.seconds, 0);

describe('planVideo', () => {
  it('should open with the title, show the most liked photo of each day in order and end with the top three', () => {
    const plan = planVideo({
      groupName: 'Office',
      days: days(3),
      photos: [photo(1, 1, 'a'), photo(1, 4, 'b'), photo(0, 0), photo(2, 2)],
      top: ['Ira', 'Oleh', 'Maria'],
    });
    expect(plan.map((slide) => slide.kind)).toEqual(['title', 'day', 'day', 'day', 'top', 'end']);
    expect(
      plan.filter((slide) => slide.kind === 'day').map((slide) => slide.kind === 'day' && slide.photoPath),
    ).toEqual(['p/0/m0', 'p/1/b', 'p/2/m2']);
    expect(plan[1]).toMatchObject({ caption: 'День 1 · Task 0' });
  });

  it('should last between 30 and 60 seconds whatever the number of days', () => {
    for (const count of [1, 3, 7, 14, 31]) {
      const plan = planVideo({
        groupName: 'G',
        days: days(count),
        photos: days(count).map((day) => photo(day.dayIndex, day.dayIndex % 5)),
        top: ['A'],
      });
      expect(total(plan)).toBeGreaterThanOrEqual(minVideoSeconds);
      expect(total(plan)).toBeLessThanOrEqual(maxVideoSeconds);
    }
  });

  it('should keep the most liked days, in day order, when there are too many for a minute', () => {
    const plan = planVideo({
      groupName: 'G',
      days: days(31),
      photos: days(31).map((day) => photo(day.dayIndex, day.dayIndex === 30 ? 100 : 0)),
      top: [],
    });
    const shown = plan.flatMap((slide) => (slide.kind === 'day' ? [slide.dayIndex] : []));
    expect(shown).toContain(30);
    expect([...shown].sort((a, b) => a - b)).toEqual(shown);
    expect(plan.some((slide) => slide.kind === 'top')).toBe(false);
  });

  it('should skip days without a photo and still give a short game its 30 seconds', () => {
    const plan = planVideo({ groupName: 'G', days: days(5), photos: [photo(3, 0)], top: ['A'] });
    expect(plan.filter((slide) => slide.kind === 'day')).toHaveLength(1);
    expect(total(plan)).toBeGreaterThanOrEqual(minVideoSeconds);
  });

  it('should shorten a caption that would not fit the frame and name the top three in the group language', () => {
    const plan = planVideo({
      groupName: 'G',
      days: [{ dayIndex: 0, title: 'Дуже довга назва завдання, яка точно не влізе в один рядок кадру' }],
      photos: [photo(0, 0)],
      top: ['A'],
      language: 'en',
    });
    const day = plan.find((slide) => slide.kind === 'day');
    expect(day?.kind === 'day' && day.caption.length).toBeLessThanOrEqual(maxCaption);
    expect(day?.kind === 'day' && day.caption.endsWith('…')).toBe(true);
    expect(plan.find((slide) => slide.kind === 'top')).toMatchObject({ heading: 'Top 3' });
  });
});
