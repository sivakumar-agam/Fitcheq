import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'format.dart';
import 'glass.dart';
import 'legal.dart';
import 'motion.dart';
import 'widgets.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final name = (api.me?['name'] as String? ?? '').trim();
    return FadeSlideGroup(
      child: ListView(padding: pagePadding(context), children: [
        FadeSlideIn(
          child: GlassCard(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
            child: Row(children: [
              ExcludeSemantics(
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: FQ.gold.withValues(alpha: 0.16), border: Border.all(color: artColor(context), width: 2)),
                  child: Text(name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(name.isEmpty ? 'Me' : name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.2))),
                  if (api.gymName.isNotEmpty) Text(api.gymName, style: TextStyle(color: hint)),
                ]),
              ),
              const HeroArt(size: 64, shape: ArtShape.stopwatch),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 1,
          child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('My details', icon: Icons.badge_outlined),
              const SizedBox(height: 6),
              IconRow(Icons.phone_iphone, 'Mobile number', api.me?['phone'] as String? ?? '–'),
              const IconRow(Icons.fitness_center, 'Role', 'Trainer'),
              if (api.gymName.isNotEmpty) IconRow(Icons.storefront_outlined, 'Gym', api.gymName),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        const FadeSlideIn(index: 2, child: _GymSection()),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 3,
          child: Pressable(
            child: GlassCard(
              padding: EdgeInsets.zero,
              child: MenuRow(icon: Icons.policy_outlined, title: 'Terms and policies', subtitle: 'Terms, privacy and data policies', onTap: () => LegalScreen.open(context)),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FadeSlideIn(
          index: 4,
          child: Pressable(
            child: OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)), onPressed: api.signOut, icon: const Icon(Icons.logout, size: 20), label: const Text('Sign out')),
          ),
        ),
        const SizedBox(height: 8),
        const FadeSlideIn(index: 5, child: _DeleteRequest()),
      ]),
    );
  }
}

/// A tappable row inside a card: icon, title, optional subtitle, trailing mark.
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.title, required this.onTap, this.subtitle, this.trailing});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
          child: Row(children: [
            ExcludeSemantics(child: Icon(icon, size: 22, color: FQ.goldInk(context))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                if (subtitle != null) Text(subtitle!, style: TextStyle(color: hint, fontSize: 13)),
              ]),
            ),
            trailing ?? Icon(Icons.chevron_right, color: hint),
          ]),
        ),
      ),
    );
  }
}

/// Asks the gym owner to delete this account. After sending, a card confirms it.
class _DeleteRequest extends StatefulWidget {
  const _DeleteRequest();
  @override
  State<_DeleteRequest> createState() => _DeleteRequestState();
}

class _DeleteRequestState extends State<_DeleteRequest> {
  bool _sent = false;

  Future<void> _ask() async {
    final reason = TextEditingController();
    String? error;
    bool busy = false;
    final ok = await showFormDialog<bool>(
      context,
      onClosed: reason.dispose,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          insetPadding: dialogInset,
          icon: Icon(Icons.person_remove_outlined, color: FQ.statusInk(ctx, FQ.bad)),
          title: const Text('Request account deletion?'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your gym owner will be asked to review and delete your account. You stay signed in until they do.'),
              const SizedBox(height: 12),
              TextField(controller: reason, maxLines: 3, maxLength: 500, decoration: const InputDecoration(labelText: 'Reason (optional)')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
            ]),
          ),
          actions: [
            TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              style: dangerText(ctx),
              onPressed: busy
                  ? null
                  : () async {
                      setS(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        final r = reason.text.trim();
                        await api.request('POST', '/account/deletion-request', body: {if (r.isNotEmpty) 'reason': r});
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on ApiException catch (e) {
                        setS(() {
                          busy = false;
                          error = e.message;
                        });
                      }
                    },
              child: Text(busy ? 'Sending…' : 'Send request'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      setState(() => _sent = true);
      toast(context, 'Request sent to your gym owner.', kind: ToastKind.success);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(Icons.mark_email_read_outlined, color: FQ.goldInk(context)),
          const SizedBox(width: 12),
          const Expanded(child: Text('Request sent to your gym owner. You stay signed in until they act on it.')),
        ]),
      );
    }
    return Center(
      child: TextButton.icon(
        style: dangerText(context),
        onPressed: _ask,
        icon: const Icon(Icons.person_remove_outlined, size: 18),
        label: const Text('Request account deletion'),
      ),
    );
  }
}

/// Read-only gym details, facilities and posts. Loaded when opened.
class _GymSection extends StatefulWidget {
  const _GymSection();

  @override
  State<_GymSection> createState() => _GymSectionState();
}

class _GymSectionState extends State<_GymSection> {
  bool _open = false;
  Future<List<dynamic>>? _future;

  /// The three answers from last time, when all of them are remembered.
  List<dynamic>? _remembered() {
    final r = [api.cached('/gym'), api.cached('/facilities'), api.cached('/posts')];
    return r.contains(null) ? null : r;
  }

  Future<List<dynamic>> _load() => Future.wait([api.request('GET', '/gym'), api.request('GET', '/facilities'), api.request('GET', '/posts')]);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Pressable(
        child: GlassCard(
          padding: EdgeInsets.zero,
          child: Semantics(
            expanded: _open,
            child: MenuRow(
              icon: Icons.storefront_outlined,
              title: 'Gym details',
              subtitle: 'Hours, facilities and news',
              onTap: () => setState(() {
                _open = !_open;
                // Loaded on first open; refreshed each time it is opened again.
                if (_open) _future = _load();
              }),
              trailing: AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: motionDuration(context, const Duration(milliseconds: 220)),
                curve: Curves.easeOut,
                child: Icon(Icons.expand_more, color: Theme.of(context).hintColor),
              ),
            ),
          ),
        ),
      ),
      AnimatedSize(
        duration: motionDuration(context, const Duration(milliseconds: 260)),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: !_open ? const SizedBox(width: double.infinity) : FutureBuilder<List<dynamic>>(
          future: _future,
          initialData: _remembered(),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done && !snap.hasData) {
              return const SkeletonList(cards: 2, padding: EdgeInsets.only(top: 12));
            }
            if (snap.hasError && !snap.hasData) {
              final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Something went wrong. Please try again.';
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: GlassCard(
                  child: Column(children: [
                    Text(msg, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    GoldButton(label: 'Try again', icon: Icons.refresh, onPressed: () => setState(() => _future = _load())),
                  ]),
                ),
              );
            }
            final gym = Map<String, dynamic>.from(snap.data![0] as Map);
            final facilities = (snap.data![1] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
            final posts = (snap.data![2] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
            // Its own group: these cards arrive after the screen's entrance has finished.
            return FadeSlideGroup(child: Column(children: [
              const SizedBox(height: 12),
              FadeSlideIn(child: _gymCard(context, gym)),
              const SizedBox(height: 12),
              FadeSlideIn(index: 1, child: _facilitiesCard(context, facilities)),
              const SizedBox(height: 12),
              FadeSlideIn(index: 2, child: _postsCard(context, posts)),
            ]));
          },
        ),
      ),
    ]);
  }

  Widget _gymCard(BuildContext context, Map<String, dynamic> g) {
    final hint = Theme.of(context).hintColor;
    final open = g['openNow'] as Map?;
    String? s(String k) => (g[k] as String?)?.trim().isNotEmpty == true ? (g[k] as String).trim() : null;
    final week = formatWeekHours(g['hours'] is Map ? Map<String, dynamic>.from(g['hours'] as Map) : null);
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeading('${g['name'] ?? 'Your gym'}', icon: Icons.storefront_outlined),
        if (open != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(alignment: AlignmentDirectional.centerStart, child: DotChip('${open['label']}', open['open'] == true ? FQ.good : FQ.info, icon: Icons.schedule)),
          ),
        const SizedBox(height: 10),
        if (s('city') != null) _Line('City', s('city')!),
        if (s('phone') != null) _Line('Phone', s('phone')!),
        if (s('address') != null) _Line('Address', s('address')!),
        if (s('about') != null) _Line('About', s('about')!),
        const SizedBox(height: 8),
        Row(children: [Icon(Icons.schedule, size: 16, color: hint), const SizedBox(width: 6), Text('Opening hours', style: TextStyle(color: hint, fontSize: 13))]),
        if (g['hoursSet'] == false) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Opening hours not set.')),
        if (g['hoursSet'] != false)
          for (final (day, text) in week)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 4, child: Text(day)), const SizedBox(width: 8), Expanded(flex: 6, child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)))]),
            ),
      ]),
    );
  }

  Widget _facilitiesCard(BuildContext context, List<Map<String, dynamic>> list) {
    final hint = Theme.of(context).hintColor;
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeading('Facilities', icon: Icons.pool_outlined, count: list.length),
        if (list.isEmpty) const EmptyState(shape: ArtShape.kettlebell, compact: true, message: 'No facilities listed yet. Your gym owner adds them in the console.'),
        for (final f in list)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${f['name']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  if ((f['notes'] as String?)?.isNotEmpty == true) Text(f['notes'] as String, style: TextStyle(color: hint, fontSize: 13)),
                ]),
              ),
              const SizedBox(width: 8),
              f['status'] == 'under_repair' ? const DotChip('Under repair', FQ.bad, icon: Icons.build_outlined) : const DotChip('Working', FQ.good, icon: Icons.check),
            ]),
          ),
      ]),
    );
  }

  Widget _postsCard(BuildContext context, List<Map<String, dynamic>> list) {
    final hint = Theme.of(context).hintColor;
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeading('Messages and events', icon: Icons.campaign_outlined, count: list.length),
        if (list.isEmpty) const EmptyState(shape: ArtShape.pulse, compact: true, message: 'Nothing posted right now. News and events from your gym show up here.'),
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ExcludeSemantics(child: Icon(p['kind'] == 'event' ? Icons.event_outlined : Icons.chat_bubble_outline, size: 20, color: hint)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p['title']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (p['kind'] == 'event' && p['eventOn'] != null) Text('Event on ${prettyDate(p['eventOn'] as String)}', style: TextStyle(color: hint, fontSize: 13)),
                  if ((p['body'] as String?)?.isNotEmpty == true) Text(p['body'] as String),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: Text(label, style: TextStyle(color: Theme.of(context).hintColor))),
          const SizedBox(width: 8),
          Expanded(flex: 6, child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
