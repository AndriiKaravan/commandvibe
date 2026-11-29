import { execFileSync } from 'node:child_process';
import sharp from 'sharp';
import { ffmpegPath, renderVideo } from './video-render';
import { VideoSlide } from './video-plan';

const hasFfmpeg = (() => {
  try {
    execFileSync(ffmpegPath(), ['-version'], { stdio: 'ignore' });
    execFileSync('ffprobe', ['-version'], { stdio: 'ignore' });
    return true;
  } catch {
    return false;
  }
})();

// The server image ships ffmpeg; a machine without it cannot render, so the check waits for one that can.
const withFfmpeg = hasFfmpeg ? it : it.skip;

describe('renderVideo', () => {
  withFfmpeg(
    'should make an H.264 MP4 as long as the plan, with a missing photo drawn as a plain card',
    async () => {
      const photo = await sharp({ create: { width: 900, height: 1200, channels: 3, background: '#2fb8c9' } })
        .jpeg()
        .toBuffer();
      const plan: VideoSlide[] = [
        { kind: 'title', seconds: 2, groupName: 'Офіс «Сніжинка»' },
        { kind: 'day', seconds: 2, dayIndex: 0, caption: 'День 1 · Сніговик', photoPath: 'ok' },
        { kind: 'day', seconds: 2, dayIndex: 1, caption: 'День 2 · Ялинка', photoPath: 'gone' },
        { kind: 'top', seconds: 2, heading: 'Топ-3', names: ['Олена', 'Тарас', 'Марта'] },
        { kind: 'end', seconds: 2 },
      ];
      const video = await renderVideo(plan, async (path) => (path === 'ok' ? photo : undefined));

      expect(video.subarray(4, 8).toString()).toBe('ftyp');
      const probe = JSON.parse(
        execFileSync(
          'ffprobe',
          ['-v', 'quiet', '-print_format', 'json', '-show_streams', '-show_format', '-i', 'pipe:0'],
          {
            input: video,
          },
        ).toString(),
      );
      expect(probe.streams[0]).toMatchObject({ codec_name: 'h264', width: 1280, height: 720, pix_fmt: 'yuv420p' });
      expect(Number(probe.format.duration)).toBeGreaterThanOrEqual(9.5);
      expect(Number(probe.format.duration)).toBeLessThanOrEqual(10.5);
    },
    60_000,
  );
});
