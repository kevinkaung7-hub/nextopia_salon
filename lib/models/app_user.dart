import '../services/json_utils.dart';

class AppUser {
  final int id;
  final String fname;
  final String lname;
  final String email;
  final String phone;
  final String role; // 'customer' or 'admin'

  AppUser({
    required this.id,
    required this.fname,
    required this.lname,
    required this.email,
    required this.phone,
    required this.role,
  });

  String get fullName => '$fname $lname'.trim();
  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: toInt(json['id']),
      fname: toStr(json['fname']),
      lname: toStr(json['lname']),
      email: toStr(json['email']),
      phone: toStr(json['phone']),
      role: toStr(json['role'], fallback: 'customer'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fname': fname,
      'lname': lname,
      'email': email,
      'phone': phone,
      'role': role,
    };
  }
}
