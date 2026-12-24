import '../config/app_constants.dart';

class DateTimeUtils {
  DateTimeUtils._();

  static final RegExp _tzOffsetPattern = RegExp(r'^([+-])(\d{2}):?(\d{2})$');

  /// Parses WAQI measurement timestamp from `data.time.iso` or `data.time.s`
  /// combined with optional `data.time.tz` (e.g. `"+01:00"` or `"-05:00"`).
  /// Always returns a UTC [DateTime] for consistent age/staleness comparison,
  /// or `null` if neither value is parseable.
  static DateTime? parseWaqiMeasurementTime({
    String? iso,
    String? s,
    String? tz,
  }) {
    if (iso != null && iso.trim().isNotEmpty) {
      final parsedIso = DateTime.tryParse(iso.trim());
      if (parsedIso != null) {
        return parsedIso.toUtc();
      }
    }

    if (s != null && s.trim().isNotEmpty) {
      final normalized = s.trim().replaceFirst(' ', 'T');
      // If `s` already carries an offset or Z, parse directly.
      final hasOffset = RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(normalized);
      if (hasOffset) {
        final parsed = DateTime.tryParse(normalized);
        if (parsed != null) return parsed.toUtc();
      }

      // Combine local wall-clock `s` with `tz` offset if provided.
      final offset = parseTimezoneOffset(tz);
      if (offset != null) {
        final baseLocal = DateTime.tryParse('${normalized}Z');
        if (baseLocal != null) {
          return baseLocal.subtract(offset).toUtc();
        }
      }

      final fallback = DateTime.tryParse(normalized);
      if (fallback != null) {
        return fallback.toUtc();
      }
    }

    return null;
  }

  /// Parses timezone strings like `"+01:00"`, `"-04:00"`, `"+0530"`, `"Z"`.
  static Duration? parseTimezoneOffset(String? tz) {
    if (tz == null) return null;
    final trimmed = tz.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toUpperCase() == 'Z' || trimmed.toUpperCase() == 'UTC') {
      return Duration.zero;
    }
    final match = _tzOffsetPattern.firstMatch(trimmed);
    if (match == null) return null;
    final sign = match.group(1) == '-' ? -1 : 1;
    final hours = int.tryParse(match.group(2) ?? '');
    final minutes = int.tryParse(match.group(3) ?? '');
    if (hours == null || minutes == null || hours > 23 || minutes > 59) {
      return null;
    }
    return Duration(hours: sign * hours, minutes: sign * minutes);
  }

  /// Returns `true` when [measurementTimeUtc] is older than
  /// [AppConstants.staleMeasurementThreshold] (2 hours) relative to [nowUtc].
  static bool isMeasurementStale(
    DateTime? measurementTimeUtc, {
    DateTime? nowUtc,
  }) {
    if (measurementTimeUtc == null) return false;
    final reference = (nowUtc ?? DateTime.now()).toUtc();
    return reference.difference(measurementTimeUtc.toUtc()) >
        AppConstants.staleMeasurementThreshold;
  }

  /// Formats a [DateTime] in local device time as `HH:mm`, or `dd.MM. HH:mm`
  /// if it is not from today.
  static String formatShortTime(DateTime? dateTime, {DateTime? now}) {
    if (dateTime == null) return '—';
    final local = dateTime.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final sameDay =
        local.year == ref.year &&
        local.month == ref.month &&
        local.day == ref.day;
    if (sameDay) {
      return '$hh:$mm';
    }
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$dd.$mo. $hh:$mm';
  }

  /// Formats a [DateTime] strictly as `HH:mm` for compact widget display.
  static String formatHourMinute(DateTime? dateTime) {
    if (dateTime == null) return '—';
    final local = dateTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Formats a human-readable relative/absolute age string in Serbian.
  static String formatAgeLabel(DateTime? dateTime, {DateTime? now}) {
    if (dateTime == null) return 'Nepoznato vreme';
    final ref = (now ?? DateTime.now()).toUtc();
    final diff = ref.difference(dateTime.toUtc());
    if (diff.isNegative || diff.inMinutes < 1) {
      return 'Upravo sada';
    }
    if (diff.inMinutes < 60) {
      return 'Pre ${diff.inMinutes} min';
    }
    if (diff.inHours < 24) {
      return 'Pre ${diff.inHours} h';
    }
    return 'Pre ${diff.inDays} d';
  }
}
