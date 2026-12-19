import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'legal.dart';
import 'motion.dart';
import 'widgets.dart';

/// Sign in with a one-time code texted to the member's mobile number. No password.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;
  bool _codeSent = false;
  String? _error;
  int _wait = 0;
  Timer? _timer;
  List<Map<String, dynamic>>? _choices;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startWait() {
    _timer?.cancel();
    setState(() => _wait = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _wait <= 1) {
        t.cancel();
        if (mounted) setState(() => _wait = 0);
      } else {
        setState(() => _wait--);
      }
    });
  }

  Future<void> _guard(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      setState(() => _error = 'Enter your 10-digit mobile number.');
      return Future.value();
    }
    return _guard(() async {
      await api.requestOtp(_phone.text);
      if (!mounted) return;
      _code.clear();
      setState(() => _codeSent = true);
      _startWait();
    });
  }

  Future<void> _verify({String? tenantId}) {
    if (_code.text.trim().length != 6) {
      setState(() => _error = 'Enter the 6-digit code.');
      return Future.value();
    }
    return _guard(() async {
      final choices = await api.verifyOtp(_phone.text, _code.text, tenantId: tenantId);
      if (mounted && choices != null) setState(() => _choices = choices);
    });
  }

  @override
  Widget build(BuildContext context) {
    final choices = _choices;
    final hint = Theme.of(context).hintColor;
    final stepKey = choices != null ? 'gym' : (_codeSent ? 'code' : 'phone');
    final duration = motionDuration(context, const Duration(milliseconds: 280));

    final List<Widget> step;
    if (choices != null) {
      step = [
        Text('Which gym are you signing in to?', style: FQText.body.copyWith(color: hint)),
        const SizedBox(height: Gap.m),
        for (final c in choices)
          NavRow(
            icon: Icons.storefront_outlined,
            title: c['gymName'] as String? ?? 'Gym',
            onTap: _busy ? null : () => _verify(tenantId: c['tenantId'] as String),
          ),
        if (_busy) const Padding(padding: EdgeInsets.only(top: Gap.s), child: RefreshLine()),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: Gap.s),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: _busy ? null : () => setState(() => _choices = null),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
        ),
      ];
    } else if (!_codeSent) {
      step = [
        Text('Sign in with your mobile number', style: FQText.body.copyWith(color: hint)),
        const SizedBox(height: Gap.xs),
        Text('Use the number your gym has for you. We text you a code, no password needed.', style: FQText.label.copyWith(color: hint, fontWeight: FontWeight.w400, height: 1.35)),
        const SizedBox(height: Gap.l),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')), LengthLimitingTextInputFormatter(16)],
          onSubmitted: (_) => _send(),
          decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91  ', prefixIcon: Icon(Icons.phone_iphone_rounded)),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: Gap.l),
        GoldButton(label: 'Send code', busy: _busy, onPressed: _send),
        const SizedBox(height: Gap.xs),
        const LegalLine(),
      ];
    } else {
      step = [
        Text('Enter the code we texted to ${_phone.text.trim()}', style: FQText.body.copyWith(color: hint)),
        const SizedBox(height: Gap.l),
        TextField(
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, letterSpacing: 8, fontWeight: FontWeight.w700),
          onChanged: (v) {
            if (v.length == 6 && !_busy) _verify();
          },
          decoration: const InputDecoration(labelText: '6-digit code'),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: Gap.l),
        GoldButton(label: 'Sign in', busy: _busy, onPressed: _verify),
        const SizedBox(height: Gap.xs),
        Wrap(alignment: WrapAlignment.spaceBetween, children: [
          TextButton(onPressed: _busy || _wait > 0 ? null : _send, child: Text(_wait > 0 ? 'Send a new code in $_wait s' : 'Send a new code')),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                      _codeSent = false;
                      _error = null;
                    }),
            child: const Text('Use a different number'),
          ),
        ]),
        const LegalLine(),
      ];
    }

    // The card always uses the dark theme: it sits on the gym photo.
    final dark = fitcheqTheme(Brightness.dark);
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        const PhotoBackdrop(),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Theme(
                  data: dark,
                  child: FadeSlideIn(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: const Color(0xFF736243)),
                        color: const Color(0xF2151414),
                        boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 90, offset: Offset(0, 30))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Stack(children: [
                          Positioned(
                            top: 0,
                            left: 40,
                            right: 40,
                            height: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(gradient: LinearGradient(colors: [FQ.gold.withValues(alpha: 0), FQ.gold, FQ.gold.withValues(alpha: 0)])),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              const _BrandRow(),
                              const SizedBox(height: Gap.l),
                              Semantics(header: true, child: Text('MEMBER ACCESS', style: FQText.caption.copyWith(color: FQ.gold, fontWeight: FontWeight.w700, letterSpacing: 1.6))),
                              const SizedBox(height: 2),
                              Text('Welcome back', style: FQText.display.copyWith(color: FQ.ink, letterSpacing: -0.5)),
                              const SizedBox(height: Gap.m),
                              // Phone, code and gym steps slide over one another; the card resizes with them.
                              AnimatedSize(
                                duration: duration,
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: AnimatedSwitcher(
                                  duration: duration,
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeIn,
                                  layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                                  transitionBuilder: (child, animation) => FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero).animate(animation), child: child),
                                  ),
                                  child: Column(
                                    key: ValueKey(stepKey),
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: step,
                                  ),
                                ),
                              ),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// The gold logo tile with the wordmark, as on the console login.
class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(bottom: Gap.l),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: FQ.edge))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          ExcludeSemantics(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF8D966), Color(0xFFCC9B1F)]),
                boxShadow: [BoxShadow(color: FQ.gold.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 5))],
              ),
              child: const Icon(Icons.fitness_center_rounded, size: 24, color: Color(0xFF171104)),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(children: [const TextSpan(text: 'fitcheq'), TextSpan(text: '.', style: TextStyle(color: FQ.gold))]),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.15, color: FQ.ink, letterSpacing: -0.4),
                ),
              ),
              Text('Member app', style: FQText.label.copyWith(color: FQ.muted, fontWeight: FontWeight.w500)),
            ]),
          ),
        ]),
      );
}
