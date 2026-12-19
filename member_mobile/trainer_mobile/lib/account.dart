import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'defaults.dart';
import 'glass.dart';
import 'legal.dart';
import 'progress.dart';
import 'widgets.dart';

/// Me: who I am, my details, payments, legal documents, deletion request and sign out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  static String _num(dynamic v, String unit) => v == null ? noGoal : '$v $unit';

  Future<void> _signOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => FqDialog(
        icon: Icons.logout_rounded,
        title: 'Sign out?',
        primaryLabel: 'Sign out',
        onPrimary: () => Navigator.pop(ctx, true),
        children: const [Text('You will need a new code by text message to sign in again.')],
      ),
    );
    if (ok == true) await api.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      remembered: () => rememberedMap('/me/profile'),
      load: () => getMap('/me/profile'),
      builder: (context, p, reload) {
        final payments = (p['payments'] as List? ?? []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
        final name = p['name'] as String? ?? '';
        final initial = name.trim().isEmpty ? '' : name.trim().characters.first.toUpperCase();
        final gold = FQ.goldInk(context);
        final muted = Theme.of(context).hintColor;
        final goal = p['goal'] as String? ?? '';
        final diet = switch (p['dietType']) { 'veg' => 'Vegetarian', 'non_veg' => 'Non-vegetarian', _ => noGoal };
        return PageList(top: Gap.m, children: [
          GlassCard(
            child: Row(children: [
              ExcludeSemantics(
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withValues(alpha: 0.16), border: Border.all(color: gold, width: 2)),
                  child: Text(initial, style: FQText.title),
                ),
              ),
              const SizedBox(width: Gap.m),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(name, style: FQText.title)),
                  if (api.gymName.isNotEmpty) Text(api.gymName, style: FQText.body.copyWith(color: muted)),
                ]),
              ),
              const HeroArt(size: 56, shape: ArtShape.pulse),
            ]),
          ),
          cardGap,
          GlassCard(
            padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, Gap.xs),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('My details', icon: Icons.badge_outlined),
              InfoRow(Icons.flag_outlined, 'Goal', goal.isEmpty ? noGoal : goal),
              InfoRow(Icons.restaurant_rounded, 'Diet', diet),
              InfoRow(Icons.height_rounded, 'Height', _num(p['heightCm'], 'cm')),
              InfoRow(Icons.track_changes_rounded, 'Target weight', _num(p['targetWeightKg'], 'kg')),
              const SizedBox(height: Gap.s),
              const Divider(height: 1),
              NavRow(
                icon: Icons.edit_outlined,
                title: 'Edit my details',
                onTap: () async {
                  if (await showEditDetails(context, p)) {
                    if (context.mounted) toast(context, 'Details saved ✅');
                    await reload();
                  }
                },
              ),
            ]),
          ),
          cardGap,
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const CardHeading('Payments', icon: Icons.receipt_long_outlined),
              if (payments.isEmpty) const QuietLine(Icons.receipt_long_outlined, noPayments),
              for (final x in payments.take(8))
                Padding(
                  padding: const EdgeInsets.only(top: Gap.m),
                  child: MergeSemantics(
                    child: Row(children: [
                      ExcludeSemantics(child: Icon(Icons.check_circle_outline_rounded, size: 18, color: FQ.good(context))),
                      const SizedBox(width: Gap.s),
                      Expanded(child: Text('Paid on ${prettyDate(x['paidOn'] as String)}', style: FQText.body)),
                      const SizedBox(width: Gap.s),
                      Text(rupees(x['amountPaise'] as num), style: FQText.body.copyWith(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
            ]),
          ),
          cardGap,
          GlassCard(
            padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.m, Gap.s),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(padding: EdgeInsets.symmetric(horizontal: Gap.xs), child: CardHeading('Account', icon: Icons.manage_accounts_outlined)),
              const SizedBox(height: Gap.s),
              NavRow(icon: Icons.gavel_rounded, title: 'Terms and policies', subtitle: 'Terms, privacy and data policies', onTap: () => openLegal(context)),
              const Divider(height: 1),
              const _DeleteRequest(),
              const Divider(height: 1),
              NavRow(icon: Icons.logout_rounded, title: 'Sign out', chevron: false, onTap: () => _signOut(context)),
            ]),
          ),
        ]);
      },
    );
  }
}

class _DeleteRequest extends StatefulWidget {
  const _DeleteRequest();

  @override
  State<_DeleteRequest> createState() => _DeleteRequestState();
}

class _DeleteRequestState extends State<_DeleteRequest> {
  bool _sent = false;
  bool _busy = false;

  Future<void> _ask() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => FqDialog(
        icon: Icons.warning_amber_rounded,
        tone: Tone.warn,
        title: 'Request account deletion?',
        primaryLabel: 'Send request',
        onPrimary: () => Navigator.pop(ctx, true),
        children: [
          const Text('Your gym decides whether to delete your account. Even if they do, they keep financial records such as payments, as the law requires.'),
          const SizedBox(height: Gap.m),
          TextField(controller: reason, maxLength: 300, maxLines: 2, decoration: const InputDecoration(labelText: 'Reason (optional)')),
        ],
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await api.request('POST', '/account/deletion-request', body: {if (text.isNotEmpty) 'reason': text});
      if (mounted) setState(() => _sent = true);
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sent) {
      return const NavRow(icon: Icons.mark_email_read_outlined, tone: Tone.good, title: 'Deletion request sent', subtitle: 'Your gym will be in touch.', chevron: false, onTap: null);
    }
    return NavRow(
      icon: Icons.delete_outline_rounded,
      title: 'Request account deletion',
      subtitle: 'Ask your gym to delete your account',
      busy: _busy,
      onTap: _busy ? null : _ask,
    );
  }
}
