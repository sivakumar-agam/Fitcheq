// Pure helpers for opening hours and form validation, kept free of Flutter so they are easy to test.

/// '17:30' -> '5:30 pm', '00:00' -> '12:00 am'. Returns the input unchanged if it is not HH:MM.
String time12(String hhmm) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(hhmm.trim());
  if (m == null) return hhmm;
  final h = int.parse(m[1]!);
  if (h > 23) return hhmm;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${m[2]} ${h < 12 ? 'am' : 'pm'}';
}

/// Rewrites every 24h time inside a sentence, e.g. 'Open until 21:00' -> 'Open until 9:00 pm'.
String timesIn12h(String text) => text.replaceAllMapped(RegExp(r'\b\d{1,2}:\d{2}\b'), (m) => time12(m[0]!));

/// One day's hours: 'Closed' or '6:00 am – 10:00 am, 4:00 pm – 9:00 pm'.
String dayHours(Map<String, dynamic>? day) {
  if (day == null) return 'Closed';
  final sessions = (day['sessions'] as List? ?? []).take(2).toList();
  if (day['closed'] == true || sessions.isEmpty) return 'Closed';
  return sessions.map((s) => '${time12(s['open'] as String)} – ${time12(s['close'] as String)}').join(', ');
}

String? validateHeight(String v) {
  final n = double.tryParse(v.trim());
  if (n == null || n < 50 || n > 260) return 'Enter your height between 50 and 260 cm.';
  return null;
}

/// Empty is allowed (clears the target).
String? validateTarget(String v) {
  if (v.trim().isEmpty) return null;
  final n = double.tryParse(v.trim());
  if (n == null || n < 20 || n > 250) return 'Enter a target weight between 20 and 250 kg, or leave it empty.';
  return null;
}

String? validateGoal(String v) => v.trim().length > 200 ? 'Keep your goal under 200 characters.' : null;
