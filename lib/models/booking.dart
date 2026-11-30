import '../services/json_utils.dart';

class Booking {
  final int id;
  final int userId;
  final int stylistId;
  final int serviceId;
  final String date; // yyyy-MM-dd
  final String time; // HH:mm
  final String status; // pending | confirmed | completed | cancelled
  final String note;

  // Extra fields the backend can send with a SQL JOIN (optional).
  final String stylistName;
  final String serviceName;
  final String customerName;
  final double price;

  Booking({
    required this.id,
    required this.userId,
    required this.stylistId,
    required this.serviceId,
    required this.date,
    required this.time,
    required this.status,
    this.note = '',
    this.stylistName = '',
    this.serviceName = '',
    this.customerName = '',
    this.price = 0,
  });

  static const List<String> statuses = [
    'pending',
    'confirmed',
    'completed',
    'cancelled',
  ];

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: toInt(json['id']),
      userId: toInt(json['user_id']),
      stylistId: toInt(json['stylist_id']),
      serviceId: toInt(json['service_id']),
      date: toStr(json['date']).length >= 10
          ? toStr(json['date']).substring(0, 10)
          : toStr(json['date']),
      time: toStr(json['time']).length >= 5
          ? toStr(json['time']).substring(0, 5)
          : toStr(json['time']),
      status: toStr(json['status']).isEmpty ? 'pending' : toStr(json['status']),
      note: toStr(json['note']),
      stylistName: toStr(json['stylist_name']),
      serviceName: toStr(json['service_name']),
      customerName: toStr(json['customer_name']),
      price: toDouble(json['price']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'stylist_id': stylistId,
      'service_id': serviceId,
      'date': date,
      'time': time,
      'status': status,
      'note': note,
    };
  }

  Booking copyWith({
    int? id,
    int? stylistId,
    int? serviceId,
    String? date,
    String? time,
    String? status,
    String? note,
    String? stylistName,
    String? serviceName,
    String? customerName,
    double? price,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId,
      stylistId: stylistId ?? this.stylistId,
      serviceId: serviceId ?? this.serviceId,
      date: date ?? this.date,
      time: time ?? this.time,
      status: status ?? this.status,
      note: note ?? this.note,
      stylistName: stylistName ?? this.stylistName,
      serviceName: serviceName ?? this.serviceName,
      customerName: customerName ?? this.customerName,
      price: price ?? this.price,
    );
  }
}
