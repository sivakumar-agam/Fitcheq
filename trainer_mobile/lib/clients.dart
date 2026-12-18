import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'client_detail.dart';
import 'glass.dart';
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

/// All of this trainer's clients with a 7-day follow-up picture.
class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return LoadView<List<Map<String, dynamic>>>(
      load: () async {
        final r = await api.request('GET', '/coaching/clients', query: {'days': '7'}) as Map;
        return (r['clients'] as List).map((c) => Map<String, dynamic>.from(c as Map)).toList();
      },
      builder: (context, all, reload) {
        final q = _q.trim().toLowerCase();
        final clients = q.isEmpty ? all : all.where((c) => (c['name'] as String).toLowerCase().contains(q) || (c['phone'] as String).contains(q)).toList();
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
          ScreenTitle('Clients', subtitle: '${all.length} assigned to you · last 7 days'),
          TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: const InputDecoration(labelText: 'Search name or number', prefixIcon: Icon(Icons.search)),
          ),
          const SizedBox(height: 12),
          if (clients.isEmpty) GlassCard(child: Text(all.isEmpty ? 'No clients are assigned to you yet. Ask your gym owner.' : 'No clients match.')),
          for (final c in clients) ...[
            GlassCard(
              padding: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClientDetailScreen(memberId: c['id'] as String, name: c['name'] as String))).then((_) => reload()),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                      _Status(c['status'] as String),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: _Bar('Workouts', c['workoutPercent'] as int?)),
                      const SizedBox(width: 16),
                      Expanded(child: _Bar('Meals', c['mealPercent'] as int?)),
                    ]),
                    if ((c['daysAway'] as int) >= 3) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: Text('${c['daysAway']} days away', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13))),
                        TextButton(onPressed: () => remindDialog(context, c, reload), child: const Text('Remind')),
                      ]),
                    ],
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ]);
      },
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.status);
  final String status;
  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(99)),
      child: Text(statusLabel[status] ?? status, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.label, this.percent);
  final String label;
  final int? percent;
  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final p = percent;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(p == null ? '$label · nothing planned' : '$label · $p%', style: TextStyle(color: hint, fontSize: 12)),
      const SizedBox(height: 4),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: (p ?? 0) / 100, minHeight: 6, color: p == null ? hint : (p < 40 ? const Color(0xFFC7382F) : p < 70 ? const Color(0xFFD08A12) : const Color(0xFF2E9E50)), backgroundColor: hint.withValues(alpha: 0.18)),
      ),
    ]);
  }
}

/// Opens WhatsApp with a ready message and records that a reminder was sent.
Future<void> remindDialog(BuildContext context, Map<String, dynamic> c, Future<void> Function() reload) async {
  final first = (c['name'] as String).split(' ').first;
  final days = c['daysAway'];
  final text = TextEditingController(text: 'Hi $first, we have not seen you at the gym for $days days. Is everything okay? Let\'s get back on track this week!');
  final send = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Remind $first'),
      content: TextField(controller: text, maxLines: 4, maxLength: 500),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Open WhatsApp')),
      ],
    ),
  );
  final message = text.text.trim();
  text.dispose();
  if (send != true || message.isEmpty || !context.mounted) return;
  try {
    await api.request('POST', '/members/${c['id']}/reminders', body: {'message': message});
    final digits = (c['phone'] as String).replaceAll(RegExp(r'\D'), '');
    final ok = await launchUrl(Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(message)}'), mode: LaunchMode.externalApplication);
    if (context.mounted) toast(context, ok ? 'Reminder logged. Send it in WhatsApp.' : 'Reminder logged, but WhatsApp could not be opened.');
    await reload();
  } on ApiException catch (e) {
    if (context.mounted) toast(context, e.message);
  }
}
