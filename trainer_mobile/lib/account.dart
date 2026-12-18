import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'widgets.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
      ScreenTitle(api.me?['name'] as String? ?? 'Me', subtitle: api.gymName),
      GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Mobile number', style: TextStyle(color: hint, fontSize: 13)),
          Text(api.me?['phone'] as String? ?? '–', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Text('Role', style: TextStyle(color: hint, fontSize: 13)),
          const Text('Trainer', style: TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
      const SizedBox(height: 20),
      OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)), onPressed: api.signOut, child: const Text('Sign out')),
    ]);
  }
}
