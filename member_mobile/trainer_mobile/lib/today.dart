import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'defaults.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

/// Today's meals and workout, with one-tap tick-off.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  /// Today's plan plus the newest reminder from the last 7 days, if any.
  static Map<String, dynamic> _shape(dynamic today, dynamic reminders) {
    final t = Map<String, dynamic>.from(today as Map);
    if (reminders is List) {
      final cutoff = DateTime.now().subtract(const Duration(days: 7));
      for (final x in reminders) {
        if (x is! Map) continue;
        final at = DateTime.tryParse(x['sentAt'] as String? ?? '');
        if (at != null && at.isAfter(cutoff)) {
          t['reminder'] = Map<String, dynamic>.from(x);
          break;
        }
      }
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      remembered: () {
        final t = api.cached('/me/today');
        return t == null ? null : _shape(t, api.cached('/me/reminders'));
      },
      load: () async {
        // Both at once. The reminder is optional: today still loads without it.
        final reminders = api.get('/me/reminders').then<dynamic>((v) => v, onError: (Object _) => null);
        final today = await api.get('/me/today');
        return _shape(today, await reminders);
      },
      builder: (context, data, reload) => _TodayBody(data: data, reload: reload),
    );
  }
}

class _TodayBody extends StatefulWidget {
  const _TodayBody({required this.data, required this.reload});
  final Map<String, dynamic> data;
  final Future<void> Function() reload;

  @override
  State<_TodayBody> createState() => _TodayBodyState();
}

class _TodayBodyState extends State<_TodayBody> {
  // What the member just tapped, shown straight away while it saves.
  // Key: 'workout' or 'meals/<slot>'. Value: the new status (null = cleared).
  final Map<String, String?> _override = {};
  final Map<String, int> _saving = {};
  int _burst = 0;

  List<Map<String, dynamic>> get _meals => ((widget.data['today'] as Map)['meals'] as List? ?? []).map((m) => Map<String, dynamic>.from(m as Map)).toList();
  Map<String, dynamic>? get _workout {
    final w = (widget.data['today'] as Map)['workout'];
    return w == null ? null : Map<String, dynamic>.from(w as Map);
  }

  String? _status(String key, Object? fromServer) => _override.containsKey(key) ? _override[key] : fromServer as String?;

  bool _allDone() {
    final w = _workout;
    final meals = _meals;
    if (meals.isEmpty && w == null) return false;
    return (w == null || _status('workout', w['status']) == 'done') && meals.every((m) => _status('meals/${m['slot']}', m['status']) == 'had');
  }

  @override
  void didUpdateWidget(_TodayBody old) {
    super.didUpdateWidget(old);
    // Fresh data from the server replaces what we were showing optimistically,
    // except for items that are still being saved.
    if (!identical(widget.data, old.data)) _override.removeWhere((key, _) => !_saving.containsKey(key));
  }

  Future<void> _mark(String key, String? status) async {
    final before = _allDone();
    setState(() {
      _override[key] = status;
      _saving[key] = (_saving[key] ?? 0) + 1;
    });
    if (!before && _allDone()) {
      setState(() => _burst++);
      HapticFeedback.mediumImpact();
      toast(context, 'All done for today 🎉 Nice work.');
    }
    var saved = false;
    String? problem;
    try {
      await api.request('PUT', '/me/marks/${widget.data['date']}/$key', body: {'status': status});
      saved = true;
    } on ApiException catch (e) {
      problem = e.message;
    }
    if (!mounted) return;
    setState(() {
      final left = (_saving[key] ?? 1) - 1;
      if (left > 0) {
        _saving[key] = left;
      } else {
        _saving.remove(key);
        if (!saved) _override.remove(key); // put it back the way it was
      }
    });
    if (saved) {
      await widget.reload();
    } else {
      toast(context, 'That did not save. ${problem ?? ''}'.trim());
    }
  }

  TickStatus _tick(String? status, String doneWord) => status == doneWord ? TickStatus.done : (status == 'skipped' ? TickStatus.skipped : TickStatus.todo);

  @override
  Widget build(BuildContext context) {
    final meals = _meals;
    final workout = _workout;
    final week = Map<String, dynamic>.from(widget.data['week'] as Map? ?? const {});
    final reminder = widget.data['reminder'] as Map?;
    final name = (api.me?['name'] as String? ?? '').split(' ').first;
    final hint = Theme.of(context).hintColor;

    final workoutStatus = workout == null ? null : _status('workout', workout['status']);
    final mealsHad = meals.where((m) => _status('meals/${m['slot']}', m['status']) == 'had').length;
    final workoutDone = workoutStatus == 'done';
    final total = meals.length + (workout == null ? 0 : 1);
    final done = mealsHad + (workoutDone ? 1 : 0);
    final allDone = total > 0 && done == total;
    final summary = allDone ? 'All done for today' : '$done of $total done today';
    final detail = [if (meals.isNotEmpty) 'Meals $mealsHad of ${meals.length}', if (workout != null) workoutDone ? 'Workout done' : 'Workout to do'].join(' · ');
    final weekPlanned = [week['workoutsPlanned'], week['mealsPlanned']].any((v) => v is num && v > 0);

    // The burst covers the whole tab, so it is seen wherever the list is scrolled to.
    return CelebrationBurst(
      trigger: _burst,
      child: PageList(
        top: Gap.m,
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(header: true, child: Text(name.isEmpty ? 'Today' : 'Hi $name', style: FQText.display)),
                          Text(prettyDay(widget.data['date'] as String), style: FQText.body.copyWith(color: hint)),
                        ],
                      ),
                    ),
                    const SizedBox(width: Gap.s),
                    const HeroArt(size: 64, shape: ArtShape.kettlebell),
                  ],
                ),
                if (total > 0) ...[
                  const SizedBox(height: Gap.m),
                  MergeSemantics(
                    child: Row(
                      children: [
                        AnimatedRing(
                          value: done / total,
                          size: 58,
                          color: allDone ? FQ.good(context) : null,
                          child: ExcludeSemantics(
                            child: allDone ? Icon(Icons.check_rounded, size: 28, color: FQ.good(context)) : Text('$done/$total', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          ),
                        ),
                        const SizedBox(width: Gap.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(summary, style: FQText.body.copyWith(fontWeight: FontWeight.w700)),
                              if (detail.isNotEmpty)
                                Text(
                                  detail,
                                  style: FQText.label.copyWith(color: hint, fontWeight: FontWeight.w400),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          cardGap,
          if (reminder != null) ...[
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CardHeading('Message from your gym', icon: Icons.campaign_outlined),
                  const SizedBox(height: Gap.s),
                  Text(reminder['message'] as String? ?? '', style: FQText.body),
                ],
              ),
            ),
            cardGap,
          ],
          if (total == 0) ...[
            const GlassCard(
              child: EmptyState(
                art: HeroArt(size: 112, shape: ArtShape.dumbbell),
                title: 'Your plan is on its way 👋',
                message: noPlanToday,
              ),
            ),
            cardGap,
            const GuidanceCard(title: waitingTitle, tips: habitTips),
          ] else ...[
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CardHeading('Workout', icon: Icons.fitness_center_rounded),
                  if (workout == null)
                    const QuietLine(Icons.self_improvement_rounded, noWorkoutToday)
                  else ...[
                    const SizedBox(height: Gap.s),
                    TickTile(
                      title: workout['title'] as String? ?? 'Workout',
                      details: workout['details'] as String?,
                      status: _tick(workoutStatus, 'done'),
                      doneLabel: 'Done',
                      onToggle: () => _mark('workout', workoutDone ? null : 'done'),
                      onSkip: () => _mark('workout', workoutStatus == 'skipped' ? null : 'skipped'),
                    ),
                  ],
                ],
              ),
            ),
            cardGap,
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CardHeading(
                    'Meals',
                    icon: Icons.restaurant_rounded,
                    trailing: meals.isEmpty ? null : Text('$mealsHad of ${meals.length}', style: FQText.label.copyWith(color: hint)),
                  ),
                  if (meals.isEmpty) const QuietLine(Icons.restaurant_menu_rounded, noMealsToday),
                  for (var i = 0; i < meals.length; i++) ...[if (i == 0) const SizedBox(height: Gap.s) else const Divider(height: Gap.l), _mealTile(meals[i])],
                ],
              ),
            ),
          ],
          if (weekPlanned) ...[
            cardGap,
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CardHeading('This week', icon: Icons.calendar_view_week_rounded),
                  const SizedBox(height: Gap.m),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Stat(label: 'Workouts done', done: week['workoutsDone'], planned: week['workoutsPlanned']),
                      ),
                      const SizedBox(width: Gap.l),
                      Expanded(
                        child: _Stat(label: 'Meals followed', done: week['mealsHad'], planned: week['mealsPlanned']),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _mealTile(Map<String, dynamic> m) {
    final key = 'meals/${m['slot']}';
    final status = _status(key, m['status']);
    final slot = m['slot'] is int ? mealSlots[((m['slot'] as int) - 1).clamp(0, 4)] : 'Meal';
    return TickTile(
      overline: slot,
      title: m['description'] as String? ?? '',
      meta: m['calories'] == null ? null : '${m['calories']} kcal${m['proteinG'] != null ? ' · ${m['proteinG']} g protein' : ''}',
      status: _tick(status, 'had'),
      doneLabel: 'Had it',
      onToggle: () => _mark(key, status == 'had' ? null : 'had'),
      onSkip: () => _mark(key, status == 'skipped' ? null : 'skipped'),
    );
  }
}

/// "3 of 5" for the week, counting up, with a bar that fills to match.
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.done, required this.planned});
  final String label;
  final Object? done;
  final Object? planned;

  @override
  Widget build(BuildContext context) {
    const big = FQText.title;
    final d = done ?? 0, p = planned ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: FQText.label.copyWith(color: Theme.of(context).hintColor, fontWeight: FontWeight.w400),
        ),
        MergeSemantics(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (d is num) AnimatedCount(d, finalText: '$d', style: big) else Text('$d', style: big),
                Text(' of $p', style: big),
              ],
            ),
          ),
        ),
        const SizedBox(height: Gap.s),
        AnimatedBar(value: d is num && p is num && p > 0 ? d / p : 0),
      ],
    );
  }
}
