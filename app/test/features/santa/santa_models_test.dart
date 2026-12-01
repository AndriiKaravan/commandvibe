import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SantaState', () {
    test('should read a switched-off Santa', () {
      expect(SantaState.fromJson({'enabled': false}).enabled, isFalse);
    });

    test('should read the giver view after the draw', () {
      final state = SantaState.fromJson({
        'enabled': true,
        'drawAt': '2026-12-10T08:00:00.000Z',
        'budget': 'до 500 грн',
        'exchangeDate': '2026-12-24',
        'drawn': true,
        'drawnAt': '2026-12-02T17:13:00.000Z',
        'tooFew': false,
        'participants': 5,
        'me': {'wishlist': 'книжки'},
        'assignment': {
          'memberId': 'm2',
          'displayName': 'Ігор',
          'wishlist': 'чай',
          'hintsSent': ['зелений'],
        },
        'hintsReceived': ['поруч'],
        'revealedGiver': {'memberId': 'm3', 'displayName': 'Марта'},
      });

      expect(state.enabled, isTrue);
      expect(state.drawAt, DateTime.utc(2026, 12, 10, 8));
      expect(state.drawnAt, DateTime.utc(2026, 12, 2, 17, 13));
      expect(state.exchangeDate, '2026-12-24');
      expect(state.myWishlist, 'книжки');
      expect(state.assignment?.displayName, 'Ігор');
      expect(state.assignment?.hintsSent, ['зелений']);
      expect(state.hintsReceived, ['поруч']);
      expect(state.revealedGiver?.displayName, 'Марта');
      expect(state.isParticipant, isTrue);
      expect(state.canSendHint, isTrue);
    });

    test('should know a member who has not joined yet', () {
      final state = SantaState.fromJson({
        'enabled': true,
        'drawAt': '2026-12-10T08:00:00.000Z',
        'drawn': false,
        'tooFew': false,
        'participants': 2,
        'hintsReceived': <String>[],
        'names': ['Олена', 'Ігор'],
      });

      expect(state.isParticipant, isFalse);
      expect(state.names, ['Олена', 'Ігор']);
      expect(state.canSendHint, isFalse);
    });
  });
}
