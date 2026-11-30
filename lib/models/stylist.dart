import '../services/json_utils.dart';

class Stylist {
  final int id;
  final String name;
  final String specialty;
  final String bio;
  final String avatar;
  final double rating;
  final int experienceYears;

  Stylist({
    required this.id,
    required this.name,
    required this.specialty,
    required this.bio,
    required this.avatar,
    required this.rating,
    required this.experienceYears,
  });

  factory Stylist.fromJson(Map<String, dynamic> json) {
    return Stylist(
      id: toInt(json['id']),
      name: toStr(json['name']),
      specialty: toStr(json['specialty']),
      bio: toStr(json['bio']),
      avatar: toStr(json['avatar']),
      rating: toDouble(json['rating']),
      experienceYears: toInt(json['experience_years']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'specialty': specialty,
      'bio': bio,
      'avatar': avatar,
      'rating': rating,
      'experience_years': experienceYears,
    };
  }
}
