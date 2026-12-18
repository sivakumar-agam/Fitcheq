import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'widgets.dart';

/// The coming week's plan, read-only.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final from = isoToday();
    return LoadView<List<Map<String, dynamic>>>(
      load: () async {
        final r = await api.request('GET', '/me/plan', query: {'from': from, 'to': isoAdd(from, 6)}) as Map;
        return (r['days'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
      },
      builder: (context, days, reload) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        const ScreenTitle('This week', subtitle: 'Your trainer\'s plan for the next 7 days'),
        for (final d in days) ...[
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(prettyDay(d['date'] as String) + (d['date'] == from ? ' · today' : ''), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (d['workout'] == null && (d['meals'] as List).isEmpty)
                Text('Nothing planned', style: TextStyle(color: Theme.of(context).hintColor))
              else ...[
                if (d['workout'] != null) Text('Workout: ${(d['workout'] as Map)['title']}'),
                for (final m in d['meals'] as List) Text('${mealSlots[((m['slot'] as int) - 1).clamp(0, 4)]}: ${m['description']}', style: TextStyle(color: Theme.of(context).hintColor)),
              ],
            ]),
          ),
          const SizedBox(height: 10),
        ],
      ]),
    );
  }
}
