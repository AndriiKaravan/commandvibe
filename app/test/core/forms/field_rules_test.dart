import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('checkText', () {
    test('should call blank and whitespace-only text empty', () {
      expect(checkText('', max: 40), FieldProblem.empty);
      expect(checkText('  \n ', max: 40), FieldProblem.empty);
    });

    test('should measure the trimmed text against the limit', () {
      expect(checkText('  ${'a' * 40}  ', max: 40), isNull);
      expect(checkText('a' * 41, max: 40), FieldProblem.tooLong);
    });
  });

  group('checkPin', () {
    test('should want exactly four digits', () {
      expect(checkPin(''), FieldProblem.empty);
      expect(checkPin('123'), FieldProblem.pinFormat);
      expect(checkPin('12a4'), FieldProblem.pinFormat);
      expect(checkPin('12345'), FieldProblem.pinFormat);
      expect(checkPin('0042'), isNull);
    });
  });

  group('checkInvite', () {
    test('should want a link or a code', () {
      expect(checkInvite('  '), FieldProblem.empty);
      expect(checkInvite('hello'), FieldProblem.inviteFormat);
      expect(checkInvite('abcdefghijklmnop1234'), isNull);
    });
  });
}
