import { execFileSync } from 'node:child_process';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { zipFiles } from './zip';

describe('zipFiles', () => {
  it('should make an archive that unzip accepts, with Cyrillic names and binary files', () => {
    const zip = zipFiles([
      { name: 'profile.json', data: Buffer.from('{"name":"Олена"}') },
      { name: 'фото/день-01.jpg', data: Buffer.from([0xff, 0xd8, 0xff, 0x00, 0x01]) },
    ]);
    const dir = mkdtempSync(join(tmpdir(), 'zip-'));
    const file = join(dir, 'my.zip');
    writeFileSync(file, zip);

    const listing = execFileSync('unzip', ['-l', file]).toString();
    execFileSync('unzip', ['-t', file]);

    expect(listing).toContain('profile.json');
    expect(listing).toContain('2 files');
    expect(execFileSync('unzip', ['-p', file, 'profile.json']).toString()).toBe('{"name":"Олена"}');
  });

  it('should make an empty archive when there is nothing to put in', () => {
    expect(zipFiles([]).length).toBe(22);
  });
});
