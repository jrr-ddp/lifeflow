import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/text_suggestions/suggestion_ranking.dart';

SuggestionSample _s(String value, [int daysAgo = 0]) =>
    SuggestionSample(value, DateTime(2024, 6, 1).subtract(Duration(days: daysAgo)));

void main() {
  group('rankSuggestions', () {
    test('returns empty for no samples', () {
      expect(rankSuggestions(const []), isEmpty);
    });

    test('trims values and drops blanks', () {
      final out = rankSuggestions([_s('  Coffee  '), _s('   '), _s('')]);
      expect(out, ['Coffee']);
    });

    test('de-duplicates case-insensitively, keeping the most recent spelling', () {
      final out = rankSuggestions([
        _s('coffee', 5),
        _s('Coffee', 1), // more recent → this spelling wins
        _s('COFFEE', 9),
      ]);
      expect(out, ['Coffee']);
    });

    test('orders by frequency, then recency', () {
      final out = rankSuggestions([
        _s('Rent', 10),
        _s('Groceries', 2),
        _s('Groceries', 8),
        _s('Fuel', 1),
      ]);
      // Groceries (x2) first; then Fuel and Rent (x1) by recency
      expect(out, ['Groceries', 'Fuel', 'Rent']);
    });

    test('breaks remaining ties alphabetically', () {
      final out = rankSuggestions([_s('Beta', 3), _s('Alpha', 3)]);
      expect(out, ['Alpha', 'Beta']);
    });

    test('"contains" match filters by query, case-insensitively', () {
      final out = rankSuggestions([
        _s('Purchased from Amazon'),
        _s('Amazon Prime'),
        _s('Netflix'),
      ], query: 'amazon');
      expect(out, containsAll(['Purchased from Amazon', 'Amazon Prime']));
      expect(out, isNot(contains('Netflix')));
    });

    test('prefix matches rank ahead of mid-string matches', () {
      final out = rankSuggestions([
        _s('Buy milk'),
        _s('Milk run'),
      ], query: 'milk');
      expect(out, ['Milk run', 'Buy milk']);
    });

    test('an exact match of the current query is not suggested back', () {
      final out = rankSuggestions([_s('Coffee'), _s('Coffee beans')], query: 'coffee');
      expect(out, ['Coffee beans']);
    });

    test('respects the limit', () {
      final samples = List.generate(20, (i) => _s('Note $i', i));
      final out = rankSuggestions(samples, limit: 5);
      expect(out, hasLength(5));
    });
  });
}
