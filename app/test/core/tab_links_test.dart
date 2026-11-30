import 'package:commandvibe/core/tab_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('freshLink', () {
    test(
      'should add a key to a link that names a tab, so the same link is new again',
      () {
        final first = freshLink('/g/g1/panel?tab=members', stamp: 1);
        final second = freshLink('/g/g1/panel?tab=members', stamp: 2);

        expect(first, '/g/g1/panel?tab=members&k=1');
        expect(second, isNot(first));
        expect(linkKey(Uri.parse(second)), 2);
      },
    );

    test('should leave a link without a tab alone', () {
      expect(freshLink('/g/g1/today', stamp: 5), '/g/g1/today');
    });

    test('should read no key as zero', () {
      expect(linkKey(Uri.parse('/g/g1/panel?tab=members')), 0);
      expect(linkKey(Uri.parse('/g/g1/panel?tab=members&k=x')), 0);
    });
  });

  group('panelTabIndex', () {
    test('should name the five tabs of the organizer panel', () {
      expect(panelTabIndex('overview'), 0);
      expect(panelTabIndex('settings'), 1);
      expect(panelTabIndex('members'), 2);
      expect(panelTabIndex('santa'), 3);
      expect(panelTabIndex('reports'), 4);
    });

    test('should open the first tab for no name or an unknown one', () {
      expect(panelTabIndex(null), 0);
      expect(panelTabIndex('nonsense'), 0);
    });
  });

  group('ratingTabIndex', () {
    test('should open the log for journal and the board otherwise', () {
      expect(ratingTabIndex('journal'), 1);
      expect(ratingTabIndex('leaders'), 0);
      expect(ratingTabIndex(null), 0);
      expect(ratingTabIndex('x'), 0);
    });
  });
}
