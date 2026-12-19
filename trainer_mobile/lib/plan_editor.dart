import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'format.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

const _mealIcons = [Icons.free_breakfast_outlined, Icons.local_cafe_outlined, Icons.lunch_dining_outlined, Icons.cookie_outlined, Icons.dinner_dining_outlined];

/// Edit a client's meals and workout per day, tick things off for them, and copy or fill days.
///
/// One collapsible card per meal, a workout card, and a save bar that stays at
/// the bottom while something is unsaved. The API calls are the same as ever:
/// PUT .../meals, PUT .../workout, PUT .../marks, POST .../copy, POST .../apply-template.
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
  bool _refreshing = false;
  bool _busy = false;
  String? _loadError;

  final _desc = List.generate(5, (_) => TextEditingController());
  final _kcal = List.generate(5, (_) => TextEditingController());
  final _protein = List.generate(5, (_) => TextEditingController());
  final _title = TextEditingController();
  final _details = TextEditingController();

  /// Meal cards that are open (0 to 4).
  final Set<int> _open = {};

  /// What the screen shows about the fields; a rebuild is needed only when it changes.
  String _sig = '';
  bool _filling = false;

  // Goes up by one after a successful save, so the save button can show a tick.
  int _saved = 0;

  final _selectedKey = GlobalKey();

  String get _planPath => '/members/${widget.memberId}/plan';
  Map<String, String> get _planQuery => {'from': _from, 'to': _to};

  @override
  void initState() {
    super.initState();
    for (final c in [..._desc, ..._kcal, ..._protein, _title, _details]) {
      c.addListener(_onEdit);
    }
    // Show what was loaded last time at once; the refresh runs behind it.
    final plan = api.cached(_planPath, _planQuery), lib = api.cached('/library');
    if (plan != null && lib != null) {
      try {
        _take(plan, lib);
        _loading = false;
        _refreshing = true;
        _fill();
        _openFirstEmpty();
        _showSelected(animate: false);
      } catch (_) {
        _days = [];
        _loading = true;
        _refreshing = false;
      }
    }
    _load(first: true);
  }

  @override
  void dispose() {
    for (final c in [..._desc, ..._kcal, ..._protein, _title, _details]) {
      c.dispose();
    }
    super.dispose();
  }

  void _take(dynamic plan, dynamic lib) {
    _days = ((plan as Map)['days'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
    _workouts = ((lib as Map)['workouts'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
    _templates = (lib['dietTemplates'] as List).map((d) => Map<String, dynamic>.from(d as Map)).toList();
  }

  /// Reloads the plan and library. The form is refilled from the answer unless
  /// there is unsaved typing ([refill] forces it, after a save).
  Future<void> _load({bool first = false, bool refill = false}) async {
    try {
      final results = await Future.wait([
        api.request('GET', _planPath, query: _planQuery),
        api.request('GET', '/library'),
      ]);
      if (!mounted) return;
      final hadData = _days.isNotEmpty;
      final keep = _dirty && !refill;
      setState(() {
        _take(results[0], results[1]);
        _loading = false;
        _refreshing = false;
        _loadError = null;
      });
      if (!keep) _fill();
      if (!hadData) {
        _openFirstEmpty();
        _showSelected(animate: false);
      }
      _onEdit();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        if (_days.isEmpty) _loadError = e.message;
      });
      if (_days.isNotEmpty) toast(context, e.message, kind: ToastKind.error);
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
    _filling = true;
    for (var i = 0; i < 5; i++) {
      final m = _meal(i + 1);
      _desc[i].text = (m?['description'] as String?) ?? '';
      _kcal[i].text = m?['calories']?.toString() ?? '';
      _protein[i].text = m?['proteinG']?.toString() ?? '';
    }
    final w = _day?['workout'] as Map?;
    _title.text = (w?['title'] as String?) ?? '';
    _details.text = (w?['details'] as String?) ?? '';
    _filling = false;
    _sig = _signature();
  }

  /// An empty day opens on its first meal, so typing can start at once.
  void _openFirstEmpty() {
    _open.clear();
    for (var i = 0; i < 5; i++) {
      if (_desc[i].text.trim().isEmpty) {
        _open.add(i);
        break;
      }
    }
  }

  bool _mealDirty(int i) {
    final m = _meal(i + 1);
    return _desc[i].text.trim() != ((m?['description'] as String?) ?? '').trim() ||
        _kcal[i].text.trim() != (m?['calories']?.toString() ?? '') ||
        _protein[i].text.trim() != (m?['proteinG']?.toString() ?? '');
  }

  bool get _mealsDirty {
    for (var i = 0; i < 5; i++) {
      if (_mealDirty(i)) return true;
    }
    return false;
  }

  bool get _workoutDirty {
    final w = _day?['workout'] as Map?;
    final t = _title.text.trim();
    if (t != ((w?['title'] as String?) ?? '').trim()) return true;
    // Details without a title are not saved, so they do not count as a change.
    return t.isNotEmpty && _details.text.trim() != ((w?['details'] as String?) ?? '').trim();
  }

  bool get _dirty => _mealsDirty || _workoutDirty;

  String _signature() => [
        for (var i = 0; i < 5; i++) '${_mealDirty(i) ? 1 : 0}${_desc[i].text.trim().isEmpty ? 0 : 1}',
        _workoutDirty ? 1 : 0,
        _title.text.trim().isEmpty ? 0 : 1,
      ].join();

  void _onEdit() {
    if (_filling || !mounted) return;
    final s = _signature();
    if (s != _sig) setState(() => _sig = s);
  }

  void _showSelected({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _selectedKey.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(ctx, alignment: 0.08, duration: animate ? motionDuration(ctx, const Duration(milliseconds: 260)) : Duration.zero, curve: Curves.easeOutCubic);
    });
  }

  Future<void> _selectDay(String date) async {
    if (date == _selected || _busy) return;
    if (_dirty) {
      final choice = await _askUnsaved('Save your changes to ${prettyDay(_selected)}?');
      if (choice == null || !mounted) return;
      if (choice && !await _save()) return;
      if (!mounted) return;
    }
    HapticFeedback.selectionClick();
    setState(() => _selected = date);
    _fill();
    setState(_openFirstEmpty);
    _showSelected();
  }

  /// true: save, false: discard, null: keep editing.
  Future<bool?> _askUnsaved(String question) => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          insetPadding: dialogInset,
          icon: Icon(Icons.edit_note, color: FQ.goldInk(ctx)),
          title: const Text('Unsaved changes'),
          content: Text(question),
          actions: [
            TextButton(style: dangerText(ctx), onPressed: () => Navigator.pop(ctx, false), child: const Text('Discard')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      );

  /// Runs a change, reloads, and reports. [work] returns the success message (null: say nothing).
  Future<bool> _act(Future<String?> Function() work, {bool refill = false}) async {
    setState(() => _busy = true);
    try {
      final msg = await work();
      await _load(refill: refill);
      if (mounted && msg != null) toast(context, msg, kind: ToastKind.success);
      return true;
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, kind: ToastKind.error);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Saves whatever changed on the selected day: meals, workout or both.
  Future<bool> _save() async {
    final meals = _mealsDirty, workout = _workoutDirty;
    if (!meals && !workout) return true;
    final day = _selected;
    final ok = await _act(() async {
      if (meals) {
        final list = <Map<String, Object>>[];
        for (var i = 0; i < 5; i++) {
          final d = _desc[i].text.trim();
          if (d.isEmpty) continue;
          final k = int.tryParse(_kcal[i].text.trim());
          final p = int.tryParse(_protein[i].text.trim());
          list.add({'slot': i + 1, 'description': d, 'calories': ?k, 'proteinG': ?p});
        }
        await api.request('PUT', '/members/${widget.memberId}/plan/$day/meals', body: {'meals': list});
      }
      if (workout) {
        final t = _title.text.trim();
        await api.request('PUT', '/members/${widget.memberId}/plan/$day/workout', body: t.isEmpty ? null : {'title': t, 'details': _details.text.trim()}, nullBody: t.isEmpty);
      }
      return 'Plan saved for ${prettyDay(day)} ✅';
    }, refill: true);
    if (ok && mounted) setState(() => _saved++);
    return ok;
  }

  void _discard() {
    _fill();
    setState(() {});
  }

  Future<void> _mark(String path, String? status) => _act(() async {
        await api.request('PUT', '/members/${widget.memberId}/marks/$_selected/$path', body: {'status': status});
        return null;
      });

  Future<void> _copy() async {
    final r = await showGlassSheet<(int, bool)>(
      context,
      title: 'Copy this day forward',
      subtitle: 'Repeat ${prettyDay(_selected)} on the days after it',
      builder: (ctx) => _RepeatForm(dayChoices: const [1, 2, 3, 5, 7], initialDays: 3, action: 'Copy', icon: Icons.content_copy, onDone: (days, overwrite, _) => Navigator.pop(ctx, (days, overwrite))),
    );
    if (r == null || !mounted) return;
    await _act(() async {
      final to = [for (var i = 1; i <= r.$1; i++) isoAdd(_selected, i)];
      final res = await api.request('POST', '/members/${widget.memberId}/plan/copy', body: {'fromDate': _selected, 'toDates': to, 'overwrite': r.$2}) as Map;
      final kept = (res['skipped'] as List).length;
      return 'Copied to ${(res['copied'] as List).length} day(s)${kept > 0 ? '; kept $kept that already had a plan' : ''}.';
    });
  }

  Future<void> _applyTemplate() async {
    final r = await showGlassSheet<(String, int, bool)>(
      context,
      title: 'Fill meals from a template',
      subtitle: 'Starting ${prettyDay(_selected)}',
      builder: (ctx) => _RepeatForm(
        dayChoices: const [1, 3, 7],
        initialDays: 1,
        action: 'Fill meals',
        icon: Icons.restaurant_menu,
        templates: _templates,
        onDone: (days, overwrite, id) => Navigator.pop(ctx, (id!, days, overwrite)),
      ),
    );
    if (r == null || !mounted) return;
    await _act(() async {
      final res = await api.request('POST', '/members/${widget.memberId}/plan/apply-template', body: {'templateId': r.$1, 'startDate': _selected, 'days': r.$2, 'overwrite': r.$3}) as Map;
      return templateResultText((res['applied'] as List).length, (res['skipped'] as List).length);
    }, refill: true);
  }

  Future<void> _pickWorkout() async {
    final hint = Theme.of(context).hintColor;
    final w = await showGlassSheet<Map<String, dynamic>>(
      context,
      title: 'Pick a workout',
      subtitle: 'From your library',
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_workouts.isEmpty) const EmptyState(shape: ArtShape.dumbbell, message: 'No workouts saved yet. Add them in the Library tab and they show up here.'),
        for (final w in _workouts)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Navigator.pop(ctx, w),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(children: [
                  ExcludeSemantics(child: Icon(Icons.fitness_center, size: 20, color: FQ.goldInk(ctx))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(w['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      if ((w['details'] as String?)?.isNotEmpty == true) Text(w['details'] as String, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: hint, fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
    if (w == null || !mounted) return;
    _title.text = w['name'] as String;
    _details.text = (w['details'] as String?) ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final pad = pagePadding(context, top: 4, bottom: 32);
    if (_loading) return SkeletonList(padding: pad);
    if (_loadError != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: GlassCard(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.cloud_off_outlined, size: 32, color: Theme.of(context).hintColor),
                const SizedBox(height: 10),
                Text(_loadError!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                GoldButton(
                  label: 'Try again',
                  icon: Icons.refresh,
                  onPressed: () {
                    setState(() => _loading = true);
                    _load();
                  },
                ),
              ]),
            ),
          ),
        ),
      );
    }
    final hint = Theme.of(context).hintColor;
    final canMark = _selected.compareTo(_today) <= 0 && _selected.compareTo(isoAdd(_today, -7)) >= 0;
    final workout = _day?['workout'] as Map?;
    final dirty = _dirty;
    final planned = [for (var i = 0; i < 5; i++) _desc[i].text.trim().isNotEmpty].where((x) => x).length;
    final hasWorkout = _title.text.trim().isNotEmpty;
    final changed = [if (_mealsDirty) 'meals', if (_workoutDirty) 'workout'].join(' and ');

    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        final choice = await _askUnsaved('Save your changes to ${prettyDay(_selected)} before leaving?');
        if (choice == null || !mounted) return;
        if (choice) {
          if (!await _save()) return;
        } else {
          _discard();
        }
        // The form is clean now, so the next frame allows the pop.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (nav.mounted) nav.maybePop();
        });
      },
      child: Stack(fit: StackFit.expand, children: [
        RefreshIndicator(
          color: FQ.gold,
          backgroundColor: Theme.of(context).colorScheme.surface,
          onRefresh: _load,
          child: FadeSlideGroup(
            child: ListView(padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom + (dirty ? 124 : 0)), children: [
              FadeSlideIn(child: _dayStrip(context, pad.left)),
              Padding(
                padding: EdgeInsets.fromLTRB(pad.left + 4, 14, pad.right + 4, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(prettyDay(_selected) + (_selected == _today ? ' · today' : ''), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  Text('$planned of 5 meals planned · ${hasWorkout ? 'workout planned' : 'no workout'}', style: TextStyle(color: hint, fontSize: 13)),
                ]),
              ),
              for (var i = 0; i < 5; i++)
                Padding(
                  padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 10),
                  child: FadeSlideIn(index: i + 1, child: _mealCard(context, i, canMark)),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(pad.left, 4, pad.right, 14),
                child: FadeSlideIn(
                  index: 6,
                  child: GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CardHeading(
                        'Workout',
                        icon: Icons.fitness_center,
                        trailing: _StateLabel(
                          _workoutDirty
                              ? _PlanState.unsaved
                              : workout?['status'] == 'done'
                                  ? _PlanState.done
                                  : workout?['status'] == 'skipped'
                                      ? _PlanState.skipped
                                      : hasWorkout
                                          ? _PlanState.planned
                                          : _PlanState.empty,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        onPressed: _busy ? null : _pickWorkout,
                        icon: const Icon(Icons.library_books_outlined, size: 20),
                        label: const Text('Pick from library'),
                      ),
                      const SizedBox(height: 12),
                      TextField(controller: _title, maxLength: 120, buildCounter: _noCounter, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Title', helperText: 'Leave empty to remove the workout from this day.', helperMaxLines: 2)),
                      const SizedBox(height: 10),
                      TextField(controller: _details, minLines: 3, maxLines: 8, maxLength: 4000, buildCounter: _noCounter, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Exercises, sets and reps', alignLabelWithHint: true)),
                      if (workout != null && canMark && !_workoutDirty) ...[
                        const SizedBox(height: 12),
                        Text('Tick it off for the client', style: TextStyle(color: hint, fontSize: 12)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          MarkButton(label: 'Done', positive: true, active: workout['status'] == 'done', onTap: _busy ? null : () => _mark('workout', workout['status'] == 'done' ? null : 'done')),
                          MarkButton(label: 'Skipped', positive: false, active: workout['status'] == 'skipped', onTap: _busy ? null : () => _mark('workout', workout['status'] == 'skipped' ? null : 'skipped')),
                        ]),
                      ],
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad.left),
                child: FadeSlideIn(
                  index: 7,
                  child: GlassCard(
                    padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(right: 10), child: CardHeading('Save time', icon: Icons.bolt_outlined)),
                      const SizedBox(height: 4),
                      _ToolRow(
                        icon: Icons.content_copy,
                        title: 'Copy this day forward',
                        subtitle: dirty ? 'Save your changes first' : 'Repeat ${prettyDay(_selected)} on the next days',
                        onTap: dirty || _busy ? null : _copy,
                      ),
                      _ToolRow(
                        icon: Icons.restaurant_menu,
                        title: 'Fill meals from a template',
                        subtitle: _templates.isEmpty
                            ? 'No diet templates yet. Add one in Library.'
                            : dirty
                                ? 'Save your changes first'
                                : '${_templates.length} template${_templates.length == 1 ? '' : 's'} in your library',
                        onTap: dirty || _busy || _templates.isEmpty ? null : _applyTemplate,
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: RefreshLine(active: _refreshing)),
        // The save bar: slides up while something is unsaved, within thumb reach.
        Positioned(
          left: pad.left,
          right: pad.right,
          bottom: 12,
          child: IgnorePointer(
            ignoring: !dirty,
            child: ExcludeSemantics(
              excluding: !dirty,
              child: AnimatedSlide(
                offset: dirty ? Offset.zero : const Offset(0, 1.4),
                duration: motionDuration(context, const Duration(milliseconds: 260)),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: dirty ? 1 : 0,
                  duration: motionDuration(context, const Duration(milliseconds: 200)),
                  child: GlassCard(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Semantics(
                        liveRegion: true,
                        child: Row(children: [
                          Icon(Icons.edit_note, size: 20, color: FQ.goldInk(context)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(changed.isEmpty ? 'Unsaved changes' : 'Unsaved: $changed', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 8)), onPressed: _busy ? null : _discard, child: const Text('Discard', maxLines: 1, overflow: TextOverflow.ellipsis))),
                        const SizedBox(width: 10),
                        Expanded(flex: 2, child: GoldButton(label: 'Save changes', icon: Icons.check, busy: _busy, successTick: _saved, onPressed: _save)),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _dayStrip(BuildContext context, double gutter) {
    final hint = Theme.of(context).hintColor;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: gutter),
      child: Row(children: [
        for (final (i, d) in _days.indexed)
          Padding(
            key: d['date'] == _selected ? _selectedKey : null,
            padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
            child: Builder(builder: (context) {
              final date = d['date'] as String;
              final sel = date == _selected;
              final done = (d['workout'] as Map?)?['status'] == 'done';
              final hasMeals = (d['meals'] as List? ?? []).isNotEmpty;
              final hasPlan = d['workout'] != null || hasMeals;
              final caption = done ? 'Workout done' : d['workout'] != null ? 'Workout planned' : hasMeals ? 'Meals only' : 'Empty';
              return Semantics(
                button: true,
                selected: sel,
                label: '${prettyDay(date)}${date == _today ? ', today' : ''}, $caption',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _selectDay(date),
                  child: AnimatedContainer(
                    duration: motionDuration(context, const Duration(milliseconds: 200)),
                    curve: Curves.easeOut,
                    constraints: const BoxConstraints(minWidth: 88, minHeight: 64),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: sel ? FQ.gold.withValues(alpha: 0.22) : Colors.transparent,
                      border: Border.all(color: sel ? FQ.gold : hint.withValues(alpha: 0.35), width: sel ? 1.5 : 1),
                      boxShadow: [if (sel) BoxShadow(color: FQ.gold.withValues(alpha: 0.25), blurRadius: 10)],
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(prettyDay(date), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        const SizedBox(width: 6),
                        // A dot for a day that already has a plan; a tick once the workout is done.
                        if (done)
                          Icon(Icons.check_circle, key: ValueKey('day-done-$date'), size: 12, color: FQ.statusInk(context, FQ.good))
                        else if (hasPlan)
                          Container(key: ValueKey('day-dot-$date'), width: 7, height: 7, decoration: const BoxDecoration(color: FQ.gold, shape: BoxShape.circle))
                        else
                          const SizedBox(width: 7, height: 7),
                      ]),
                      const SizedBox(height: 2),
                      Text(date == _today ? 'Today · $caption' : caption, style: TextStyle(color: date == _today ? FQ.goldInk(context) : hint, fontSize: 11, fontWeight: date == _today ? FontWeight.w700 : FontWeight.w400)),
                    ]),
                  ),
                ),
              );
            }),
          ),
      ]),
    );
  }

  Widget _mealCard(BuildContext context, int i, bool canMark) {
    final hint = Theme.of(context).hintColor;
    final saved = _meal(i + 1);
    final open = _open.contains(i);
    final text = _desc[i].text.trim();
    final dirty = _mealDirty(i);
    final state = dirty
        ? _PlanState.unsaved
        : saved?['status'] == 'had'
            ? _PlanState.had
            : saved?['status'] == 'skipped'
                ? _PlanState.skipped
                : text.isNotEmpty
                    ? _PlanState.planned
                    : _PlanState.empty;
    final summary = text.isEmpty
        ? 'Not planned'
        : [text, if (_kcal[i].text.trim().isNotEmpty) '${_kcal[i].text.trim()} kcal', if (_protein[i].text.trim().isNotEmpty) '${_protein[i].text.trim()} g protein'].join(' · ');
    final d = motionDuration(context, const Duration(milliseconds: 240));
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: open,
          label: '${mealSlots[i]}, ${state.label}. $summary',
          excludeSemantics: true,
          child: InkWell(
            key: ValueKey('meal-$i'),
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => open ? _open.remove(i) : _open.add(i)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                child: Row(children: [
                  Icon(_mealIcons[i], size: 22, color: FQ.goldInk(context)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(mealSlots[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      if (!open) Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: hint, fontSize: 13)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  _StateLabel(state),
                  AnimatedRotation(turns: open ? 0.5 : 0, duration: d, curve: Curves.easeOut, child: Icon(Icons.expand_more, color: hint)),
                ]),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: d,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    TextField(controller: _desc[i], minLines: 1, maxLines: 3, maxLength: 300, buildCounter: _noCounter, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'What to eat')),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: TextField(controller: _kcal[i], keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Calories', suffixText: 'kcal'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: _protein[i], keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Protein', suffixText: 'g'))),
                    ]),
                    if (saved != null && canMark && !dirty) ...[
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        MarkButton(label: 'Had it', positive: true, active: saved['status'] == 'had', onTap: _busy ? null : () => _mark('meals/${i + 1}', saved['status'] == 'had' ? null : 'had')),
                        MarkButton(label: 'Skipped', positive: false, active: saved['status'] == 'skipped', onTap: _busy ? null : () => _mark('meals/${i + 1}', saved['status'] == 'skipped' ? null : 'skipped')),
                      ]),
                    ],
                    if (text.isNotEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          style: dangerText(context),
                          onPressed: () {
                            _desc[i].clear();
                            _kcal[i].clear();
                            _protein[i].clear();
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Remove this meal'),
                        ),
                      ),
                  ]),
                ),
        ),
      ]),
    );
  }
}

enum _PlanState {
  empty('Empty', Icons.radio_button_unchecked),
  planned('Planned', Icons.check_circle),
  unsaved('Unsaved', Icons.edit),
  had('Had', Icons.check_circle),
  done('Done', Icons.check_circle),
  skipped('Skipped', Icons.cancel);

  const _PlanState(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Filled or empty, as an icon with its word (never colour alone).
class _StateLabel extends StatelessWidget {
  const _StateLabel(this.state);
  final _PlanState state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _PlanState.empty => Theme.of(context).hintColor,
      _PlanState.unsaved => FQ.goldInk(context),
      _PlanState.skipped => FQ.statusInk(context, FQ.bad),
      _ => FQ.statusInk(context, FQ.good),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(state.icon, size: 16, color: color),
      const SizedBox(width: 4),
      Text(state.label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    ]);
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return Opacity(
      opacity: onTap == null ? 0.6 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              ExcludeSemantics(child: Icon(icon, size: 20, color: hint)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(subtitle, style: TextStyle(color: hint, fontSize: 13)),
                ]),
              ),
              Padding(padding: const EdgeInsets.only(right: 6), child: Icon(Icons.chevron_right, color: hint, size: 20)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The body of the "copy day" and "fill from template" sheets: an optional
/// template list, how many days, whether to replace planned days, and the action.
class _RepeatForm extends StatefulWidget {
  const _RepeatForm({required this.dayChoices, required this.initialDays, required this.action, required this.icon, required this.onDone, this.templates});
  final List<int> dayChoices;
  final int initialDays;
  final String action;
  final IconData icon;
  final List<Map<String, dynamic>>? templates;
  final void Function(int days, bool overwrite, String? templateId) onDone;

  @override
  State<_RepeatForm> createState() => _RepeatFormState();
}

class _RepeatFormState extends State<_RepeatForm> {
  late int _days = widget.initialDays;
  bool _overwrite = false;
  late String? _template = widget.templates?.length == 1 ? widget.templates!.first['id'] as String : null;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final templates = widget.templates;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (templates != null) ...[
        Text('Template', style: TextStyle(color: hint, fontSize: 13)),
        for (final t in templates)
          Semantics(
            button: true,
            selected: _template == t['id'],
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _template = t['id'] as String),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  child: Row(children: [
                    Icon(_template == t['id'] ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: _template == t['id'] ? FQ.goldInk(context) : hint),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${t['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${t['dietType'] == 'veg' ? 'Veg' : 'Non-veg'} · ${(t['meals'] as List? ?? []).length} meal${(t['meals'] as List? ?? []).length == 1 ? '' : 's'}', style: TextStyle(color: hint, fontSize: 13)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
      ],
      Text('How many days', style: TextStyle(color: hint, fontSize: 13)),
      Wrap(spacing: 8, children: [
        for (final n in widget.dayChoices) FilterPill(label: '$n day${n == 1 ? '' : 's'}', selected: _days == n, onTap: () => setState(() => _days = n)),
      ]),
      const SizedBox(height: 4),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _overwrite,
        activeThumbColor: FQ.gold,
        onChanged: (v) => setState(() => _overwrite = v),
        title: const Text('Replace days that already have a plan'),
        subtitle: Text('Off: planned days are kept. Marks are never removed.', style: TextStyle(color: hint, fontSize: 12)),
      ),
      const SizedBox(height: 10),
      GoldButton(
        label: templates == null ? '${widget.action} to next $_days day${_days == 1 ? '' : 's'}' : '${widget.action} for $_days day${_days == 1 ? '' : 's'}',
        icon: widget.icon,
        onPressed: templates != null && _template == null ? null : () => widget.onDone(_days, _overwrite, _template),
      ),
      const SizedBox(height: 4),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
    ]);
  }
}

Widget? _noCounter(BuildContext context, {required int currentLength, required bool isFocused, required int? maxLength}) => null;
