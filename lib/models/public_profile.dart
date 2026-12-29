class PublicProfile {
  const PublicProfile({
    required this.email,
    required this.username,
    required this.displayName,
  });

  final String email;
  final String username;
  final String displayName;

  factory PublicProfile.fromJson(Map<String, dynamic> json) {
    return PublicProfile(
      email: json['email'] as String,
      username: json['username'] as String,
      displayName: json['display_name'] as String? ?? 'Community member',
    );
  }
}
