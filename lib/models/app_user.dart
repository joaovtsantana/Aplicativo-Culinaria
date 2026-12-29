class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.username,
    this.profileImagePath,
  });

  final int id;
  final String name;
  final String email;
  final String username;
  final String? profileImagePath;

  factory AppUser.fromDatabase(Map<String, Object?> row) {
    return AppUser(
      id: row['id'] as int,
      name: row['name'] as String,
      email: row['email'] as String,
      username: row['username'] as String,
      profileImagePath: row['profile_image_path'] as String?,
    );
  }
}
