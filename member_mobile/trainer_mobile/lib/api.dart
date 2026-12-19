import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, [this.status]);
  final String message;
  final int? status;
  @override
  String toString() => message;
}

/// Talks to the Fitcheq gym API as a signed-in member. One instance for the whole app.
class Api extends ChangeNotifier {
  /// Override with: flutter run --dart-define=API_URL=https://api.example.com/v1
  /// (Android emulator reaches your computer at 10.0.2.2.)
  static const base = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:3000/v1');
  static const _tokenKey = 'fitcheq.member.token';
  static const _gymKey = 'fitcheq.member.gym';

  final FlutterSecureStorage _store = const FlutterSecureStorage();
  String? _token;
  String gymName = '';
  Map<String, dynamic>? me;
  bool ready = false;

  bool get signedIn => _token != null && me != null;

  Future<void> restore() async {
    try {
      _token = await _store.read(key: _tokenKey);
      gymName = await _store.read(key: _gymKey) ?? '';
      if (_token != null) {
        me = Map<String, dynamic>.from(await request('GET', '/auth/me') as Map);
        if (me!['role'] != 'member') await signOut();
      }
    } catch (_) {
      _token = null;
      me = null;
    }
    ready = true;
    notifyListeners();
  }

  // --- Remembered answers (stale-while-revalidate) -------------------------
  // GET answers are kept in memory so a screen can show what it knew last time
  // straight away and refresh behind it. Nothing is written to disk.
  final Map<String, dynamic> _cache = {};
  final Map<String, DateTime> _cachedAt = {};

  /// A remembered answer younger than this is used as it is by [get], with no
  /// request at all. Pull-to-refresh calls [expire] first, so it always asks.
  static const freshFor = Duration(seconds: 20);
  final Map<String, Future<dynamic>> _inflight = {};

  /// Goes up every time something is saved (any non-GET request) and on
  /// sign-out. Screens compare it to know their data may be out of date.
  int get changes => _changes;
  int _changes = 0;

  static String _key(String path, Map<String, String>? query) {
    if (query == null || query.isEmpty) return 'GET $path';
    final keys = query.keys.toList()..sort();
    return 'GET $path?${keys.map((k) => '$k=${query[k]}').join('&')}';
  }

  /// The last good answer to this GET, or null if it has not been fetched
  /// since the last change. Never touches the network.
  dynamic cached(String path, {Map<String, String>? query}) => _cache[_key(path, query)];

  /// What screens use to read: the remembered answer if it is fresh, otherwise a request.
  Future<dynamic> get(String path, {Map<String, String>? query}) {
    final key = _key(path, query);
    final at = _cachedAt[key];
    if (at != null && _cache[key] != null && DateTime.now().difference(at) < freshFor) return Future.value(_cache[key]);
    return request('GET', path, query: query);
  }

  /// Keeps remembered answers (so they can still be shown) but makes the next [get] ask the server.
  void expire() => _cachedAt.clear();

  void clearCache() {
    _cache.clear();
    _cachedAt.clear();
    _inflight.clear();
    _changes++;
  }

  /// Every request goes through here. GETs are remembered and identical GETs
  /// that are already on their way are shared; anything else clears the memory.
  Future<dynamic> request(String method, String path, {Object? body, Map<String, String>? query}) {
    if (method != 'GET') return _send(method, path, body: body, query: query).whenComplete(clearCache);
    final key = _key(path, query);
    final running = _inflight[key];
    if (running != null) return running;
    final started = _changes;
    late final Future<dynamic> f;
    f = _send('GET', path, query: query).then((data) {
      // An answer that was already on its way when something changed may be old: do not remember it.
      if (started == _changes) {
        _cache[key] = data;
        _cachedAt[key] = DateTime.now();
      }
      return data;
    }).whenComplete(() {
      if (identical(_inflight[key], f)) _inflight.remove(key);
    });
    _inflight[key] = f;
    return f;
  }

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, String>? query}) async {
    final uri = Uri.parse('$base$path').replace(queryParameters: query);
    final headers = {'content-type': 'application/json', if (_token != null) 'authorization': 'Bearer $_token'};
    late http.Response r;
    try {
      final send = switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PUT' => http.put(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PATCH' => http.patch(uri, headers: headers, body: jsonEncode(body ?? {})),
        _ => throw ArgumentError(method),
      };
      r = await send.timeout(const Duration(seconds: 20));
    } on ArgumentError {
      rethrow;
    } catch (_) {
      throw ApiException('Could not reach Fitcheq. Check your internet and try again.');
    }
    if (r.statusCode == 204 || r.body.isEmpty) return null;
    dynamic data;
    try {
      data = jsonDecode(r.body);
    } catch (_) {
      throw ApiException('Something went wrong. Please try again.', r.statusCode);
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    if (r.statusCode == 401 && _token != null && path != '/auth/sign-in') {
      await signOut();
      throw ApiException('Your session ended. Please sign in again.', 401);
    }
    final m = data is Map ? data['message'] : null;
    throw ApiException(m is List ? m.join('\n') : (m?.toString() ?? 'Something went wrong. Please try again.'), r.statusCode);
  }

  /// Texts a 6-digit code to the number. The answer is the same whether or not the number is registered.
  Future<void> requestOtp(String phone) => request('POST', '/auth/otp/request', body: {'phone': phone.trim()});

  /// Returns the gyms to choose from when the number belongs to several (send the same code again with tenantId),
  /// otherwise signs in and returns null.
  Future<List<Map<String, dynamic>>?> verifyOtp(String phone, String code, {String? tenantId}) async {
    final r = await request('POST', '/auth/otp/verify', body: {'phone': phone.trim(), 'code': code.trim(), 'tenantId': ?tenantId}) as Map;
    if (r['choices'] != null) {
      final members = (r['choices'] as List).where((c) => c['role'] == 'member').map((c) => Map<String, dynamic>.from(c as Map)).toList();
      if (members.isEmpty) throw ApiException('This app is for gym members. Trainers should use the trainer app.');
      return members;
    }
    if (r['role'] != 'member') throw ApiException('This app is for gym members. Trainers should use the trainer app.');
    _token = r['accessToken'] as String;
    gymName = (r['gym'] as Map)['name'] as String;
    await _store.write(key: _tokenKey, value: _token);
    await _store.write(key: _gymKey, value: gymName);
    me = Map<String, dynamic>.from(await request('GET', '/auth/me') as Map);
    notifyListeners();
    return null;
  }

  Future<void> signOut() async {
    _token = null;
    me = null;
    clearCache();
    try {
      await _store.delete(key: _tokenKey);
    } catch (_) {
      // Storage can fail (no keystore); the session is gone from memory either way.
    }
    notifyListeners();
  }
}

final api = Api();

String isoDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String isoToday() => isoDate(DateTime.now());
String isoAdd(String iso, int days) => isoDate(DateTime.parse(iso).add(Duration(days: days)));

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String prettyDate(String iso) {
  final d = DateTime.parse(iso);
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String prettyDay(String iso) {
  final d = DateTime.parse(iso);
  return '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
}

String rupees(num paise) {
  final r = (paise / 100).round().toString();
  if (r.length <= 3) return '₹$r';
  final head = r.substring(0, r.length - 3).replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
  return '₹$head,${r.substring(r.length - 3)}';
}

const mealSlots = ['Breakfast', 'Mid-morning', 'Lunch', 'Evening snack', 'Dinner'];

/// Reads a JSON object, using the remembered answer when it is fresh.
Future<Map<String, dynamic>> getMap(String path) async => Map<String, dynamic>.from(await api.get(path) as Map);

/// The remembered JSON object for [path], or null. Never touches the network.
Map<String, dynamic>? rememberedMap(String path) {
  final c = api.cached(path);
  return c is Map ? Map<String, dynamic>.from(c) : null;
}
