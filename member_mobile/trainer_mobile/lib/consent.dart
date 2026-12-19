import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'glass.dart';
import 'home.dart';
import 'legal.dart';
import 'motion.dart';
import 'widgets.dart';

/// Blocks the app until the member has accepted the privacy notice.
class ConsentGate extends StatefulWidget {
  const ConsentGate({super.key});

  @override
  State<ConsentGate> createState() => _ConsentGateState();
}

class _ConsentGateState extends State<ConsentGate> {
  late Future<Map<String, dynamic>> _future = _load();
  bool _accepted = false;

  Future<Map<String, dynamic>> _load() async {
    final p = Map<String, dynamic>.from(await api.request('GET', '/me/profile') as Map);
    if (p['consentAt'] != null) return {'accepted': true};
    final n = Map<String, dynamic>.from(await api.request('GET', '/privacy-notice') as Map);
    return {'accepted': false, ...n};
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted) return HomeShell(key: ValueKey(api.me?['id']));
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return const SplashView();
        if (snap.hasError) {
          final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Something went wrong. Please try again.';
          return Scaffold(
            body: SafeArea(
              child: ErrorState(message: msg, onRetry: () => setState(() => _future = _load()), secondaryLabel: 'Sign out', onSecondary: api.signOut),
            ),
          );
        }
        final d = snap.data!;
        if (d['accepted'] == true) return HomeShell(key: ValueKey(api.me?['id']));
        return ConsentView(title: d['title'] as String? ?? 'Privacy notice', text: d['text'] as String? ?? '', version: d['version'], onAccepted: () => setState(() => _accepted = true));
      },
    );
  }
}

/// The notice itself, with "I agree" and "Sign out".
class ConsentView extends StatefulWidget {
  const ConsentView({super.key, required this.title, required this.text, required this.version, required this.onAccepted, this.onSignOut});
  final String title;
  final String text;
  final Object? version;
  final VoidCallback onAccepted;
  final VoidCallback? onSignOut;

  @override
  State<ConsentView> createState() => _ConsentViewState();
}

class _ConsentViewState extends State<ConsentView> {
  bool _busy = false;
  String? _error;

  Future<void> _agree() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await api.request('POST', '/me/consent', body: {'version': widget.version});
      widget.onAccepted();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Gap.maxContent),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.s),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                FadeSlideIn(
                  child: Row(children: [
                    Expanded(child: ScreenTitle(widget.title, subtitle: 'Please read and accept to continue')),
                    const HeroArt(size: 64, shape: ArtShape.pulse),
                  ]),
                ),
                Expanded(
                  child: FadeSlideIn(
                    index: 1,
                    child: GlassCard(
                      child: Scrollbar(
                        child: SingleChildScrollView(
                          primary: true,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              ExcludeSemantics(child: Icon(Icons.privacy_tip_outlined, size: 20, color: FQ.goldInk(context))),
                              const SizedBox(width: Gap.s),
                              Expanded(child: Text(widget.version == null ? 'Privacy notice' : 'Privacy notice · version ${widget.version}', style: FQText.caption.copyWith(color: muted))),
                            ]),
                            const SizedBox(height: Gap.m),
                            Text(widget.text, style: FQText.body.copyWith(height: 1.45)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_error != null) ErrorText(_error!),
                const SizedBox(height: Gap.m),
                FadeSlideIn(index: 2, child: GoldButton(label: 'I agree', busy: _busy, onPressed: _busy ? null : _agree)),
                FadeSlideIn(
                  index: 3,
                  child: Wrap(alignment: WrapAlignment.spaceBetween, children: [
                    const LegalLine(text: 'Read all terms and policies'),
                    TextButton(onPressed: widget.onSignOut ?? api.signOut, child: const Text('Sign out')),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
