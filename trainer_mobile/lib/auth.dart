import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';
import 'legal.dart';
import 'motion.dart';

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
    const hint = FQ.muted;
    final Widget step;
    if (choices != null) {
      step = Column(key: const ValueKey('gym'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final c in choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Pressable(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), padding: const EdgeInsets.symmetric(horizontal: 14)),
                onPressed: _busy ? null : () => _verify(tenantId: c['tenantId'] as String),
                child: Row(children: [
                  Icon(Icons.storefront_outlined, size: 20, color: FQ.goldInk(context)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(c['gymName'] as String, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Icon(Icons.chevron_right, size: 20, color: hint),
                ]),
              ),
            ),
          ),
        if (_error != null) _ErrorText(_error!),
        const SizedBox(height: 4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(onPressed: _busy ? null : () => setState(() => _choices = null), icon: const Icon(Icons.arrow_back, size: 18), label: const Text('Back')),
        ),
      ]);
    } else if (!_codeSent) {
      step = Column(key: const ValueKey('phone'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          onSubmitted: (_) => _send(),
          decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91  ', prefixIcon: Icon(Icons.phone_iphone)),
        ),
        if (_error != null) _ErrorText(_error!),
        const SizedBox(height: 20),
        GoldButton(label: 'Send code', busy: _busy, onPressed: _send),
        const _LegalLine(),
        Text('Your gym must have added this number as a trainer. We will text you a code, no password needed.', style: TextStyle(color: hint, fontSize: 13)),
      ]);
    } else {
      step = Column(key: const ValueKey('code'), mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
        if (_error != null) _ErrorText(_error!),
        const SizedBox(height: 20),
        GoldButton(label: 'Sign in', busy: _busy, onPressed: _verify),
        const _LegalLine(),
        Wrap(alignment: WrapAlignment.spaceBetween, children: [
          TextButton.icon(
            onPressed: _busy || _wait > 0 ? null : _send,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(_wait > 0 ? 'New code in $_wait s' : 'Send a new code'),
          ),
          TextButton.icon(
            onPressed: _busy ? null : () => setState(() {
              _codeSent = false;
              _error = null;
            }),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Change number'),
          ),
        ]),
      ]);
    }
    // The sign-in card sits on the gym photo, so it is always dark.
    return Theme(
      data: fitcheqTheme(Brightness.dark),
      child: Scaffold(
        backgroundColor: FQ.canvas,
        body: PhotoBackdrop(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: FadeSlideIn(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xF2151414),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: const Color(0xFF736243)),
                        boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 90, offset: Offset(0, 30))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Stack(children: [
                          Positioned(top: 0, left: 48, right: 48, height: 1, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, FQ.gold, Colors.transparent])))),
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF8D966), Color(0xFFCC9B1F)]),
                                    boxShadow: [BoxShadow(color: FQ.gold.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 5))],
                                  ),
                                  child: const ExcludeSemantics(child: Icon(Icons.fitness_center, color: Color(0xFF171104), size: 24)),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    const Text('Fitcheq', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.15)),
                                    Text('TRAINER', style: TextStyle(fontSize: 11, letterSpacing: 3, fontWeight: FontWeight.w700, color: FQ.goldInk(context))),
                                  ]),
                                ),
                              ]),
                              const SizedBox(height: 18),
                              const Divider(height: 1),
                              const SizedBox(height: 20),
                              Text('Welcome back', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: FQ.ink, height: 1.2), textAlign: TextAlign.center),
                              const SizedBox(height: 6),
                              Text(choices != null ? 'Which gym?' : _codeSent ? 'Enter the code we texted to ${_phone.text.trim()}' : 'Sign in with your mobile number', style: const TextStyle(color: FQ.muted), textAlign: TextAlign.center),
                              const SizedBox(height: 22),
                              SwapSwitcher(child: step),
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
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(message, style: const TextStyle(color: Color(0xFFC7382F)), semanticsLabel: 'Error: $message'),
      );
}

/// "By continuing you agree to..." under the sign-in button. Opens the legal
/// documents, which need no sign-in.
class _LegalLine extends StatelessWidget {
  const _LegalLine();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: TextButton(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48), padding: const EdgeInsets.symmetric(horizontal: 4), foregroundColor: Theme.of(context).hintColor),
          onPressed: () => LegalScreen.open(context),
          child: Text.rich(
            TextSpan(text: 'By continuing you agree to the ', children: [
              TextSpan(text: 'Terms and Privacy Policy', style: TextStyle(color: FQ.goldInk(context), fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
            ]),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
          ),
        ),
      );
}
