import 'package:flutter_test/flutter_test.dart';
import 'package:trainer_mobile/format.dart';

void main() {
  test('formatTime', () {
    expect(formatTime('06:00'), '6:00 AM');
    expect(formatTime('00:15'), '12:15 AM');
    expect(formatTime('12:00'), '12:00 PM');
    expect(formatTime('21:30'), '9:30 PM');
    expect(formatTime('late'), 'late');
  });

  test('formatDayHours', () {
    expect(formatDayHours(null), 'Not set');
    expect(formatDayHours({'closed': true, 'sessions': []}), 'Closed');
    expect(formatDayHours({'closed': false, 'sessions': []}), 'Closed');
    expect(
      formatDayHours({'closed': false, 'sessions': [{'open': '06:00', 'close': '10:00'}, {'open': '16:00', 'close': '21:00'}]}),
      '6:00 AM - 10:00 AM, 4:00 PM - 9:00 PM',
    );
  });

  test('formatWeekHours is Monday first and tolerates missing days', () {
    final w = formatWeekHours({'mon': {'closed': false, 'sessions': [{'open': '05:00', 'close': '22:00'}]}, 'sun': {'closed': true, 'sessions': []}});
    expect(w.first, ('Monday', '5:00 AM - 10:00 PM'));
    expect(w.last, ('Sunday', 'Closed'));
    expect(w[1].$2, 'Not set');
  });

  test('distanceToTarget', () {
    expect(distanceToTarget(73.5, 70), '3.5 kg to go');
    expect(distanceToTarget(80, 75), '5 kg to go');
    expect(distanceToTarget(68, 70), '2 kg past target');
    expect(distanceToTarget(70, 70), 'At target');
    expect(distanceToTarget(null, 70), isNull);
    expect(distanceToTarget(70, null), isNull);
  });

  test('weight goal validation', () {
    expect(validateIdealWeight(''), isNull);
    expect(validateIdealWeight('62'), isNull);
    expect(validateIdealWeight('62.5'), isNotNull);
    expect(validateIdealWeight('10'), contains('between 20 and 250'));
    expect(validateTargetWeight('65.5'), isNull);
    expect(validateTargetWeight('300'), contains('between 20 and 250'));
    expect(validateTargetWeight('abc'), isNotNull);
  });

  test('summaries', () {
    expect(activitySummary([true, false, true]), '2 of 3 days with a workout done.');
    expect(weightTrendSummary([]), 'No weights logged yet.');
    expect(weightTrendSummary([70, 72.5]), 'Weight down 2.5 kg over 2 entries, now 70 kg.');
    expect(templateResultText(3, 0), 'Filled 3 days.');
    expect(templateResultText(1, 2), 'Filled 1 day; kept 2 that already had meals.');
    expect(templateResultText(0, 3), 'No days filled; kept 3 that already had meals.');
  });
}
