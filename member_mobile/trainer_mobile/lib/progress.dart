import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'widgets.dart';

/// Weight history, BMI and a simple trend line, plus logging a new weight.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/me/profile') as Map),
      builder: (context, p, reload) {
        final weights = (p['weights'] as List? ?? []).map((w) => Map<String, dynamic>.from(w as Map)).toList(); // newest first
        final points = weights.reversed.map((w) => (w['weightKg'] as num).toDouble()).toList();
        final range = p['healthyRangeKg'] as List?;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          const ScreenTitle('Progress'),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: _Fact('Weight now', p['currentWeightKg'] == null ? '–' : '${p['currentWeightKg']} kg')),
                Expanded(child: _Fact('BMI', '${p['bmi'] ?? '–'}')),
                Expanded(child: _Fact('Goal weight', p['idealWeightKg'] == null ? '–' : '${p['idealWeightKg']} kg')),
              ]),
              if (range != null) ...[const SizedBox(height: 10), Text('Healthy range for your height: ${range[0]} to ${range[1]} kg', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13))],
              if (points.length > 1) ...[
                const SizedBox(height: 16),
                SizedBox(height: 90, width: double.infinity, child: CustomPaint(painter: _Trend(points, FQ.gold))),
              ],
              const SizedBox(height: 14),
              GoldButton(label: 'Log my weight', onPressed: () => _log(context, reload)),
            ]),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('History', style: TextStyle(fontWeight: FontWeight.w700)),
              if (weights.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No weights logged yet.')),
              for (final w in weights.take(12))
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

  Future<void> _log(BuildContext context, Future<void> Function() reload) async {
    final c = TextEditingController();
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Log my weight'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: c, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Weight (kg)', errorText: error)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () async {
                final kg = double.tryParse(c.text.trim());
                if (kg == null || kg < 20 || kg > 400) return setS(() => error = 'Enter a weight between 20 and 400 kg.');
                try {
                  await api.request('POST', '/me/weights', body: {'weightKg': kg, 'onDate': isoToday()});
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

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      ]);
}

class _Trend extends CustomPainter {
  _Trend(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    final span = (hi - lo) == 0 ? 1.0 : hi - lo;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - 8 - (size.height - 16) * (values[i] - lo) / span;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_Trend old) => old.values != values;
}
