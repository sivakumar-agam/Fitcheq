import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'defaults.dart';
import 'format.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

/// Weight history, BMI and a simple trend line, plus logging a new weight.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      remembered: () => rememberedMap('/me/profile'),
      load: () => getMap('/me/profile'),
      builder: (context, p, reload) {
        final weights = (p['weights'] as List? ?? []).map((w) => Map<String, dynamic>.from(w as Map)).toList(); // newest first
        final points = weights.reversed.map((w) => (w['weightKg'] as num).toDouble()).toList();
        final range = p['healthyRangeKg'] as List?;
        final hint = Theme.of(context).hintColor;
        final now = p['currentWeightKg'], bmi = p['bmi'], ideal = p['idealWeightKg'], target = p['targetWeightKg'], height = p['heightCm'];
        // Progress towards the target, measured from the first logged weight.
        double? toTarget;
        if (points.length > 1 && target is num && points.first != target) {
          toTarget = ((points.first - points.last) / (points.first - target)).clamp(0.0, 1.0).toDouble();
        }

        Future<void> log() async {
          if (await showLogWeight(context, last: now is num ? now : null)) {
            if (context.mounted) toast(context, 'Weight logged ✅');
            await reload();
          }
        }

        Future<void> edit() async {
          if (await showEditDetails(context, p)) {
            if (context.mounted) toast(context, 'Details saved ✅');
            await reload();
          }
        }

        return PageList(children: [
          const ScreenTitle('Progress', subtitle: 'Your weight and where it is heading'),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('My numbers', icon: Icons.monitor_weight_outlined),
              const SizedBox(height: Gap.m),
              FactGrid(children: [
                _Fact(Icons.monitor_weight_outlined, 'Weight now', now == null ? '–' : '$now kg', number: now, suffix: ' kg'),
                _Fact(Icons.speed_rounded, 'BMI', '${bmi ?? '–'}', number: bmi),
                _Fact(Icons.flag_outlined, 'My target', target == null ? 'Not set' : '$target kg', number: target, suffix: ' kg'),
                _Fact(Icons.track_changes_rounded, 'Ideal weight', ideal == null ? '–' : '$ideal kg', number: ideal, suffix: ' kg'),
                _Fact(Icons.height_rounded, 'Height', height == null ? '–' : '$height cm', number: height, suffix: ' cm'),
              ]),
              if (range != null && range.length > 1) ...[
                const SizedBox(height: Gap.m),
                Text('Healthy range for your height: ${range[0]} to ${range[1]} kg', style: FQText.label.copyWith(color: hint, fontWeight: FontWeight.w400)),
              ],
              if (toTarget != null) ...[
                const SizedBox(height: Gap.m),
                MergeSemantics(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('Towards my target', style: FQText.label.copyWith(color: hint))),
                      Text('${(toTarget * 100).round()}%', style: FQText.label),
                    ]),
                    const SizedBox(height: 6),
                    AnimatedBar(value: toTarget),
                  ]),
                ),
              ],
            ]),
          ),
          cardGap,
          LayoutBuilder(builder: (context, box) {
            final logButton = GoldButton(label: 'Log my weight', onPressed: log);
            final editButton = Pressable(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: edit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit my details'),
              ),
            );
            if (box.maxWidth < 400) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [logButton, const SizedBox(height: Gap.s), editButton]);
            return Row(children: [Expanded(child: logButton), const SizedBox(width: Gap.m), Expanded(child: editButton)]);
          }),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Trend', icon: Icons.show_chart_rounded),
              if (points.length > 1) ...[
                const SizedBox(height: Gap.m),
                Semantics(
                  label: 'Weight trend from ${points.first} kg to ${points.last} kg over ${points.length} entries',
                  child: SizedBox(height: 96, width: double.infinity, child: _TrendChart(points)),
                ),
                const SizedBox(height: Gap.s),
                ExcludeSemantics(
                  child: Row(children: [
                    Expanded(child: Text('First · ${weights.last['weightKg']} kg', style: FQText.caption.copyWith(color: hint))),
                    Text('Latest · ${weights.first['weightKg']} kg', style: FQText.caption.copyWith(color: hint)),
                  ]),
                ),
              ] else
                const QuietLine(Icons.timeline_rounded, noTrend),
            ]),
          ),
          if (points.length < 2) ...[
            cardGap,
            const GuidanceCard(title: weighInTitle, tips: weighInTips, icon: Icons.scale_outlined),
          ],
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('History', icon: Icons.history_rounded),
              if (weights.isEmpty) const QuietLine(Icons.scale_outlined, noWeights),
              for (var i = 0; i < weights.length && i < 12; i++) _HistoryRow(entry: weights[i], previous: i + 1 < weights.length ? weights[i + 1] : null),
            ]),
          ),
        ]);
      },
    );
  }
}

/// One logged weight, with the change since the entry before it in words.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.previous});
  final Map<String, dynamic> entry;
  final Map<String, dynamic>? previous;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final kg = entry['weightKg'] as num;
    final before = previous?['weightKg'] as num?;
    final diff = before == null ? null : kg - before;
    final String change;
    final IconData icon;
    if (diff == null) {
      change = 'First entry';
      icon = Icons.fiber_manual_record_outlined;
    } else if (diff.abs() < 0.05) {
      change = 'No change';
      icon = Icons.remove_rounded;
    } else {
      change = '${diff.abs().toStringAsFixed(1)} kg ${diff < 0 ? 'down' : 'up'}';
      icon = diff < 0 ? Icons.south_east_rounded : Icons.north_east_rounded;
    }
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: MergeSemantics(
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(prettyDate(entry['onDate'] as String), style: FQText.body),
              Row(children: [
                ExcludeSemantics(child: Icon(icon, size: 14, color: hint)),
                const SizedBox(width: 4),
                Flexible(child: Text(change, style: FQText.caption.copyWith(color: hint))),
              ]),
            ]),
          ),
          const SizedBox(width: Gap.s),
          Text('$kg kg', style: FQText.body.copyWith(fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

/// Lays facts out in two columns on phones and three when there is room.
class FactGrid extends StatelessWidget {
  const FactGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 400 ? 3 : 2;
        final width = (box.maxWidth - Gap.m * (columns - 1)) / columns;
        return Wrap(spacing: Gap.m, runSpacing: Gap.m, children: [for (final c in children) SizedBox(width: width.floorToDouble(), child: c)]);
      });
}

/// Opens "Log my weight". True when a weight was saved.
Future<bool> showLogWeight(BuildContext context, {num? last}) async =>
    await showDialog<bool>(context: context, builder: (_) => _LogWeightDialog(last: last)) ?? false;

class _LogWeightDialog extends StatefulWidget {
  const _LogWeightDialog({this.last});
  final num? last;

  @override
  State<_LogWeightDialog> createState() => _LogWeightDialogState();
}

class _LogWeightDialogState extends State<_LogWeightDialog> {
  final _kg = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _kg.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final kg = double.tryParse(_kg.text.trim().replaceAll(',', '.'));
    if (kg == null || kg < 20 || kg > 400) return setState(() => _error = 'Enter a weight between 20 and 400 kg.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.request('POST', '/me/weights', body: {'weightKg': kg, 'onDate': isoToday()});
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FqDialog(
        icon: Icons.monitor_weight_outlined,
        title: 'Log my weight',
        primaryLabel: 'Save',
        busy: _busy,
        onPrimary: _save,
        children: [
          TextField(
            controller: _kg,
            autofocus: true,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Weight today (kg)',
              suffixText: 'kg',
              errorText: _error,
              helperText: widget.last == null ? 'For example 68.5' : 'Last time: ${widget.last} kg',
            ),
          ),
        ],
      );
}

/// Opens "Edit my details". True when something was saved.
Future<bool> showEditDetails(BuildContext context, Map<String, dynamic> profile) async =>
    await showDialog<bool>(context: context, builder: (_) => _EditDetailsDialog(profile: profile)) ?? false;

class _EditDetailsDialog extends StatefulWidget {
  const _EditDetailsDialog({required this.profile});
  final Map<String, dynamic> profile;

  @override
  State<_EditDetailsDialog> createState() => _EditDetailsDialogState();
}

class _EditDetailsDialogState extends State<_EditDetailsDialog> {
  static String _fmt(dynamic v) => v == null ? '' : (v is num && v == v.roundToDouble() ? v.toInt().toString() : '$v');

  late final Map<String, dynamic> p = widget.profile;
  late final _height = TextEditingController(text: _fmt(p['heightCm']));
  late final _target = TextEditingController(text: _fmt(p['targetWeightKg']));
  late final _goal = TextEditingController(text: p['goal'] as String? ?? '');
  late String _diet = p['dietType'] == 'non_veg' ? 'non_veg' : 'veg';
  String? _hErr, _tErr, _gErr, _sErr;
  bool _busy = false;

  @override
  void dispose() {
    _height.dispose();
    _target.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _hErr = validateHeight(_height.text);
      _tErr = validateTarget(_target.text);
      _gErr = validateGoal(_goal.text);
      _sErr = null;
    });
    if (_hErr != null || _tErr != null || _gErr != null) return;
    final body = <String, Object?>{};
    final h = double.parse(_height.text.trim());
    if (h != (p['heightCm'] as num?)?.toDouble()) body['heightCm'] = h;
    final t = _target.text.trim().isEmpty ? null : double.parse(_target.text.trim());
    if (t != (p['targetWeightKg'] as num?)?.toDouble()) body['targetWeightKg'] = t;
    if (_goal.text.trim() != (p['goal'] as String? ?? '')) body['goal'] = _goal.text.trim();
    if (_diet != (p['dietType'] == 'non_veg' ? 'non_veg' : 'veg')) body['dietType'] = _diet;
    if (body.isEmpty) return Navigator.pop(context, false);
    setState(() => _busy = true);
    try {
      await api.request('PATCH', '/me/profile', body: body);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _sErr = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => FqDialog(
        icon: Icons.edit_outlined,
        title: 'Edit my details',
        primaryLabel: 'Save',
        busy: _busy,
        onPrimary: _save,
        children: [
          TextField(controller: _height, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Height (cm)', errorText: _hErr)),
          const SizedBox(height: Gap.m),
          TextField(controller: _target, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: 'Target weight (kg, optional)', errorText: _tErr)),
          const SizedBox(height: Gap.m),
          TextField(controller: _goal, maxLength: 200, maxLines: 2, decoration: InputDecoration(labelText: 'My goal', errorText: _gErr)),
          const SizedBox(height: Gap.s),
          Text('Diet', style: FQText.label.copyWith(color: Theme.of(context).hintColor)),
          const SizedBox(height: Gap.xs),
          Wrap(spacing: Gap.s, children: [
            ChoiceChip(label: const Text('Veg'), selected: _diet == 'veg', onSelected: (_) => setState(() => _diet = 'veg')),
            ChoiceChip(label: const Text('Non-veg'), selected: _diet == 'non_veg', onSelected: (_) => setState(() => _diet = 'non_veg')),
          ]),
          if (_sErr != null) ErrorText(_sErr!),
        ],
      );
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value, {this.number, this.suffix = ''});
  final IconData icon;
  final String label;
  final String value;

  /// When the value is a number it counts up and then settles on [value] exactly.
  final Object? number;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    const big = TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
    final hint = Theme.of(context).hintColor;
    final n = number;
    return MergeSemantics(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ExcludeSemantics(child: Icon(icon, size: 15, color: hint)),
          const SizedBox(width: 4),
          Flexible(child: Text(label, style: FQText.caption.copyWith(color: hint), overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: n is num ? AnimatedCount(n, fractionDigits: n is int ? 0 : 1, suffix: suffix, finalText: value, style: big) : Text(value, style: big),
        ),
      ]),
    );
  }
}

/// The weight trend: the line draws itself once from left to right over a soft fill.
class _TrendChart extends StatelessWidget {
  const _TrendChart(this.values);
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final color = artColor(context);
    if (reduceMotion(context)) return ExcludeSemantics(child: CustomPaint(painter: _Trend(values, color, 1)));
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => CustomPaint(painter: _Trend(values, color, t)),
      ),
    );
  }
}

class _Trend extends CustomPainter {
  _Trend(this.values, this.color, this.progress);
  final List<double> values;
  final Color color;
  final double progress;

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
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(-4, 0, (size.width + 8) * progress, size.height));
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0)]).createShader(Offset.zero & size),
    );
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    final lastY = size.height - 8 - (size.height - 16) * (values.last - lo) / span;
    canvas.drawCircle(Offset(size.width - 2, lastY), 4.5, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Trend old) => old.values != values || old.color != color || old.progress != progress;
}
