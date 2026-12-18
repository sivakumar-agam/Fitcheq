import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'glass.dart';

/// Loads data, shows a spinner, an error with Retry, and supports pull-to-refresh.
class LoadView<T> extends StatefulWidget {
  const LoadView({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T> extends State<LoadView<T>> {
  T? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final d = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_data != null) {
      return RefreshIndicator(onRefresh: _reload, child: widget.builder(context, _data as T, _reload));
    }
    if (_loading) return const Center(child: CircularProgressIndicator(color: FQ.gold));
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_error ?? 'Something went wrong.', textAlign: TextAlign.center),
            const SizedBox(height: 14),
            GoldButton(
              label: 'Try again',
              onPressed: () {
                setState(() => _loading = true);
                _reload();
              },
            ),
          ]),
        ),
      ),
    );
  }
}

/// A screen title that sits on the glow, with an optional subtitle.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          if (subtitle != null) Text(subtitle!, style: TextStyle(color: Theme.of(context).hintColor)),
        ]),
      );
}

/// A two-state tick button, e.g. Had / Skipped. Tapping the active one clears it.
class MarkButton extends StatelessWidget {
  const MarkButton({super.key, required this.label, required this.active, required this.positive, required this.onTap});
  final String label;
  final bool active;
  final bool positive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = positive ? const Color(0xFF2E9E50) : const Color(0xFFC7382F);
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: active ? color.withValues(alpha: 0.18) : Colors.transparent,
            border: Border.all(color: active ? color : Theme.of(context).dividerColor),
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: active ? color : null))),
        ),
      ),
    );
  }
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
