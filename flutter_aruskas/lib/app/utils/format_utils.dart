import 'package:intl/intl.dart';

class FormatUtils {
  static final NumberFormat _rupiahFormatter = NumberFormat.decimalPattern('id_ID');

  static String formatRupiah(int amount, {bool withPrefix = true}) {
    final sign = amount < 0 ? '-' : '';
    final formatted = _rupiahFormatter.format(amount.abs());
    return withPrefix ? '${sign}Rp $formatted' : '$sign$formatted';
  }

  static String formatRupiahCompact(int amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000000) {
      return '${sign}Rp ${(abs / 1000000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000000) {
      return '${sign}Rp ${(abs / 1000000).toStringAsFixed(1)}Jt';
    }
    if (abs >= 1000) {
      return '${sign}Rp ${(abs / 1000).toStringAsFixed(0)}Rb';
    }
    return '${sign}Rp $abs';
  }

  static String formatDateShort(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('dd MMM yyyy', 'id_ID').format(dt);
  }

  static String formatDateFull(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    return DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(dt);
  }

  static String formatMonthYear(int year, int month) {
    final dt = DateTime(year, month, 1);
    final raw = DateFormat('MMMM yyyy', 'id_ID').format(dt);
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }
}
