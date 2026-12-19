import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'defaults.dart';
import 'glass.dart';
import 'widgets.dart';

/// Opens "Terms and policies". Works signed in or out: the documents are public.
void openLegal(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LegalScreen()));
}

String _versionLine(Map<String, dynamic> d) {
  final v = d['version'];
  final on = d['updatedOn'];
  String? date;
  if (on is String && on.isNotEmpty) {
    final parsed = DateTime.tryParse(on);
    date = parsed == null ? on : prettyDate(isoDate(parsed));
  }
  return [if (v != null && '$v'.isNotEmpty) 'Version $v', if (date != null) 'Updated $date'].join(' · ');
}

List<Map<String, dynamic>> _docs(dynamic v) => [
      for (final x in v as List)
        if (x is Map && x['slug'] != null) Map<String, dynamic>.from(x),
    ];

/// The list of legal documents, from GET /public/legal.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: LoadView<List<Map<String, dynamic>>>(
          remembered: () {
            final c = api.cached('/public/legal');
            return c == null ? null : _docs(c);
          },
          load: () async => _docs(await api.get('/public/legal')),
          builder: (context, docs, reload) => PageList(children: [
            const ScreenTitle('Terms and policies', subtitle: 'How Fitcheq works and how your information is handled'),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (docs.isEmpty) const Padding(padding: EdgeInsets.only(bottom: Gap.m), child: QuietLine(Icons.description_outlined, noLegalDocs)),
                for (var i = 0; i < docs.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  NavRow(
                    icon: Icons.description_outlined,
                    title: docs[i]['title'] as String? ?? 'Document',
                    subtitle: _versionLine(docs[i]),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => LegalDocScreen(slug: '${docs[i]['slug']}', title: docs[i]['title'] as String? ?? 'Document'),
                    )),
                  ),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// One document, from GET /public/legal/:slug.
class LegalDocScreen extends StatelessWidget {
  const LegalDocScreen({super.key, required this.slug, required this.title});
  final String slug;
  final String title;

  String get _path => '/public/legal/${Uri.encodeComponent(slug)}';

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).hintColor;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: LoadView<Map<String, dynamic>>(
          remembered: () {
            final c = api.cached(_path);
            return c is Map ? Map<String, dynamic>.from(c) : null;
          },
          load: () async => Map<String, dynamic>.from(await api.get(_path) as Map),
          builder: (context, d, reload) {
            final sections = [
              for (final s in d['sections'] as List? ?? const [])
                if (s is Map) s,
            ];
            final note = d['note'] as String? ?? '';
            return PageList(children: [
              ScreenTitle(d['title'] as String? ?? title, subtitle: _versionLine(d)),
              if (note.isNotEmpty) ...[
                GlassCard(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ExcludeSemantics(child: Icon(Icons.info_outline_rounded, size: 20, color: FQ.goldInk(context))),
                    const SizedBox(width: Gap.m),
                    Expanded(child: Text(note, style: FQText.body.copyWith(color: muted))),
                  ]),
                ),
                cardGap,
              ],
              GlassCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (sections.isEmpty) Text('This document has no content yet.', style: FQText.body.copyWith(color: muted)),
                  for (var i = 0; i < sections.length; i++) ...[
                    if (i > 0) const SizedBox(height: Gap.l),
                    if ('${sections[i]['heading'] ?? ''}'.isNotEmpty) ...[
                      Semantics(header: true, child: Text('${sections[i]['heading']}', style: FQText.heading)),
                      const SizedBox(height: Gap.xs),
                    ],
                    Text('${sections[i]['body'] ?? ''}', style: FQText.body.copyWith(height: 1.45)),
                  ],
                ]),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

/// "By continuing you agree to the Terms and Privacy Policy", as one 48 px link.
class LegalLine extends StatelessWidget {
  const LegalLine({super.key, this.text = 'By continuing you agree to the Terms and Privacy Policy'});
  final String text;

  @override
  Widget build(BuildContext context) => TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).hintColor,
          padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: Gap.s),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400, fontFamily: 'Inter', decoration: TextDecoration.underline),
        ),
        onPressed: () => openLegal(context),
        child: Text(text, textAlign: TextAlign.center),
      );
}
