import { BadRequestException } from '@nestjs/common';

export const maxCaptionLength = 140;

// Control characters, line and paragraph separators, zero-width spaces and the bidi controls
// that could reverse what others read; the zero-width joiner stays, as joined emoji need it.
const controls = /[\p{Cc}\p{Zl}\p{Zp}\u200B\u200E\u200F\u202A-\u202E\u2060\u2066-\u2069\uFEFF]/gu;

// Real writing puts at most two or three marks on a letter (a stress, Vietnamese, a keycap emoji);
// dozens stacked draw far above and below the line.
const stackedMarks = /([\p{Mn}\p{Me}]{3})[\p{Mn}\p{Me}]+/gu;

/** One line of at most [maxCaptionLength] characters, or undefined for none; a longer one is refused, never cut. */
export function normalizeCaption(raw: unknown): string | undefined {
  if (typeof raw !== 'string') {
    throw new BadRequestException('invalid_caption');
  }
  // Bounds the work before counting; no real caption of 140 characters is this long.
  if (raw.length > maxCaptionLength * 16) {
    throw new BadRequestException('caption_too_long');
  }
  const text = raw
    .replace(/[\t\n\r\u2028\u2029]/g, ' ')
    .replace(controls, '')
    .replace(stackedMarks, '$1')
    .replace(/\s+/g, ' ')
    .trim();
  if (text === '') {
    return undefined;
  }
  if (visibleLength(text) > maxCaptionLength) {
    throw new BadRequestException('caption_too_long');
  }
  return text;
}

const graphemes = new Intl.Segmenter(undefined, { granularity: 'grapheme' });

/** Characters as a person sees them, as the apps' text fields count them: a family emoji is one. */
function visibleLength(text: string): number {
  return Array.from(graphemes.segment(text)).length;
}

/**
 * The caption sent with a photo, percent-encoded so any language fits in a header.
 * Null when the header is absent: a replacement then keeps the caption it had.
 */
export function captionFromHeader(value: string | string[] | undefined): string | undefined | null {
  if (value === undefined) {
    return null;
  }
  if (Array.isArray(value)) {
    throw new BadRequestException('invalid_caption');
  }
  let decoded: string;
  try {
    decoded = decodeURIComponent(value);
  } catch {
    throw new BadRequestException('invalid_caption');
  }
  return normalizeCaption(decoded);
}
