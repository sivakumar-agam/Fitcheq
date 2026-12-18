import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'widgets.dart';

/// Edit a client's meals and workout per day, tick things off for them, and copy or fill days.
class PlanEditor extends StatefulWidget {
  const PlanEditor({super.key, required this.memberId});
  final String memberId;

  @override
  State<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<PlanEditor> {
  final String _today = isoToday();
  late final String _from = isoAdd(_today, -6);
  late final String _to = isoAdd(_today, 13);
  late String _selected = _today;

  List<Map<String, dynamic>> _days = [];
  List<Map<String, dynamic>> _workouts = [];
  List<Map<String, dynamic>> _templates = [];
  bool _loading = true;
  bool _busy = false;
  String? _loadError;

  final _desc = List.generate(5, (_) => TextEditingController());
  final _kcal = List.generate(5, (_) => TextEditingController());
  final _protein = List.generate(5, (_) => TextEditingController());
  final _title = TextEditingController();
  final _details = TextEditingController();

  int _copyDays = 3;
  bool _overwrite = false;
  String? _templateId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [..._desc, ..._kcal, ..._protein, _title, _details]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        api.request('GET', '/members/${widget.memberId}/plan', query: {'from': _from, 'to': _to}),
        api.request('GET', '/library'),
      ]);
      final plan = results[0] as Map;
      final lib = results[1] as Map;
      if (!mounted) return;
      setState(() {
        _days = (plan['days'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
        _workouts = (lib['workouts'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
        _templates = (lib['dietTemplates'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
        _loading = false;
        _loadError = null;
      });
      _fill();
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = e.message;
        });
      }
    }
  }

  Map<String, dynamic>? get _day {
    for (final d in _days) {
      if (d['date'] == _selected) return d;
    }
    return null;
  }

  Map<String, dynamic>? _meal(int slot) {
    for (final m in (_day?['meals'] as List? ?? [])) {
      if (m['slot'] == slot) return Map<String, dynamic>.from(m as Map);
    }
    return null;
  }

  /// Loads the selected day into the form fields.
  void _fill() {
    for (var i = 0; i < 5; i++) {
      final m = _meal(i + 1);
      _desc[i].text = (m?['description'] as String?) ?? '';
      _kcal[i].text = m?['calories']?.toString() ?? '';
      _protein[i].text = m?['proteinG']?.toString() ?? '';
    }
    final w = _day?['workout'] as Map?;
    _title.text = (w?['title'] as String?) ?? '';
    _details.text = (w?['details'] as String?) ?? '';
  }

  Future<void> _act(Future<String> Function() work) async {
    setState(() => _busy = true);
    try {
      final msg = await work();
      await _load();
      if (mounted) toast(context, msg);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveMeals() => _act(() async {
        final meals = <Map<String, Object>>[];
        for (var i = 0; i < 5; i++) {
          final d = _desc[i].text.trim();
          if (d.isEmpty) continue;
          final k = int.tryParse(_kcal[i].text.trim());
          final p = int.tryParse(_protein[i].text.trim());
          meals.add({'slot': i + 1, 'description': d, 'calories': ?k, 'proteinG': ?p});
        }
        await api.request('PUT', '/members/${widget.memberId}/plan/$_selected/meals', body: {'meals': meals});
        return 'Meals saved.';
      });

  Future<void> _saveWorkout() => _act(() async {
        final t = _title.text.trim();
        await api.request('PUT', '/members/${widget.memberId}/plan/$_selected/workout', body: t.isEmpty ? null : {'title': t, 'details': _details.text.trim()}, nullBody: t.isEmpty);
        return t.isEmpty ? 'Workout cleared.' : 'Workout saved.';
      });

  Future<void> _mark(String path, String? status) => _act(() async {
        await api.request('PUT', '/members/${widget.memberId}/marks/$_selected/$path', body: {'status': status});
        return 'Marked.';
      });

  Future<void> _copy() => _act(() async {
        final to = [for (var i = 1; i <= _copyDays; i++) isoAdd(_selected, i)];
        final r = await api.request('POST', '/members/${widget.memberId}/plan/copy', body: {'fromDate': _selected, 'toDates': to, 'overwrite': _overwrite}) as Map;
        final kept = (r['skipped'] as List).length;
        return 'Copied to ${(r['copied'] as List).length} day(s)${kept > 0 ? '; kept $kept that already had a plan' : ''}.';
      });

  Future<void> _applyTemplate() => _act(() async {
        final r = await api.request('POST', '/members/${widget.memberId}/plan/apply-template', body: {'templateId': _templateId, 'startDate': _selected, 'days': 1, 'overwrite': _overwrite}) as Map;
        final kept = (r['skipped'] as List).length;
        return kept > 0 ? 'Kept the meals already planned.' : 'Meals filled from the template.';
      });

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: FQ.gold));
    if (_loadError != null) {
      return Center(child: Padding(padding: const EdgeInsets.all(24), child: GlassCard(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_loadError!), const SizedBox(height: 12), GoldButton(label: 'Try again', onPressed: () { setState(() => _loading = true); _load(); })]))));
    }
    final hint = Theme.of(context).hintColor;
    final canMark = _selected.compareTo(_today) <= 0 && _selected.compareTo(isoAdd(_today, -7)) >= 0;
    final workout = _day?['workout'] as Map?;

    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
      SizedBox(
        height: 64,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _days.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final d = _days[i];
            final date = d['date'] as String;
            final sel = date == _selected;
            final done = (d['workout'] as Map?)?['status'] == 'done';
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() {
                _selected = date;
                _fill();
              }),
              child: Container(
                constraints: const BoxConstraints(minWidth: 84),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: sel ? FQ.gold.withValues(alpha: 0.22) : Colors.transparent,
                  border: Border.all(color: sel ? FQ.gold : hint.withValues(alpha: 0.35)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(prettyDay(date) + (date == _today ? ' · today' : ''), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  Text(done ? 'Workout done' : d['workout'] != null ? 'Workout planned' : (d['meals'] as List).isNotEmpty ? 'Meals only' : 'Empty', style: TextStyle(color: hint, fontSize: 11)),
                ]),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Meals · ${prettyDay(_selected)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          for (var i = 0; i < 5; i++) ...[
            const SizedBox(height: 12),
            Text(mealSlots[i], style: TextStyle(color: hint, fontSize: 13)),
            const SizedBox(height: 4),
            TextField(controller: _desc[i], maxLength: 300, buildCounter: _noCounter, decoration: const InputDecoration(hintText: 'What to eat')),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: TextField(controller: _kcal[i], keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'kcal'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _protein[i], keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'protein g'))),
            ]),
            if (_meal(i + 1) != null && canMark) ...[
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                MarkButton(label: 'Had it', positive: true, active: _meal(i + 1)!['status'] == 'had', onTap: _busy ? null : () => _mark('meals/${i + 1}', _meal(i + 1)!['status'] == 'had' ? null : 'had')),
                MarkButton(label: 'Skipped', positive: false, active: _meal(i + 1)!['status'] == 'skipped', onTap: _busy ? null : () => _mark('meals/${i + 1}', _meal(i + 1)!['status'] == 'skipped' ? null : 'skipped')),
              ]),
            ],
          ],
          const SizedBox(height: 14),
          GoldButton(label: 'Save meals', busy: _busy, onPressed: _saveMeals),
          const SizedBox(height: 6),
          Text('Empty rows are removed from the day.', style: TextStyle(color: hint, fontSize: 12)),
        ]),
      ),
      const SizedBox(height: 14),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Workout · ${prettyDay(_selected)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          if (_workouts.isNotEmpty) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: null,
              hint: const Text('Pick from your library'),
              items: [for (final w in _workouts) DropdownMenuItem(value: w['id'] as String, child: Text(w['name'] as String))],
              onChanged: (id) {
                final w = _workouts.firstWhere((x) => x['id'] == id);
                setState(() {
                  _title.text = w['name'] as String;
                  _details.text = (w['details'] as String?) ?? '';
                });
              },
            ),
          ],
          const SizedBox(height: 10),
          TextField(controller: _title, maxLength: 120, buildCounter: _noCounter, decoration: const InputDecoration(labelText: 'Title (empty clears the workout)')),
          const SizedBox(height: 10),
          TextField(controller: _details, maxLines: 4, maxLength: 4000, buildCounter: _noCounter, decoration: const InputDecoration(labelText: 'Exercises, sets and reps')),
          if (workout != null && canMark) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              MarkButton(label: 'Done', positive: true, active: workout['status'] == 'done', onTap: _busy ? null : () => _mark('workout', workout['status'] == 'done' ? null : 'done')),
              MarkButton(label: 'Skipped', positive: false, active: workout['status'] == 'skipped', onTap: _busy ? null : () => _mark('workout', workout['status'] == 'skipped' ? null : 'skipped')),
            ]),
          ],
          const SizedBox(height: 14),
          GoldButton(label: _title.text.trim().isEmpty ? 'Clear workout' : 'Save workout', busy: _busy, onPressed: _saveWorkout),
        ]),
      ),
      const SizedBox(height: 14),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Save time', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: _busy ? null : _copy, child: Text('Copy ${prettyDay(_selected)} to next $_copyDays')) ),
            const SizedBox(width: 8),
            DropdownButton<int>(value: _copyDays, items: [for (final n in [1, 2, 3, 5, 7]) DropdownMenuItem(value: n, child: Text('$n day${n == 1 ? '' : 's'}'))], onChanged: (v) => setState(() => _copyDays = v ?? 3)),
          ]),
          if (_templates.isNotEmpty) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _templateId,
              hint: const Text('Fill meals from a template'),
              items: [for (final t in _templates) DropdownMenuItem(value: t['id'] as String, child: Text('${t['name']} (${t['dietType'] == 'veg' ? 'veg' : 'non-veg'})'))],
              onChanged: (v) => setState(() => _templateId = v),
            ),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _busy || _templateId == null ? null : _applyTemplate, child: const Text('Fill this day\'s meals')),
          ],
          const SizedBox(height: 6),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _overwrite,
            onChanged: (v) => setState(() => _overwrite = v ?? false),
            title: const Text('Replace days that already have a plan'),
            subtitle: Text('Off by default: planned days are kept. Marks are never removed.', style: TextStyle(color: hint, fontSize: 12)),
          ),
        ]),
      ),
    ]);
  }
}

Widget? _noCounter(BuildContext context, {required int currentLength, required bool isFocused, required int? maxLength}) => null;
