class UserProfile {
  final String uid;
  final String email;
  final String? displayName;
  final String? phoneNumber;
  final String? photoURL;
  final DateTime? createdAt;
  final DateTime? lastLogin;
  final Map<String, dynamic>? preferences;
  final String? bio;
  final int? totalParkings;
  final int? completedRentals;
  final double? totalSpent;
  final double? totalEarned;

  UserProfile({
    required this.uid,
    required this.email,
    this.displayName,
    this.phoneNumber,
    this.photoURL,
    this.createdAt,
    this.lastLogin,
    this.preferences,
    this.bio,
    this.totalParkings,
    this.completedRentals,
    this.totalSpent,
    this.totalEarned,
  });

  factory UserProfile.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserProfile(
      uid: uid,
      email: data['email'] ?? '',
      displayName: data['displayName'],
      phoneNumber: data['phoneNumber'],
      photoURL: data['photoURL'],
      createdAt: data['createdAt']?.toDate(),
      lastLogin: data['lastLogin']?.toDate(),
      preferences: data['preferences'],
      bio: data['bio'],
      totalParkings: data['totalParkings'] ?? 0,
      completedRentals: data['completedRentals'] ?? 0,
      totalSpent: (data['totalSpent'] ?? 0).toDouble(),
      totalEarned: (data['totalEarned'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'displayName': displayName,
      'phoneNumber': phoneNumber,
      'photoURL': photoURL,
      'createdAt': createdAt,
      'lastLogin': lastLogin,
      'preferences': preferences,
      'bio': bio,
      'totalParkings': totalParkings,
      'completedRentals': completedRentals,
      'totalSpent': totalSpent,
      'totalEarned': totalEarned,
    };
  }
}
