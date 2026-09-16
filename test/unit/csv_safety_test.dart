import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/csv_safety.dart';

// csvSafe() guards free-text CSV cells (notes, names, titles) against
// formula injection: a cell opened in Excel/Sheets that starts with one of
// =, +, -, @ is interpreted as a formula rather than plain text.
void main() {
  group('csvSafe', () {
    test('returns empty string unchanged', () {
      expect(csvSafe(''), '');
    });

    test('leaves normal text unchanged', () {
      expect(csvSafe('Groceries'), 'Groceries');
      expect(csvSafe('Paid rent for June'), 'Paid rent for June');
    });

    test('prefixes a leading = with a single quote', () {
      expect(csvSafe('=SUM(A1:A10)'), "'=SUM(A1:A10)");
    });

    test('prefixes a leading + with a single quote', () {
      expect(csvSafe('+1234'), "'+1234");
    });

    test('prefixes a leading - with a single quote', () {
      expect(csvSafe('-cmd|calc'), "'-cmd|calc");
    });

    test('prefixes a leading @ with a single quote', () {
      expect(csvSafe('@example.com'), "'@example.com");
    });

    test('does not touch a dangerous character mid-string', () {
      expect(csvSafe('Total = 50'), 'Total = 50');
    });
  });
}
