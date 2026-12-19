import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'defaults.dart';
import 'format.dart';
import 'glass.dart';
import 'widgets.dart';

/// Gym details, my membership, hours, reminders, facilities, events and messages.
class GymScreen extends StatelessWidget {
  const GymScreen({super.key});

  static const dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _paths = ['/gym', '/facilities', '/posts', '/me/profile', '/me/reminders'];

  static List<Map<String, dynamic>> _list(dynamic v) => (v as List? ?? []).map((x) => Map<String, dynamic>.from(x as Map)).toList();

  static Map<String, dynamic> _shape(List<dynamic> r) => {
        'gym': Map<String, dynamic>.from(r[0] as Map),
        'facilities': _list(r[1]),
        'posts': _list(r[2]),
        'profile': Map<String, dynamic>.from(r[3] as Map),
        'reminders': _list(r[4]),
      };

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      remembered: () {
        final r = [for (final p in _paths) api.cached(p)];
        return r.contains(null) ? null : _shape(r);
      },
      load: () async => _shape(await Future.wait([for (final p in _paths) api.get(p)])),
      builder: (context, d, reload) {
        final gym = d['gym'] as Map<String, dynamic>;
        final hours = gym['hours'] as Map?;
        final open = gym['openNow'] as Map?;
        final facilities = d['facilities'] as List<Map<String, dynamic>>;
        final posts = d['posts'] as List<Map<String, dynamic>>;
        final events = posts.where((p) => p['kind'] == 'event').toList();
        final messages = posts.where((p) => p['kind'] != 'event').toList();
        final reminders = d['reminders'] as List<Map<String, dynamic>>;
        final p = d['profile'] as Map<String, dynamic>;
        final plan = p['feePlan'] as Map?;
        final trainer = p['trainer'] as Map?;
        final muted = Theme.of(context).hintColor;
        final caption = FQText.caption.copyWith(color: muted);
        final about = (gym['about'] as String?) ?? '';
        final phone = gym['phone'] as String? ?? '';
        final address = gym['address'] as String? ?? '';
        final today = DateTime.now().weekday - 1;
        final fee = switch (p['fee']) {
          'paid' => const StatusChip('Paid up', tone: Tone.good),
          'due_soon' => const StatusChip('Due soon', tone: Tone.warn),
          'overdue' => const StatusChip('Overdue', tone: Tone.bad),
          _ => null,
        };

        return PageList(children: [
          Row(children: [
            Expanded(child: ScreenTitle(gym['name'] as String? ?? 'Gym', subtitle: gym['city'] as String?)),
            const HeroArt(size: 64, shape: ArtShape.dumbbell),
          ]),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardHeading(
                'About',
                icon: Icons.storefront_outlined,
                trailing: open == null
                    ? null
                    : Flexible(
                        flex: 2,
                        child: open['open'] == true
                            ? StatusChip(timesIn12h(open['label'] as String? ?? 'Open'), tone: Tone.good, icon: Icons.lock_open_rounded)
                            : StatusChip(timesIn12h(open['label'] as String? ?? 'Closed'), tone: Tone.neutral, icon: Icons.lock_clock_outlined),
                      ),
              ),
              if (about.isNotEmpty) ...[const SizedBox(height: Gap.s), Text(about, style: FQText.body)],
              if (phone.isNotEmpty) InfoRow(Icons.call_outlined, 'Phone', phone),
              if (address.isNotEmpty) InfoRow(Icons.place_outlined, 'Address', address),
              if (about.isEmpty && phone.isEmpty && address.isEmpty) const QuietLine(Icons.info_outline_rounded, 'The gym has not added its details yet.'),
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CardHeading('My membership', icon: Icons.workspace_premium_outlined, trailing: fee),
              InfoRow(Icons.card_membership_rounded, 'Plan', plan == null ? 'No plan yet' : '${plan['name']} · ${rupees(plan['pricePaise'] as num)}'),
              InfoRow(Icons.event_available_outlined, 'Paid until', p['paidUntil'] == null ? 'Not paid yet' : prettyDate(p['paidUntil'] as String)),
              InfoRow(Icons.sports_rounded, 'Trainer', trainer == null ? 'Not assigned yet' : '${trainer['name']}${(trainer['phone'] as String?)?.isNotEmpty == true ? ' · ${trainer['phone']}' : ''}'),
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Opening hours', icon: Icons.schedule_rounded),
              if (gym['hoursSet'] != true || hours == null)
                const QuietLine(Icons.schedule_rounded, noHours)
              else ...[
                const SizedBox(height: Gap.xs),
                for (var i = 0; i < 7; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.s),
                    child: MergeSemantics(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(
                          width: 96,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(dayNames[i], style: FQText.label.copyWith(color: i == today ? null : muted, fontWeight: i == today ? FontWeight.w800 : FontWeight.w400)),
                            if (i == today) Text('Today', style: FQText.caption.copyWith(color: FQ.goldInk(context), fontWeight: FontWeight.w700)),
                          ]),
                        ),
                        Expanded(
                          child: Text(
                            dayHours(hours[dayKeys[i]] == null ? null : Map<String, dynamic>.from(hours[dayKeys[i]] as Map)),
                            style: FQText.label.copyWith(fontWeight: i == today ? FontWeight.w800 : FontWeight.w600),
                          ),
                        ),
                      ]),
                    ),
                  ),
              ],
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Reminders for you', icon: Icons.notifications_none_rounded),
              if (reminders.isEmpty) const QuietLine(Icons.notifications_off_outlined, noReminders),
              for (var i = 0; i < reminders.length && i < 20; i++) ...[
                if (i == 0) const SizedBox(height: Gap.m) else const Divider(height: Gap.xl),
                Text(reminders[i]['message'] as String? ?? '', style: FQText.body),
                Text(_day(reminders[i]['sentAt']), style: caption),
              ],
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Facilities', icon: Icons.fitness_center_rounded),
              if (facilities.isEmpty) const QuietLine(Icons.fitness_center_rounded, noFacilities),
              for (final f in facilities)
                Padding(
                  padding: const EdgeInsets.only(top: Gap.m),
                  child: MergeSemantics(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f['name'] as String? ?? '', style: FQText.body.copyWith(fontWeight: FontWeight.w600)),
                          if ((f['notes'] as String?)?.isNotEmpty ?? false) Text(f['notes'] as String, style: caption),
                        ]),
                      ),
                      const SizedBox(width: Gap.s),
                      f['status'] == 'working'
                          ? const StatusChip('Working', tone: Tone.good)
                          : const StatusChip('Under repair', tone: Tone.warn, icon: Icons.build_outlined),
                    ]),
                  ),
                ),
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Upcoming events', icon: Icons.event_outlined),
              if (events.isEmpty) const QuietLine(Icons.event_busy_outlined, noEvents),
              for (var i = 0; i < events.length; i++) ...[
                if (i == 0) const SizedBox(height: Gap.m) else const Divider(height: Gap.xl),
                if (events[i]['eventOn'] != null) Text(prettyDay(events[i]['eventOn'] as String), style: FQText.label.copyWith(color: FQ.goldInk(context))),
                Text(events[i]['title'] as String? ?? '', style: FQText.body.copyWith(fontWeight: FontWeight.w700)),
                if ((events[i]['body'] as String?)?.isNotEmpty ?? false) Text(events[i]['body'] as String, style: FQText.body),
              ],
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Messages', icon: Icons.campaign_outlined),
              if (messages.isEmpty) const QuietLine(Icons.mark_chat_read_outlined, noMessages),
              for (var i = 0; i < messages.length; i++) ...[
                if (i == 0) const SizedBox(height: Gap.m) else const Divider(height: Gap.xl),
                Text(messages[i]['title'] as String? ?? '', style: FQText.body.copyWith(fontWeight: FontWeight.w700)),
                if ((messages[i]['body'] as String?)?.isNotEmpty ?? false) Text(messages[i]['body'] as String, style: FQText.body),
                Text(_day(messages[i]['createdAt']), style: caption),
              ],
            ]),
          ),
        ]);
      },
    );
  }

  static String _day(dynamic iso) {
    if (iso is! String) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? '' : prettyDate(isoDate(d));
  }
}
