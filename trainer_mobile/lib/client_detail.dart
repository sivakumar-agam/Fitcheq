import 'package:material_ui/material_ui.dart';

import 'dart:math' as math;

import 'api.dart';
import 'art.dart';
import 'format.dart';
import 'glass.dart';
import 'motion.dart';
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
  // The profile makes its calls the first time it is opened, not with the plan.
  bool _profileSeen = false;

  @override
  Widget build(BuildContext context) {
    final gutter = pagePadding(context).left;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text(widget.name)),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(minimumSize: const Size(48, 48), selectedBackgroundColor: FQ.gold.withValues(alpha: 0.3)),
                segments: const [
                  ButtonSegment(value: 0, icon: Icon(Icons.edit_calendar_outlined, size: 18), label: Text('Plan')),
                  ButtonSegment(value: 1, icon: Icon(Icons.person_outline, size: 18), label: Text('Profile')),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() {
                  _tab = s.first;
                  if (_tab == 1) _profileSeen = true;
                }),
              ),
            ),
          ),
          Expanded(
            child: FadeIndexedStack(index: _tab, children: [
              PlanEditor(memberId: widget.memberId),
              _profileSeen ? _Profile(memberId: widget.memberId) : const SizedBox.shrink(),
            ]),
          ),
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
    final today = isoToday();
    final planQuery = {'from': isoAdd(today, -13), 'to': today};
    Map<String, dynamic> join(dynamic member, dynamic plan) => {...Map<String, dynamic>.from(member as Map), '_days': (plan as Map)['days']};
    return LoadView<Map<String, dynamic>>(
      remembered: () {
        final m = api.cached('/members/$memberId'), p = api.cached('/members/$memberId/plan', planQuery);
        return m == null || p == null ? null : join(m, p);
      },
      load: () async {
        final r = await Future.wait([
          api.request('GET', '/members/$memberId'),
          api.request('GET', '/members/$memberId/plan', query: planQuery),
        ]);
        return join(r[0], r[1]);
      },
      builder: (context, m, reload) {
        final days = (m['_days'] as List? ?? []).map((d) => Map<String, dynamic>.from(d as Map)).toList();
        final current = m['currentWeightKg'] as num?;
        final target = m['targetWeightKg'] as num?;
        final toGo = distanceToTarget(current, target);
        final hint = Theme.of(context).hintColor;
        final weights = (m['weights'] as List? ?? []).map((w) => Map<String, dynamic>.from(w as Map)).toList();
        final range = m['healthyRangeKg'] as List?;
        return ListView(padding: pagePadding(context, top: 4, bottom: 32), children: [
          FadeSlideIn(child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Body and goals', icon: Icons.monitor_weight_outlined),
              const SizedBox(height: 12),
              TileGrid(children: [
                StatTile(label: 'Weight now', icon: Icons.monitor_weight_outlined, value: Text(current == null ? '–' : '$current kg')),
                StatTile(label: 'Target', icon: Icons.flag_outlined, value: Text(target == null ? 'Not set' : '$target kg')),
                StatTile(label: 'BMI', icon: Icons.straighten, value: Text('${m['bmi'] ?? '–'}')),
                StatTile(label: 'To target', icon: Icons.trending_flat, value: Text(toGo ?? '–')),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: GoldButton(label: 'Log weight', icon: Icons.add, onPressed: () => _logWeight(context, reload))),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: () => _goals(context, m, reload),
                    child: const Text('Set goals', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ]),
            ]),
          )),
          const SizedBox(height: 14),
          FadeSlideIn(index: 1, child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Details', icon: Icons.badge_outlined),
              const SizedBox(height: 6),
              IconRow(Icons.phone_iphone, 'Phone', m['phone'] as String),
              IconRow(Icons.flag_outlined, 'Goal', (m['goal'] as String?)?.isNotEmpty == true ? m['goal'] as String : '–'),
              IconRow(Icons.restaurant_outlined, 'Diet', m['dietType'] == 'veg' ? 'Vegetarian' : 'Non-vegetarian'),
              IconRow(Icons.height, 'Height', m['heightCm'] == null ? '–' : '${m['heightCm']} cm'),
              IconRow(Icons.balance_outlined, 'Ideal weight', m['idealWeightKg'] == null ? '–' : '${m['idealWeightKg']} kg'),
              if (target == null) const IconRow(Icons.flag_outlined, 'Target weight', 'Not set by member or you'),
              if (range != null) IconRow(Icons.favorite_border, 'Healthy range', '${range[0]} to ${range[1]} kg'),
            ]),
          )),
          const SizedBox(height: 14),
          FadeSlideIn(index: 2, child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Activity, last 14 days', icon: Icons.bar_chart),
              const SizedBox(height: 10),
              if (days.isEmpty)
                const EmptyState(shape: ArtShape.pulse, compact: true, message: 'No plan data yet. Plan a day and it shows up here.')
              else ...[
                SizedBox(
                  height: 90,
                  child: Semantics(
                    label: _activityText(days),
                    child: ExcludeSemantics(child: AnimatedProgress(builder: (context, t) => CustomPaint(size: Size.infinite, painter: _ActivityPainter(days, FQ.gold, hint, t)))),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(spacing: 12, runSpacing: 4, children: [
                  _Key(FQ.gold, 'Workout done'),
                  _Key(FQ.bad, 'Skipped'),
                  _Key(Color(0xFF6E8CFF), 'Meals had'),
                ]),
                const SizedBox(height: 6),
                Text(_activityText(days), style: const TextStyle(fontSize: 13)),
              ],
            ]),
          )),
          const SizedBox(height: 14),
          FadeSlideIn(index: 3, child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Weight trend', icon: Icons.show_chart),
              if (weights.length >= 2) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 110,
                  child: Semantics(
                    label: weightTrendSummary([for (final w in weights) w['weightKg'] as num]),
                    child: ExcludeSemantics(child: AnimatedProgress(duration: const Duration(milliseconds: 800), builder: (context, t) => CustomPaint(size: Size.infinite, painter: _WeightPainter([for (final w in weights.reversed) (w['weightKg'] as num).toDouble()], FQ.gold, hint, target?.toDouble(), t)))),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(weightTrendSummary([for (final w in weights) w['weightKg'] as num]), style: const TextStyle(fontSize: 13)),
              if (target != null && weights.length >= 2) Padding(padding: const EdgeInsets.only(top: 2), child: Text('Dashed line: target $target kg.', style: TextStyle(color: hint, fontSize: 12))),
            ]),
          )),
          const SizedBox(height: 14),
          FadeSlideIn(index: 4, child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardHeading('Weight history', icon: Icons.history, count: weights.length),
              if (weights.isEmpty) const EmptyState(shape: ArtShape.kettlebell, compact: true, message: 'No weights logged yet. Tap Log weight after the next weigh-in.'),
              for (final w in weights.take(10))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(children: [
                    Icon(Icons.event_outlined, size: 16, color: hint),
                    const SizedBox(width: 8),
                    Expanded(child: Text(prettyDate(w['onDate'] as String))),
                    const SizedBox(width: 8),
                    Text('${w['weightKg']} kg', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
            ]),
          )),
        ]);
      },
    );
  }

  static String _activityText(List<Map<String, dynamic>> days) {
    final done = [for (final d in days) (d['workout'] as Map?)?['status'] == 'done'];
    final meals = [for (final d in days) ...(d['meals'] as List? ?? [])];
    final had = meals.where((x) => (x as Map)['status'] == 'had').length;
    return '${activitySummary(done)} ${meals.isEmpty ? 'No meals planned.' : '$had of ${meals.length} planned meals had.'}';
  }

  Future<void> _goals(BuildContext context, Map<String, dynamic> m, Future<void> Function() reload) async {
    String fmt(num? v) => v == null ? '' : (v == v.roundToDouble() ? v.round().toString() : v.toString());
    final idealStart = m['idealWeightKg'] == null ? '' : (m['idealWeightKg'] as num).round().toString();
    final targetStart = fmt(m['targetWeightKg'] as num?);
    final ideal = TextEditingController(text: idealStart);
    final target = TextEditingController(text: targetStart);
    String? idealErr, targetErr, formErr;
    bool busy = false;
    final ok = await showFormDialog<bool>(
      context,
      onClosed: () {
        ideal.dispose();
        target.dispose();
      },
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          insetPadding: dialogInset,
          icon: Icon(Icons.flag_outlined, color: FQ.goldInk(ctx)),
          title: const Text('Set weight goals'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: ideal, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Ideal weight', suffixText: 'kg', helperText: 'Your figure. Whole kg, 20 to 250. Empty clears it.', helperMaxLines: 3, errorMaxLines: 3, errorText: idealErr)),
              const SizedBox(height: 14),
              TextField(controller: target, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Target weight', suffixText: 'kg', helperText: 'The member\'s goal. 20 to 250. Empty clears it.', helperMaxLines: 3, errorMaxLines: 3, errorText: targetErr)),
              if (formErr != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(formErr!, style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
            ]),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      final ie = validateIdealWeight(ideal.text), te = validateTargetWeight(target.text);
                      if (ie != null || te != null) return setS(() { idealErr = ie; targetErr = te; formErr = null; });
                      final body = <String, Object?>{
                        if (ideal.text.trim() != idealStart) 'idealWeightKg': ideal.text.trim().isEmpty ? null : int.parse(ideal.text.trim()),
                        if (target.text.trim() != targetStart) 'targetWeightKg': target.text.trim().isEmpty ? null : double.parse(target.text.trim()),
                      };
                      if (body.isEmpty) return Navigator.pop(ctx, false);
                      setS(() { busy = true; idealErr = null; targetErr = null; formErr = null; });
                      try {
                        await api.request('PUT', '/members/$memberId/goal', body: body);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on ApiException catch (e) {
                        setS(() { busy = false; formErr = e.message; });
                      }
                    },
              child: Text(busy ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      if (context.mounted) toast(context, 'Weight goals saved.', kind: ToastKind.success);
      await reload();
    }
  }

  Future<void> _logWeight(BuildContext context, Future<void> Function() reload) async {
    final c = TextEditingController();
    String? error;
    bool busy = false;
    final ok = await showFormDialog<bool>(
      context,
      onClosed: c.dispose,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          insetPadding: dialogInset,
          icon: Icon(Icons.monitor_weight_outlined, color: FQ.goldInk(ctx)),
          title: const Text('Log weight'),
          content: TextField(controller: c, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Weight today', suffixText: 'kg', errorMaxLines: 3, errorText: error)),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      final kg = double.tryParse(c.text.trim());
                      if (kg == null || kg < 20 || kg > 400) return setS(() => error = 'Enter a weight between 20 and 400 kg.');
                      setS(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await api.request('POST', '/members/$memberId/weights', body: {'weightKg': kg, 'onDate': isoToday()});
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on ApiException catch (e) {
                        setS(() {
                          busy = false;
                          error = e.message;
                        });
                      }
                    },
              child: Text(busy ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      if (context.mounted) toast(context, 'Weight logged.', kind: ToastKind.success);
      await reload();
    }
  }
}

/// One colour key of a chart legend: a swatch and its meaning.
class _Key extends StatelessWidget {
  const _Key(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
      ]);
}


class _ActivityPainter extends CustomPainter {
  _ActivityPainter(this.days, this.gold, this.muted, this.t);
  final List<Map<String, dynamic>> days;
  final Color gold, muted;
  final double t; // 0 to 1: how far the bars have grown

  @override
  void paint(Canvas canvas, Size size) {
    final n = days.length;
    final slot = size.width / n;
    final bw = slot * 0.62;
    final base = size.height;
    final basePaint = Paint()..color = muted.withValues(alpha: 0.35);
    for (var i = 0; i < n; i++) {
      final d = days[i];
      final x = i * slot + (slot - bw) / 2;
      final status = (d['workout'] as Map?)?['status'];
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, base - 3, bw, 3), const Radius.circular(2)), basePaint);
      if (status == 'done') {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, base - base * 0.85 * t, bw * 0.6, base * 0.85 * t), const Radius.circular(3)), Paint()..color = gold);
      } else if (status == 'skipped') {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, base - base * 0.3 * t, bw * 0.6, base * 0.3 * t), const Radius.circular(3)), Paint()..color = const Color(0xFFC7382F));
      }
      final meals = d['meals'] as List? ?? [];
      if (meals.isNotEmpty) {
        final had = meals.where((m) => (m as Map)['status'] == 'had').length / meals.length;
        final h = math.max(2.0, base * 0.85 * had * t);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + bw * 0.65, base - h, bw * 0.35, h), const Radius.circular(2)), Paint()..color = const Color(0xFF6E8CFF));
      }
    }
  }

  @override
  bool shouldRepaint(_ActivityPainter old) => old.days != days || old.t != t;
}

class _WeightPainter extends CustomPainter {
  _WeightPainter(this.values, this.gold, this.muted, this.target, this.t);
  final List<double> values; // oldest first
  final Color gold, muted;
  final double? target;
  final double t; // 0 to 1: how much of the line is revealed, left to right

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...values, ?target];
    var lo = all.reduce(math.min), hi = all.reduce(math.max);
    if (hi - lo < 1) {
      hi += 0.5;
      lo -= 0.5;
    }
    double y(double v) => size.height - 8 - (v - lo) / (hi - lo) * (size.height - 16);
    double x(int i) => 4 + i * (size.width - 8) / (values.length - 1);
    if (target != null) {
      final p = Paint()..color = muted..strokeWidth = 1;
      for (double dx = 0; dx < size.width; dx += 10) {
        canvas.drawLine(Offset(dx, y(target!)), Offset(math.min(dx + 5, size.width), y(target!)), p);
      }
    }
    if (t < 1) canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
    final path = Path()..moveTo(x(0), y(values[0]));
    for (var i = 1; i < values.length; i++) {
      path.lineTo(x(i), y(values[i]));
    }
    canvas.drawPath(path, Paint()..color = gold..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(Offset(x(i), y(values[i])), 3, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(_WeightPainter old) => old.values != values || old.target != target || old.t != t;
}
