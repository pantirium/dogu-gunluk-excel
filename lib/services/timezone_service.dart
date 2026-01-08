import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:intl/intl.dart';

class TimezoneService {
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (!_initialized) {
      tz.initializeTimeZones();
      _initialized = true;
    }
  }

  static tz.Location get istanbulLocation => tz.getLocation('Europe/Istanbul');

  static DateTime getIstanbulNow() {
    return tz.TZDateTime.now(istanbulLocation);
  }

  static DateTime toIstanbul(DateTime dateTime) {
    return tz.TZDateTime.from(dateTime, istanbulLocation);
  }

  static String formatFileName(DateTime dateTime) {
    final istanbulTime = toIstanbul(dateTime);
    return DateFormat('yyyyMMdd_HHmmss').format(istanbulTime);
  }

  static String formatDisplayDate(DateTime dateTime) {
    final istanbulTime = toIstanbul(dateTime);
    // Yerel ayar başlatma sorunlarını önlemek için yerel ayar nötr format kullan
    final day = istanbulTime.day.toString().padLeft(2, '0');
    final month = _getTurkishMonthName(istanbulTime.month);
    final year = istanbulTime.year;
    final hour = istanbulTime.hour.toString().padLeft(2, '0');
    final minute = istanbulTime.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute';
  }

  static String formatDisplayDateShort(DateTime dateTime) {
    final istanbulTime = toIstanbul(dateTime);
    final day = istanbulTime.day.toString().padLeft(2, '0');
    final month = _getTurkishMonthName(istanbulTime.month);
    final year = istanbulTime.year;
    return '$day $month $year';
  }

  static String formatMonthYear(DateTime dateTime) {
    final istanbulTime = toIstanbul(dateTime);
    final month = _getTurkishMonthName(istanbulTime.month);
    final year = istanbulTime.year;
    return '$month $year';
  }

  static String _getTurkishMonthName(int month) {
    const months = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık'
    ];
    return months[month - 1];
  }

  static DateTime getIstanbulDateOnly() {
    final now = getIstanbulNow();
    return DateTime(now.year, now.month, now.day);
  }

  static String getFileNameForDate(DateTime date) {
    final istanbulDate = toIstanbul(date);
    return DateFormat('yyyyMMdd').format(istanbulDate);
  }

  static DateTime parseFileNameDate(String fileName) {
    // Dosya adından tarih ve saati çıkar: excel_YYYYMMDD_HHmmss.xlsx
    final match = RegExp(r'excel_(\d{8})_(\d{6})\.xlsx').firstMatch(fileName);
    if (match != null) {
      final dateStr = match.group(1)!;
      final timeStr = match.group(2)!;
      final year = int.parse(dateStr.substring(0, 4));
      final month = int.parse(dateStr.substring(4, 6));
      final day = int.parse(dateStr.substring(6, 8));
      final hour = int.parse(timeStr.substring(0, 2));
      final minute = int.parse(timeStr.substring(2, 4));
      final second = int.parse(timeStr.substring(4, 6));
      return DateTime(year, month, day, hour, minute, second);
    }
    throw FormatException('Invalid filename format: $fileName');
  }
}

