class Venue {
  final String id;
  final String name;
  final String address;
  final String description;
  final String imageUrl;

  Venue({
    required this.id,
    required this.name,
    required this.address,
    required this.description,
    required this.imageUrl,
  });

  factory Venue.fromFirestore(Map<String, dynamic> json, String id) {
    return Venue(
      id: id,
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'address': address,
      'description': description,
      'imageUrl': imageUrl,
    };
  }
}
