import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'art.dart';
import 'client_detail.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

const statusLabel = {
  'on_track': 'On track',
  'needs_attention': 'Needs attention',
  'at_risk': 'At risk',
  'away': 'Away',
  'getting_started': 'Getting started',
};

Color statusColor(String s) => switch (s) {
      'on_track' => const Color(0xFF2E9E50),
      'needs_attention' => const Color(0xFFD08A12),
      'at_risk' || 'away' => const Color(0xFFC7382F),
      _ => const Color(0xFF6B7BB5),
    };

/// Filter pills on the client list: (label, status key or null for all).
const clientFilters = <(String, String?)>[
  ('All', null),
  ('At risk', 'at_risk'),
  ('Needs attention', 'needs_attention'),
  ('Away', 'away'),
  ('On track', 'on_track'),
  ('New', 'getting_started'),
];

/// The clients that match [status] (null: all) and the search text [q].
List<Map<String, dynamic>> filterClients(List<Map<String, dynamic>> all, {String? status, String q = ''}) {
  final t = q.trim().toLowerCase();
  return all.where((c) {
    if (status != null && c['status'] != status) return false;
    if (t.isEmpty) return true;
    return '${c['name'] ?? ''}'.toLowerCase().contains(t) || '${c['phone'] ?? ''}'.contains(t);
  }).toList();
}

List<Map<String, dynamic>> _clients(dynamic r) => ((r as Map)['clients'] as List).map((c) => Map<String, dynamic>.from(c as Map)).toList();

/// All of this trainer's clients with a 7-day follow-up picture.
class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _search = TextEditingController();
  String _q = '';
  String? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    setState(() {
      _q = '';
      _status = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    const query = {'days': '7'};
    return LoadView<List<Map<String, dynamic>>>(
      remembered: () {
        final c = api.cached('/coaching/clients', query);
        return c == null ? null : _clients(c);
      },
      load: () async => _clients(await api.request('GET', '/coaching/clients', query: query)),
      builder: (context, all, reload) {
        final clients = filterClients(all, status: _status, q: _q);
        final filtered = _status != null || _q.trim().isNotEmpty;
        final hint = Theme.of(context).hintColor;
        final pad = pagePadding(context, top: 8);
        return ListView(padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom), children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad.left),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ScreenTitle('Clients', subtitle: '${all.length} assigned to you · last 7 days'),
              TextField(
                controller: _search,
                onChanged: (v) => setState(() => _q = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Search name or number',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _search.clear();
                            setState(() => _q = '');
                          },
                        ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 4),
          // The pills scroll sideways edge to edge; the first one lines up with the cards.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pad.left),
            child: Row(children: [
              for (final (label, key) in clientFilters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterPill(
                    key: ValueKey('filter-${key ?? 'all'}'),
                    label: label,
                    count: key == null ? all.length : all.where((c) => c['status'] == key).length,
                    dot: key == null ? null : statusColor(key),
                    selected: _status == key,
                    onTap: () => setState(() => _status = key),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(pad.left + 4, 4, pad.right + 4, 8),
            child: Text(
              filtered ? 'Showing ${clients.length} of ${all.length}' : 'Showing all ${all.length}',
              style: TextStyle(color: hint, fontSize: 12),
            ),
          ),
          if (clients.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: pad.left),
              child: FadeSlideIn(
                key: ValueKey(all.isEmpty ? 'none' : 'no-match'),
                child: GlassCard(
                  child: EmptyState(
                    shape: all.isEmpty ? ArtShape.kettlebell : ArtShape.pulse,
                    message: all.isEmpty ? 'No clients are assigned to you yet. Ask your gym owner.' : 'No clients match.',
                    action: all.isEmpty ? null : TonalButton(label: 'Clear filters', icon: Icons.filter_alt_off_outlined, onPressed: _clear),
                  ),
                ),
              ),
            ),
          for (final (i, c) in clients.indexed)
            Padding(
              key: ValueKey(c['id']),
              padding: EdgeInsets.fromLTRB(pad.left, 0, pad.right, 10),
              child: FadeSlideIn(
                index: i + 1,
                child: Pressable(
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClientDetailScreen(memberId: c['id'] as String, name: c['name'] as String))).then((_) => reload()),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            _Avatar(c['name'] as String),
                            const SizedBox(width: 12),
                            // The chip sits at the right, and drops under the name when both do not fit (long names, large text).
                            Expanded(
                              child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 6, children: [
                                Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                StatusChip(c['status'] as String),
                              ]),
                            ),
                            Icon(Icons.chevron_right, color: hint, size: 20),
                          ]),
                          const SizedBox(height: 12),
                          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(child: _Bar('Workouts', Icons.fitness_center, c['workoutPercent'] as int?)),
                            const SizedBox(width: 16),
                            Expanded(child: _Bar('Meals', Icons.restaurant_outlined, c['mealPercent'] as int?)),
                          ]),
                          if (((c['daysAway'] as num?) ?? 0) >= 3) ...[
                            const SizedBox(height: 8),
                            Row(children: [
                              Icon(Icons.schedule, size: 16, color: hint),
                              const SizedBox(width: 6),
                              Expanded(child: Text('${c['daysAway']} days away', style: TextStyle(color: hint, fontSize: 13))),
                              const SizedBox(width: 8),
                              TonalButton(label: 'Remind', icon: Icons.send_outlined, onPressed: () => remindDialog(context, c, reload)),
                            ]),
                          ],
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]);
      },
    );
  }
}

/// The client's initial in a gold ring.
class _Avatar extends StatelessWidget {
  const _Avatar(this.name);
  final String name;
  @override
  Widget build(BuildContext context) {
    final t = name.trim();
    return ExcludeSemantics(
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: FQ.gold.withValues(alpha: 0.16), border: Border.all(color: FQ.gold.withValues(alpha: 0.7))),
        child: Text(t.isEmpty ? '?' : String.fromCharCode(t.runes.first).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

/// A client's follow-up status as a coloured chip. Same colours everywhere, always with its label.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => DotChip(statusLabel[status] ?? status, statusColor(status));
}

class _Bar extends StatelessWidget {
  const _Bar(this.label, this.icon, this.percent);
  final String label;
  final IconData icon;
  final int? percent;
  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final p = percent;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 14, color: hint),
        const SizedBox(width: 4),
        Expanded(child: Text(p == null ? '$label · none planned' : '$label · $p%', maxLines: 2, style: TextStyle(color: hint, fontSize: 12))),
      ]),
      const SizedBox(height: 4),
      AnimatedBar(value: (p ?? 0) / 100, color: p == null ? hint : (p < 40 ? FQ.bad : p < 70 ? FQ.warn : FQ.good), trackColor: hint.withValues(alpha: 0.18)),
    ]);
  }
}

/// Shows the ready WhatsApp message in a sheet; "Open WhatsApp" records the
/// reminder and opens the chat.
Future<void> remindDialog(BuildContext context, Map<String, dynamic> c, Future<void> Function() reload) async {
  final first = (c['name'] as String).split(' ').first;
  final days = c['daysAway'];
  final message = (await showGlassSheet<String>(
        context,
        title: 'Remind $first',
        subtitle: '$days days away',
        builder: (ctx) => _RemindForm(initial: 'Hi $first, we have not seen you at the gym for $days days. Is everything okay? Let\'s get back on track this week!'),
      ))
          ?.trim() ??
      '';
  if (message.isEmpty || !context.mounted) return;
  try {
    await api.request('POST', '/members/${c['id']}/reminders', body: {'message': message});
    final digits = (c['phone'] as String).replaceAll(RegExp(r'\D'), '');
    final ok = await launchUrl(Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(message)}'), mode: LaunchMode.externalApplication);
    if (context.mounted) toast(context, ok ? 'Reminder logged. Send it in WhatsApp.' : 'Reminder logged, but WhatsApp could not be opened.', kind: ok ? ToastKind.success : ToastKind.plain);
    await reload();
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message, kind: ToastKind.error);
  }
}

/// The editable reminder text. Pops with the message, or null on cancel.
class _RemindForm extends StatefulWidget {
  const _RemindForm({required this.initial});
  final String initial;
  @override
  State<_RemindForm> createState() => _RemindFormState();
}

class _RemindFormState extends State<_RemindForm> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(controller: _text, maxLines: 4, minLines: 3, maxLength: 500, decoration: const InputDecoration(labelText: 'Message')),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 16, color: hint),
        const SizedBox(width: 6),
        Expanded(child: Text('Opens WhatsApp with this message and logs the reminder.', style: TextStyle(color: hint, fontSize: 12))),
      ]),
      const SizedBox(height: 14),
      GoldButton(label: 'Open WhatsApp', icon: Icons.send, onPressed: () => Navigator.pop(context, _text.text)),
      const SizedBox(height: 4),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
    ]);
  }
}
