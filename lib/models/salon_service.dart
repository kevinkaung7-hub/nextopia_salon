import '../services/json_utils.dart';

/// A salon service such as "Haircut" or "Hair Coloring".
/// (Named SalonService so it doesn't clash with the word "service"
/// used for the API classes.)
class SalonService {
  final int id;
  final String name;
  final String description;
  final double price;
  final int durationMinutes;

  SalonService({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.durationMinutes,
  });

  factory SalonService.fromJson(Map<String, dynamic> json) {
    return SalonService(
      id: toInt(json['id']),
      name: toStr(json['name']),
      description: toStr(json['description']),
      price: toDouble(json['price']),
      durationMinutes: toInt(json['duration_minutes']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'duration_minutes': durationMinutes,
    };
  }
}
