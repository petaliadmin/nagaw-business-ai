import 'package:intl/intl.dart';

/// Nagaw Formatters
/// XOF (FCFA) currency formatting and French date formatting
class AppFormatters {
  AppFormatters._();

  // ── Currency Formatters ────────────────────────────────────────────────────

  /// Format amount as XOF: 200000 → "200 000 FCFA"
  static String formatXOF(num amount, {bool withSymbol = true}) {
    final formatter = NumberFormat('#,##0', 'fr_SN');
    final formatted = formatter
        .format(amount)
        .replaceAll(',', ' '); // French uses space as thousands separator
    if (withSymbol) return '$formatted FCFA';
    return formatted;
  }

  /// Format amount compact: 1500000 → "1,5M FCFA"
  static String formatXOFCompact(num amount) {
    if (amount >= 1000000) {
      final millions = amount / 1000000;
      final formatted = millions == millions.truncate()
          ? '${millions.truncate()}M'
          : '${millions.toStringAsFixed(1)}M';
      return '$formatted FCFA';
    } else if (amount >= 1000) {
      final thousands = amount / 1000;
      final formatted = thousands == thousands.truncate()
          ? '${thousands.truncate()}K'
          : '${thousands.toStringAsFixed(1)}K';
      return '$formatted FCFA';
    }
    return formatXOF(amount);
  }

  /// Format without symbol: 200000 → "200 000"
  static String formatAmount(num amount) => formatXOF(amount, withSymbol: false);

  // ── Date Formatters ────────────────────────────────────────────────────────

  /// Format date in French: "12 mai 2024"
  static String formatDateFull(DateTime date) {
    return DateFormat('d MMMM yyyy', 'fr_FR').format(date);
  }

  /// Format date short: "12/05/24"
  static String formatDateShort(DateTime date) {
    return DateFormat('dd/MM/yy', 'fr_FR').format(date);
  }

  /// Format date medium: "12 mai"
  static String formatDateMedium(DateTime date) {
    return DateFormat('d MMM', 'fr_FR').format(date);
  }

  /// Format relative date: "Aujourd'hui", "Hier", "il y a 3 jours", "12 mai"
  static String formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    final diff = today.difference(dateOnly).inDays;

    if (diff == 0) return "Aujourd'hui";
    if (diff == 1) return 'Hier';
    if (diff < 7) return 'Il y a $diff jours';
    return formatDateFull(date);
  }

  /// Format time: "14:30"
  static String formatTime(DateTime date) {
    return DateFormat('HH:mm', 'fr_FR').format(date);
  }

  /// Format datetime: "12 mai 2024 à 14:30"
  static String formatDateTime(DateTime date) {
    return DateFormat("d MMMM yyyy 'à' HH:mm", 'fr_FR').format(date);
  }

  /// Format due date status
  static String formatDueDate(DateTime dueDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = due.difference(today).inDays;

    if (diff < 0) return 'En retard de ${-diff} jour${-diff > 1 ? 's' : ''}';
    if (diff == 0) return "Échéance aujourd'hui";
    if (diff == 1) return 'Échéance demain';
    if (diff <= 7) return 'Échéance dans $diff jours';
    return 'Échéance le ${formatDateFull(dueDate)}';
  }

  // ── Phone Formatters ───────────────────────────────────────────────────────

  /// Format Senegalese phone: +221771234567 → "+221 77 123 45 67"
  static String formatPhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.startsWith('+221') && cleaned.length == 13) {
      final number = cleaned.substring(4);
      return '+221 ${number.substring(0, 2)} ${number.substring(2, 5)} ${number.substring(5, 7)} ${number.substring(7)}';
    }
    return phone;
  }

  // ── Number Formatters ──────────────────────────────────────────────────────

  /// Format percentage: 0.75 → "75%"
  static String formatPercent(double value, {int decimals = 0}) {
    return '${(value * 100).toStringAsFixed(decimals)}%';
  }

  /// Format count with label: 1 → "1 facture", 3 → "3 factures"
  static String formatCount(int count, String singular, String plural) {
    return '$count ${count == 1 ? singular : plural}';
  }
}
