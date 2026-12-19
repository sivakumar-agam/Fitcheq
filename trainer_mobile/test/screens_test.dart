import 'dart:async';
import 'dart:convert';

import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trainer_mobile/api.dart';
import 'package:trainer_mobile/auth.dart';
import 'package:trainer_mobile/client_detail.dart';
import 'package:trainer_mobile/clients.dart';
import 'package:trainer_mobile/glass.dart';
import 'package:trainer_mobile/home.dart';
import 'package:trainer_mobile/legal.dart';
import 'package:trainer_mobile/widgets.dart';

/// Every request the screens made, as "METHOD /path", in order.
final List<String> _hits = [];

/// Paths that answer with an error while they are in this set.
final Set<String> _failing = {};

/// When set, GETs wait for it before answering (to look at the screen mid-refresh).
Completer<void>? _gate;

int _count(String hit) => _hits.where((h) => h == hit).length;

/// Canned answers for every call the signed-in screens make. Nothing leaves the test.
Future<http.Response> _answer(http.Request r, {required bool empty}) async {
  final p = r.url.path.replaceFirst('/v1', '');
  _hits.add('${r.method} $p');
  if (r.method == 'GET' && _gate != null) await _gate!.future;
  if (_failing.contains(p)) return http.Response(jsonEncode({'message': 'The server is having a moment.'}), 500);
  if (r.method != 'GET') return http.Response('{}', 200, headers: {'content-type': 'application/json'});
  final today = isoToday();
  Object body;
  if (p == '/coaching/today') {
    body = {
      'counts': {'on_track': 4, 'needs_attention': 2, 'at_risk': 1, 'away': 1, 'getting_started': 3},
      'away': empty ? [] : [{'id': 'm1', 'name': 'Asha Rao', 'phone': '+919999999999', 'daysAway': 5}],
      'missingPlans': empty ? [] : [{'id': 'm2', 'name': 'Vikram Shah', 'phone': '+918888888888'}],
      'came': [],
    };
  } else if (p == '/coaching/trainers') {
    body = {
      'trainers': empty ? [] : [{'score': 72, 'clients': 11, 'awayClients': 1, 'components': {'plansReady': 80, 'awayReminded': 50, 'workoutsDone': 75, 'mealsHad': 66}}],
    };
  } else if (p == '/coaching/clients') {
    body = {
      'clients': empty
          ? []
          : [
              {'id': 'm1', 'name': 'Asha Rao', 'phone': '+919999999999', 'status': 'away', 'workoutPercent': 20, 'mealPercent': null, 'daysAway': 5},
              {'id': 'm2', 'name': 'Vikram Shah', 'phone': '+918888888888', 'status': 'needs_attention', 'workoutPercent': 85, 'mealPercent': 60, 'daysAway': 0},
              {'id': 'm3', 'name': 'Bartholomew Venkataraghavan', 'phone': '+917777700000', 'status': 'at_risk', 'workoutPercent': 10, 'mealPercent': 30, 'daysAway': 4},
            ],
    };
  } else if (p == '/library') {
    body = {
      'workouts': empty ? [] : [{'id': 'w1', 'name': 'Push day', 'details': 'Bench 4x8'}],
      'dietTemplates': empty ? [] : [{'id': 't1', 'name': 'Lean veg', 'dietType': 'veg', 'meals': [{'slot': 1, 'description': 'Oats'}]}],
    };
  } else if (p == '/members/m1') {
    body = {
      'phone': '+919999999999', 'goal': 'Lose fat', 'dietType': 'veg', 'heightCm': 165, 'currentWeightKg': 70, 'bmi': 25.7, 'idealWeightKg': 62, 'targetWeightKg': 65,
      'healthyRangeKg': [50, 68],
      'weights': [{'onDate': today, 'weightKg': 70}, {'onDate': isoAdd(today, -7), 'weightKg': 71.5}, {'onDate': isoAdd(today, -14), 'weightKg': 73}],
    };
  } else if (p == '/members/m1/plan') {
    final from = r.url.queryParameters['from']!, to = r.url.queryParameters['to']!;
    body = {
      'days': [
        for (var d = from; d.compareTo(to) <= 0; d = isoAdd(d, 1))
          {
            'date': d,
            'meals': d == today ? [{'slot': 1, 'description': 'Oats', 'calories': 300, 'proteinG': 12, 'status': 'had'}] : [],
            'workout': d == today ? {'title': 'Push day', 'details': 'Bench 4x8', 'status': 'done'} : null,
          },
      ],
    };
  } else if (p == '/gym') {
    body = {'name': 'Iron Yard', 'city': 'Pune', 'phone': '+912000000000', 'address': '12 MG Road', 'openNow': {'open': true, 'label': 'Open now'}, 'hoursSet': false};
  } else if (p == '/facilities') {
    body = [{'name': 'Steam room', 'notes': 'Ground floor', 'status': 'under_repair'}];
  } else if (p == '/posts') {
    body = [];
  } else if (p == '/public/legal') {
    body = [
      {'slug': 'terms', 'title': 'Terms and Conditions', 'version': '1.0', 'updatedOn': '2026-12-01'},
      {'slug': 'privacy', 'title': 'Privacy Policy', 'version': '1.2', 'updatedOn': '2026-12-01'},
    ];
  } else if (p == '/public/legal/privacy') {
    body = {
      'slug': 'privacy', 'title': 'Privacy Policy', 'version': '1.2', 'updatedOn': '2026-12-01',
      'note': 'A generic template. Have it reviewed before relying on it.',
      'sections': [
        {'heading': 'What we collect', 'body': 'Your name, mobile number and the plans and marks recorded for you.'},
        {'heading': 'Your choices', 'body': 'You can ask your gym to delete your account at any time.'},
      ],
    };
  } else {
    return http.Response(jsonEncode({'message': 'Unexpected $p'}), 404);
  }
  return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
}

const _phone = Size(360, 740);
const _small = Size(320, 640);
const _tablet = Size(800, 1280);

Future<void> _run(
  WidgetTester tester,
  Widget home,
  Future<void> Function() body, {
  bool empty = false,
  Brightness brightness = Brightness.dark,
  bool reduce = false,
  Size size = _phone,
  bool signedIn = true,
  Set<String> failing = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _hits.clear();
  _failing
    ..clear()
    ..addAll(failing);
  _gate = null;
  api.clearCache();
  api.me = signedIn ? {'id': 't1', 'name': 'Ravi Kumar', 'phone': '+917777777777', 'role': 'trainer'} : null;
  api.gymName = signedIn ? 'Iron Yard' : '';
  addTearDown(() {
    api.me = null;
    api.clearCache();
  });
  await http.runWithClient(() async {
    await tester.pumpWidget(MaterialApp(
      theme: fitcheqTheme(brightness),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduce), child: GlassBackground(child: child!)),
      home: home,
    ));
    await body();
  }, () => MockClient((r) => _answer(r, empty: empty)));
}

/// Fails with the full layout report (which widget, which file) when a frame threw.
void _ok(WidgetTester tester) {
  final e = tester.takeException();
  if (e == null) return;
  final where = [
    for (final r in tester.allRenderObjects)
      if (r is RenderFlex && r.toStringShort().contains('OVERFLOWING')) '${r.size} ${(r.debugCreator as DebugCreator?)?.element.debugGetCreatorChain(8)}',
  ];
  fail('$e\n${where.join('\n')}');
}

/// Scrolls the visible vertical list by [dy] in steps and fails on any layout error on the way.
Future<void> _sweep(WidgetTester tester, Finder list, {double dy = -2400}) async {
  for (var moved = 0.0; moved.abs() < dy.abs(); moved += dy.sign * 300) {
    await tester.drag(list, Offset(0, dy.sign * 300), warnIfMissed: false);
    await tester.pumpAndSettle();
    _ok(tester);
  }
}

Finder get _pageList => find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.vertical).hitTestable().first;

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('home shell: tabs load on first visit, animate and settle (${brightness.name})', (tester) async {
      await _run(tester, const HomeShell(), brightness: brightness, () async {
        await tester.pump(); // skeletons while the canned answers arrive
        await tester.pumpAndSettle();
        expect(find.text('Hi Ravi'), findsOneWidget);
        // The most urgent list comes straight after the greeting, with a Remind on every row.
        expect(find.text('Follow up today'), findsOneWidget);
        expect(find.text('Asha Rao'), findsOneWidget);
        expect(find.widgetWithText(TonalButton, 'Remind'), findsOneWidget);
        expect(tester.getTopLeft(find.text('Follow up today')).dy, lessThan(tester.getTopLeft(find.text('Needs a plan')).dy));
        // Only the visible tab has asked for anything.
        expect(_hits, isNot(contains('GET /coaching/clients')));
        expect(_hits, isNot(contains('GET /library')));

        await tester.scrollUntilVisible(find.text('72'), 300, scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        expect(find.text('72'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.groups_outlined).last);
        await tester.pumpAndSettle();
        expect(_count('GET /coaching/clients'), 1);
        expect(find.text('Vikram Shah'), findsWidgets);
        expect(find.text('Needs attention'), findsWidgets);

        await tester.tap(find.byIcon(Icons.library_books_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Push day'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();
        expect(find.text('Ravi Kumar'), findsOneWidget);
        expect(find.text('Terms and policies'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Sign out'), 200, scrollable: find.byType(Scrollable).last);
        expect(find.text('Sign out'), findsOneWidget);

        // Going back keeps the Today tab's loaded state and does not ask again.
        await tester.tap(find.byIcon(Icons.checklist_outlined));
        await tester.pumpAndSettle();
        expect(find.text('72'), findsOneWidget); // still scrolled where we left it
        expect(_count('GET /coaching/today'), 1);
        _ok(tester);
      });
    });
  }

  for (final size in [_small, _tablet]) {
    final at = '${size.width.round()}x${size.height.round()}';

    testWidgets('every tab lays out without overflow at $at', (tester) async {
      await _run(tester, const HomeShell(), size: size, () async {
        await tester.pump();
        await tester.pumpAndSettle();
        _ok(tester);
        await _sweep(tester, _pageList);

        await tester.tap(find.byIcon(Icons.groups_outlined).last);
        await tester.pumpAndSettle();
        _ok(tester);
        expect(find.text('Bartholomew Venkataraghavan'), findsOneWidget);
        await _sweep(tester, _pageList);

        await tester.tap(find.byIcon(Icons.library_books_outlined));
        await tester.pumpAndSettle();
        _ok(tester);
        await _sweep(tester, _pageList);

        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();
        _ok(tester);
        await tester.tap(find.text('Gym details'));
        await tester.pumpAndSettle();
        expect(find.text('Under repair'), findsOneWidget);
        _ok(tester);
        await _sweep(tester, _pageList);

        if (size.width > 600) {
          // Content stays in a centred column on tablets.
          final card = tester.getSize(find.byType(GlassCard).first);
          expect(card.width, lessThanOrEqualTo(maxContentWidth));
        }
      });
    });

    testWidgets('client detail lays out without overflow at $at', (tester) async {
      await _run(tester, const ClientDetailScreen(memberId: 'm1', name: 'Asha Rao'), size: size, () async {
        await tester.pump();
        await tester.pumpAndSettle();
        _ok(tester);
        // Open every meal card, then walk the whole editor.
        for (var i = 1; i < 5; i++) {
          await tester.ensureVisible(find.byKey(ValueKey('meal-$i')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ValueKey('meal-$i')));
          await tester.pumpAndSettle();
          _ok(tester);
        }
        await tester.enterText(find.widgetWithText(TextField, 'What to eat').last, 'Dal, two rotis and a bowl of curd');
        await tester.pumpAndSettle();
        expect(find.text('Save changes'), findsOneWidget);
        _ok(tester);
        await _sweep(tester, _pageList);

        // The two sheets.
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Copy this day forward'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Copy this day forward'));
        await tester.pumpAndSettle();
        expect(find.text('Copy to next 3 days'), findsOneWidget);
        _ok(tester);
        await tester.ensureVisible(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fill meals from a template'));
        await tester.pumpAndSettle();
        expect(find.text('Lean veg'), findsOneWidget);
        _ok(tester);
        await tester.ensureVisible(find.text('Cancel'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Lose fat'), findsOneWidget);
        _ok(tester);
        await _sweep(tester, _pageList);
        expect(find.text('Weight history'), findsOneWidget);
      });
    });

    testWidgets('legal list and document lay out without overflow at $at', (tester) async {
      await _run(tester, const LegalScreen(), size: size, signedIn: false, () async {
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('Terms and Conditions'), findsOneWidget);
        expect(find.text('Version 1.2 · Updated 1 Dec 2026'), findsOneWidget);
        _ok(tester);
        await tester.tap(find.text('Privacy Policy'));
        await tester.pumpAndSettle();
        expect(find.text('What we collect'), findsOneWidget);
        expect(find.text('A generic template. Have it reviewed before relying on it.'), findsOneWidget);
        _ok(tester);
      });
    });
  }

  testWidgets('sheets and dialogs fit a 320 px phone', (tester) async {
    await _run(tester, const HomeShell(), size: _small, () async {
      await tester.pumpAndSettle();
      // Remind sheet, from the first row of Today.
      await tester.tap(find.widgetWithText(TonalButton, 'Remind'));
      await tester.pumpAndSettle();
      expect(find.text('Remind Asha'), findsOneWidget);
      expect(find.text('Open WhatsApp'), findsOneWidget);
      _ok(tester);
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(_hits.where((h) => h.startsWith('POST')), isEmpty); // cancelling logs nothing

      // Library: add workout, add diet template, delete.
      await tester.tap(find.byIcon(Icons.library_books_outlined));
      await tester.pumpAndSettle();
      for (final title in ['Add workout', 'Add diet template']) {
        await tester.tap(find.widgetWithText(TonalButton, 'Add').at(title == 'Add workout' ? 0 : 1));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        _ok(tester);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Delete Push day'));
      await tester.pumpAndSettle();
      expect(find.text('Delete "Push day"?'), findsOneWidget);
      _ok(tester);
      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();

      // Me: deletion request.
      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Request account deletion'), 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Request account deletion'));
      await tester.pumpAndSettle();
      expect(find.text('Request account deletion?'), findsOneWidget);
      _ok(tester);
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(_count('POST /account/deletion-request'), 1);
      expect(find.textContaining('Request sent to your gym owner. You stay signed in'), findsOneWidget);
      _ok(tester);
    });
  });

  testWidgets('profile dialogs and the workout picker fit a 320 px phone', (tester) async {
    await _run(tester, const ClientDetailScreen(memberId: 'm1', name: 'Asha Rao'), size: _small, () async {
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Pick from library'), 200, scrollable: find.descendant(of: _pageList, matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pick from library'));
      await tester.pumpAndSettle();
      expect(find.text('Pick a workout'), findsOneWidget);
      _ok(tester);
      await tester.tap(find.text('Bench 4x8').last);
      await tester.pumpAndSettle();
      _ok(tester);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      // Leaving the plan tab does not lose the edit; the profile is simply on top.
      for (final (button, title) in [('Log weight', 'Weight today'), ('Set goals', 'Set weight goals')]) {
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        _ok(tester);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
      _ok(tester);
    });
  });

  testWidgets('empty states are illustrated and nothing animates under reduced motion', (tester) async {
    await _run(tester, const HomeShell(), empty: true, reduce: true, () async {
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Nobody has been away'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.scrollUntilVisible(find.text('No score yet. It appears once clients are assigned to you.'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('No score yet. It appears once clients are assigned to you.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.groups_outlined).last);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('No clients are assigned to you yet. Ask your gym owner.'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.library_books_outlined));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('No workouts saved yet.'), findsOneWidget);
      expect(find.textContaining('No diet templates saved yet.'), findsOneWidget);
      await tester.pumpAndSettle(); // only the navigation bar's own ink and pill are still moving
      _ok(tester);
    });
  });

  testWidgets('plan editor: collapsible meals, plan dots, save bar and saving', (tester) async {
    await _run(tester, const ClientDetailScreen(memberId: 'm1', name: 'Asha Rao'), () async {
      final today = isoToday();
      await tester.pump();
      await tester.pumpAndSettle();
      // Only the plan tab has loaded; the profile waits for its first visit.
      expect(_hits, isNot(contains('GET /members/m1')));

      // Today has a plan and its workout is done: a tick. Empty days have no dot.
      expect(find.byKey(ValueKey('day-done-$today')), findsOneWidget);
      expect(find.byKey(ValueKey('day-dot-${isoAdd(today, 1)}')), findsNothing);

      // Breakfast is planned and collapsed: summary and indicator, no field. The first empty meal is open.
      expect(find.text('Oats · 300 kcal · 12 g protein'), findsOneWidget);
      expect(find.text('Had'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(4)); // four meals marked Empty
      expect(find.widgetWithText(TextField, 'What to eat'), findsOneWidget);
      expect(find.text('Save changes').hitTestable(), findsNothing);

      // Typing shows the save bar; saving sends the same PUT as before and hides it.
      await tester.enterText(find.widgetWithText(TextField, 'What to eat'), 'Fruit bowl');
      await tester.pumpAndSettle();
      expect(find.text('Unsaved: meals'), findsOneWidget);
      expect(find.text('Unsaved'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_count('PUT /members/m1/plan/$today/meals'), 1);
      expect(_hits, isNot(contains('PUT /members/m1/plan/$today/workout')));
      expect(find.textContaining('Plan saved for'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));

      // Picking another day refills the form.
      await tester.ensureVisible(find.text(prettyDay(isoAdd(today, -6))));
      await tester.pumpAndSettle();
      await tester.tap(find.text(prettyDay(isoAdd(today, -6))));
      await tester.pumpAndSettle();
      expect(find.textContaining('Oats'), findsNothing);
      expect(find.text('0 of 5 meals planned · no workout'), findsOneWidget);

      // With unsaved typing, changing day asks first.
      await tester.enterText(find.widgetWithText(TextField, 'What to eat'), 'Idli');
      await tester.pumpAndSettle();
      await tester.tap(find.text(prettyDay(isoAdd(today, -5))));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Idli'), findsNothing);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(_count('GET /members/m1'), 1);
      expect(find.text('Lose fat'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Weight trend'), 300, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      expect(find.text('Weight trend'), findsOneWidget);
      _ok(tester);
    });
  });

  group('client filters', () {
    final all = [
      {'id': 'a', 'name': 'Asha Rao', 'phone': '+919999999999', 'status': 'away'},
      {'id': 'b', 'name': 'Vikram Shah', 'phone': '+918888888888', 'status': 'needs_attention'},
      {'id': 'c', 'name': 'Asha Menon', 'phone': '+917777777777', 'status': 'on_track'},
    ];

    test('status and search combine, on the data already loaded', () {
      expect(filterClients(all).length, 3);
      expect(filterClients(all, status: 'away').single['id'], 'a');
      expect(filterClients(all, q: ' asha ').map((c) => c['id']), ['a', 'c']);
      expect(filterClients(all, status: 'on_track', q: 'asha').single['id'], 'c');
      expect(filterClients(all, q: '8888').single['id'], 'b');
      expect(filterClients(all, status: 'at_risk'), isEmpty);
      expect(clientFilters.map((f) => f.$1), ['All', 'At risk', 'Needs attention', 'Away', 'On track', 'New']);
    });

    testWidgets('pills filter the list without another request', (tester) async {
      await _run(tester, const Scaffold(body: SafeArea(child: ClientsScreen())), () async {
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('Showing all 3'), findsOneWidget);
        expect(find.byType(FilterPill), findsNWidgets(6));
        // Each pill carries its count.
        expect(tester.widget<FilterPill>(find.byKey(const ValueKey('filter-away'))).count, 1);
        expect(tester.widget<FilterPill>(find.byKey(const ValueKey('filter-on_track'))).count, 0);

        await tester.ensureVisible(find.byKey(const ValueKey('filter-away')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('filter-away')));
        await tester.pumpAndSettle();
        expect(find.text('Asha Rao'), findsOneWidget);
        expect(find.text('Vikram Shah'), findsNothing);
        expect(find.text('Showing 1 of 3'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const ValueKey('filter-on_track')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('filter-on_track')));
        await tester.pumpAndSettle();
        expect(find.text('No clients match.'), findsOneWidget);
        await tester.tap(find.text('Clear filters'));
        await tester.pumpAndSettle();
        expect(find.text('Asha Rao'), findsOneWidget);
        expect(find.text('Vikram Shah'), findsOneWidget);

        // Search narrows it further.
        await tester.enterText(find.byType(TextField), 'vik');
        await tester.pumpAndSettle();
        expect(find.text('Asha Rao'), findsNothing);
        expect(find.text('Showing 1 of 3'), findsOneWidget);
        expect(_count('GET /coaching/clients'), 1);
        _ok(tester);
      });
    });
  });

  group('remembered answers', () {
    Future<T> withClient<T>(Future<T> Function() body) {
      _hits.clear();
      _failing.clear();
      _gate = null;
      api.clearCache();
      return http.runWithClient(body, () => MockClient((r) => _answer(r, empty: false)));
    }

    test('a GET is remembered by path and query, and overlapping GETs share one call', () async {
      await withClient(() async {
        expect(api.cached('/coaching/clients', {'days': '7'}), isNull);
        final both = await Future.wait([
          api.request('GET', '/coaching/clients', query: {'days': '7'}),
          api.request('GET', '/coaching/clients', query: {'days': '7'}),
        ]);
        expect(_count('GET /coaching/clients'), 1);
        expect(identical(both[0], both[1]), isTrue);
        expect((api.cached('/coaching/clients', {'days': '7'}) as Map)['clients'], hasLength(3));
        // Another query is another entry.
        expect(api.cached('/coaching/clients', {'days': '14'}), isNull);
        expect(api.cached('/coaching/clients'), isNull);
        // Once it has finished, the next GET goes to the network again (and refreshes the memory).
        await api.request('GET', '/coaching/clients', query: {'days': '7'});
        expect(_count('GET /coaching/clients'), 2);
      });
    });

    test('a failed GET keeps the last good answer', () async {
      await withClient(() async {
        await api.request('GET', '/library');
        _failing.add('/library');
        await expectLater(api.request('GET', '/library'), throwsA(isA<ApiException>()));
        expect((api.cached('/library') as Map)['workouts'], hasLength(1));
      });
    });

    test('any change clears the memory, and so does signing out', () async {
      FlutterSecureStorage.setMockInitialValues({});
      await withClient(() async {
        await api.request('GET', '/library');
        await api.request('GET', '/coaching/today');
        expect(api.cached('/library'), isNotNull);
        await api.request('POST', '/library/workouts', body: {'name': 'Pull day', 'details': ''});
        expect(api.cached('/library'), isNull);
        expect(api.cached('/coaching/today'), isNull);

        // A GET that was already on its way when the change landed is not remembered: it may be out of date.
        _gate = Completer<void>();
        final slow = api.request('GET', '/library');
        final change = api.request('DELETE', '/library/workouts/w1');
        await change;
        _gate!.complete();
        await slow;
        expect(api.cached('/library'), isNull);
        _gate = null;

        await api.request('GET', '/library');
        expect(api.cached('/library'), isNotNull);
        await api.signOut();
        expect(api.cached('/library'), isNull);
      });
    });

    testWidgets('a screen shows the remembered answer at once, with a refresh line and no skeleton', (tester) async {
      await _run(tester, const Scaffold(body: SafeArea(child: ClientsScreen())), () async {
        expect(find.byType(SkeletonList), findsOneWidget); // first ever load
        await tester.pumpAndSettle();
        expect(find.text('Asha Rao'), findsOneWidget);
        expect(tester.widget<RefreshLine>(find.byType(RefreshLine)).active, isFalse);

        // Leave and come back while the API is slow.
        await tester.pumpWidget(const SizedBox());
        _gate = Completer<void>();
        await tester.pumpWidget(MaterialApp(theme: fitcheqTheme(Brightness.dark), home: const Scaffold(body: SafeArea(child: ClientsScreen()))));
        expect(find.byType(SkeletonList), findsNothing);
        expect(find.text('Asha Rao'), findsOneWidget);
        expect(tester.widget<RefreshLine>(find.byType(RefreshLine)).active, isTrue);
        expect(_count('GET /coaching/clients'), 2);

        _gate!.complete();
        _gate = null;
        await tester.pumpAndSettle();
        expect(tester.widget<RefreshLine>(find.byType(RefreshLine)).active, isFalse);
        expect(find.text('Asha Rao'), findsOneWidget);
        _ok(tester);
      });
    });
  });

  group('terms and policies', () {
    testWidgets('a failure is friendly and Try again recovers', (tester) async {
      await _run(tester, const LegalScreen(), signedIn: false, failing: {'/public/legal'}, () async {
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text('The server is having a moment.'), findsOneWidget);
        _failing.clear();
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.text('Privacy Policy'), findsOneWidget);
        _ok(tester);
      });
    });

    testWidgets('opens from the sign-in screen without being signed in', (tester) async {
      await _run(tester, const SignInScreen(), signedIn: false, size: _small, () async {
        await tester.pumpAndSettle();
        _ok(tester);
        await tester.ensureVisible(find.textContaining('By continuing you agree', findRichText: true));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('By continuing you agree', findRichText: true));
        await tester.pumpAndSettle();
        expect(find.text('Terms and policies'), findsOneWidget);
        expect(find.text('Terms and Conditions'), findsOneWidget);
        expect(_hits, ['GET /public/legal']);
        _ok(tester);
      });
    });

    testWidgets('opens from Me', (tester) async {
      await _run(tester, const HomeShell(), () async {
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terms and policies'));
        await tester.pumpAndSettle();
        expect(find.text('Privacy Policy'), findsOneWidget);
        _ok(tester);
      });
    });
  });
}
