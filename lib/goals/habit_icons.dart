import 'package:material_ui/material_ui.dart';

const habitIcons = <String, IconData>{
  'check': Icons.check_circle_outline,
  'scale': Icons.monitor_weight_outlined,
  'water': Icons.water_drop_outlined,
  'walk': Icons.directions_walk,
  'dumbbell': Icons.fitness_center,
  'moon': Icons.bedtime_outlined,
  'mood': Icons.sentiment_satisfied_outlined,
  'food': Icons.restaurant_outlined,
};

IconData habitIcon(String key) => habitIcons[key] ?? Icons.check_circle_outline;
