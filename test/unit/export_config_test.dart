import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/services/csv_export_service.dart';

void main() {
  test('custom range includes the whole last day', () {
    final config = ExportConfig(
      dataTypes: {ExportDataType.transactions},
      dateFilter: DateFilterType.customRange,
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 14),
    );
    expect(config.isDateInRange(DateTime(2026, 11, 1)), isTrue);
    expect(config.isDateInRange(DateTime(2026, 11, 14, 18, 30)), isTrue);
    expect(config.isDateInRange(DateTime(2026, 11, 15)), isFalse);
    expect(config.isDateInRange(DateTime(2026, 10, 31, 23, 59)), isFalse);
  });

  test('custom range without both dates keeps everything', () {
    final config = ExportConfig(
      dataTypes: {ExportDataType.bills},
      dateFilter: DateFilterType.customRange,
      startDate: DateTime(2026, 11, 1),
    );
    expect(config.isDateInRange(DateTime(2001)), isTrue);
  });
}
