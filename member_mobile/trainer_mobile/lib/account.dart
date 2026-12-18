import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'widgets.dart';

/// Membership, fees and sign out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  static const _feeText = {'paid': 'Paid up', 'due_soon': 'Due soon', 'overdue': 'Overdue'};

  @override
  Widget build(BuildContext context) {
    return LoadView<Map<String, dynamic>>(
      load: () async => Map<String, dynamic>.from(await api.request('GET', '/me/profile') as Map),
      builder: (context, p, reload) {
        final plan = p['feePlan'] as Map?;
        final payments = (p['payments'] as List? ?? []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
        return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          ScreenTitle(p['name'] as String, subtitle: api.gymName),
          GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Row('Trainer', (p['trainer'] as Map?)?['name'] as String? ?? 'Not assigned yet'),
              _Row('Goal', (p['goal'] as String?)?.isNotEmpty == true ? p['goal'] as String : '–'),
              _Row('Membership', _feeText[p['fee']] ?? '–'),
              _Row('Paid until', p['paidUntil'] == null ? 'Not paid yet' : prettyDate(p['paidUntil'] as String)),
              if (plan != null) _Row('Plan', '${plan['name']} · ${rupees(plan['pricePaise'] as num)}'),
            ]),
          ),
          if (payments.isNotEmpty) ...[
            const SizedBox(height: 14),
            GlassCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Payments', style: TextStyle(fontWeight: FontWeight.w700)),
                for (final x in payments.take(8))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(prettyDate(x['paidOn'] as String)), Text(rupees(x['amountPaise'] as num), style: const TextStyle(fontWeight: FontWeight.w700))]),
                  ),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)), onPressed: api.signOut, child: const Text('Sign out')),
        ]);
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 110, child: Text(label, style: TextStyle(color: Theme.of(context).hintColor))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
