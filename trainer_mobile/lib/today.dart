import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'client_detail.dart';
import 'clients.dart';
import 'glass.dart';
import 'widgets.dart';

/// The trainer's daily list: who to follow up, whose plan is missing, who came in.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/coaching/today') as Map),
      builder: (context, d, reload) {
        List<Map<String, dynamic>> list(String k) => (d[k] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        final counts = Map<String, dynamic>.from(d['counts'] as Map);
        final away = list('away');
        final missing = list('missingPlans');
        final came = list('came');
        final name = (api.me?['name'] as String? ?? '').split(' ').first;
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
          ScreenTitle(name.isEmpty ? 'Today' : 'Hi $name', subtitle: prettyDay(isoToday())),
          GlassCard(
            child: Wrap(spacing: 22, runSpacing: 12, children: [
              _Count('On track', counts['on_track']),
              _Count('Needs attention', counts['needs_attention']),
              _Count('At risk', counts['at_risk']),
              _Count('Away', counts['away']),
              _Count('New', counts['getting_started']),
            ]),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Follow up today',
            empty: 'Nobody has been away for a few days. Nice.',
            clients: away,
            trailing: (c) => TextButton(onPressed: () => remindDialog(context, c, reload), child: const Text('Remind')),
            subtitle: (c) => '${c['daysAway']} days away',
            onOpen: (c) => openClient(context, c, reload),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Needs a plan',
            hint: 'No meals planned for the next 3 days',
            empty: 'Everyone has a plan for the next 3 days.',
            clients: missing,
            subtitle: (c) => 'Plan the next days',
            onOpen: (c) => openClient(context, c, reload, tab: 0),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Came today',
            empty: 'Nobody has marked a workout done yet today.',
            clients: came,
            subtitle: (c) => 'Workout done',
            onOpen: (c) => openClient(context, c, reload),
          ),
        ]);
      },
    );
  }
}

void openClient(BuildContext context, Map<String, dynamic> c, Future<void> Function() reload, {int tab = 0}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClientDetailScreen(memberId: c['id'] as String, name: c['name'] as String))).then((_) => reload());
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value);
  final String label;
  final Object? value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12)),
        Text('${value ?? 0}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      ]);
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.empty, required this.clients, required this.subtitle, required this.onOpen, this.trailing, this.hint});
  final String title;
  final String? hint;
  final String empty;
  final List<Map<String, dynamic>> clients;
  final String Function(Map<String, dynamic>) subtitle;
  final void Function(Map<String, dynamic>) onOpen;
  final Widget Function(Map<String, dynamic>)? trailing;

  @override
  Widget build(BuildContext context) {
    final hintColor = Theme.of(context).hintColor;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
            if (clients.isNotEmpty) Text('${clients.length}', style: TextStyle(color: hintColor)),
          ]),
        ),
        if (hint != null) Text(hint!, style: TextStyle(color: hintColor, fontSize: 12)),
        if (clients.isEmpty) Padding(padding: const EdgeInsets.fromLTRB(0, 10, 8, 8), child: Text(empty, style: TextStyle(color: hintColor))),
        for (final c in clients.take(12))
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onOpen(c),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Row(children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(subtitle(c), style: TextStyle(color: hintColor, fontSize: 13)),
                    ]),
                  ),
                ),
                if (trailing != null) trailing!(c),
              ]),
            ),
          ),
      ]),
    );
  }
}
