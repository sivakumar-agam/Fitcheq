import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

/// The trainer's saved workouts and diet templates: add, edit, delete.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      remembered: () {
        final c = api.cached('/library');
        return c == null ? null : Map<String, dynamic>.from(c as Map);
      },
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/library') as Map),
      builder: (context, d, reload) {
        final workouts = (d['workouts'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        final diets = (d['dietTemplates'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        return ListView(padding: pagePadding(context, top: 8), children: [
          const FadeSlideIn(child: ScreenTitle('Library', subtitle: 'Workouts and diet templates you reuse')),
          FadeSlideIn(index: 1, child: GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 12, 8, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: CardHeading('Workouts', icon: Icons.fitness_center, count: workouts.length, trailing: TonalButton(label: 'Add', icon: Icons.add, onPressed: () => _workoutDialog(context, null, reload))),
              ),
              if (workouts.isEmpty) const Padding(padding: EdgeInsets.only(right: 10), child: EmptyState(shape: ArtShape.dumbbell, message: 'No workouts saved yet. Save one once, then add it to any client\'s day in two taps.')),
              for (final w in workouts)
                _Item(
                  icon: Icons.fitness_center,
                  title: w['name'] as String,
                  subtitle: (w['details'] as String?)?.isNotEmpty == true ? w['details'] as String : 'No details',
                  onEdit: () => _workoutDialog(context, w, reload),
                  onDelete: () => _confirmDelete(context, w['name'] as String, '/library/workouts/${w['id']}', reload),
                ),
            ]),
          )),
          const SizedBox(height: 14),
          FadeSlideIn(index: 2, child: GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 12, 8, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: CardHeading('Diet templates', icon: Icons.restaurant_menu, count: diets.length, trailing: TonalButton(label: 'Add', icon: Icons.add, onPressed: () => _dietDialog(context, null, reload))),
              ),
              if (diets.isEmpty) const Padding(padding: EdgeInsets.only(right: 10), child: EmptyState(shape: ArtShape.clipboard, message: 'No diet templates saved yet. A template fills a client\'s meals for up to a week at once.')),
              for (final t in diets)
                _Item(
                  icon: t['dietType'] == 'veg' ? Icons.eco_outlined : Icons.restaurant_outlined,
                  title: '${t['name']} (${t['dietType'] == 'veg' ? 'veg' : 'non-veg'})',
                  subtitle: '${(t['meals'] as List).length} meal${(t['meals'] as List).length == 1 ? '' : 's'}',
                  onEdit: () => _dietDialog(context, t, reload),
                  onDelete: () => _confirmDelete(context, t['name'] as String, '/library/diet-templates/${t['id']}', reload),
                ),
            ]),
          )),
        ]);
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, String name, String path, Future<void> Function() reload) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: dialogInset,
        icon: Icon(Icons.delete_outline, color: FQ.statusInk(ctx, FQ.bad)),
        title: Text('Delete "$name"?'),
        content: const Text('Plans already given to clients are not changed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(style: dangerText(ctx), onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await api.request('DELETE', path);
      if (context.mounted) toast(context, 'Deleted.', kind: ToastKind.success);
      await reload();
    } on ApiException catch (e) {
      if (context.mounted) toast(context, e.message, kind: ToastKind.error);
    }
  }

  Future<void> _workoutDialog(BuildContext context, Map<String, dynamic>? w, Future<void> Function() reload) async {
    final name = TextEditingController(text: (w?['name'] as String?) ?? '');
    final details = TextEditingController(text: (w?['details'] as String?) ?? '');
    String? error;
    bool busy = false;
    final ok = await showFormDialog<bool>(
      context,
      onClosed: () {
        name.dispose();
        details.dispose();
      },
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          insetPadding: dialogInset,
          title: Text(w == null ? 'Add workout' : 'Edit workout'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, maxLength: 120, decoration: const InputDecoration(labelText: 'Name', counterText: '')),
              const SizedBox(height: 12),
              TextField(controller: details, maxLines: 5, maxLength: 4000, decoration: const InputDecoration(labelText: 'Exercises, sets and reps', counterText: '')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
            ]),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (name.text.trim().isEmpty) return setS(() => error = 'Give the workout a name.');
                      setS(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final body = {'name': name.text.trim(), 'details': details.text.trim()};
                        if (w == null) {
                          await api.request('POST', '/library/workouts', body: body);
                        } else {
                          await api.request('PATCH', '/library/workouts/${w['id']}', body: body);
                        }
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
      if (context.mounted) toast(context, 'Workout saved.', kind: ToastKind.success);
      await reload();
    }
  }

  Future<void> _dietDialog(BuildContext context, Map<String, dynamic>? t, Future<void> Function() reload) async {
    final name = TextEditingController(text: (t?['name'] as String?) ?? '');
    var dietType = (t?['dietType'] as String?) ?? 'veg';
    final rows = <_MealRow>[
      for (final m in (t?['meals'] as List? ?? [])) _MealRow.from(Map<String, dynamic>.from(m as Map)),
    ];
    if (rows.isEmpty) rows.add(_MealRow(1));
    String? error;
    bool busy = false;
    final ok = await showFormDialog<bool>(
      context,
      onClosed: () {
        name.dispose();
        for (final r in rows) {
          r.dispose();
        }
      },
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          insetPadding: dialogInset,
          title: Text(t == null ? 'Add diet template' : 'Edit diet template'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(controller: name, maxLength: 120, decoration: const InputDecoration(labelText: 'Template name', counterText: '')),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [ButtonSegment(value: 'veg', label: Text('Veg')), ButtonSegment(value: 'non_veg', label: Text('Non-veg'))],
                  selected: {dietType},
                  onSelectionChanged: (s) => setS(() => dietType = s.first),
                ),
                for (var i = 0; i < rows.length; i++) ...[
                  const Divider(height: 28),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: rows[i].slot,
                        decoration: const InputDecoration(labelText: 'Meal'),
                        items: [for (var s = 1; s <= 5; s++) DropdownMenuItem(value: s, child: Text(mealSlots[s - 1], maxLines: 1, overflow: TextOverflow.ellipsis))],
                        onChanged: (v) => setS(() => rows[i].slot = v ?? rows[i].slot),
                      ),
                    ),
                    if (rows.length > 1) IconButton(tooltip: 'Remove this meal', constraints: const BoxConstraints(minWidth: 48, minHeight: 48), onPressed: () => setS(() => rows.removeAt(i).dispose()), icon: const Icon(Icons.close)),
                  ]),
                  const SizedBox(height: 8),
                  TextField(controller: rows[i].desc, maxLength: 300, decoration: const InputDecoration(labelText: 'What to eat', counterText: '')),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: rows[i].kcal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Calories', suffixText: 'kcal'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: rows[i].protein, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Protein', suffixText: 'g'))),
                  ]),
                ],
                Padding(padding: const EdgeInsets.only(top: 6), child: Text('Calories and protein are optional.', style: TextStyle(color: Theme.of(ctx).hintColor, fontSize: 12))),
                if (rows.length < 5) TextButton.icon(onPressed: () => setS(() => rows.add(_MealRow(rows.length + 1))), icon: const Icon(Icons.add), label: const Text('Add a meal')),
                if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (name.text.trim().isEmpty) return setS(() => error = 'Give the template a name.');
                      final meals = <Map<String, Object>>[];
                      for (final r in rows) {
                        final d = r.desc.text.trim();
                        if (d.isEmpty) return setS(() => error = 'Each meal needs a description. Remove meals you do not need.');
                        final k = int.tryParse(r.kcal.text.trim());
                        final p = int.tryParse(r.protein.text.trim());
                        if (r.kcal.text.trim().isNotEmpty && k == null) return setS(() => error = 'Calories must be a whole number.');
                        if (r.protein.text.trim().isNotEmpty && p == null) return setS(() => error = 'Protein must be a whole number.');
                        meals.add({'slot': r.slot, 'description': d, 'calories': ?k, 'proteinG': ?p});
                      }
                      setS(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final body = {'name': name.text.trim(), 'dietType': dietType, 'meals': meals};
                        if (t == null) {
                          await api.request('POST', '/library/diet-templates', body: body);
                        } else {
                          await api.request('PATCH', '/library/diet-templates/${t['id']}', body: body);
                        }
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
      if (context.mounted) toast(context, 'Diet template saved.', kind: ToastKind.success);
      await reload();
    }
  }
}

class _MealRow {
  _MealRow(this.slot, {String desc = '', String kcal = '', String protein = ''})
      : desc = TextEditingController(text: desc),
        kcal = TextEditingController(text: kcal),
        protein = TextEditingController(text: protein);
  factory _MealRow.from(Map<String, dynamic> m) => _MealRow(m['slot'] as int, desc: (m['description'] as String?) ?? '', kcal: m['calories']?.toString() ?? '', protein: m['proteinG']?.toString() ?? '');
  int slot;
  final TextEditingController desc, kcal, protein;
  void dispose() {
    desc.dispose();
    kcal.dispose();
    protein.dispose();
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.title, required this.subtitle, required this.onEdit, required this.onDelete});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Row(children: [
        Expanded(
          child: Pressable(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onEdit,
              // The pencil button already announces "Edit"; this is the same action for sighted taps.
              excludeFromSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Icon(icon, size: 20, color: hint),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: hint, fontSize: 13)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        IconButton(tooltip: 'Edit $title', constraints: const BoxConstraints(minWidth: 48, minHeight: 48), onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
        IconButton(tooltip: 'Delete $title', constraints: const BoxConstraints(minWidth: 48, minHeight: 48), onPressed: onDelete, icon: const Icon(Icons.delete_outline)),
      ]),
    );
  }
}
