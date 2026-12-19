import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'defaults.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

/// The coming week's plan, read-only.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  static List<Map<String, dynamic>> _days(dynamic r) => ((r as Map)['days'] as List? ?? []).map((d) => Map<String, dynamic>.from(d as Map)).toList();

  @override
  Widget build(BuildContext context) {
    final from = isoToday();
    final query = {'from': from, 'to': isoAdd(from, 6)};
    return LoadView<List<Map<String, dynamic>>>(
      remembered: () {
        final c = api.cached('/me/plan', query: query);
        return c == null ? null : _days(c);
      },
      load: () async => _days(await api.get('/me/plan', query: query)),
      builder: (context, days, reload) {
        final workouts = days.where((d) => d['workout'] != null).length;
        final mealCount = days.fold<int>(0, (n, d) => n + (d['meals'] as List? ?? const []).length);
        final empty = workouts == 0 && mealCount == 0;
        return PageList(children: [
          const ScreenTitle('This week', subtitle: 'Your trainer\'s plan for the next 7 days'),
          if (empty) ...[
            const GlassCard(
              child: EmptyState(art: HeroArt(size: 112, shape: ArtShape.dumbbell), title: 'No plan for this week yet', message: noPlanWeek),
            ),
            cardGap,
            const GuidanceCard(title: waitingTitle, tips: habitTips),
          ] else ...[
            GlassCard(
              child: Row(children: [
                Expanded(child: _Total(icon: Icons.fitness_center_rounded, count: workouts, label: workouts == 1 ? 'workout' : 'workouts')),
                const SizedBox(width: Gap.m),
                Expanded(child: _Total(icon: Icons.restaurant_rounded, count: mealCount, label: mealCount == 1 ? 'meal' : 'meals')),
              ]),
            ),
            cardGap,
            for (final d in days) ...[
              _DayCard(day: d, today: d['date'] == from),
              cardGap,
            ],
          ],
        ]);
      },
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.icon, required this.count, required this.label});
  final IconData icon;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Row(children: [
          ExcludeSemantics(child: Icon(icon, size: 26, color: FQ.goldInk(context))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedCount(count, style: FQText.title),
              Text('$label planned', style: FQText.label.copyWith(color: Theme.of(context).hintColor, fontWeight: FontWeight.w400)),
            ]),
          ),
        ]),
      );
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.today});
  final Map<String, dynamic> day;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final meals = day['meals'] as List? ?? const [];
    final workout = day['workout'] as Map?;
    final hint = Theme.of(context).hintColor;
    final gold = FQ.goldInk(context);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MergeSemantics(
          child: Row(children: [
            Expanded(child: Text(prettyDay(day['date'] as String), style: FQText.heading)),
            if (today) const StatusChip('Today', tone: Tone.gold, icon: Icons.today_rounded),
          ]),
        ),
        if (workout == null && meals.isEmpty)
          const QuietLine(Icons.self_improvement_rounded, restDay)
        else ...[
          const SizedBox(height: Gap.xs),
          if (workout != null)
            _Line(icon: Icons.fitness_center_rounded, color: gold, child: Text('Workout: ${workout['title']}', style: FQText.body.copyWith(fontWeight: FontWeight.w600)))
          else
            _Line(icon: Icons.fitness_center_rounded, color: hint, child: Text('No workout', style: FQText.body.copyWith(color: hint))),
          if (meals.isEmpty)
            _Line(icon: Icons.restaurant_rounded, color: hint, child: Text('No meals planned', style: FQText.body.copyWith(color: hint)))
          else
            _Line(
              icon: Icons.restaurant_rounded,
              color: gold,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final m in meals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${m['slot'] is int ? mealSlots[((m['slot'] as int) - 1).clamp(0, 4)] : 'Meal'}  ', style: FQText.label.copyWith(color: hint)),
                      TextSpan(text: '${m['description'] ?? ''}', style: FQText.body),
                    ])),
                  ),
              ]),
            ),
        ],
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.color, required this.child});
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.s),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: ExcludeSemantics(child: Icon(icon, size: 18, color: color))),
          const SizedBox(width: 10),
          Expanded(child: child),
        ]),
      );
}
