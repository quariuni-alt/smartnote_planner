import 'package:material_ui/material_ui.dart';

/// Bảng màu chung của SmartNote & Planner.
abstract final class AppColors {
  static const primary = Color(0xFF4F46E5); // Indigo
  static const primaryDark = Color(0xFF3730A3);
  static const secondary = Color(0xFF06B6D4); // Cyan
  static const accent = Color(0xFFF59E0B); // Amber - dùng cho ghi chú

  static const background = Color(0xFFF7F7FB);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF1F2937);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);
  static const error = Color(0xFFDC2626);
  static const success = Color(0xFF16A34A);

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, Color(0xFF7C3AED)],
  );
}
