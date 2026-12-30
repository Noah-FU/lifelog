import 'package:material_ui/material_ui.dart';

/// Built-in icon/color palette for events (PRD §4.3, E-02).
abstract final class EventStyle {
  static const Map<String, IconData> icons = {
    'water_drop': Icons.water_drop_outlined,
    'fitness_center': Icons.fitness_center_outlined,
    'local_florist': Icons.local_florist_outlined,
    'medication': Icons.medication_outlined,
    'book': Icons.menu_book_outlined,
    'coffee': Icons.coffee_outlined,
    'bedtime': Icons.bedtime_outlined,
    'pets': Icons.pets_outlined,
    'commit': Icons.build_circle_outlined,
    'star': Icons.star_outline,
  };

  static const List<String> presetColors = [
    '#4F8EF7',
    '#2E9E7B',
    '#E8873C',
    '#D45B7A',
    '#8B6CE8',
    '#3BA7B8',
  ];

  static IconData icon(String key) => icons[key] ?? Icons.event_outlined;

  static Color color(String value) {
    final hex = value.replaceFirst('#', '');
    if (hex.length != 6) return const Color(0xFF4F8EF7);
    final rgb = int.tryParse('FF$hex', radix: 16);
    return rgb == null ? const Color(0xFF4F8EF7) : Color(rgb);
  }
}
