import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'plan_editor.dart';
import 'widgets.dart';

/// One client: their plan (edit and tick off for them) and their profile.
class ClientDetailScreen extends StatefulWidget {
  const ClientDetailScreen({super.key, required this.memberId, required this.name});
  final String memberId;
  final String name;

  @override
  State<ClientDetailScreen> createState() => _ClientDetailScreenState();
}

class _ClientDetailScreenState extends State<ClientDetailScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text(widget.name)),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SegmentedButton<int>(
              segments: const [ButtonSegment(value: 0, label: Text('Plan')), ButtonSegment(value: 1, label: Text('Profile'))],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(child: IndexedStack(index: _tab, children: [PlanEditor(memberId: widget.memberId), _Profile(memberId: widget.memberId)])),
        ]),
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.memberId});
  final String memberId;

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/members/$memberId') as Map),
      builder: (context, m, reload) {
        final weights = (m['weights'] as List? ?? []).map((w) => Map<String, dynamic>.from(w as Map)).toList();
        final range = m['healthyRangeKg'] as List?;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Row('Phone', m['phone'] as String),
              _Row('Goal', (m['goal'] as String?)?.isNotEmpty == true ? m['goal'] as String : '–'),
              _Row('Diet', m['dietType'] == 'veg' ? 'Vegetarian' : 'Non-vegetarian'),
              _Row('Height', m['heightCm'] == null ? '–' : '${m['heightCm']} cm'),
              _Row('Weight now', m['currentWeightKg'] == null ? '–' : '${m['currentWeightKg']} kg'),
              _Row('BMI', '${m['bmi'] ?? '–'}'),
              _Row('Goal weight', m['idealWeightKg'] == null ? '–' : '${m['idealWeightKg']} kg'),
              if (range != null) _Row('Healthy range', '${range[0]} to ${range[1]} kg'),
              const SizedBox(height: 12),
              GoldButton(label: 'Log weight', onPressed: () => _logWeight(context, reload)),
            ]),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Weight history', style: TextStyle(fontWeight: FontWeight.w700)),
              if (weights.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No weights logged yet.')),
              for (final w in weights.take(10))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(prettyDate(w['onDate'] as String)), Text('${w['weightKg']} kg', style: const TextStyle(fontWeight: FontWeight.w700))]),
                ),
            ]),
          ),
        ]);
      },
    );
  }

  Future<void> _logWeight(BuildContext context, Future<void> Function() reload) async {
    final c = TextEditingController();
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Log weight'),
          content: TextField(controller: c, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Weight (kg)', errorText: error)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () async {
                final kg = double.tryParse(c.text.trim());
                if (kg == null || kg < 20 || kg > 400) return setS(() => error = 'Enter a weight between 20 and 400 kg.');
                try {
                  await api.request('POST', '/members/$memberId/weights', body: {'weightKg': kg, 'onDate': isoToday()});
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } on ApiException catch (e) {
                  setS(() => error = e.message);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    c.dispose();
    if (ok == true) await reload();
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 110, child: Text(label, style: TextStyle(color: Theme.of(context).hintColor))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
