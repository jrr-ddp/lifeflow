import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/category_colors.dart';

void main() {
  test('own colour wins', () {
    expect(
      categoryColorFor(id: 3, colorValue: 0xFF123456),
      const Color(0xFF123456),
    );
  });

  test('auto colour depends only on the category, not on ranking', () {
    final a = categoryColorFor(id: 7);
    expect(categoryColorFor(id: 7), a);
    expect(a, kCategoryPalette[7 % kCategoryPalette.length]);
  });

  test('neighbouring categories get different auto colours', () {
    final colours = {
      for (var id = 1; id <= kCategoryPalette.length; id++)
        categoryColorFor(id: id),
    };
    expect(colours.length, kCategoryPalette.length);
  });
}
