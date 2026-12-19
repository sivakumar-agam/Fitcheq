import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trainer_mobile/api.dart';
import 'package:trainer_mobile/auth.dart';
import 'package:trainer_mobile/consent.dart';
import 'package:trainer_mobile/defaults.dart';
import 'package:trainer_mobile/glass.dart';
import 'package:trainer_mobile/home.dart';
import 'package:trainer_mobile/legal.dart';
import 'package:trainer_mobile/widgets.dart';

/// A canned member API. [empty] answers the way a brand-new member's gym would:
/// no plan, no weights, nothing posted.
class FakeServer {
  FakeServer({this.empty = false});
  final bool empty;
  final Map<String, int> calls = {};
  final List<String> authHeaders = [];
  final String today = isoToday();
  String? lunchStatus;
  String? workoutStatus = 'done';
  bool failMarks = false;

  /// When set, a mark is not answered until this completes.
  Completer<void>? holdMarks;
  int legalFailures = 0;

  int count(String call) => calls[call] ?? 0;

  late final MockClient client = MockClient((req) async {
    final path = req.url.path.replaceFirst('/v1', '');
    calls['${req.method} $path'] = count('${req.method} $path') + 1;
    authHeaders.add(req.headers['authorization'] ?? '');
    http.Response json(Object body, [int status = 200]) => http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

    if (req.method == 'PUT' && path.startsWith('/me/marks/')) {
      await holdMarks?.future;
      if (failMarks) return json({'message': 'The gym server is busy.'}, 500);
      final status = (jsonDecode(req.body) as Map)['status'] as String?;
      if (path.endsWith('/workout')) workoutStatus = status;
      if (path.endsWith('/meals/3')) lunchStatus = status;
      return json({'ok': true});
    }
    if (req.method == 'POST' && path == '/auth/otp/verify') {
      return json({
        'choices': [
          {'tenantId': 't1', 'gymName': 'Iron Temple Fitness Club, Anna Nagar West', 'role': 'member'},
          {'tenantId': 't2', 'gymName': 'Pulse Gym', 'role': 'member'},
        ],
      });
    }
    if (req.method != 'GET') return json({'ok': true});

    switch (path) {
      case '/me/today':
        return json({
          'date': today,
          'today': empty
              ? {'workout': null, 'meals': []}
              : {
                  'workout': {'title': 'Push day with a long descriptive title', 'details': 'Bench 4x8, overhead press 3x10', 'status': workoutStatus},
                  'meals': [
                    {'slot': 1, 'description': 'Oats, banana and a very long description of breakfast that wraps', 'calories': 420, 'proteinG': 22, 'status': 'had'},
                    {'slot': 3, 'description': 'Dal, rice, salad', 'calories': null, 'status': lunchStatus},
                  ],
                },
          'week': empty ? {'workoutsDone': 0, 'workoutsPlanned': 0, 'mealsHad': 0, 'mealsPlanned': 0} : {'workoutsDone': 3, 'workoutsPlanned': 5, 'mealsHad': 9, 'mealsPlanned': 14},
        });
      case '/me/reminders':
        return json(empty
            ? []
            : [
                {'message': 'Your fee is due soon', 'sentAt': DateTime.now().toIso8601String()},
              ]);
      case '/me/plan':
        return json({
          'days': [
            for (var i = 0; i < 7; i++)
              {
                'date': isoAdd(today, i),
                'workout': !empty && i.isEven ? {'title': 'Leg day'} : null,
                'meals': !empty && i < 3 ? [{'slot': 1, 'description': 'Eggs and toast'}] : [],
              },
          ],
        });
      case '/me/profile':
        return json(empty
            ? {'name': 'Asha Verma', 'weights': [], 'payments': [], 'fee': null, 'consentAt': '2026-01-01'}
            : {
                'name': 'Asha Verma',
                'goal': 'Lose 5 kg',
                'dietType': 'veg',
                'currentWeightKg': 72.5,
                'bmi': 24.1,
                'idealWeightKg': 65,
                'targetWeightKg': 68,
                'heightCm': 170,
                'healthyRangeKg': [53.5, 72],
                'weights': [
                  {'weightKg': 72.5, 'onDate': today},
                  {'weightKg': 74, 'onDate': isoAdd(today, -7)},
                  {'weightKg': 75.5, 'onDate': isoAdd(today, -14)},
                ],
                'payments': [
                  {'paidOn': today, 'amountPaise': 150000},
                ],
                'fee': 'due_soon',
                'paidUntil': isoAdd(today, 20),
                'feePlan': {'name': 'Monthly', 'pricePaise': 150000},
                'trainer': {'name': 'Ravi', 'phone': '9000000000'},
              });
      case '/gym':
        return json(empty
            ? {'name': 'Iron Temple Fitness Club', 'hoursSet': false}
            : {
                'name': 'Iron Temple Fitness Club',
                'city': 'Chennai',
                'phone': '9000000001',
                'address': '12 Long Street Name, Some Area',
                'about': 'A friendly gym.',
                'hoursSet': true,
                'hours': {
                  for (final d in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat'])
                    d: {
                      'closed': false,
                      'sessions': [
                        {'open': '06:00', 'close': '10:00'},
                        {'open': '16:00', 'close': '21:00'},
                      ],
                    },
                  'sun': {'closed': true, 'sessions': []},
                },
                'openNow': {'open': true, 'label': 'Open until 21:00'},
              });
      case '/facilities':
        return json(empty
            ? []
            : [
                {'name': 'Treadmill', 'notes': 'Second floor', 'status': 'working'},
                {'name': 'Steam room', 'status': 'repair'},
              ]);
      case '/posts':
        return json(empty
            ? []
            : [
                {'kind': 'event', 'title': 'Yoga morning', 'eventOn': today, 'body': 'Bring a mat'},
                {'kind': 'message', 'title': 'Holiday', 'body': 'Closed on Sunday', 'createdAt': DateTime.now().toIso8601String()},
              ]);
      case '/public/legal':
        if (legalFailures > 0) {
          legalFailures--;
          return json({'message': 'Legal documents are not available right now.'}, 503);
        }
        return json([
          {'slug': 'terms', 'title': 'Terms of Service', 'version': '1.0', 'updatedOn': '2026-12-01'},
          {'slug': 'privacy', 'title': 'Privacy Policy', 'version': '1.2', 'updatedOn': '2026-12-01'},
          {'slug': 'data-retention', 'title': 'Data Retention and Deletion Policy with a long name', 'version': '1.0', 'updatedOn': '2026-12-01'},
        ]);
      case '/public/legal/terms':
        return json({
          'slug': 'terms',
          'title': 'Terms of Service',
          'version': '1.0',
          'updatedOn': '2026-12-01',
          'note': 'This is a general template. Your gym may add its own rules.',
          'sections': [
            {'heading': 'Using the app', 'body': 'Use the app to follow the plan your gym gives you. ' * 6},
            {'heading': 'Your account', 'body': 'Keep your phone number up to date with your gym.'},
          ],
        });
    }
    return json({'message': 'not found'}, 404);
  });
}

Widget _app(Brightness brightness, Widget home) => MaterialApp(
      theme: fitcheqTheme(brightness),
      builder: (context, child) => GlassBackground(child: child!),
      home: home,
    );

Future<void> _openTab(WidgetTester tester, String tab) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
  await tester.pumpAndSettle();
}

/// Scrolls down until [finder] is built (lists build their cards lazily) and brings it on screen.
Future<void> _reveal(WidgetTester tester, Finder anywhere) async {
  // Tabs that are not on show stay mounted, so only count what can be touched.
  final finder = anywhere.hitTestable();
  final list = find.byType(Scrollable).hitTestable().first;
  await tester.scrollUntilVisible(finder, 120, scrollable: list, maxScrolls: 80);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollToTop(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).hitTestable().first, const Offset(0, 4000));
  await tester.pumpAndSettle();
}

Future<void> _scrollToEnd(WidgetTester tester) async {
  await tester.drag(find.byType(ListView).hitTestable().first, const Offset(0, -4000));
  await tester.pumpAndSettle();
}

const _sizes = {'small phone': Size(320, 640), 'tablet': Size(800, 1280)};

void main() {
  setUp(() {
    api.clearCache();
    api.me = {'id': 'm1', 'name': 'Asha Verma', 'role': 'member'};
  });
  tearDown(() => api.me = null);

  group('remembered answers', () {
    test('identical GETs in flight share one request, and the answer is remembered', () async {
      final gate = Completer<void>();
      var hits = 0;
      final client = MockClient((req) async {
        final n = ++hits;
        await gate.future;
        return http.Response('{"n":$n}', 200);
      });
      await http.runWithClient(() async {
        expect(api.cached('/me/profile'), isNull);
        final a = api.request('GET', '/me/profile');
        final b = api.get('/me/profile');
        final other = api.get('/me/plan', query: {'from': 'a', 'to': 'b'});
        gate.complete();
        expect(await a, {'n': 1});
        expect(await b, {'n': 1});
        await other;
        expect(hits, 2, reason: 'two different GETs, three callers');
        expect(api.cached('/me/profile'), {'n': 1});
        expect(api.cached('/me/plan', query: {'to': 'b', 'from': 'a'}), isNotNull, reason: 'query order does not matter');
        expect(api.cached('/me/plan'), isNull, reason: 'the query is part of the key');

        // Fresh: get() answers from memory. request() and an expired get() ask again.
        expect(await api.get('/me/profile'), {'n': 1});
        expect(hits, 2);
        api.expire();
        expect(api.cached('/me/profile'), {'n': 1}, reason: 'expired answers can still be shown');
        expect(await api.get('/me/profile'), {'n': 3});
        expect(hits, 3);
      }, () => client);
    });

    test('anything that is not a GET, and signing out, clears the memory', () async {
      final client = MockClient((req) async => http.Response('{"ok":true}', 200));
      await http.runWithClient(() async {
        await api.get('/gym');
        expect(api.cached('/gym'), isNotNull);
        final before = api.changes;
        await api.request('POST', '/me/weights', body: {'weightKg': 70});
        expect(api.cached('/gym'), isNull);
        expect(api.changes, greaterThan(before));

        await api.get('/gym');
        expect(api.cached('/gym'), isNotNull);
        await api.signOut();
        expect(api.cached('/gym'), isNull);
      }, () => client);
    });

    test('an answer that was on its way when something was saved is not remembered', () async {
      final gate = Completer<void>();
      final client = MockClient((req) async {
        if (req.method == 'GET') await gate.future;
        return http.Response('{"ok":true}', 200);
      });
      await http.runWithClient(() async {
        final slow = api.get('/me/today');
        await api.request('PUT', '/me/marks/x/workout', body: {'status': 'done'});
        gate.complete();
        await slow;
        expect(api.cached('/me/today'), isNull);
      }, () => client);
    });

    testWidgets('LoadView shows a remembered value at once with a thin line, and skeletons only without one', (tester) async {
      final answer = Completer<String>();
      Widget view(String? remembered) => _app(
            Brightness.dark,
            Scaffold(
              body: LoadView<String>(
                key: ValueKey(remembered),
                remembered: () => remembered,
                load: () => answer.future,
                builder: (context, data, reload) => PageList(children: [Text(data)]),
              ),
            ),
          );
      await tester.pumpWidget(view(null));
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      expect(find.byType(RefreshLine), findsNothing);

      await tester.pumpWidget(view('from last time'));
      expect(find.text('from last time'), findsOneWidget);
      expect(find.bySemanticsLabel('Loading'), findsNothing);
      expect(find.byType(RefreshLine), findsOneWidget);

      answer.complete('fresh');
      await tester.pumpAndSettle();
      expect(find.text('fresh'), findsOneWidget);
      expect(find.byType(RefreshLine), findsNothing);
    });

    testWidgets('a failed refresh keeps the data and offers Retry', (tester) async {
      var fail = true;
      await tester.pumpWidget(_app(
        Brightness.dark,
        Scaffold(
          body: LoadView<String>(
            remembered: () => 'saved',
            load: () async => fail ? throw ApiException('offline') : 'fresh',
            builder: (context, data, reload) => PageList(children: [Text(data)]),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('saved'), findsOneWidget);
      expect(find.textContaining('Could not refresh'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('fresh'), findsOneWidget);
      expect(find.textContaining('Could not refresh'), findsNothing);
    });
  });

  // Every tab against a canned API, on a small phone and a tablet, in dark and
  // light: nothing overflows, tabs load lazily and share remembered answers,
  // ticking is instant, and the legal screens open.
  for (final size in _sizes.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('home tabs, ticking and legal on a ${size.key} (${brightness.name})', (tester) async {
        tester.view.physicalSize = size.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final server = FakeServer();

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(brightness, const HomeShell()));
          expect(find.bySemanticsLabel('Loading'), findsWidgets);
          await tester.pumpAndSettle();

          expect(find.text('Hi Asha'), findsOneWidget);
          expect(find.text('2 of 3 done today'), findsOneWidget);
          expect(server.calls.keys.toSet(), {'GET /me/today', 'GET /me/reminders'}, reason: 'only the visible tab loads at launch');

          await _reveal(tester, find.text('Workouts done'));
          expect(find.text('3'), findsOneWidget); // workouts this week, counted up

          for (final tab in ['Plan', 'Progress', 'Gym', 'Me', 'Today']) {
            await _openTab(tester, tab);
            await _scrollToEnd(tester);
            expect(tester.takeException(), isNull, reason: 'tab $tab');
          }
          expect(server.count('GET /me/today'), 1, reason: 'switching tabs must not reload Today');
          expect(server.count('GET /me/profile'), 1, reason: 'Progress, Gym and Me share one profile request');
          expect(server.count('GET /me/reminders'), 1, reason: 'Today and Gym share the reminders');

          // One tap on the meal ticks it straight away, while the server is still thinking.
          server.holdMarks = Completer<void>();
          await _reveal(tester, find.text('Dal, rice, salad'));
          expect(find.text('Had it').hitTestable(), findsOneWidget); // breakfast only
          await tester.tap(find.text('Dal, rice, salad'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(server.count('PUT /me/marks/${server.today}/meals/3'), 1);
          expect(server.lunchStatus, isNull, reason: 'the server has not answered yet');
          expect(find.text('Had it').hitTestable(), findsNWidgets(2));
          expect(find.textContaining('Nice work'), findsOneWidget); // the small celebration
          server.holdMarks!.complete();
          await tester.pumpAndSettle();
          expect(server.lunchStatus, 'had');
          expect(server.count('GET /me/today'), 2, reason: 'saving clears the memory and Today refreshes');
          await _scrollToTop(tester);
          expect(find.text('All done for today'), findsOneWidget);

          // A save that fails puts the tick back and says so.
          server.failMarks = true;
          server.holdMarks = Completer<void>();
          await _reveal(tester, find.text('Push day with a long descriptive title'));
          await tester.tap(find.text('Push day with a long descriptive title'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Done').hitTestable(), findsNothing, reason: 'unticked at once');
          server.holdMarks!.complete();
          await tester.pumpAndSettle();
          expect(find.text('Done').hitTestable(), findsOneWidget, reason: 'put back after the failure');
          expect(find.textContaining('did not save'), findsOneWidget);
          server.failMarks = false;
          server.holdMarks = null;
          expect(tester.takeException(), isNull);

          // Another tab notices that something was saved and refreshes quietly when opened.
          await _openTab(tester, 'Progress');
          expect(server.count('GET /me/profile'), 2);

          // Me -> Terms and policies -> one document, and back.
          await _openTab(tester, 'Me');
          await _reveal(tester, find.text('Terms and policies'));
          await tester.tap(find.text('Terms and policies'));
          await tester.pumpAndSettle();
          expect(find.text('Privacy Policy'), findsOneWidget);
          await tester.tap(find.text('Terms of Service'));
          await tester.pumpAndSettle();
          expect(find.text('Using the app'), findsOneWidget);
          expect(find.textContaining('general template'), findsOneWidget);
          expect(find.textContaining('Version 1.0'), findsOneWidget);
          await _scrollToEnd(tester);
          expect(tester.takeException(), isNull, reason: 'legal document');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.text('Sign out'), findsOneWidget);

          // Sign out asks first.
          await tester.tap(find.text('Sign out'));
          await tester.pumpAndSettle();
          expect(find.text('Sign out?'), findsOneWidget);
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Back on Today, which refreshes quietly because a save happened since it loaded.
          final todayLoads = server.count('GET /me/today');
          await _openTab(tester, 'Today');
          expect(server.count('GET /me/today'), todayLoads + 1);

          // Starting the shell again shows Today from memory on the very first frame.
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(_app(brightness, const HomeShell()));
          expect(find.text('Hi Asha'), findsOneWidget);
          expect(find.bySemanticsLabel('Loading'), findsNothing);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }, () => server.client);
      });

      testWidgets('nothing is blank for a new member on a ${size.key} (${brightness.name})', (tester) async {
        tester.view.physicalSize = size.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final server = FakeServer(empty: true);

        await http.runWithClient(() async {
          await tester.pumpWidget(_app(brightness, const HomeShell()));
          await tester.pumpAndSettle();
          expect(find.textContaining('Your plan is on its way'), findsOneWidget);
          await _reveal(tester, find.text(waitingTitle));
          expect(find.text('General guidance'), findsOneWidget);
          await _reveal(tester, find.text(habitTips.last.title));
          await _reveal(tester, find.text(guidanceNote));
          expect(find.textContaining('0 of 0'), findsNothing);
          expect(tester.takeException(), isNull, reason: 'Today');

          await _openTab(tester, 'Plan');
          expect(find.text('No plan for this week yet'), findsOneWidget);
          await _reveal(tester, find.text(waitingTitle));
          await _reveal(tester, find.text(habitTips.first.title));
          await _scrollToEnd(tester);
          expect(tester.takeException(), isNull, reason: 'Plan');

          await _openTab(tester, 'Progress');
          await _reveal(tester, find.text(noTrend));
          await _reveal(tester, find.text(weighInTitle));
          await _reveal(tester, find.text(weighInTips.last.title));
          await _reveal(tester, find.text(noWeights));
          expect(tester.takeException(), isNull, reason: 'Progress');

          await _openTab(tester, 'Gym');
          for (final line in [noHours, noReminders, noFacilities, noEvents, noMessages]) {
            await _reveal(tester, find.text(line));
          }
          expect(tester.takeException(), isNull, reason: 'Gym');

          await _openTab(tester, 'Me');
          await _reveal(tester, find.text('Goal'));
          expect(find.text(noGoal), findsWidgets);
          await _reveal(tester, find.text(noPayments));
          await _scrollToEnd(tester);
          expect(tester.takeException(), isNull, reason: 'Me');
        }, () => server.client);
      });
    }

    testWidgets('privacy notice fits a ${size.key}', (tester) async {
      tester.view.physicalSize = size.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var accepted = false;
      final server = FakeServer();
      await http.runWithClient(() async {
        await tester.pumpWidget(_app(
          Brightness.dark,
          ConsentView(title: 'Privacy notice', text: 'We store your plan and your progress. ' * 60, version: 3, onAccepted: () => accepted = true, onSignOut: () {}),
        ));
        await tester.pumpAndSettle();
        expect(find.textContaining('version 3'), findsOneWidget);
        expect(find.text('Read all terms and policies'), findsOneWidget);
        await tester.tap(find.text('I agree'));
        await tester.pumpAndSettle();
        expect(server.count('POST /me/consent'), 1);
        expect(accepted, isTrue);
        expect(tester.takeException(), isNull);
      }, () => server.client);
    });

    testWidgets('dialogs fit a ${size.key}', (tester) async {
      tester.view.physicalSize = size.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final server = FakeServer();
      await http.runWithClient(() async {
        await tester.pumpWidget(_app(Brightness.dark, const HomeShell()));
        await tester.pumpAndSettle();
        await _openTab(tester, 'Progress');

        await _reveal(tester, find.text('Log my weight'));
        await tester.tap(find.text('Log my weight'));
        await tester.pumpAndSettle();
        expect(find.text('Last time: 72.5 kg'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.text('Enter a weight between 20 and 400 kg.'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '71.8');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(server.count('POST /me/weights'), 1);
        expect(find.textContaining('Weight logged'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'log weight');

        await _reveal(tester, find.text('Edit my details'));
        await tester.tap(find.text('Edit my details'));
        await tester.pumpAndSettle();
        expect(find.text('Non-veg'), findsOneWidget);
        await tester.enterText(find.widgetWithText(TextField, 'Height (cm)'), '10');
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(find.textContaining('between 50 and 260'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'edit details');
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        await _openTab(tester, 'Me');
        await _reveal(tester, find.text('Request account deletion'));
        await tester.tap(find.text('Request account deletion'));
        await tester.pumpAndSettle();
        expect(find.text('Request account deletion?'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'deletion request');
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
        expect(server.count('POST /account/deletion-request'), 1);
        expect(find.text('Deletion request sent'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => server.client);
    });

    testWidgets('legal opens signed out from sign-in, and recovers from a failure, on a ${size.key}', (tester) async {
      tester.view.physicalSize = size.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      api.me = null;
      final server = FakeServer()..legalFailures = 1;
      await http.runWithClient(() async {
        await tester.pumpWidget(_app(Brightness.dark, const SignInScreen()));
        await tester.pumpAndSettle();
        final link = find.byType(LegalLine);
        await tester.ensureVisible(link);
        expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
        await tester.tap(link);
        await tester.pumpAndSettle();

        expect(find.text('Legal documents are not available right now.'), findsOneWidget);
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.text('Terms of Service'), findsOneWidget);
        expect(find.text('Privacy Policy'), findsOneWidget);
        expect(server.count('GET /public/legal'), 2);
        expect(server.authHeaders.every((h) => h.isEmpty), isTrue, reason: 'public documents need no token');
        expect(tester.takeException(), isNull);

        // Back to sign-in: the code step and the gym choice also fit.
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '9876543210');
        await tester.tap(find.text('Send code'));
        await tester.pumpAndSettle();
        expect(find.text('Use a different number'), findsOneWidget);
        expect(find.byType(LegalLine), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'code step');
        await tester.enterText(find.byType(TextField), '123456');
        await tester.pumpAndSettle();
        expect(find.text('Which gym are you signing in to?'), findsOneWidget);
        expect(find.text('Pulse Gym'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'gym choice');
        await tester.pumpWidget(const SizedBox()); // cancels the resend countdown
      }, () => server.client);
    });
  }
}
