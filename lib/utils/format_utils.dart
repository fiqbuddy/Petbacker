class FormatUtils {
  FormatUtils._();

  static String duration(Duration d) {
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
    return '${d.inMinutes}m ${d.inSeconds % 60}s';
  }

  static String durationShort(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '$h:$m:$s' : '$m:$s';
  }

  static String distance(double metres) {
    if (metres >= 1000) return '${(metres / 1000).toStringAsFixed(2)} km';
    return '${metres.toStringAsFixed(0)} m';
  }

  static String distanceValue(double metres) {
    if (metres >= 1000) return (metres / 1000).toStringAsFixed(2);
    return metres.toStringAsFixed(0);
  }

  static String distanceUnit(double metres) => metres >= 1000 ? 'km' : 'm';

  static String speed(double metres, Duration duration) {
    if (duration.inSeconds == 0) return '—';
    return '${((metres / duration.inSeconds) * 3.6).toStringAsFixed(1)}';
  }

  static String time(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  static String timeWithSeconds(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';

  static String durationValue(Duration d) {
    if (d.inHours > 0) return '${d.inHours}';
    if (d.inMinutes > 0) return '${d.inMinutes}';
    return '${d.inSeconds}';
  }

  static String durationUnit(Duration d) {
    if (d.inHours > 0) return 'hr';
    if (d.inMinutes > 0) return 'min';
    return 'sec';
  }
}
