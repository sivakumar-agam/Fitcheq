import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'auth.dart';
import 'glass.dart';
import 'home.dart';

void main() {
  runApp(const FitcheqApp());
  api.restore();
}

class FitcheqApp extends StatelessWidget {
  const FitcheqApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fitcheq Trainer',
      debugShowCheckedModeBanner: false,
      theme: fitcheqTheme(Brightness.light),
      darkTheme: fitcheqTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      builder: (context, child) => GlassBackground(child: child ?? const SizedBox.shrink()),
      home: ListenableBuilder(
        listenable: api,
        builder: (context, _) {
          if (!api.ready) return const Scaffold(body: Center(child: CircularProgressIndicator(color: FQ.gold)));
          return api.signedIn ? HomeShell(key: ValueKey(api.me?['id'])) : const SignInScreen();
        },
      ),
    );
  }
}
