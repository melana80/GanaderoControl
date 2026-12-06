class DayEntry {
  final String date;
  final String label;

  const DayEntry(this.date, this.label);
}

String todayStr() {
  final c = DateTime.now();
  return _formatDate(c);
}

String _formatDate(DateTime c) {
  final y = c.year.toString().padLeft(4, '0');
  final m = c.month.toString().padLeft(2, '0');
  final d = c.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String millisToDateStr(int millis) {
  final c = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  return _formatDate(c);
}

int dateStrToMillis(String dateStr) {
  try {
    final parts = dateStr.split('-');
    if (parts.length == 3) {
      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[2]);
      return DateTime.utc(year, month, day).millisecondsSinceEpoch;
    }
  } catch (_) {}
  return DateTime.now().millisecondsSinceEpoch;
}

List<DayEntry> last7Days() {
  const names = ['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];
  final out = <DayEntry>[];
  final cal = DateTime.now().subtract(const Duration(days: 6));
  for (var i = 0; i < 7; i++) {
    final day = cal.add(Duration(days: i));
    out.add(DayEntry(_formatDate(day), names[day.weekday % 7]));
  }
  return out;
}

String money(double v) {
  final negative = v < 0;
  final fixed = v.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  final integer = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < integer.length; i++) {
    if (i > 0 && (integer.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(integer[i]);
  }
  final cents = parts[1] == '00' ? '' : ',${parts[1]}';
  return '${negative ? '-' : ''}\$${buffer.toString()}$cents';
}

String oneDecimal(double v) => v.toStringAsFixed(1);

String formatDate(DateTime date) => _formatDate(date);
