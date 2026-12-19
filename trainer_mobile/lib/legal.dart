import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'art.dart';
import 'glass.dart';
import 'motion.dart';
import 'widgets.dart';

String _updated(Map<String, dynamic> d) {
  final v = d['version'];
  final on = DateTime.tryParse('${d['updatedOn'] ?? ''}');
  return [
    if (v != null && '$v'.isNotEmpty) 'Version $v',
    if (on != null) 'Updated ${prettyDate(isoDate(on))}',
  ].join(' · ');
}

IconData _iconFor(String slug) {
  final s = slug.toLowerCase();
  if (s.contains('privacy')) return Icons.lock_outline;
  if (s.contains('term')) return Icons.gavel_outlined;
  if (s.contains('data') || s.contains('retention') || s.contains('deletion')) return Icons.storage_outlined;
  if (s.contains('cookie')) return Icons.cookie_outlined;
  if (s.contains('refund') || s.contains('payment')) return Icons.receipt_long_outlined;
  return Icons.description_outlined;
}

List<Map<String, dynamic>> _docs(dynamic raw) => (raw as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

/// Terms, privacy policy and data policies. Public: works signed in or out.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LegalScreen()));

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: const Text('Terms and policies')),
      body: SafeArea(
        child: LoadView<List<Map<String, dynamic>>>(
          remembered: () {
            final c = api.cached('/public/legal');
            return c == null ? null : _docs(c);
          },
          load: () async => _docs(await api.request('GET', '/public/legal')),
          builder: (context, docs, reload) => ListView(padding: pagePadding(context, top: 4, bottom: 32), children: [
            FadeSlideIn(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: const PhotoCard(
                  padding: EdgeInsets.fromLTRB(18, 34, 18, 18),
                  child: SizedBox(width: double.infinity, child: Text('The rules for using Fitcheq and how your data is handled.', style: TextStyle(color: FQ.muted))),
                ),
              ),
            ),
            if (docs.isEmpty)
              const FadeSlideIn(index: 1, child: GlassCard(child: EmptyState(shape: ArtShape.clipboard, message: 'No documents have been published yet.'))),
            for (final (i, d) in docs.indexed)
              FadeSlideIn(
                key: ValueKey(d['slug']),
                index: i + 1,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Pressable(
                    child: GlassCard(
                      padding: EdgeInsets.zero,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LegalDocScreen(slug: '${d['slug']}', title: '${d['title']}'))),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 64),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                            child: Row(children: [
                              ExcludeSemantics(child: Icon(_iconFor('${d['slug']}'), color: FQ.goldInk(context))),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text('${d['title']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                  if (_updated(d).isNotEmpty) Text(_updated(d), style: TextStyle(color: hint, fontSize: 13)),
                                ]),
                              ),
                              Icon(Icons.chevron_right, color: hint),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// One document: an optional note, then headed sections.
class LegalDocScreen extends StatelessWidget {
  const LegalDocScreen({super.key, required this.slug, required this.title});
  final String slug;
  final String title;

  @override
  Widget build(BuildContext context) {
    final hint = Theme.of(context).hintColor;
    final path = '/public/legal/${Uri.encodeComponent(slug)}';
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text(title)),
      body: SafeArea(
        child: LoadView<Map<String, dynamic>>(
          remembered: () {
            final c = api.cached(path);
            return c == null ? null : Map<String, dynamic>.from(c as Map);
          },
          load: () async => Map<String, dynamic>.from(await api.request('GET', path) as Map),
          builder: (context, d, reload) {
            final sections = (d['sections'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
            final note = (d['note'] as String?)?.trim() ?? '';
            return ListView(padding: pagePadding(context, top: 4, bottom: 32), children: [
              FadeSlideIn(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Semantics(header: true, child: Text('${d['title'] ?? title}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2))),
                    if (_updated(d).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_updated(d), style: TextStyle(color: hint))),
                  ]),
                ),
              ),
              if (note.isNotEmpty)
                FadeSlideIn(
                  index: 1,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        ExcludeSemantics(child: Icon(Icons.info_outline, size: 20, color: FQ.goldInk(context))),
                        const SizedBox(width: 10),
                        Expanded(child: Text(note, style: const TextStyle(fontSize: 13, height: 1.4))),
                      ]),
                    ),
                  ),
                ),
              if (sections.isEmpty) const FadeSlideIn(index: 2, child: GlassCard(child: EmptyState(shape: ArtShape.clipboard, message: 'This document has no text yet.'))),
              if (sections.isNotEmpty)
                FadeSlideIn(
                  index: 2,
                  child: GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final (i, s) in sections.indexed) ...[
                        if (i > 0) const Divider(height: 28),
                        if ('${s['heading'] ?? ''}'.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Semantics(header: true, child: Text('${s['heading']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                          ),
                        Text('${s['body'] ?? ''}', style: const TextStyle(height: 1.5)),
                      ],
                    ]),
                  ),
                ),
            ]);
          },
        ),
      ),
    );
  }
}
