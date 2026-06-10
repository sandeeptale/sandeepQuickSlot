class Slot {
  final String id;
  final String venueId;
  final String startTime; // e.g., "08:00"
  final String endTime;   // e.g., "09:00"
  final bool isBooked;
  final String? bookedBy; // userId

  Slot({
    required this.id,
    required this.venueId,
    required this.startTime,
    required this.endTime,
    required this.isBooked,
    this.bookedBy,
  });

  // Time segment helper: "Morning" (before 12 PM), "Afternoon" (12 PM - 5 PM), "Evening" (after 5 PM)
  String get timeOfDay {
    final hour = int.tryParse(startTime.split(':')[0]) ?? 0;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  String get timeRangeString => '$startTime - $endTime';

  factory Slot.fromFirestore(Map<String, dynamic> json, String id) {
    return Slot(
      id: id,
      venueId: json['venueId'] ?? '',
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
      isBooked: json['isBooked'] ?? false,
      bookedBy: json['bookedBy'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'venueId': venueId,
      'startTime': startTime,
      'endTime': endTime,
      'isBooked': isBooked,
      'bookedBy': bookedBy,
    };
  }
}
