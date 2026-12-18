import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'widgets.dart';

/// Today's meals and workout, with tick-off.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/me/today') as Map),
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
  bool _busy = false;

  Future<void> _mark(String path, String? status) async {
    setState(() => _busy = true);
    try {
      await api.request('PUT', '/me/marks/${widget.data['date']}/$path', body: {'status': status});
      await widget.reload();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = Map<String, dynamic>.from(widget.data['today'] as Map);
    final meals = (today['meals'] as List).map((m) => Map<String, dynamic>.from(m as Map)).toList();
    final workout = today['workout'] == null ? null : Map<String, dynamic>.from(today['workout'] as Map);
    final week = Map<String, dynamic>.from(widget.data['week'] as Map);
    final name = (api.me?['name'] as String? ?? '').split(' ').first;

    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      ScreenTitle(name.isEmpty ? 'Today' : 'Hi $name', subtitle: prettyDay(widget.data['date'] as String)),
      GlassCard(
        child: Row(children: [
          Expanded(child: _Stat(label: 'Workouts this week', value: '${week['workoutsDone']} of ${week['workoutsPlanned']}')),
          Expanded(child: _Stat(label: 'Meals followed', value: '${week['mealsHad']} of ${week['mealsPlanned']}')),
        ]),
      ),
      const SizedBox(height: 14),
      if (meals.isEmpty && workout == null)
        const GlassCard(child: Text('Your trainer has not planned today yet. Pull down to refresh.'))
      else ...[
        if (workout != null) ...[
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Workout', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(workout['title'] as String, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              if ((workout['details'] as String?)?.isNotEmpty ?? false) ...[const SizedBox(height: 6), Text(workout['details'] as String)],
              const SizedBox(height: 12),
              Wrap(spacing: 10, children: [
                MarkButton(label: 'Done', positive: true, active: workout['status'] == 'done', onTap: _busy ? null : () => _mark('workout', workout['status'] == 'done' ? null : 'done')),
                MarkButton(label: 'Skipped', positive: false, active: workout['status'] == 'skipped', onTap: _busy ? null : () => _mark('workout', workout['status'] == 'skipped' ? null : 'skipped')),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
        ],
        if (meals.isNotEmpty)
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Meals', style: TextStyle(fontWeight: FontWeight.w700)),
              for (final m in meals) ...[
                const Divider(height: 24),
                Text(mealSlots[((m['slot'] as int) - 1).clamp(0, 4)], style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                Text(m['description'] as String, style: const TextStyle(fontSize: 16)),
                if (m['calories'] != null) Text('${m['calories']} kcal${m['proteinG'] != null ? ' · ${m['proteinG']} g protein' : ''}', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(spacing: 10, children: [
                  MarkButton(label: 'Had it', positive: true, active: m['status'] == 'had', onTap: _busy ? null : () => _mark('meals/${m['slot']}', m['status'] == 'had' ? null : 'had')),
                  MarkButton(label: 'Skipped', positive: false, active: m['status'] == 'skipped', onTap: _busy ? null : () => _mark('meals/${m['slot']}', m['status'] == 'skipped' ? null : 'skipped')),
                ]),
              ],
            ]),
          ),
      ],
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      ]);
}
