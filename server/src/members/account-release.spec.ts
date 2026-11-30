import { createMemoryRepositories } from '../data/memory/memory-repositories';
import { FirebaseService } from '../firebase/firebase.service';
import { AccountRelease } from './account-release';

class RecordingFirebase {
  readonly deleted: string[] = [];
  async deleteUser(uid: string): Promise<void> {
    this.deleted.push(uid);
  }
}

describe('AccountRelease', () => {
  it('should keep the record and not throw when the check fails', async () => {
    const repos = createMemoryRepositories();
    repos.members.accountInUse = async () => {
      throw Object.assign(new Error('index missing'), { code: 9 });
    };
    const firebase = new RecordingFirebase();
    const release = new AccountRelease(repos.members, repos.organizers, firebase as unknown as FirebaseService);

    await expect(release.release('g-1')).resolves.toBeUndefined();
    expect(firebase.deleted).toEqual([]);
  });

  it('should delete a record nobody uses', async () => {
    const repos = createMemoryRepositories();
    const firebase = new RecordingFirebase();
    const release = new AccountRelease(repos.members, repos.organizers, firebase as unknown as FirebaseService);

    await release.release('g-1');
    expect(firebase.deleted).toEqual(['g-1']);
  });
});
