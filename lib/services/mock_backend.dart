import 'dart:convert';
import 'package:flutter/services.dart';

import 'api_exception.dart';
import 'json_utils.dart';

/// A pretend backend that lives inside the app.
///
/// It answers the SAME paths your real backend will answer
/// (GET /stylists, POST /bookings, PUT /services ...), so when your
/// database is ready you only flip ApiConfig.useMockData to false.
///
/// Data starts from assets/mock_data.json and is kept in memory,
/// so any changes reset when the app restarts.
class MockBackend {
  MockBackend._();
  static final MockBackend instance = MockBackend._();

  bool _loaded = false;
  final Map<String, List<Map<String, dynamic>>> _tables = {};

  Future<void> _load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/mock_data.json');
    final data = json.decode(raw) as Map<String, dynamic>;
    for (final table in ['users', 'stylists', 'services', 'bookings']) {
      final rows = (data[table] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _tables[table] = rows;
    }
    _loaded = true;
  }

  // ---------------------------------------------------------------
  //  Router
  // ---------------------------------------------------------------
  Future<dynamic> handle(
      String method, String path, Map<String, dynamic>? body) async {
    await _load();
    body ??= {};

    final uri = Uri.parse(path);
    final segments = uri.pathSegments; // e.g. ['stylists', '3']
    if (segments.isEmpty) throw ApiException('Not found', statusCode: 404);
    final resource = segments[0];
    final int? id = segments.length > 1 ? int.tryParse(segments[1]) : null;

    if (resource == 'login' && method == 'POST') return _login(body);
    if (resource == 'users') return _users(method, body);

    if (resource == 'stylists' || resource == 'services') {
      return _crud(resource, method, id, body);
    }
    if (resource == 'bookings') {
      return _bookings(method, id, body, uri.queryParameters);
    }
    throw ApiException('Not found: $method $path', statusCode: 404);
  }

  // ---------------------------------------------------------------
  //  Auth / users
  // ---------------------------------------------------------------
  Map<String, dynamic> _withoutPassword(Map<String, dynamic> user) {
    final copy = Map<String, dynamic>.from(user);
    copy.remove('password');
    return copy;
  }

  dynamic _login(Map<String, dynamic> body) {
    final email = toStr(body['email']).trim().toLowerCase();
    final password = toStr(body['password']);
    for (final u in _tables['users']!) {
      if (toStr(u['email']).toLowerCase() == email &&
          toStr(u['password']) == password) {
        return _withoutPassword(u);
      }
    }
    throw ApiException('Incorrect email or password', statusCode: 401);
  }

  dynamic _users(String method, Map<String, dynamic> body) {
    final users = _tables['users']!;
    if (method == 'POST') {
      final email = toStr(body['email']).trim().toLowerCase();
      if (users.any((u) => toStr(u['email']).toLowerCase() == email)) {
        throw ApiException('This email is already registered',
            statusCode: 409);
      }
      final newUser = {
        'id': _nextId(users),
        'fname': toStr(body['fname']),
        'lname': toStr(body['lname']),
        'email': email,
        'password': toStr(body['password']),
        'phone': toStr(body['phone']),
        'role': 'customer',
      };
      users.add(newUser);
      return _withoutPassword(newUser);
    }
    if (method == 'PUT') {
      final row = _find(users, toInt(body['id']));
      for (final key in ['fname', 'lname', 'phone']) {
        if (body.containsKey(key)) row[key] = body[key];
      }
      return _withoutPassword(row);
    }
    throw ApiException('Method not allowed', statusCode: 405);
  }

  // ---------------------------------------------------------------
  //  Generic CRUD for stylists & services
  // ---------------------------------------------------------------
  dynamic _crud(
      String table, String method, int? id, Map<String, dynamic> body) {
    final rows = _tables[table]!;
    if (method == 'GET') {
      if (id == null) return rows.map((r) => Map<String, dynamic>.from(r)).toList();
      return Map<String, dynamic>.from(_find(rows, id));
    }
    if (method == 'POST') {
      final row = Map<String, dynamic>.from(body);
      row['id'] = _nextId(rows);
      rows.add(row);
      return row;
    }
    if (method == 'PUT') {
      final row = _find(rows, toInt(body['id']));
      row.addAll(body);
      return row;
    }
    if (method == 'DELETE') {
      final targetId = toInt(body['id']);
      _find(rows, targetId); // throws 404 if missing
      rows.removeWhere((r) => toInt(r['id']) == targetId);
      return {'message': 'Deleted'};
    }
    throw ApiException('Method not allowed', statusCode: 405);
  }

  // ---------------------------------------------------------------
  //  Bookings (adds joined names like a SQL JOIN would)
  // ---------------------------------------------------------------
  Map<String, dynamic> _joined(Map<String, dynamic> b) {
    final row = Map<String, dynamic>.from(b);
    final stylist = _tryFind(_tables['stylists']!, toInt(b['stylist_id']));
    final service = _tryFind(_tables['services']!, toInt(b['service_id']));
    final user = _tryFind(_tables['users']!, toInt(b['user_id']));
    row['stylist_name'] = stylist?['name'] ?? 'Removed stylist';
    row['service_name'] = service?['name'] ?? 'Removed service';
    row['price'] = service?['price'] ?? 0;
    row['customer_name'] =
        user == null ? 'Unknown' : '${user['fname']} ${user['lname']}';
    return row;
  }

  void _checkSlotFree(Map<String, dynamic> booking, {int? ignoreId}) {
    final taken = _tables['bookings']!.any((b) =>
        toInt(b['id']) != ignoreId &&
        toInt(b['stylist_id']) == toInt(booking['stylist_id']) &&
        toStr(b['date']) == toStr(booking['date']) &&
        toStr(b['time']) == toStr(booking['time']) &&
        toStr(b['status']) != 'cancelled');
    if (taken) {
      throw ApiException(
          'That stylist is already booked at this time. Please pick another slot.',
          statusCode: 409);
    }
  }

  dynamic _bookings(String method, int? id, Map<String, dynamic> body,
      Map<String, String> query) {
    final rows = _tables['bookings']!;
    if (method == 'GET') {
      if (id != null) return _joined(_find(rows, id));
      var list = rows;
      if (query['user_id'] != null) {
        final uid = toInt(query['user_id']);
        list = rows.where((b) => toInt(b['user_id']) == uid).toList();
      }
      final result = list.map(_joined).toList();
      result.sort((a, b) => '${b['date']} ${b['time']}'
          .compareTo('${a['date']} ${a['time']}'));
      return result;
    }
    if (method == 'POST') {
      _checkSlotFree(body);
      final row = Map<String, dynamic>.from(body);
      row['id'] = _nextId(rows);
      row['status'] = row['status'] ?? 'pending';
      rows.add(row);
      return _joined(row);
    }
    if (method == 'PUT') {
      final row = _find(rows, toInt(body['id']));
      final merged = Map<String, dynamic>.from(row)..addAll(body);
      if (toStr(merged['status']) != 'cancelled') {
        _checkSlotFree(merged, ignoreId: toInt(row['id']));
      }
      row.addAll(body);
      return _joined(row);
    }
    if (method == 'DELETE') {
      final targetId = toInt(body['id']);
      _find(rows, targetId);
      rows.removeWhere((r) => toInt(r['id']) == targetId);
      return {'message': 'Deleted'};
    }
    throw ApiException('Method not allowed', statusCode: 405);
  }

  // ---------------------------------------------------------------
  //  Helpers
  // ---------------------------------------------------------------
  int _nextId(List<Map<String, dynamic>> rows) {
    var maxId = 0;
    for (final r in rows) {
      final v = toInt(r['id']);
      if (v > maxId) maxId = v;
    }
    return maxId + 1;
  }

  Map<String, dynamic>? _tryFind(List<Map<String, dynamic>> rows, int id) {
    for (final r in rows) {
      if (toInt(r['id']) == id) return r;
    }
    return null;
  }

  Map<String, dynamic> _find(List<Map<String, dynamic>> rows, int id) {
    final row = _tryFind(rows, id);
    if (row == null) throw ApiException('Not found', statusCode: 404);
    return row;
  }
}
