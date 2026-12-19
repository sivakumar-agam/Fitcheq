// Pure helpers (no Flutter) so they can be unit tested.

/// "06:00" -> "6:00 AM", "18:30" -> "6:30 PM". Returns the input when it is not HH:MM.
String formatTime(String hhmm) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm.trim());
  if (m == null) return hhmm;
  final h = int.parse(m[1]!);
  final min = m[2]!;
  if (h > 23) return hhmm;
  final suffix = h >= 12 ? 'PM' : 'AM';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:$min $suffix';
}

/// One day's opening hours as text: "Closed", "Not set" or "6:00 AM - 10:00 AM, 4:00 PM - 9:00 PM".
String formatDayHours(Map<String, dynamic>? day) {
  if (day == null) return 'Not set';
  final sessions = (day['sessions'] as List? ?? []).map((s) => Map<String, dynamic>.from(s as Map)).toList();
  if (day['closed'] == true || sessions.isEmpty) return 'Closed';
  return sessions.map((s) => '${formatTime('${s['open']}')} - ${formatTime('${s['close']}')}').join(', ');
}

const weekDayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const weekDayNames = {'mon': 'Monday', 'tue': 'Tuesday', 'wed': 'Wednesday', 'thu': 'Thursday', 'fri': 'Friday', 'sat': 'Saturday', 'sun': 'Sunday'};

/// Whole week as (day name, hours text) rows in Monday-first order.
List<(String, String)> formatWeekHours(Map<String, dynamic>? hours) => [
      for (final k in weekDayKeys) (weekDayNames[k]!, formatDayHours(hours?[k] == null ? null : Map<String, dynamic>.from(hours![k] as Map))),
    ];

String _kg(num v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

/// "3.5 kg to go", "2 kg over target" or "At target". Null when either weight is missing.
String? distanceToTarget(num? current, num? target) {
  if (current == null || target == null) return null;
  final diff = ((current - target) * 10).round() / 10;
  if (diff == 0) return 'At target';
  return diff > 0 ? '${_kg(diff)} kg to go' : '${_kg(-diff)} kg past target';
}

/// Validates the weight goals form. Returns an error message or null. Empty means "clear".
String? validateIdealWeight(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final n = int.tryParse(t);
  if (n == null) return 'Ideal weight must be a whole number of kg.';
  if (n < 20 || n > 250) return 'Ideal weight must be between 20 and 250 kg.';
  return null;
}

String? validateTargetWeight(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  final n = double.tryParse(t);
  if (n == null) return 'Target weight must be a number.';
  if (n < 20 || n > 250) return 'Target weight must be between 20 and 250 kg.';
  return null;
}

/// Statuses per day (oldest first) -> counts for the activity chart summary.
String activitySummary(List<bool> workoutDone) {
  final done = workoutDone.where((d) => d).length;
  return '$done of ${workoutDone.length} days with a workout done.';
}

/// Weights newest-first -> one line about the trend.
String weightTrendSummary(List<num> newestFirst) {
  if (newestFirst.isEmpty) return 'No weights logged yet.';
  if (newestFirst.length == 1) return 'Only one weight logged: ${_kg(newestFirst.first)} kg.';
  final d = ((newestFirst.first - newestFirst.last) * 10).round() / 10;
  final dir = d == 0 ? 'unchanged' : d > 0 ? 'up ${_kg(d)} kg' : 'down ${_kg(-d)} kg';
  return 'Weight $dir over ${newestFirst.length} entries, now ${_kg(newestFirst.first)} kg.';
}

/// Plain text for "templates for more days".
String templateResultText(int applied, int kept) {
  final a = applied == 0 ? 'No days filled' : 'Filled $applied day${applied == 1 ? '' : 's'}';
  return kept > 0 ? '$a; kept $kept that already had meals.' : '$a.';
}
