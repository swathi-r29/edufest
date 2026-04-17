import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../utils/theme.dart';

class AppHelpers {
  static String formatDate(DateTime d)     => DateFormat('MMM dd, yyyy').format(d);
  static String formatTime(DateTime d)     => DateFormat('hh:mm a').format(d);
  static String formatDateTime(DateTime d) => DateFormat('MMM dd, yyyy • hh:mm a').format(d);
  static String formatCurrency(double amt) => '₹${amt.toStringAsFixed(0)}';
  static String formatShort(DateTime d)    => DateFormat('dd MMM').format(d);

  static String categoryIcon(String cat) {
    const m = {
      'hackathon':'💻','workshop':'🛠','seminar':'🎤',
      'conference':'🏛','club':'🎭','technical':'⚙️',
      'cultural':'🎨','sports':'⚽',
    };
    return m[cat] ?? '🎓';
  }

  static Color categoryColor(String cat) {
    const m = {
      'hackathon': AppColors.primary,
      'workshop':  AppColors.accent,
      'seminar':   AppColors.accentOrange,
      'conference':Color(0xFF38BDF8),
      'club':      AppColors.secondary,
      'technical': Color(0xFF818CF8),
      'cultural':  Color(0xFFF472B6),
      'sports':    Color(0xFF34D399),
    };
    return m[cat] ?? AppColors.primary;
  }

  static void showSnackBar(BuildContext ctx, String msg,
      {bool isError = false}) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
      content: Text(msg,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: isError ? AppColors.secondary : AppColors.accent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: Duration(seconds: isError ? 4 : 2),
    ));
  }

  static String roleLabel(String role) {
    const m = {
      'student':'Student','organizer':'Organizer',
      'staff':'Faculty Staff','admin':'Admin',
    };
    return m[role] ?? role;
  }

  static Color roleColor(String role) {
    const m = {
      'student':   AppColors.primary,
      'organizer': AppColors.accent,
      'staff':     AppColors.accentOrange,
      'admin':     AppColors.secondary,
    };
    return m[role] ?? AppColors.primary;
  }
}
