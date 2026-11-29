import sharp from 'sharp';
import { jpeg } from '../photos/testing/fixture-images';
import { shrinkAvatar } from './avatar-photo.service';

describe('shrinkAvatar', () => {
  it('should make a 256 px square from a photo', async () => {
    const small = await shrinkAvatar(await jpeg({ width: 800, height: 600 }));
    expect(await sharp(small).metadata()).toMatchObject({ width: 256, height: 256, format: 'jpeg' });
  });

  it('should refuse what the task photos refuse: unknown bytes, broken files and huge pixel counts', async () => {
    await expect(shrinkAvatar(Buffer.from('hello'))).rejects.toThrow();
    const whole = await jpeg({ width: 800, height: 600 });
    await expect(shrinkAvatar(whole.subarray(0, 300))).rejects.toThrow();
    const huge = await sharp({ create: { width: 9000, height: 8000, channels: 3, background: '#000' } })
      .jpeg({ quality: 20 })
      .toBuffer();
    await expect(shrinkAvatar(huge)).rejects.toThrow();
  });
});
