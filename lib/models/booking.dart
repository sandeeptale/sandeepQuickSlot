import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id; // {venueId}_{date}_{hour}
  final String userId;
  final String venueId;
  final String date; // e.g., "2026-06-15"
  final int hour;    // e.g., 10
  final String venueName;
  final DateTime createdAt;

  Booking({
    required this.id,
    required this.userId,
    required this.venueId,
    required this.date,
    required this.hour,
    required this.venueName,
    required this.createdAt,
  });

  String get timeFormatted {
    final displayHour = hour > 12 ? hour - 12 : hour;
    final amPm = hour >= 12 ? 'PM' : 'AM';
    final padHour = displayHour.toString().padLeft(2, '0');
    return '$padHour:00 $amPm';
  }

  factory Booking.fromFirestore(Map<String, dynamic> json, String id) {
    return Booking(
      id: id,
      userId: json['userId'] ?? '',
      venueId: json['venueId'] ?? '',
      date: json['date'] ?? '',
      hour: json['hour'] ?? 6,
      venueName: json['venueName'] ?? '',
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'venueId': venueId,
      'date': date,
      'hour': hour,
      'venueName': venueName,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
