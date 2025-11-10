class ListedParking {
  final String id;
  final String name;
  final String address;
  final String city;
  final int spotsAvailable;
  final int totalSpots;
  final double pricePerHour;
  final String status;
  final double earnings;
  final String userId;
  final String userEmail;
  final List<String>? amenities; // Add amenities
  final String? description; // Add description
  final String? imageUrl; // Add image URL
  final List<String>? reservedSpots; // Track reserved spot IDs

  ListedParking({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.spotsAvailable,
    required this.totalSpots,
    required this.pricePerHour,
    required this.status,
    required this.earnings,
    required this.userId,
    required this.userEmail,
    this.amenities,
    this.description,
    this.imageUrl,
    this.reservedSpots,
  });
}
