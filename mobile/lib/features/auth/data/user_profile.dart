class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: json['id'] as String,
    email: json['email'] as String,
    fullName: json['full_name'] as String?,
  );

  final String id;
  final String email;
  final String? fullName;
}
