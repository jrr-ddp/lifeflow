import 'package:flutter/material.dart';

/// Colours a category can be given (Manage Categories → colour), also used
/// by Reports for categories that have no colour of their own. Chosen to
/// stay distinct from each other and readable on light and dark themes.
const List<Color> kCategoryPalette = [
  Color(0xFF3B82F6), // blue
  Color(0xFFEF4444), // red
  Color(0xFF10B981), // emerald
  Color(0xFFF59E0B), // amber
  Color(0xFF8B5CF6), // violet
  Color(0xFF06B6D4), // cyan
  Color(0xFFEC4899), // pink
  Color(0xFF84CC16), // lime
  Color(0xFFF97316), // orange
  Color(0xFF6366F1), // indigo
  Color(0xFF14B8A6), // teal
  Color(0xFF64748B), // slate
];

/// A category's colour: its own colour when one is set, otherwise a fixed
/// "Auto" colour picked from [kCategoryPalette] by its id — so the same
/// category keeps the same colour in every month, chart and screen.
Color categoryColorFor({required int id, int? colorValue}) {
  if (colorValue != null) return Color(colorValue);
  return kCategoryPalette[id.abs() % kCategoryPalette.length];
}
