import 'package:commandvibe/core/tab_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
