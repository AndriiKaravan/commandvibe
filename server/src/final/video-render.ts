import { execFile } from 'node:child_process';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { promisify } from 'node:util';
import sharp from 'sharp';
import { VideoSlide } from './video-plan';

const run = promisify(execFile);
const width = 1280;
const height = 720;
const font = 'DejaVu Sans, Arial, sans-serif';
const background = '#1d1a36';

/** The ffmpeg the server image installs; `FFMPEG_PATH` points elsewhere for local runs. */
export const ffmpegPath = (): string => process.env.FFMPEG_PATH ?? 'ffmpeg';

function escapeXml(text: string): string {
  return text.replace(/[<>&'"]/g, (c) => `&#${c.charCodeAt(0)};`);
}

function card(lines: { text: string; size: number; y: number; weight?: string }[]): Buffer {
  const texts = lines
    .map(
      (line) =>
        `<text x="${width / 2}" y="${line.y}" text-anchor="middle" font-family="${font}" font-size="${line.size}" ` +
        `font-weight="${line.weight ?? 'normal'}" fill="#ffffff">${escapeXml(line.text)}</text>`,
    )
    .join('');
  return Buffer.from(
    `<svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">` +
      `<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2a2456"/>` +
      `<stop offset="1" stop-color="#5b2a6e"/></linearGradient></defs>` +
      `<rect width="100%" height="100%" fill="url(#g)"/>${texts}</svg>`,
  );
}

async function frame(slide: VideoSlide, photoOf: (path: string) => Promise<Buffer | undefined>): Promise<Buffer> {
  switch (slide.kind) {
    case 'title':
      return sharp(
        card([
          { text: 'CommandVibe', size: 44, y: 250, weight: 'bold' },
          { text: slide.groupName, size: 64, y: 370, weight: 'bold' },
          { text: 'Фінал · Final', size: 40, y: 460 },
        ]),
      )
        .jpeg({ quality: 90 })
        .toBuffer();
    case 'top':
      return sharp(
        card([
          { text: slide.heading, size: 56, y: 200, weight: 'bold' },
          ...slide.names.map((name, index) => ({
            text: `${index + 1}. ${name}`,
            size: 52,
            y: 320 + index * 90,
          })),
        ]),
      )
        .jpeg({ quality: 90 })
        .toBuffer();
    case 'end':
      return sharp(
        card([
          { text: 'CommandVibe', size: 72, y: 340, weight: 'bold' },
          { text: 'commandvibe.karavanstudio.dev', size: 34, y: 420 },
        ]),
      )
        .jpeg({ quality: 90 })
        .toBuffer();
    case 'day': {
      const bytes = await photoOf(slide.photoPath);
      const photo = bytes
        ? await sharp(bytes).rotate().resize(width, height, { fit: 'cover' }).toBuffer()
        : await sharp({ create: { width, height, channels: 3, background } })
            .jpeg()
            .toBuffer();
      const band = Buffer.from(
        `<svg width="${width}" height="96" xmlns="http://www.w3.org/2000/svg">` +
          `<rect width="100%" height="100%" fill="#000000" fill-opacity="0.55"/>` +
          `<text x="32" y="62" font-family="${font}" font-size="38" font-weight="bold" fill="#ffffff">` +
          `${escapeXml(slide.caption)}</text>` +
          `<text x="${width - 32}" y="62" text-anchor="end" font-family="${font}" font-size="28" fill="#ffffff">` +
          `CommandVibe</text></svg>`,
      );
      return sharp(photo)
        .composite([{ input: band, left: 0, top: height - 96 }])
        .jpeg({ quality: 88 })
        .toBuffer();
    }
  }
}

/** Draws every slide and joins them into an H.264 MP4 that phones and LinkedIn play as is. */
export async function renderVideo(
  plan: VideoSlide[],
  photoOf: (path: string) => Promise<Buffer | undefined>,
): Promise<Buffer> {
  const dir = await mkdtemp(join(tmpdir(), 'cv-video-'));
  try {
    const list: string[] = [];
    for (const [index, slide] of plan.entries()) {
      const name = `f${index}.jpg`;
      await writeFile(join(dir, name), await frame(slide, photoOf));
      list.push(`file '${name}'`, `duration ${slide.seconds}`);
    }
    // The concat demuxer ignores the last duration unless the last file is listed once more.
    list.push(`file 'f${plan.length - 1}.jpg'`);
    await writeFile(join(dir, 'list.txt'), list.join('\n'));
    await run(
      ffmpegPath(),
      [
        '-y',
        '-f',
        'concat',
        '-safe',
        '0',
        '-i',
        'list.txt',
        '-vf',
        'fps=25,scale=out_range=tv,format=yuv420p',
        '-pix_fmt',
        'yuv420p',
        '-c:v',
        'libx264',
        '-preset',
        'veryfast',
        '-tune',
        'stillimage',
        '-crf',
        '23',
        '-movflags',
        '+faststart',
        // The repeated last frame would otherwise add its time once more.
        '-t',
        String(plan.reduce((sum, slide) => sum + slide.seconds, 0)),
        'final.mp4',
      ],
      { cwd: dir, timeout: 240_000 },
    );
    return await readFile(join(dir, 'final.mp4'));
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
}
