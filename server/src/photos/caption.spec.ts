import { BadRequestException } from '@nestjs/common';
import { captionFromHeader, maxCaptionLength, normalizeCaption } from './caption';

const refusal = (work: () => unknown): string => {
  try {
    work();
  } catch (error) {
    expect(error).toBeInstanceOf(BadRequestException);
    return (error as BadRequestException).message;
  }
  throw new Error('expected a refusal');
};

describe('normalizeCaption', () => {
  it('should trim and fold line breaks and runs of spaces into one space', () => {
    expect(normalizeCaption('  Ваза,\n не   чашка  ')).toBe('Ваза, не чашка');
  });

  it('should drop control characters', () => {
    expect(normalizeCaption('Ваза\u0000\u0007 тут')).toBe('Ваза тут');
  });

  it('should drop invisible and text-reversing characters, keeping the joiner emoji need', () => {
    expect(normalizeCaption('\u200B\u2060\uFEFF')).toBeUndefined();
    expect(normalizeCaption('Ваза \u202Eазав')).toBe('Ваза азав');
    expect(normalizeCaption('👨\u200D👩')).toBe('👨\u200D👩');
  });

  it('should keep at most three marks on one letter, so stacked marks cannot tower over the line', () => {
    const zalgo = 'В' + '́̂̃̄̅̆'.repeat(10) + 'аза';
    expect(normalizeCaption(zalgo)).toBe('В́̂̃аза');
    expect(normalizeCaption('за́мок')).toBe('за́мок');
    expect(normalizeCaption('Việt')).toBe('Việt');
  });

  it('should treat an empty or blank caption as none', () => {
    expect(normalizeCaption('')).toBeUndefined();
    expect(normalizeCaption('   \n ')).toBeUndefined();
  });

  it('should accept 140 characters and refuse 141 instead of cutting', () => {
    expect(normalizeCaption('а'.repeat(maxCaptionLength))).toHaveLength(maxCaptionLength);
    expect(refusal(() => normalizeCaption('а'.repeat(maxCaptionLength + 1)))).toBe('caption_too_long');
  });

  it('should count an emoji, even a joined one, as one character', () => {
    const caption = '👨‍👩‍👧'.repeat(maxCaptionLength);
    expect(normalizeCaption(caption)).toBe(caption);
    expect(refusal(() => normalizeCaption(caption + '🏺'))).toBe('caption_too_long');
  });

  it('should refuse a caption that is not text', () => {
    expect(refusal(() => normalizeCaption(42))).toBe('invalid_caption');
    expect(refusal(() => normalizeCaption(undefined))).toBe('invalid_caption');
  });
});

describe('captionFromHeader', () => {
  it('should decode Cyrillic and emoji', () => {
    expect(captionFromHeader(encodeURIComponent('Моя ваза 🏺'))).toBe('Моя ваза 🏺');
  });

  it('should tell an absent header from an empty one', () => {
    expect(captionFromHeader(undefined)).toBeNull();
    expect(captionFromHeader('')).toBeUndefined();
  });

  it('should refuse a header that is not valid percent-encoding', () => {
    expect(refusal(() => captionFromHeader('%E0'))).toBe('invalid_caption');
  });

  it('should refuse a repeated header', () => {
    expect(refusal(() => captionFromHeader(['a', 'b']))).toBe('invalid_caption');
  });
});
