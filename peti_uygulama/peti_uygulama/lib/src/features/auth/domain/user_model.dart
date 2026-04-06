
class UserProfile {
  final String uid;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? username;
  final DateTime? birthDate;
  final DateTime createdAt;
  final String? displayName;
  final String? photoUrl;
  final bool isAdmin;
  final DateTime? lastUsernameChange;
  final bool isEmailVerified;
  final int followerCount;
  final int followingCount;

  UserProfile({
    required this.uid,
    required this.email,
    this.firstName,
    this.lastName,
    this.username,
    this.birthDate,
    required this.createdAt,
    this.displayName,
    this.photoUrl,
    this.isAdmin = false,
    this.lastUsernameChange,
    this.isEmailVerified = false,
    this.followerCount = 0,
    this.followingCount = 0,
  });

  /// 30 gün geçmeden kullanıcı adı değiştirilemez
  bool get canChangeUsername {
    if (lastUsernameChange == null) return true;
    return DateTime.now().difference(lastUsernameChange!).inDays >= 30;
  }

  /// Kullanıcı adı değişikliğine kalan gün
  int get daysUntilUsernameChange {
    if (lastUsernameChange == null) return 0;
    final diff = 30 - DateTime.now().difference(lastUsernameChange!).inDays;
    return diff > 0 ? diff : 0;
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? firstName,
    String? lastName,
    String? username,
    DateTime? birthDate,
    DateTime? createdAt,
    String? displayName,
    String? photoUrl,
    bool? isAdmin,
    DateTime? lastUsernameChange,
    bool? isEmailVerified,
    int? followerCount,
    int? followingCount,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      birthDate: birthDate ?? this.birthDate,
      createdAt: createdAt ?? this.createdAt,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      isAdmin: isAdmin ?? this.isAdmin,
      lastUsernameChange: lastUsernameChange ?? this.lastUsernameChange,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'birthDate': birthDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'displayName': displayName,
      'photoUrl': photoUrl,
      'isAdmin': isAdmin,
      'lastUsernameChange': lastUsernameChange?.toIso8601String(),
      'isEmailVerified': isEmailVerified,
      'followerCount': followerCount,
      'followingCount': followingCount,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      firstName: map['firstName'],
      lastName: map['lastName'],
      username: map['username'],
      birthDate: map['birthDate'] != null ? DateTime.tryParse(map['birthDate']) : null,
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      displayName: map['displayName'],
      photoUrl: map['photoUrl'],
      isAdmin: map['isAdmin'] ?? false,
      lastUsernameChange: map['lastUsernameChange'] != null 
          ? DateTime.tryParse(map['lastUsernameChange']) 
          : null,
      isEmailVerified: map['isEmailVerified'] ?? false,
      followerCount: map['followerCount'] ?? 0,
      followingCount: map['followingCount'] ?? 0,
    );
  }
}
