import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'client_detail.dart';
import 'clients.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

/// The trainer's daily list: who to follow up, whose plan is missing, who came in.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      remembered: () {
        final c = api.cached('/coaching/today');
        return c == null ? null : Map<String, dynamic>.from(c as Map);
      },
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/coaching/today') as Map),
      builder: (context, d, reload) {
        List<Map<String, dynamic>> list(String k) => (d[k] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        final counts = Map<String, dynamic>.from(d['counts'] as Map? ?? {});
        int n(String k) => (counts[k] as num?)?.toInt() ?? 0;
        // Longest away first: the most urgent call is at the top.
        final away = list('away')..sort((x, y) => ((y['daysAway'] as num?) ?? 0).compareTo((x['daysAway'] as num?) ?? 0));
        final missing = list('missingPlans');
        final came = list('came');
        final name = (api.me?['name'] as String? ?? '').split(' ').first;
        final hint = Theme.of(context).hintColor;
        final total = n('on_track') + n('needs_attention') + n('at_risk') + n('away') + n('getting_started');
        final todo = away.length + missing.length;
        final summary = total == 0
            ? 'No clients assigned yet'
            : todo == 0
                ? 'All caught up for today'
                : '$todo ${todo == 1 ? 'client needs' : 'clients need'} you today';
        final detail = [
          if (away.isNotEmpty) '${away.length} to follow up',
          if (missing.isNotEmpty) '${missing.length} to plan',
          if (came.isNotEmpty) '${came.length} came in',
        ].join(' · ');
        return ListView(padding: pagePadding(context), children: [
          FadeSlideIn(
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(header: true, child: Text(name.isEmpty ? 'Today' : 'Hi $name', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15))),
                    Text(prettyDay(isoToday()), style: TextStyle(color: hint)),
                    const SizedBox(height: 16),
                    MergeSemantics(
                      child: Row(children: [
                        Semantics(
                          label: '${n('on_track')} of $total clients on track',
                          child: AnimatedRing(
                            value: total == 0 ? 0 : n('on_track') / total,
                            size: 58,
                            child: ExcludeSemantics(child: Text('${n('on_track')}/$total', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(summary, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(detail.isEmpty ? 'Clients on track' : detail, style: TextStyle(color: hint, fontSize: 13)),
                          ]),
                        ),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(width: 4),
                const HeroArt(size: 72),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          FadeSlideIn(
            index: 1,
            child: _Section(
              title: 'Follow up today',
              icon: Icons.notifications_active_outlined,
              hint: 'Away for 3 days or more, longest first',
              empty: 'Nobody has been away for a few days. Nice work 💪',
              emptyShape: ArtShape.stopwatch,
              clients: away,
              leading: (c) => Icons.schedule,
              trailing: (c) => TonalButton(label: 'Remind', icon: Icons.send_outlined, onPressed: () => remindDialog(context, c, reload)),
              subtitle: (c) => '${c['daysAway']} days away',
              onOpen: (c) => openClient(context, c, reload),
            ),
          ),
          const SizedBox(height: 14),
          FadeSlideIn(
            index: 2,
            child: _Section(
              title: 'Needs a plan',
              icon: Icons.edit_calendar_outlined,
              hint: 'No meals planned for the next 3 days',
              empty: 'Everyone has a plan for the next 3 days.',
              emptyShape: ArtShape.clipboard,
              clients: missing,
              leading: (c) => Icons.event_busy_outlined,
              trailing: (c) => TonalButton(label: 'Plan', icon: Icons.add, onPressed: () => openClient(context, c, reload)),
              subtitle: (c) => 'Plan the next days',
              onOpen: (c) => openClient(context, c, reload),
            ),
          ),
          const SizedBox(height: 14),
          FadeSlideIn(
            index: 3,
            child: GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CardHeading('Your clients', icon: Icons.groups_outlined, count: total),
                const SizedBox(height: 12),
                TileGrid(children: [
                  for (final (label, key) in const [('On track', 'on_track'), ('Needs attention', 'needs_attention'), ('At risk', 'at_risk'), ('Away', 'away'), ('New', 'getting_started')])
                    Semantics(
                      label: '$label: ${n(key)}',
                      child: ExcludeSemantics(child: StatTile(label: label, dot: statusColor(key), value: AnimatedCount(n(key)))),
                    ),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          const FadeSlideIn(index: 4, child: ScoreCard()),
          const SizedBox(height: 14),
          FadeSlideIn(
            index: 5,
            child: _Section(
              title: 'Came today',
              icon: Icons.how_to_reg_outlined,
              empty: 'Nobody has marked a workout done yet today.',
              emptyShape: ArtShape.dumbbell,
              clients: came,
              leading: (c) => Icons.check_circle_outline,
              subtitle: (c) => 'Workout done',
              onOpen: (c) => openClient(context, c, reload),
            ),
          ),
        ]);
      },
    );
  }
}

void openClient(BuildContext context, Map<String, dynamic> c, Future<void> Function() reload, {int tab = 0}) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClientDetailScreen(memberId: c['id'] as String, name: c['name'] as String))).then((_) => reload());
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.empty, required this.emptyShape, required this.clients, required this.subtitle, required this.onOpen, required this.leading, this.trailing, this.hint});
  final String title;
  final IconData icon;
  final String? hint;
  final String empty;
  final ArtShape emptyShape;
  final List<Map<String, dynamic>> clients;
  final String Function(Map<String, dynamic>) subtitle;
  final IconData Function(Map<String, dynamic>) leading;
  final void Function(Map<String, dynamic>) onOpen;
  final Widget Function(Map<String, dynamic>)? trailing;

  @override
  Widget build(BuildContext context) {
    final hintColor = Theme.of(context).hintColor;
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(right: 8), child: CardHeading(title, icon: icon, count: clients.length)),
        if (hint != null && clients.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2, right: 8), child: Text(hint!, style: TextStyle(color: hintColor, fontSize: 12))),
        if (clients.isEmpty) Padding(padding: const EdgeInsets.only(right: 8, bottom: 6), child: EmptyState(shape: emptyShape, compact: true, message: empty)),
        if (clients.isNotEmpty) const SizedBox(height: 4),
        for (final c in clients.take(12))
          Pressable(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onOpen(c),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Row(children: [
                  ExcludeSemantics(child: Icon(leading(c), size: 20, color: hintColor)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(c['name'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(subtitle(c), style: TextStyle(color: hintColor, fontSize: 13)),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (trailing != null) trailing!(c) else Padding(padding: const EdgeInsets.only(right: 8), child: Icon(Icons.chevron_right, color: hintColor, size: 20)),
                ]),
              ),
            ),
          ),
        if (clients.length > 12) Padding(padding: const EdgeInsets.fromLTRB(0, 4, 8, 6), child: Text('And ${clients.length - 12} more. See them all in Clients.', style: TextStyle(color: hintColor, fontSize: 12))),
      ]),
    );
  }
}


/// The trainer's own follow-up score (0-100) and its four weighted parts.
class ScoreCard extends StatefulWidget {
  const ScoreCard({super.key});

  @override
  State<ScoreCard> createState() => _ScoreCardState();
}

class _ScoreCardState extends State<ScoreCard> {
  int _days = 7;
  Map<String, dynamic>? _row;
  String? _error;
  bool _loading = true;
  bool _known = false; // an answer (possibly "no score") is on screen

  @override
  void initState() {
    super.initState();
    _load();
  }

  static Map<String, dynamic>? _first(dynamic r) {
    final list = (r as Map)['trainers'] as List;
    return list.isEmpty ? null : Map<String, dynamic>.from(list.first as Map);
  }

  Future<void> _load() async {
    final days = _days;
    // Show the last answer for this period at once, then refresh it.
    final seen = api.cached('/coaching/trainers', {'days': '$days'});
    setState(() {
      _loading = true;
      _known = seen != null;
      _row = seen != null ? _first(seen) : null;
      if (seen != null) _error = null;
    });
    try {
      final r = await api.request('GET', '/coaching/trainers', query: {'days': '$days'});
      if (!mounted || days != _days) return;
      setState(() {
        _row = _first(r);
        _known = true;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || days != _days) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  static const _parts = [
    ('plansReady', 'Plans ready for next 3 days', 35),
    ('awayReminded', 'Away clients reminded', 25),
    ('workoutsDone', 'Client workouts done', 25),
    ('mealsHad', 'Client meals had', 15),
  ];

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final score = _row?['score'] as num?;
    final comps = Map<String, dynamic>.from((_row?['components'] as Map?) ?? {});
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CardHeading('Your follow-up score', icon: Icons.insights_outlined, trailing: PulseArt(size: 30)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          for (final d in const [7, 14, 30])
            FilterPill(
              label: '$d days',
              selected: _days == d,
              onTap: () {
                if (_days == d) return;
                _days = d;
                _load();
              },
            ),
        ]),
        const SizedBox(height: 8),
        if (_loading && !_known)
          const Shimmer(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SkeletonBlock(width: 120, height: 36),
              SizedBox(height: 12),
              SkeletonBlock(height: 10),
              SizedBox(height: 12),
              SkeletonBlock(height: 10),
            ]),
          )
        else if (_error != null && !_known)
          Row(children: [Expanded(child: Text(_error!)), const SizedBox(width: 8), TonalButton(label: 'Try again', icon: Icons.refresh, onPressed: _load)])
        else if (_row == null || score == null)
          Text('No score yet. It appears once clients are assigned to you.', style: TextStyle(color: hint))
        else ...[
          Semantics(
            label: 'Follow-up score $score out of 100',
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              ExcludeSemantics(child: AnimatedCount(score, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1))),
              Text(' / 100', style: TextStyle(color: hint, fontSize: 16)),
            ]),
          ),
          const SizedBox(height: 8),
          AnimatedBar(value: score / 100, color: FQ.gold, height: 10),
          const SizedBox(height: 14),
          for (final p in _parts) ...[
            Row(children: [
              Expanded(child: Text('${p.$2} (${p.$3}%)', style: const TextStyle(fontSize: 13))),
              const SizedBox(width: 8),
              Text('${comps[p.$1] ?? 0}%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
            const SizedBox(height: 4),
            AnimatedBar(value: ((comps[p.$1] as num?) ?? 0) / 100, color: FQ.gold.withValues(alpha: 0.75), height: 6),
            const SizedBox(height: 10),
          ],
          Text('Last $_days days, ${_row!['clients'] ?? 0} clients, ${_row!['awayClients'] ?? 0} away.', style: TextStyle(color: hint, fontSize: 12)),
        ],
      ]),
    );
  }
}
