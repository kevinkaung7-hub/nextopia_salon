import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/salon_service.dart';
import '../models/stylist.dart';
import 'api_exception.dart';

/// Supabase Auth and PostgREST, using the HTTP package from class.
class ApiService {
  static String? _accessToken, _refreshToken;
  static DateTime? _expires;
  static Future<void>? _refreshing;
  static int _generation = 0;

  static void clearSession() {
    _generation++;
    _accessToken = null;
    _refreshToken = null;
    _expires = null;
    _refreshing = null;
  }

  static Future<void> logout() async {
    final token = _accessToken;
    clearSession();
    if (token != null) {
      try { await _send('POST', '/auth/v1/logout', token: token); } catch (_) {}
    }
  }

  static Future<dynamic> _send(String method, String path,
      {Map<String, dynamic>? body, String? token, bool representation = false}) async {
    if (ApiConfig.baseUrl.contains('YOUR-PROJECT') || ApiConfig.publicKey.startsWith('YOUR-')) {
      throw ApiException('Set your Supabase URL and public key in api_config.dart.');
    }
    final headers = <String,String>{
      'apikey': ApiConfig.publicKey,
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      if (representation) 'Prefer': 'return=representation',
    };
    final request = http.Request(method, Uri.parse('${ApiConfig.baseUrl}$path'));
    request.headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    http.Response response;
    try {
      response = await http.Response.fromStream(await request.send()).timeout(const Duration(seconds: 25));
    } catch (_) { throw ApiException('Cannot connect to Supabase. Check internet and project URL.'); }
    dynamic data;
    try { data = response.body.isEmpty ? null : jsonDecode(response.body); }
    catch (_) { data = response.body; }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    final message = data is Map ? (data['msg'] ?? data['message'] ?? data['error_description'] ?? data['error']) : null;
    if (data is Map && data['code'] == '23P01') throw ApiException('This stylist already has an overlapping appointment. Choose another time.');
    if (data is Map && data['code'] == '23503') throw ApiException('This item is used in a booking and cannot be deleted.');
    throw ApiException(message?.toString() ?? 'Supabase error (${response.statusCode})', statusCode: response.statusCode);
  }

  static void _store(Map data) {
    _accessToken = data['access_token'] as String?;
    _refreshToken = data['refresh_token'] as String?;
    _expires = DateTime.now().add(Duration(seconds: (data['expires_in'] as num?)?.toInt() ?? 3600));
  }

  static Future<void> _refresh() async {
    final generation = _generation;
    final data = await _send('POST','/auth/v1/token?grant_type=refresh_token',body:{'refresh_token':_refreshToken});
    if (generation == _generation) _store(data as Map);
  }
  static Future<void> _ensureToken() async {
    if (_refreshToken != null && _expires != null && DateTime.now().isAfter(_expires!.subtract(const Duration(minutes: 1)))) {
      final future = _refreshing ??= _refresh();
      try { await future; } finally { if (identical(_refreshing, future)) _refreshing = null; }
    }
  }
  static Future<dynamic> _rest(String method, String path,{Map<String,dynamic>? body,bool representation=false}) async {
    await _ensureToken();
    return _send(method,'/rest/v1/$path',body:body,token:_accessToken,representation:representation);
  }
  static List<Map<String,dynamic>> _many(dynamic data) => (data as List).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
  static Map<String,dynamic> _one(dynamic data) {
    final rows = _many(data);
    if(rows.isEmpty) throw ApiException('Record not found or permission denied.');
    return rows.first;
  }
  static Future<AppUser> _profile(String authId) async => AppUser.fromJson(_one(await _rest('GET','profiles?auth_id=eq.$authId&select=*')));
  static Future<AppUser> login(String email,String password) async {
    clearSession();
    final data = await _send('POST','/auth/v1/token?grant_type=password',body:{'email':email,'password':password}) as Map;
    _store(data);
    try { return await _profile(data['user']['id'].toString()); } catch (_) { clearSession(); rethrow; }
  }
  static Future<AppUser> register({required String fname,required String lname,required String email,required String phone,required String password}) async {
    clearSession();
    final data = await _send('POST','/auth/v1/signup',body:{'email':email,'password':password,'data':{'fname':fname,'lname':lname,'phone':phone}}) as Map;
    if (data['access_token'] == null) throw ApiException('Check your email to confirm your account, then sign in.');
    _store(data);
    try { return await _profile(data['user']['id'].toString()); } catch (_) { clearSession(); rethrow; }
  }
  static Future<AppUser> updateProfile(AppUser user) async => AppUser.fromJson(_one(await _rest('PATCH','profiles?id=eq.${user.id}',body:{'fname':user.fname,'lname':user.lname,'phone':user.phone},representation:true)));
  static Future<List<Stylist>> getStylists() async => _many(await _rest('GET','stylists?select=*&order=id')).map(Stylist.fromJson).toList();
  static Future<Stylist> getStylist(int id) async => Stylist.fromJson(_one(await _rest('GET','stylists?id=eq.$id&select=*')));
  static Future<void> _create(String table, Map<String,dynamic> data) async { await _rest('POST',table,body:Map.of(data)..remove('id'),representation:true); }
  static Future<void> _update(String table,Map<String,dynamic> data) async { _one(await _rest('PATCH','$table?id=eq.${data['id']}',body:Map.of(data)..remove('id'),representation:true)); }
  static Future<void> _delete(String table,int id) async { _one(await _rest('DELETE','$table?id=eq.$id',representation:true)); }
  static Future<void> createStylist(Map<String,dynamic> stylist) => _create('stylists',stylist);
  static Future<void> updateStylist(Map<String,dynamic> stylist) => _update('stylists',stylist);
  static Future<void> deleteStylist(int id) => _delete('stylists',id);
  static Future<List<SalonService>> getServices() async => _many(await _rest('GET','services?select=*&order=id')).map(SalonService.fromJson).toList();
  static Future<void> createService(Map<String,dynamic> service) => _create('services',service);
  static Future<void> updateService(Map<String,dynamic> service) => _update('services',service);
  static Future<void> deleteService(int id) => _delete('services',id);
  static Future<List<Booking>> getAllBookings() async => _many(await _rest('GET','booking_details?select=*&order=date.desc,time.desc')).map(Booking.fromJson).toList();
  static Future<List<Booking>> getMyBookings(int userId) async => _many(await _rest('GET','booking_details?user_id=eq.$userId&select=*&order=date.desc,time.desc')).map(Booking.fromJson).toList();
  static Future<Booking> getBooking(int id) async => Booking.fromJson(_one(await _rest('GET','booking_details?id=eq.$id&select=*')));
  static Future<void> createBooking({required int userId,required int stylistId,required int serviceId,required String date,required String time,String note=''}) => _create('bookings',{'user_id':userId,'stylist_id':stylistId,'service_id':serviceId,'date':date,'time':time,'note':note,'status':'pending'});
  static Future<void> updateBooking(Map<String,dynamic> booking) {
    final data = Map<String,dynamic>.of(booking)..remove('user_id');
    // Rescheduling must not send an old status that could overwrite an admin update.
    if(data.containsKey('date')) data.remove('status');
    return _update('bookings',data);
  }
  static Future<void> deleteBooking(int id) => _delete('bookings',id);
}
