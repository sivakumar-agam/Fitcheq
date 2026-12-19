import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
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
    final hint = Theme.of(context).hintColor;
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const FadeSlideIn(child: HeroArt(size: 148, shape: ArtShape.stopwatch)),
                const SizedBox(height: 12),
                FadeSlideIn(
                  index: 2,
                  child: GlassCard(
                    padding: const EdgeInsets.all(26),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Text('Fitcheq', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('TRAINER', style: TextStyle(fontSize: 11, letterSpacing: 3, fontWeight: FontWeight.w700, color: FQ.goldInk(context))),
                      const SizedBox(height: 8),
                      Text(choices != null ? 'Which gym?' : _codeSent ? 'Enter the code we texted to ${_phone.text.trim()}' : 'Sign in with your mobile number', style: TextStyle(color: hint)),
                      const SizedBox(height: 22),
                      SwapSwitcher(child: step),
                    ]),
                  ),
                ),
              ]),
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
